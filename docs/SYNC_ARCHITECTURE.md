# Sync Architecture

Caravella's P2P sync lets a user exchange group/expense data directly between *their own* devices (or with someone else's, for a shared group) — over LAN, Bluetooth, or an optional Google Drive relay — with no backend server. This page documents how the ~6,700 lines across three channel implementations, the shared sync engine, and the app-level UI fit together; it's the missing piece the [Architecture Overview](ARCHITECTURE.md#feature-map-where-to-look) feature-map row previously just pointed at source directories for.

Read this after [caravella_core reference](PACKAGE_CARAVELLA_CORE.md) and, if you're touching the cloud channel specifically, [google_drive_sync package](PACKAGE_GOOGLE_DRIVE_SYNC.md) (which covers that one channel's internals in more depth and isn't repeated here).

## Layering

```mermaid
flowchart TB
    subgraph app["lib/ (app layer)"]
        UI["Sync UI: sync_settings_screen.dart,\njoin_flow.dart,\njoin_group_page.dart / invite_sheet.dart, ..."]
        BT["NearbyBluetoothSyncChannel\n(packages/caravella_gms)"]
        Bootstrap["SyncBootstrap.initialize()\n(lib/sync/sync_bootstrap.dart)"]
    end

    subgraph core["packages/caravella_core/lib/sync/"]
        Orch["SyncOrchestrator\ntransport-aware coordinator"]
        Mgr["SyncManager\ntransport-agnostic core"]
        Resolver["ConflictResolver\nexpense-by-expense merge"]
        Builder["DeltaBuilder"]
        Dao["SyncDao\n(SQLite)"]
        LAN["LanSyncChannel\nmDNS + HTTP"]
        CloudIface["CloudRelayChannel\n(abstract)"]
        Crypto["DeviceKeyManager / PeerKeyStore\n/ SyncEnvelope"]
    end

    subgraph cloud["packages/google_drive_sync/lib/"]
        Drive["GoogleDriveCloudChannel"]
    end

    Bootstrap -->|constructs| Orch
    Orch -->|owns| LAN
    Orch -->|owns, if ENABLE_GOOGLE_DRIVE_SYNC| CloudIface
    CloudIface -.implemented by.-> Drive
    Orch -->|delegates merge to| Mgr
    Mgr --> Resolver
    Mgr --> Builder
    Resolver --> Dao
    Builder --> Dao
    LAN --> Crypto
    BT --> Crypto
    UI -->|constructs per session, wires onDelta/onPairingRequest| BT
    BT -.->|handleIncomingDelta / handlePairingCompleted| Orch
    UI --> Orch
```

`BluetoothSyncChannel` is deliberately **not** owned by `SyncOrchestrator` the way `LanSyncChannel`/`CloudRelayChannel` are — it's constructed fresh per invite or join session by UI code (`BluetoothSyncFactory.createChannel`, called by `MultiUserSyncPage._join` for `JoinGroupPage` and `ExpenseGroupSyncPage._invite` for `InviteSheet`; the page or sheet stops it when closed) and pointed at the same orchestrator instance via two public methods that exist specifically for this: `SyncOrchestrator.handleIncomingDelta` and `.handlePairingCompleted` (`packages/caravella_core/lib/sync/sync_orchestrator.dart:359-388`). This is why those two methods are public despite everything else being routed through private helpers.

## Components

| Component | File | Role |
|---|---|---|
| `SyncOrchestrator` | `packages/caravella_core/lib/sync/sync_orchestrator.dart` | Single entry point the UI/DI talk to. Owns `LanSyncChannel` + optional `CloudRelayChannel`, merges their event streams, exposes pairing (`buildOwnPairingPayload`/`pairWithScannedPayload`), manual sync (`triggerManualSync`), history (`getHistory`) and the problems still to fix (`problems`, a `SyncProblemLog`). |
| `SyncManager` | `packages/caravella_core/lib/sync/sync_manager.dart` | Transport-agnostic core — doc comment explicitly says transport channels are "not part of this class." Owns `DeltaBuilder` + `ConflictResolver`, exposes `syncWithPeer`/`getOutgoingDelta` and all paired-device/grant CRUD (thin `SyncDao` passthroughs). |
| `ConflictResolver` | `packages/caravella_core/lib/sync/conflict_resolver.dart` | Applies an incoming delta inside one DB transaction, merging a group both sides have expense by expense (Last Writer Wins on the whole group for apps before 2.5); independently re-verifies the per-group grant before writing anything (see [Trust model](#trust-model-per-channel)). |
| `DeltaBuilder` | `packages/caravella_core/lib/sync/delta_builder.dart` | Builds the outgoing delta for a peer: every `sync_enabled` group changed since the last recorded sync *with that peer* and granted to it, each as a **full group snapshot**, not a field-level diff. `buildSnapshot` builds the Google Drive one: every group and tombstone. |
| `SyncDao` | `packages/caravella_core/lib/sync/sync_dao.dart` | SQLite query layer over the sync tables added to the same DB `SqliteExpenseGroupRepository` uses (see [Storage](#storage-sqlite-schema) below). |
| `LanSyncChannel` | `packages/caravella_core/lib/sync/channels/lan_sync_channel.dart` | mDNS discovery (`bonsoir`) + an embedded `shelf`/`shelf_router` HTTP server (`/pair`, `/sync/delta`, `/sync/request`, `/sync/ping`) for the actual exchange. Bonsoir reports a service as *found* without its address: the channel asks to resolve it, and syncs on *resolved* (or *updated* with an address). A peer whose app is asleep (screen off) fails the ping; the exchange then waits for the next discovery, request or "Sync now". One exchange at a time with each peer (`_exchanging`, and none from here while the peer's own exchange with this phone runs, `_incoming`): mDNS often reports the same phone twice at once (resolved, then updated), which used to start two identical exchanges. Since 2.6 only one of the two phones starts an automatic exchange, as over Bluetooth (`BluetoothUpdate.initiates`: the smaller device id); the other asks it to with `POST /sync/request` (`{device_id, port}`, paired devices only, answered 202), so finding each other, coming back or changing things on both at once no longer runs two exchanges with a race on `sync_log`. A phone before 2.6 answers 404 to that request, and then this one starts the exchange as before; right after pairing, and when asked, the phone starts it whatever its id. Bodies are capped while they are read, before anything is decrypted or parsed: 32 MB for a delta, sent or received (`maxDeltaBytes`), 64 KB for a pairing or sync request (`maxSmallBodyBytes`); over that the answer is 413 `too_large`. `syncKnownPeers` exchanges with every known phone at once, so a frozen one doesn't hold up the others for the timeout. The server listens on 8765 (`defaultPort`), or on any free port when that one is taken (another flavor on the same phone, the previous process still closing — before 2.5.1 the channel then didn't start at all and the QR code named a closed port); the QR code and the mDNS announcement carry the real port. Every request has a timeout (`LanSyncChannel.connectTimeout`, 5 s, to connect and for the ping; 30 s for an exchange or a pairing once connected): a peer that stops answering halfway is reported as unreachable (`SyncFailed.unreachable`), so it doesn't hold up the queued requests after it (before 2.5.1 one such exchange stopped every later automatic one until a restart). A peer refusing the exchange with 403 `not_paired`, `no_encryption_key` or `decryption_failed` (it forgot this device, or has another key for it) is `SyncProblemReason.notPaired` ("pair again"); any other HTTP error is `peerError`. Besides discovery, `SyncOrchestrator.requestLanSync` (asked for by `SyncActivity`, `lib/sync/sync_activity.dart`) exchanges with the peers already found (`syncKnownPeers`) 3 s after a change here and at once when the app goes to the background, and looks for them again (`rediscover`: mDNS discovery restarted, server untouched) 1 s after the app comes back; requests close together share one exchange, changes that came from a sync don't ask for one back, and nothing happens while Wi-Fi sync is off. Both apps still have to be running: Android freezes one in the background within seconds. |
| `BluetoothSyncChannel` | interface in `packages/caravella_core/lib/sync/channels/bluetooth_sync_channel.dart`; implementation `NearbyBluetoothSyncChannel` in `packages/caravella_gms/lib/src/nearby_bluetooth_sync_channel.dart` (Play builds only — the F-Droid build has no Bluetooth sync, see [caravella_gms](PACKAGE_CARAVELLA_GMS.md)); created per session by `BluetoothSyncFactory.createChannel` | Manual-only (never auto-syncs) Nearby Connections channel. Same pairing philosophy as LAN (public-key handshake, per-group grant) but the *advertiser* unilaterally decides which group is on offer — see `_handleHello` in the Nearby implementation. Also does the symmetric update of an already-paired device (`startUpdate`, see [Updating a paired device over Bluetooth](#updating-a-paired-device-over-bluetooth)). Has its own chunking (32 KB payload limit, capped reassembly buffer, timeouts) since Nearby Connections payloads are smaller than a typical HTTP body. Runtime permissions by Android version (`nearbyPermissionsFor`): location always (discovery fails with `MISSING_PERMISSION_ACCESS_COARSE_LOCATION` without it), Bluetooth scan/connect/advertise from API 31, nearby Wi-Fi devices from API 33 — asking for one on an older version reports it denied. `syncWithPeer` waits for `Status.CONNECTED` before sending the `hello` (`requestConnection` returns as soon as the request is out, and a payload sent earlier is lost), reuses a connection the other phone already opened, and drops the connection after a failure so a retry reconnects cleanly. |
| `CloudRelayChannel` (abstract) → `GoogleDriveCloudChannel` | `packages/caravella_core/lib/sync/channels/cloud_relay_channel.dart` → `packages/google_drive_sync/lib/src/google_drive_cloud_channel.dart` | Interface lives in `caravella_core` so it stays independent of any concrete cloud SDK; the Google Drive implementation lives in its own conditional package. Full detail: [google_drive_sync package](PACKAGE_GOOGLE_DRIVE_SYNC.md). |
| `DeviceKeyManager` / `PeerKeyStore` / `SyncEnvelope` | `packages/caravella_core/lib/sync/crypto/` | X25519 keypair (generated once, persisted), ECDH+HKDF-SHA256 shared-key derivation, AES-256-GCM envelope encrypt/decrypt. Shared by LAN and Bluetooth; the cloud channel doesn't use this at all (see [Trust model](#trust-model-per-channel)). |
| `DeviceIdentity` | `packages/caravella_core/lib/sync/device_identity.dart` | `{deviceId (persisted UUID v4), deviceName (re-resolved via device_info_plus every launch, not persisted), platform}`. Singleton, `initialize()` must run once before use — done in `SyncBootstrap.initialize()` before `SyncOrchestrator` is constructed. |
| `SyncClock` | `packages/caravella_core/lib/sync/utils/sync_clock.dart` | The single source of truth for sync timestamps, always UTC — used instead of `DateTime.now()` everywhere in this subsystem so LWW comparisons can't break because two devices are in different timezones. |

## App wiring: `SyncBootstrap`

`lib/sync/sync_bootstrap.dart` runs once at startup (from a `FutureProvider`, so LAN mDNS/HTTP setup doesn't block first paint):

```dart
SyncOrchestrator(
  lanChannel: LanSyncChannel(),
  syncManager: SyncManager(repository: repository),
  cloudChannel: GmsIntegrations.instance.createCloudChannel(), // null unless ENABLE_GOOGLE_DRIVE_SYNC=true (and always in the F-Droid build)
)
```

`SyncBootstrap.initialize()` returns `null` when the factory's repository isn't `SqliteExpenseGroupRepository` (only a test can set another one), because `SyncDao` reads SQLite's sync columns and tables.

### Sync → UI: `SyncActivity`

`lib/sync/sync_activity.dart` (a `ChangeNotifierProxyProvider<SyncOrchestrator?, SyncActivity>` in `provider_setup.dart`, attached once the orchestrator exists) listens to `SyncOrchestrator.events`:

- each exchange is reported by one `SyncCompleted`, the one `SyncManager.syncWithPeer` emits when it applies the other phone's delta, with `applied` (received) and `sent` (the groups and deletions this device sent in the same exchange); it is the one entry the history gets (`_handleDelta` no longer records it a second time, and `LanSyncChannel` reports its own only when the answer was empty). The device that started the exchange passes `sent` to the delta callback (`DeltaCallback`'s `sent`), so no second outgoing delta is built. Exchanges arriving through `handleIncomingDelta` (Bluetooth) are recorded under `bluetooth`, in the history and in `sync_log`;
- a `SyncCompleted` with `applied > 0` calls `ExpenseGroupNotifier.notifyGroupUpdated` for each id in `result.groupIds`, so Home, Groups and an open group page (which reloads on a new notifier `revision`) show synced changes without a manual refresh; a group page whose group a sync deleted closes, with a toast ("“Norway” was deleted on another device"), unless the deletion was made here (`ExpenseGroupNotifier.wasDeletedHere`: the flow that deleted it closes the page; before, the page stayed on the deleted group, #825);
- a group shared with this device for the first time (the `ConflictResolver` saved it and it didn't exist locally) is reported in `SyncResult.newGroupIds`, with the sender's `peerName`; `SyncActivity` records a pending welcome (`PreferencesService.sharedGroups`, group id → device name) and `AppShell` shows a toast ("Pixel 9 shared “Norway Road Trip” with you", with **Open** to go to the group). On its first open the group page shows `GroupWelcomeCard` (who shared it, people, expenses, total so far; OK / Add expense), dismissed for good by either button
- Home has no sync button since 2.6 (#815; before, a round button popped in and out of the header at each exchange): while an exchange runs (`SyncActivity.syncing`, on at a `SyncStarted`, off 600 ms after a `SyncCompleted`/`SyncFailed`, at the latest after `maxSyncing`, 45 s) the shared groups' circles (`GroupSyncBadge`, `dotOnly`) breathe — fade in and out — unless the phone asks for less motion; Home shows no sync state at all (an ochre dot on the gear was tried in 2.6.0-rc.1 and dropped). A problem that appears — a new entry in `SyncOrchestrator.problems`, by reason, device and group — is said once with a toast (`SyncActivity.takeNewProblems`, `AppShell._announceProblems`: "“Norway” didn't sync with Pixel 9 · Fix", Fix opening the Synchronization page); it's said again only if it's solved and comes back. Pulling Home down (`RefreshIndicator`, `lib/sync/pull_to_sync.dart`) syncs now — Wi-Fi exchanges with the phones already found, a Google Drive cycle — and a toast says how it went: synced, no phone found on this Wi-Fi, or N to fix (View). With Wi-Fi and Drive sync both off Home can't be pulled at all (`SyncOrchestrator.exchangeOn`, a `ValueNotifier` set at start and by the two switches). A peer that can't be reached (`SyncFailed.unreachable`, e.g. on another network) is the normal state of device-to-device sync and doesn't count as a failure. `SyncSettingsScreen` then starts with a **To fix** group: one `SyncProblemTile` (`lib/sync/sync_problem_tile.dart`) per problem — "Norway · Pixel 9", why and what to do, how long ago — Drive's opening its page. On an open group page a sync's new or changed expenses light up for two seconds (`SyncActivity.applyingSync`, read while the notifier announces them; `_Arrived` in `grouped_expense_list.dart`; copies compared with `expenseFingerprint`, `lib/sync/expense_fingerprint.dart`, which leaves out the payer's and category's `createdAt`, new on every read), not with less motion. An expense open in the form (`ExpenseFormPage`) when a sync brings another copy of it says so at the top (#826): "Pixel 9 just changed this expense" with **Keep mine** or **Show theirs** (the form again with their copy), or "Pixel 9 deleted this expense. Saving it brings it back." with **Keep it** or **Close** (`SyncActivity.applyingFrom` names the device; the copy is compared with the stored one read when the form opened). Saving a deleted expense adds it again, newer than its deletion. A `SyncProblem` (`caravella_core`) has a reason (`notShared`: the peer sent a group not shared with it here; `unreadable`; `notPaired`: no key on file; `peerError`: the peer answered with an error; `cloudUnreachable`; `failed`), the channel, the peer (id, and name when it said), the group when it's about one, and the time. `ConflictResolver` adds one to `SyncResult.problems` per error; `LanSyncChannel`/`SyncManager` put the reason and peer on `SyncFailed`, and the orchestrator records a failed exchange in the history too (`failed: true`). `SyncProblemLog` keeps them in memory, newest first, at most 20: a group's problem with a device goes when a later exchange with that device carries the group cleanly, a whole-exchange problem when an exchange with that device goes through, the cloud's when Drive answers; the same problem again replaces the older one. Device names come from the paired devices (`SyncNames`), group titles from storage. The history page (kept across restarts, see `sync_history` above) shows the device by name, the channel and what was exchanged ("N sent, M received", from `sent` and `applied`; or "didn't go through"), and the problems under it ("Norway: …"). Synced groups show their state with `GroupSyncBadge` (`dotOnly`: a circle alone in the line under the group's name, on Home's card, the group page and the Groups tiles, in the text color — filled when synced, hollow when stale — and ochre only after a failed exchange; the group page opens synchronization from its ⋯ menu) in the same dot language: filled green when the group synced in the last 24 hours, filled ochre when the last exchange that carried it had errors, hollow grey when it hasn't synced for 24 hours or ever (`SyncOrchestrator.getGroupSyncStatus` → `GroupSyncStatus`: the later of this session's latest history entry for the group, with its errors, and `SyncDao.getLastGroupSyncTime` — the latest `sync_log` row of a device granted the group, which also counts exchanges that carried nothing for it, and survives a restart; an unreachable peer is not an error, the group just goes stale). Screen readers read the state with the label. There are no sync dots on icons any more (`SettingsSyncBadge` and `SyncStatusIcon` were removed in 2.6).

## Storage: SQLite schema

`SyncDao` reads/writes five things, all added as additive migrations on the same database `SqliteExpenseGroupRepository` owns (see [Storage Backend](STORAGE_BACKEND.md) for the full migration history):

| Table / columns | Added at | Purpose |
|---|---|---|
| `groups.device_id, updated_at, deleted, sync_version, sync_enabled` | schema v3 | Sync metadata bolted onto the existing groups table. `sync_enabled` is the privacy boundary — a group must be explicitly marked shared before any of its data is eligible to leave the device, on **any** channel. |
| `device_meta` (`device_id` PK, `device_name`, `last_seen`, `vector_clock`) | v3 | Last-seen bookkeeping per peer. `vector_clock` exists but is currently unused — `SyncDao.upsertDeviceMeta` always passes `null` for it. |
| `sync_log` (autoincrement id, `peer_id`, `channel`, `synced_at`, `delta_sent`, `delta_recv`) | v3 | Append-only log of applied exchanges; backs `lastSyncTime` (the per-peer cursor deltas are built from) and the groups' and devices' last-update times. |
| `sync_history` (autoincrement id, `at`, `channel`, `peer_id`, `peer_name`, `applied`, `skipped`, `sent`, `errors`, `failed`, `group_ids` JSON) | v15 | The history the Synchronization page shows, failed exchanges too, the latest 200 (`SyncDao.insertHistoryEntry`). `SyncOrchestrator.initialize` loads the latest 100 back (`SyncManager.loadHistory`), so it survives a restart (#810; before it lived in memory only); their problems are not saved (`SyncProblemLog` is this session's). Separate from `sync_log` so a failed exchange never moves the delta cursor. |
| `paired_devices` (`device_id` PK, `device_name`, `platform`, `paired_at`, `public_key`) | v4 (`public_key` added v5) | Device identity + trust. `public_key` is nullable for pairings created before E2E encryption existed — every sync path explicitly rejects such a device rather than falling back to plaintext. |
| `paired_device_groups` (`device_id`, `group_id`, `granted_at`, composite PK) | v5 | Per-group access grant — a second, narrower boundary on top of `paired_devices`. **Being paired grants nothing by itself** (see below). |
| `revoked_group_grants` (`device_id`, `group_id`, `revoked_at`, composite PK) | v14 | Groups this device took off a paired device ("Take off «group»", `SyncDao.revokeGroupAccess`), kept until the device is granted the group again or forgotten. See [Taking a group off, forgetting a device](#taking-a-group-off-forgetting-a-device). |

`SyncDao.isGroupSynced`/`getAllGroupSyncStatuses` compare a group's `updated_at` against the **global** max `synced_at` in `sync_log`, not a per-peer one — since a full delta exchange updates every shared group at once, one successful sync with *any* peer is treated as bringing every shared group current. Practical effect: the sync-status badge can't distinguish "synced with peer X" from "synced with peer Y."

## The delta shape

`DeltaBuilder.buildDelta` (`packages/caravella_core/lib/sync/delta_builder.dart`) produces:

```json
{
  "schema": 2,
  "device_id": "...",
  "device_name": "...",
  "timestamp": 1234567890,
  "groups": [ /* full ExpenseGroup.toJson() output, each with an added "_sync" block: device_id, updated_at, sync_version, and since 2.5 meta_updated_at, expenses { id: updated_at }, deleted_expenses { id: deleted_at }; since 2.6 also "_files" { path: { sha256, size, name, owner_id, owner_name } } for the group's photo and each attachment */ ],
  "deleted_groups": [ { "id": "...", "updated_at": 1234567890 } ],
  "revoked_groups": [ "..." ]  /* since 2.6, only when there are some */
}
```

This is a **full-snapshot-per-changed-group** delta, not a field-level diff — every entry in `groups` is the entire group (participants, categories, expenses, attachments) as of now, not just what changed. Since 2.5 its `_sync` block also carries each expense's last-change time (`expenses.updated_at`), the group's deleted expenses (`expense_tombstones`) and the time of the group's own fields (`groups.meta_updated_at`), which is what lets the receiver merge instead of replacing (see [Conflict resolution](#conflict-resolution)). They are extra keys, not a new `schema`, so the earlier 2.5 test builds (rc.1–rc.8) still read these deltas: they ignore the keys and go on replacing whole groups. 2.4.1–2.4.4 refuse any schema 2 delta already (see [Format version](#format-version)), and a 2.4 delta received here has no expense times, so it is applied by Last Writer Wins as before.

### Format version

Because the whole group is replaced, an older app that doesn't know a field drops it when it stores the group, and sends the group back without it on its next change, which erases it on the newer device too. So `schema` (`DeltaBuilder.schemaVersion`: 1 since 2.4.1, 2 since 2.5, when groups gained `payments`, `budget` and `secondCurrency`, and expenses `original`) is raised whenever the group JSON gains data an older app can't keep, and `DeltaBuilder.parseDelta` throws `NewerFormatException` for a delta with a higher one. `SyncManager` reports it like any unreadable delta (`SyncProblemReason.unreadable`: "Couldn't be read: update Caravella on both devices") and nothing is applied. A delta without `schema` comes from 2.4.0 and counts as 1. Google Drive snapshots are deltas too (same `schema`), so a snapshot from a newer app is skipped the same way. 2.4.0 itself doesn't check it, so a newer app still has to keep what a 2.4.0 peer would erase: when `ConflictResolver.applyDelta` takes a group from a delta below schema 2, it keeps this device's `payments` (the `groups.payments` column), for the people still in the group, instead of the empty list the old peer sent, its `budget` (`budget_amount`, `budget_period`) and `secondCurrency` (`second_currency`), and each expense's `original` (`expenses.original`) as long as the old peer left that expense's amount as it was (an amount changed on 2.4 was typed in the group's currency, so its receipt amount no longer applies). A schema 2 delta replaces them like the rest of the group, so unticking a payment on one device unticks it everywhere.

Inclusion in a delta requires all three: changed since the last recorded sync *with that specific peer* — or granted to it since (`paired_device_groups.granted_at`, 2.6: a group shared with a device already paired, by an offer or invited again, goes in full though it hasn't changed) —, `sync_enabled = 1`, and explicitly granted to that peer (`SyncDao.getGroupsDeltaSince`/`getDeletedGroupsSince`, `packages/caravella_core/lib/sync/sync_dao.dart:37-80`).

## Conflict resolution

`ConflictResolver.applyDelta` (`packages/caravella_core/lib/sync/conflict_resolver.dart`), one DB transaction per call.

**Merge, expense by expense** (2.5, #728): when this device has the group (not deleted) and the sender sent expense times (`_sync.expenses`), `_mergeGroup` combines the two copies instead of letting one replace the other — before, two phones that each added an expense before syncing lost one of them:

- **Each expense:** the copy with the later `updated_at`; one only one side has is kept. A tie keeps this device's.
- **Deleted expenses:** the later deletion of each id from both sides is kept, and passed on. An expense whose last change is no later than its deletion is removed; one changed after it is deleted comes back, and its tombstone goes.
- **The group's own fields** (name, dates, currency, people, categories, budget, payments…): from the side with the later `meta_updated_at` (`SqliteGroupWriter` moves it only when they change, not when an expense does), plus any person or category a kept expense refers to, and payments only between people still in the group.
- **This phone's own switches** — the pin, the persistent notification and the automatic place (`ConflictResolver._keepOwnSwitches`) — are never taken from the other copy, by the merge or by Last Writer Wins: pinning a group on one phone doesn't pin it on the others, and doesn't unpin the group pinned there. A group new to this phone arrives unpinned and without the notification (it hasn't scheduled one); its automatic place is the sender's. `pinned` is not one of the group's own fields for `meta_updated_at` either (`SqliteGroupWriter._notMetadata`).
- **Archiving is shared** (#814): `archiveGroup`/`unarchiveGroup` move `updated_at` and `meta_updated_at` (only when the state changes), so the group goes out at once and the other phones archive or unarchive it too: the trip is over for everyone. It is one of the group's own fields, so a later edit of the name on a phone that hadn't seen the archive yet brings the group back active, like any other field. A group an exchange archived here is in `SyncResult.archivedGroupIds`: `SyncActivity` calls `ExpenseGroupNotifier.notifyGroupArchivedBySync`, which cancels its notification and refreshes the shortcuts and widgets, as archiving here does; it is unpinned too. Before 2.6 archiving didn't sync on its own: the next real change to the group carried it.
- **When anything changed here**, the group's `updated_at` moves to now, so the merged group goes on to the other devices this one syncs with (`updated_at` is the "changed here" cursor `DeltaBuilder` selects by; the comparisons use the per-expense and metadata times). When nothing changed nothing is written and the group counts as skipped, so a repeated exchange stops.

Limits: a deletion made before updating to this version and not yet synced left no tombstone, so the other phone can bring that expense back once. Writing an older copy of a shared group (a restore) now deletes the missing expenses everywhere, as replacing the whole group did before.

Tests: `packages/caravella_core/test/sync/expense_merge_sync_test.dart` (both phones adding, deletions either way, edit vs deletion, a new name and a new expense, a new person with an expense, a third phone relaying, a repeated exchange writing nothing, a delta from 2.4); `archive_pin_sync_test.dart` (archiving and unarchiving reach the other phone, from either side; the pin, notification and automatic place stay on their phone; a new group arrives unpinned).

**Last Writer Wins on the whole group** — a group new to this device, one deleted here, or one from an app before 2.5 (no expense times):

1. No local row for this group → upsert unconditionally (new group). From a 2.5 sender its expense times, metadata time and deleted expenses are kept.
2. Local row exists → compare incoming `_sync.updated_at` against the local `groups.updated_at`:
   - Remote newer → overwrite (upsert).
   - **Tie or local newer → skip.** A tie means **local wins** (`conflict_resolver_test.dart:244`, `'same timestamp — local wins (tie-break)'`). An expense only this device has is lost when an older app's copy wins: a group shared with a phone on 2.4 or on a 2.5 test build keeps that limit until every phone has this version. Against such a phone a merge here counts as the newer write (its `updated_at` moves to now).
3. Deletions follow the identical comparison, applied as a soft delete (`deleted = 1`) rather than a row removal.
4. Deleting a group this device never saw is a no-op.

**Independent grant re-check** (except for Google Drive, `checkGrants: false`: see [Google Drive](#google-drive-the-users-own-devices)) (`_isGrantedInTxn`, `packages/caravella_core/lib/sync/conflict_resolver.dart:245-258`): before writing *any* upsert or deletion, `ConflictResolver` re-queries `paired_device_groups` itself, inside the same transaction — it does not trust that the sender only ever includes groups it was granted. An ungranted group is rejected and counted as an error, not silently skipped. This is defense-in-depth on top of the query-level filtering `DeltaBuilder` already does on the *sending* side, so a compromised or buggy sender can't push a group the receiver never granted.

## Taking a group off, forgetting a device

Both actions of `PairedDeviceSheet` (#809, 2.6) also reach the other phone, so it doesn't keep sending the group or asking to pair again:

- **Take off «group»** (`SyncOrchestrator.revokeGroupAccess`): the grant goes and a row in `revoked_group_grants` stays; a Wi-Fi exchange is asked for at once (`requestLanSync`). Every delta for that device carries `revoked_groups` (`DeltaBuilder.buildDelta`), on Wi-Fi and Bluetooth. The receiver (`ConflictResolver.applyDelta`, before the groups, not for Google Drive) removes its own grant for each group the sender had granted it, keeps its copy, and reports the group in `SyncResult.unsharedGroupIds`: `SyncActivity` keeps a `SyncNotice` and `AppShell` shows a toast once ("Pixel 9 stopped sharing “Ski” with this phone. Your copy stays here."). A group still arriving from that device (it hasn't heard yet, or runs an app before 2.6, which ignores the key) is skipped without a `notShared` problem. Inviting the device to the group again (`grantGroupAccess`) removes the row.
- **Forget this device** (`removePairedDevice`): the pairing, its grants and its revocations go; its key stays in `PeerKeyStore`. When that device next sends a delta over Wi-Fi, the 403 `not_paired` answer carries a `notice` (`LanSyncChannel._forgottenNotice`): `{forgotten: true, device_id, in_reply_to}` encrypted with that key, `in_reply_to` being the request's `timestamp` — given only when the request itself decrypts with the key, so only the device holding it gets one, and a notice can't be replayed on a later request (keys come from fixed device key pairs, so pairing again gives the same key). The device checks it (`_isForgottenNotice`) and emits `PeerForgotThisDevice`; the orchestrator forgets the peer too, clears its problems and passes the event on with the peer's name: no "pair again" problem, a toast instead ("Pixel 9 removed this phone from its devices. Your groups stay here as they are."), and `PairedDevicesList` reloads. A 2.5 phone reads the same 403 as before ("pair again"). Over Bluetooth there is no such notice: a forgotten device's handshake just fails.

Tests: `packages/caravella_core/test/sync/revoke_sync_test.dart` (either side starting, a phone before 2.6, a group never shared still a problem) and `lan_two_peer_test.dart` (revoked group skipped and B told, inviting again lifts it, the notice and its checks, replayed notice refused).

## Sharing another group with a paired device

Since 2.6 (#808) a group can be shared with a device already paired for another one without a new QR code, over Wi-Fi:

- **Messages** — `POST /sync/message` (`LanSyncChannel.sendMessage` / `_handleMessage`): `{device_id, port, envelope}`, the envelope encrypted with the pairing's key, so only that device can send or read one; 202 when taken, 403 from a device not paired (or with another key), 422 when not taken, 404 from an app before 2.6 (`PeerMessageResult.unsupported`: "use the QR code"). The sender's address is noted (`port`), so the answer can come back.
- **Offer** — the Invite sheet lists the paired devices without the group (`OfferToPairedDevices`, `lib/sync/widgets/offer_to_paired.dart`), each with **Share**: `SyncOrchestrator.offerGroup` sends `{type: group_offer, group_id, group_title, device_name, people, expenses}` and remembers it as pending (this session; the row then says "Request sent · waiting for them to accept", "Not accepted", or why it didn't go). Nothing is granted yet.
- **Receiving** — the offer is saved (`group_offers`, schema v16) and announced with a toast ("Anna wants to share “Ski” · View", opening the Groups tab, `AppShell`); it waits as the first tile of the Groups page (`GroupOfferTile`, never on Home) with **Decline** and **Accept**. A forgotten device's offers go with it.
- **Answer** — `acceptGroupOffer` grants the group to that device here, then sends `{type: group_offer_reply, group_id, accepted: true}`; if it doesn't get through the grant is taken back and the offer stays. The offering phone takes an answer only for an offer it made this session (so a paired device can't grant itself a group), grants the group and starts an exchange (`syncPeer`), which carries it in full (see the delta's grant rule above): the receiver gets the usual welcome. `declineGroupOffer` removes it and sends `accepted: false`.
- Bluetooth: not yet; the QR code (or nearby invite) stays for that.

Tests: `lan_two_peer_test.dart` (an offer kept until answered, accepted and declined from either side, an answer never asked for refused, a phone not paired, a 2.5 phone), `test/groups_page_offer_test.dart`, `test/sync_activity_test.dart`.

## Trust model per channel

Pairing and group access are two separate, independently-enforced boundaries everywhere in this subsystem — confirmed by `SyncManager.registerPairedDevice`'s own doc comment: *"This establishes identity and encryption key material only — it does not grant access to any group"* (`packages/caravella_core/lib/sync/sync_manager.dart:148-150`), and by the test named `'remote group is rejected when the peer was never granted access to it — even though pairing exists, being paired alone grants nothing'` (`packages/caravella_core/test/sync/conflict_resolver_test.dart:128-129`).

- **LAN**: pairing is a QR-code exchange (see [Pairing flow](#pairing-flow-qr-code-lan) below) scoped to exactly the one group the QR was generated for. Auto-sync afterward (mDNS rediscovery) is gated only on `SyncManager.isPeerPaired` (device-level) — the per-group grant check happens later, inside `ConflictResolver`.
- **Bluetooth**: same pairing mechanics (X25519 handshake, per-group grant), but manual only — never auto-discovers-and-syncs the way LAN does. The connecting device has no say in which group it's granted; whichever group the advertiser passed to `startAdvertising(groupId, ...)` is what gets shared.
- **Cloud (Google Drive)**: **no pairing/trust step at all.** Trust is delegated entirely to the signed-in Google account — the channel only ever reads/writes that account's own private `appDataFolder`, and every device writing there is one of the user's own. So the snapshot carries **every** group, shared or not (`SyncDao.getAllGroupRows`/`getAllDeletedGroupRows`, as the screen says: "Syncs all your groups together"), and `ConflictResolver` applies it with `checkGrants: false`. That skip is only reachable from `SyncOrchestrator.syncCloudNow`.

Encryption (`DeviceKeyManager`/`PeerKeyStore`/`SyncEnvelope`) is LAN+Bluetooth only. Cloud relies on Drive's own transport security (HTTPS) plus the `appDataFolder` scope being invisible to every app but this one — there's no additional app-level encryption layer on top for the cloud path.

## Pairing flow (QR code, LAN)

```mermaid
sequenceDiagram
    participant A as Device A (shows QR)
    participant B as Device B (scans QR)

    Note over A: User enables sync for a group,<br/>taps "Invite a device"
    A->>A: SyncOrchestrator.buildOwnPairingPayload(groupId, groupTitle)<br/>resolves the Wi-Fi IPv4 (LocalNetworkInfo: never mobile data or a VPN), embeds host:port + pubkey
    A-->>B: QR code (PairingPayload, valid 5 min)
    B->>B: PairingPayload.tryParse, check isExpired /<br/>isLikelyUnreachableEmulatorHost
    B->>A: POST /pair {device_id, device_name, platform,<br/>public_key, group_id}  (LanSyncChannel.pairWithHost)
    A->>A: isInviteOpen(group_id)? else 403 no_invite<br/>DeviceKeyManager.deriveSharedKey(B's pubkey)<br/>PeerKeyStore.save(B, sharedKey)<br/>SyncOrchestrator.handlePairingCompleted →<br/>registerPairedDevice + grantGroupAccess(group_id)
    A-->>B: 200 {device_id, device_name, platform, public_key}
    B->>B: derive the same shared key independently<br/>PeerKeyStore.save(A, sharedKey)<br/>handlePairingCompleted → same registration
    Note over A,B: Both devices now trust each other<br/>for exactly this one group
    B->>A: first delta exchange right away (_syncWithPeer):<br/>A's answer carries the shared group to B
```

A accepts `/pair` only for a group whose invitation is open here (`SyncOrchestrator.isInviteOpen`, passed to `LanSyncChannel.start` as `canPair`): `buildOwnPairingPayload` opens it for the QR code's 5 minutes (`openInvite`), and `InviteSheet` closes it when it's closed (`closeInvite`); otherwise the answer is 403 `no_invite` and nothing is saved. The scanning phone checks the code's age as well, but before 2.5.1 that was the only check, so anyone on the network who had seen the code (or knew the group's id) could pair later. Phones on 2.5.0 still pair with this one, since they always scan a code that is on screen.

`handlePairingCompleted` emits a `PeerPaired` event (`deviceId`, `deviceName`, `groupId`, `channel`: `"lan"` or `"bluetooth"`) on `SyncOrchestrator.events`, on both sides; `BluetoothSyncFactory.createChannel` wires the Bluetooth channel's pairing callback with `channel: 'bluetooth'`. `PairedDevicesList` reloads on it, so the new device appears without reopening the page. B starts the first exchange itself at the end of `pairWithHost` (in the background, so the scan page closes at once): A had most likely already been discovered over mDNS before the pairing and skipped as unpaired, and mDNS doesn't announce it again, so without this the group only arrived after an app restart.

## Invite and Join (the UI)

One flow for both transports, so the user never picks one:

- **Invite** — the group's sync page (`ExpenseGroupSyncPage`) has a single "Invite a device" button opening `InviteSheet` (`lib/sync/invite_sheet.dart`): the QR code (when Wi-Fi sync is on, with its 5-minute countdown) and, in builds with Bluetooth, advertising for as long as the sheet is open ("Visible to nearby phones"). The advertised Nearby endpoint name is `BluetoothEndpointName.encode(deviceName, groupTitle)` (device name, newline, group title cut to 40 characters; older versions advertise the name alone and decode the same way). The sheet closes itself with a "Synced with …" toast on a `PeerPaired` for its group on `"lan"`; on `"bluetooth"` it shows "Syncing with …" and closes one second after the channel's `BtSyncCompleted`, so the answer leaves the phone before advertising stops.
- **The Synchronization page** (`SyncSettingsScreen`, one page since 2.6, #812; before, it routed to "Sync with others" and "Sync devices"): **To fix**; **With other people** — the paired devices, then **Invite a device** (which group — `InviteGroupPage`, `lib/sync/invite_group_page.dart`: the active groups as Groups page tiles, `GroupPhotoCard` with `onTap`, pinned first, skipped with one group — then its sync page) and **Join a group** as rows of their own — and under "Groups are exchanged over" the two switches; **Your devices**, a row opening Google Drive's own page (`MultiDeviceSyncPage`, Play builds); the history.
- **Join** — from the Synchronization page, and from the Groups page's + (where this phone can sync it opens into two actions, New group and Join a group: `showFloatingActionMenu` in `caravella_core_ui`), through `openJoinGroup` (`lib/sync/join_flow.dart`), opening `JoinGroupPage` (`lib/sync/join_group_page.dart`): the camera for the QR code (when Wi-Fi sync is on; otherwise a "Turn on" button that switches it on) and, below, the nearby phones found over Bluetooth (when the Bluetooth switch is on; otherwise "Turn on") with the group they invite to — "Join", or "Update" when a paired device has that name. Either way it pops with a "Synced with …" toast. A refused camera (`buildQrScanner`'s `onCameraDenied`) opens `showPermissionDeniedDialog` once (“Allow the camera?”, the QR wording), then the panel shows **Open settings**; back from the settings the scanner is rebuilt with a new key and asks again. Hidden where neither a camera scanner nor Bluetooth exists; the F-Droid build has a free scanner (`ZxingQrView`), so it shows Join too.
- **Privacy switches** — under "Groups are exchanged over" on the Synchronization page, inside the people section (so they read as how groups travel to those phones, not as the phone's own Wi-Fi and Bluetooth, which they never touch): **Wi-Fi** (`setLanSyncEnabled`: mDNS, the HTTP server and automatic sync on the same network) and **Bluetooth** (`BluetoothSyncFactory.isUserEnabled`/`setUserEnabled`, the `sync_bluetooth_enabled` preference, off by default; hidden in builds without Bluetooth). With both off the phone isn't visible and receives nothing. Even when allowed, Bluetooth runs only while Invite or Join is open; while it isn't, both show "Bluetooth sync is off" with a **Turn on** button that flips the switch and starts it. A group can be shared only while one of the two is on — otherwise `ExpenseGroupSyncPage` opens with a card ("The same expenses on every phone": what sharing is for; the page already names the group) above the locked switch, with **Turn on Wi-Fi sync** full width right there (`setLanSyncEnabled(true)`, then it reads both again) and **More options** (the Synchronization page); before 2.6 a button sent the user to the settings.

- **Paired devices** — `PairedDevicesList` (`lib/sync/widgets/paired_devices_list.dart`): under "Shared with" on the group's sync page (the devices granted that group) — with no device yet it shows an empty state instead ("Shared with no one yet", what sharing is for, **Invite a device**), and once there are devices, a last "+ Invite another device" row (`emptyBuilder`, `trailing`, `onLoaded` on the list) and under "With other people" on the Synchronization page (every device, with the groups it shares). Each row has a dot in the language of the groups' "Shared" pill and a line from `SyncOrchestrator.getDeviceSyncInfo` (`DeviceSyncInfo`: the last exchange, from this session's history, else the sync log; whether it failed; its granted groups): "Updated 2h ago", "Never updated · paired 7 Nov" or "Last exchange didn't go through". Tapping a row opens `PairedDeviceSheet` (`paired_device_sheet.dart`; its facts card, Bluetooth-off panel and Bluetooth steps are in `paired_device_sheet_parts.dart`), with last update, pairing date and shared groups, and two actions. **Update now** is one button, Wi-Fi first and then Bluetooth: with "Sync over Wi-Fi" on it runs `triggerManualSync('lan')` (with the channel running: an exchange with the phones already found, or, with none, `rediscover`; the server keeps running, so an exchange another phone started isn't cut off — before 2.5.1 it restarted the whole channel) and waits up to 15 s for a `SyncCompleted`/`SyncFailed` from that device (answered: "Synced with …" and the sheet closes); if Wi-Fi is off or the device didn't answer, and Bluetooth is available (`BluetoothSyncFactory.isEnabled`; with the privacy switch off the sheet shows a **Turn on** panel that calls `setUserEnabled(true)`), the sheet moves to the Bluetooth step described under [Updating a paired device over Bluetooth](#updating-a-paired-device-over-bluetooth). Without Bluetooth in the build (F-Droid) it's disabled while "Sync over Wi-Fi" is off, as before. The second action, after a confirmation, is **Take off «group»** (`revokeGroupAccess`, from a group) or **Forget this device** (`removePairedDevice`, from Settings). The channel isn't shown: `sync_log` recorded Bluetooth exchanges as `lan` until 2.5.1 (see Known gaps).

Bluetooth pairing is the same idea with a different transport: an unencrypted `hello`/`hello_ack` handshake over Nearby Connections (`NearbyBluetoothSyncChannel.syncWithPeer` on the connecting side, `_handleHello` on the advertising side — `packages/caravella_gms/lib/src/nearby_bluetooth_sync_channel.dart`) instead of QR + HTTP — the key exchange and grant-writing steps afterward are identical.

### Updating a paired device over Bluetooth

The Bluetooth step of **Update now** (`PairedDeviceSheet`, and `BluetoothSyncChannel.startUpdate(targetDeviceId)` in `caravella_core` / `NearbyBluetoothSyncChannel` in `caravella_gms`) refreshes two phones that are *already paired*, without pairing again. Both phones run the same screen, so each one **advertises and discovers at the same time** (Nearby Connections allows both), and only the target device counts:

- **Endpoint info** — an update advertises `BluetoothEndpointName.encodeUpdate(deviceName, deviceId)`: the device name (cut to 30 characters), an empty title line, then `upd:<deviceId>`. `decode` returns it as `updateDeviceId`, and `PeerFound.updateDeviceId` carries it to the UI; invitations (`name\ngroupTitle`) and the older name-only form decode as before with `updateDeviceId == null`. The ID comes from the advertisement, not from the editable device name; `JoinGroupPage` ignores update advertisements, and the sheet ignores everything that isn't `PairedDevice.deviceId`.
- **Tie-break** — `BluetoothUpdate.initiates(ownDeviceId, peerDeviceId)`: the phone with the lexicographically smaller device ID calls `syncWithPeer`; the other only waits. The waiting phone completes the exchange like an advertiser does (`_handleHello` → `hello_ack`, then `_handleIncomingSync`) and reports it with `BtSyncCompleted`.
- **Auth** — while an update is active (`_updateTargetId`), a `hello` is answered only if its `device_id` is the target *and* the key derived from its public key equals the key already in `PeerKeyStore` (keys come from fixed per-device X25519 key pairs, so a genuine paired device always matches; an unknown device, or one claiming the target's ID with another key, gets no answer). No `PeerKeyStore.save`, no `onPairingRequest`, no group grant happens, the `hello_ack` carries no `group_id`, and an incoming `sync` from any other device ID is dropped. The initiating side applies the same check to the `hello_ack`. The deltas are the usual ones for the paired device (only its granted groups).
- **Collisions** — with the tie-break only one phone requests the connection, so the usual case has none. If the request still fails (Nearby reporting "already connected" or an I/O error because the other direction got there first), the sheet doesn't fail: it waits `collisionGrace` (3 s) for a `BtSyncCompleted` from the other direction, retries once, then shows "Couldn’t connect" with **Retry**.
- **Result** — `SyncResult.sent` (new) and `applied` count changes (groups + deletions, `BluetoothUpdate.countChanges`) for "Received N, sent M"; the sheet closes 1.5 s later with the "Synced with …" toast. **Cancel**, and closing the sheet, call `stopAll()` and `dispose()`.

## Delta sync flow (already-paired devices, LAN)

```mermaid
sequenceDiagram
    participant A as Device A (initiator)
    participant B as Device B

    A->>A: mDNS resolves B; isPeerAuthorized(B) check;<br/>GET /sync/ping
    A->>A: PeerKeyStore.get(B) — abort with a<br/>"re-pair required" log if no key on file
    A->>A: build outgoing delta (DeltaBuilder, see above)<br/>SyncEnvelope.encrypt
    A->>B: POST /sync/delta {envelope}
    B->>B: isPeerAuthorized(A) check; SyncEnvelope.decrypt
    B->>B: build its own outgoing delta for A, before applying A's
    B->>B: ConflictResolver.applyDelta (merge, grant re-check); encrypt its delta
    B-->>A: 200 {envelope}
    A->>A: decrypt; ConflictResolver.applyDelta<br/>(same merge, on A's side)
    Note over A,B: One HTTP round trip achieves<br/>bidirectional convergence
```

Confirmed by the integration test titled `'two devices converge after bidirectional sync'` (`packages/caravella_core/test/sync/sync_integration_test.dart:100`).

The order on B matters: `SyncOrchestrator._handleDelta` builds the outgoing delta **before** applying the incoming one, because `applyDelta` records the sync with A in `sync_log` and `DeltaBuilder` takes changes newer than that. Built afterwards, the reply held only changes made during the exchange, so whatever B changed before it (deletions included) never reached A — the next exchange started from the newer `sync_log` time too. Fixed in 2.4.2; `test/sync/group_deletion_sync_test.dart` runs exchanges started from either side.

## Google Drive: the user's own devices

Settings → Sync → "Sync devices" (`MultiDeviceSyncPage`, Play builds with `ENABLE_GOOGLE_DRIVE_SYNC`) keeps all of one person's devices aligned through their Google account; Wi-Fi and Bluetooth are for sharing a group with other people.

- **One file per device** in the account's hidden `appDataFolder`: `caravella_shard_<deviceId>.json`, this device's full snapshot (`SyncManager.getCloudSnapshot` → `DeltaBuilder.buildSnapshot`: every group and tombstone, in the delta format above).
- **A cycle** (`SyncOrchestrator.syncCloudNow`; one at a time, a second call joins the running one) downloads every shard, skips its own and applies each other one with `syncWithPeer(…, 'cloud', checkGrants: false)` — Last Writer Wins and the schema rules as for any delta, one `SyncCompleted` per device in the history — then uploads its own snapshot, so that carries what was just merged — only when it differs from the last one uploaded in this session, compared by each group's `_sync` block and the tombstones (any change moves `updated_at`; the rest of the JSON can't be compared, since people's and categories' `createdAt` are new on every read), so an idle device doesn't rewrite its file every 15 minutes; `SyncResult.sent` is then 0. Sending everything each time is safe: unchanged groups are skipped on the other side (`updated_at` equal), and a tombstone beats an older copy, so a deleted group doesn't come back from a stale shard.
- **When**: on start and when turned on (`setCloudSyncEnabled`), every 15 minutes (the channel's timer), from "Sync now" (a toast with what was received and sent, or the problem), and through `requestCloudSync`, which `SyncActivity` calls 30 s after the groups change (`ExpenseGroupNotifier.revision`), when the app comes back (2 s) and when it goes to the background (at once). A sooner request brings a pending one forward.
- **Problems**: no account or no connection → `SyncProblemReason.cloudUnreachable`, cleared by the next good cycle; a snapshot from a newer app → `unreadable` ("update Caravella"), the others still apply.
- Groups arriving this way get no "shared with you" welcome (`SyncActivity` skips the `cloud` channel): they're the user's own.
- **Mixed versions**: 2.4 had the switch but never uploaded and ignored what it downloaded, so a 2.4 device with Drive on neither sends nor takes anything until updated.

## Known gaps / TODOs

- **Photos and attachments don't travel** yet, on any channel (#813). Expenses carry the sending device's file paths (`attachments`, the group's `file`), which don't exist on the receiver. Since 2.5.2 the receiver doesn't let them replace files it has (`ConflictResolver._keepOwnFiles`, in both the merge and the whole-group path): the group's photo, and an expense's attachments as a list, stay this phone's when the sender's paths don't exist here and this phone's do; a removal comes through. Since 2.6 (phase 1) each group in a delta also says what its files are (`_files`, built by `DeltaBuilder._files` with `FileRefs.of`: the SHA-256 of the content, its size, the name without the app's timestamp, and the phone that has it with its user's name; hashes are cached in `file_refs`, schema v17, by path, size and modification time, and computed in an isolate). The receiver (`ConflictResolver._withFiles`, before `_keepOwnFiles`) keeps a path that exists here, else uses its own file with the same content (`FileRefs.localPath`), else puts a placeholder `caravella-file:<sha256>/<name>` and remembers whose phone has it (`FileRefs.rememberRemote`); a placeholder counts as a working file, so a new photo or attachment from a 2.6 phone does replace this phone's, and it goes on with the same ref to the next phone. A path without a ref (from 2.5) is left to `_keepOwnFiles`. In the app a placeholder attachment keeps its row with a phone icon and "JPG · 0.9 MB · on Anna's phone" (`AttachmentRow`; a video, which won't travel, is fainter and "stays on Anna's phone"); tapping it says when it arrives, and the viewer skips it. A placeholder photo shows the group's color like no photo (`GroupLook.photoOf`, `GroupBackground.resolve` check the file exists); only Edit group › Background says "Photo on Marco's phone". The files themselves are sent in the next phases.
- Until 2.5.1 Bluetooth exchanges were recorded in `sync_log` as `'lan'` (`_handleDelta` hard-coded the channel); older rows keep that.
- Chunking/timeouts are Bluetooth-specific (see `packages/caravella_gms/lib/src/nearby_bluetooth_sync_channel.dart`): a message over `maxNearbyBytesPayload` (32 KB, Nearby's `MAX_BYTES_DATA_SIZE`) goes as base64 chunks of 32 KB − 256 characters, so each chunk *with* its JSON wrapper fits a Nearby payload (before 2.4.4/2.5 the chunks were exactly 32 KB of data plus the wrapper, over the limit); ~128 MB reassembly cap; an incomplete reassembly is dropped after 30 s; 15 s handshake timeout; a sync with no answer within 30 s fails (it used to count as an empty success). LAN relies on a single HTTP body; Cloud on a single Drive file per device — neither has (or currently needs) analogous limits.

## See also

- [Architecture Overview](ARCHITECTURE.md) — package boundaries, app startup sequence
- [caravella_core reference](PACKAGE_CARAVELLA_CORE.md) — the rest of `caravella_core`, including storage
- [google_drive_sync package](PACKAGE_GOOGLE_DRIVE_SYNC.md) — the cloud channel implementation in depth
- [Storage Backend](STORAGE_BACKEND.md) — full SQLite schema/migration history, including the sync-specific migrations summarized above
- [Testing Guide](TESTING.md) — where sync tests live (`packages/caravella_core/test/sync/`) and how to run them

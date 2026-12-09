/// Table names for [SqliteExpenseGroupRepository]'s schema.
const String kTableGroups = 'groups';
const String kTableParticipants = 'participants';
const String kTableCategories = 'categories';
const String kTableExpenses = 'expenses';
const String kTableAttachments = 'attachments';

/// Deleted expenses (schema v11): the id, its group and when it was deleted,
/// so sync can tell the other devices an expense is gone instead of getting
/// it back from them. Written by `SqliteGroupWriter`.
const String kTableExpenseTombstones = 'expense_tombstones';

/// Sync metadata tables (schema v3), used by `SyncDao` and other sync
/// infrastructure.
const String kTableDeviceMeta = 'device_meta';
const String kTableSyncLog = 'sync_log';

/// Paired devices (schema v4) — devices this one has exchanged a QR pairing
/// handshake with over LAN. Only paired devices are eligible for automatic
/// LAN sync; see `LanSyncChannel`'s peer-authorization gating.
const String kTablePairedDevices = 'paired_devices';

/// Per-group pairing grants (schema v5) — which paired device is authorized
/// to sync which specific group. A device being in `paired_devices` only
/// establishes its identity/encryption key; this table is what actually
/// grants it access to a given group's data.
const String kTablePairedDeviceGroups = 'paired_device_groups';

/// Groups this device took off a paired device (schema v14, "Take off
/// «group»"): sent to that device in each delta (`revoked_groups`) so it
/// stops sharing the group too, and what it still sends of the group is
/// skipped without a problem. Pairing the device again for the group
/// removes the row.
const String kTableRevokedGroupGrants = 'revoked_group_grants';

/// The sync history the Synchronization page shows (schema v15): one row
/// per exchange, failed ones too, so it survives a restart. Separate from
/// [kTableSyncLog], whose rows are the "synced with that peer up to here"
/// cursor deltas are built from: a failed exchange must not move it.
const String kTableSyncHistory = 'sync_history';

/// Groups a paired device offered to share with this one, waiting for an
/// answer (schema v16, #808): shown on the Groups page until accepted or
/// declined.
const String kTableGroupOffers = 'group_offers';

/// Files of the groups as sync knows them (schema v17, #813): the content
/// hash of each file on this phone (cached by path, size and modification
/// time) and of the files other phones have and this one doesn't yet. See
/// `FileRefs`.
const String kTableFileRefs = 'file_refs';

/// What each paired device has acknowledged (schema v20): how far it read
/// this phone's deltas (`acked_until`, what the next delta starts from),
/// how far this phone read its (`received_until`, sent back as `acked`),
/// and the newest delta format it reads (`reads`, null for an app before
/// 2.6, which reads up to 2). See `DeltaBuilder.buildDelta`.
const String kTablePeerSyncState = 'peer_sync_state';

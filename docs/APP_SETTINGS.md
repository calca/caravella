# App: Settings

Covers `lib/settings/**`.

## Settings hub

`settings_page.dart` (`SettingsPage`) wraps its content in a local `MultiProvider` for `FlagSecureNotifier` and `AppFunctionsEnabledNotifier`. It uses the shared settings layout from `caravella_core_ui` (`SettingsScaffold` + `SettingsProfileCard` + `SettingsGroup`/`SettingsTile`, the same as the group settings page — see [Group Details § Group settings](APP_GROUP_DETAILS_STATS.md#group-settings)): eyebrow "Caravella", large "Settings" title, then

- `UserProfileCard` (`widgets/general_settings_section.dart`) — the user's name (or a prompt), tap opens the name dialog (`GeneralSettingsSection.showNameDialog`).
- **General** — Appearance (`AppearanceSettingsPage`: language, theme, dynamic color).
- **Data** — Sync (`SyncSettingsScreen`, when the orchestrator exists), Backup & restore (`DataBackupPage`), group type templates (`GroupTypeTemplatesPage`).
- **Privacy** (Android-only) — FLAG_SECURE switch (`FlagSecureAndroid.setFlagSecure`, see `flag_secure_android.dart`), and the App Functions enable switch (off by default; while it is off the functions are disabled in Android, so agents don't offer them, and every call is refused — see [android_app_functions](PACKAGE_ANDROID_APP_FUNCTIONS.md)).
- **Caravella** and **Open source project** (`InfoSettingsSection`) — the store row (Play build, i.e. `GmsIntegrations.instance.storeReview` present: "Rate Caravella" → `openStoreListing()`, falling back to the Play URL; F-Droid build: "Caravella on F-Droid" → the F-Droid page), invite friends (share text with the same build's store link), "What's new in version X" → `WhatsNewPage`, and a "Debug Logs" row (only in debug builds or when `AppConfig.enableTalkerScreen`) opening `TalkerScreen(talker: LoggerService.instance)`. Then support the developer (Ko-fi), source code and report a problem (GitHub), all via `url_launcher`; a footer line holds the version, "Made by calca" (developer site) and the license link. There is no separate Information page any more.

Icons are monochrome, in a neutral circle; toggles are `Switch`es (the whole row toggles), rows that open a page end with a chevron, external links end with an "open in new" icon. Every sub-page uses the same layout (eyebrow = where you came from, large title, optional description): Appearance (theme choice in a card, dynamic color switch, language), Backup & restore, What's new (update check and changelog in cards), group type templates (list + add button; the template form with name, icon and categories in cards and a Save bar), and the sync pages (`SyncSettingsScreen`, `MultiUserSyncPage`, `MultiDeviceSyncPage`, `SyncHistoryPage` — channel icons instead of emoji).

## Backup & restore

`data_backup_page.dart` (`DataBackupPage`):

- **Auto Backup** toggle — backed by `AutoBackupNotifier` (`caravella_core`, see [caravella_core reference](PACKAGE_CARAVELLA_CORE.md)). Its subtitle shows "Last backup: <date, time>", "No backup yet…" or "Off…" (iOS: the plain description). On Android the switch really works through `CaravellaBackupAgent` (`android/app/src/main/kotlin/.../CaravellaBackupAgent.kt`, `android:backupAgent` + `fullBackupOnly` in the manifest): `onFullBackup` reads the Flutter pref `flutter.auto_backup_enabled` (on unless turned off). When on, it records the time (`caravella_backup_state` prefs, `last_cloud_backup_ms`) and runs the default Auto Backup (manifest `backup_rules` / `data_extraction_rules`). When off, a cloud backup carries only a `backup_off.txt` marker — an empty backup would be rejected and leave the previous one in the cloud. Device-to-device transfers always copy everything. Test with `adb shell bmgr transport com.android.localtransport/.LocalTransport` + `adb shell bmgr backupnow io.caravella.egm`.
- **Manual backup** (`_backupTrips`) — `BackupArchive.writeFromStorage()` (`caravella_core`: every group as JSON in a zip, and since 2.6 their photos and attachments, videos left out, copied into the zip a piece at a time so memory stays small whatever they weigh) written straight to `caravella_backup_<timestamp>.zip` in the temporary folder and shared via `share_plus`. Available in every build. With no groups the row is greyed out and says "No groups to back up".
- **Restore** (`_importTrips`) — picks a `.zip`/`.json` via `file_picker`, confirms (`confirmRestore`: the file's groups replace their copies on the phone, groups not in the file stay), `BackupArchive.read` (the groups and, since 2.6, their files; a backup from a newer app toasts "This backup comes from a newer Caravella: update the app to restore it" instead of the generic error; Drive's restore shows the same toast), then `restoreBackupGroups` (`lib/settings/backup/restore_groups.dart`, shared with Drive): saves the groups via `BackupArchive.restore`, which first puts their files back in the groups' folders when they aren't on the phone (repository `saveGroups`: all in one transaction, or none if one fails), notifies `ExpenseGroupNotifier.notifyGroupUpdated` for them, marks first-start as done, toasts and goes back home.
- **Google Drive** (`DriveBackupSection`, `lib/settings/widgets/drive_backup_section.dart`) — an option next to the file export, shown only when `GmsIntegrations.instance.createCloudBackupStore()` returns a store (Play build with `ENABLE_GOOGLE_DRIVE_SYNC`; never in F-Droid). Not linked: "Connect Google Drive". Linked: back up now (last backup time), restore (a sheet with the kept backups, newest first → confirm → `restoreBackupGroups`), weekly backup switch, disconnect (shows the account). Outcomes show in the rows, not in toasts: the new "Last backup" time; "Couldn’t reach Google Drive" in red on the row whose action failed (tap it again to retry); "No backup on Drive yet" on Restore when there's nothing to restore; both backup rows greyed out while there are no groups. `DriveBackupService` (`lib/settings/backup/drive_backup_service.dart`) does the work: `backupNow` writes the backup to a temporary file with `BackupArchive.writeFromStorage()`, uploads it (`CloudBackupStore.upload` takes the file and streams it to Drive), deletes it and records `drive_backup_last`; `runIfDue` — scheduled 20 s after start by `AppInitialization.scheduleWeeklyDriveBackup` — backs up when `drive_backup_weekly` is on, the account restores silently and the last backup is a week old; it never throws.

## Group type templates

- `group_type_templates_page.dart` (`GroupTypeTemplatesPage`) — lists templates via `Consumer<GroupTypeTemplatesNotifier>`, each with edit/delete (delete confirmed via `Material3Dialogs.showConfirmation`), plus an `AddFab`.
- `group_type_template_form_page.dart` (`GroupTypeTemplateFormPage`) — add/edit form (name, icon picker grid from `GroupTypeLocalization.availableIcons`, an `EditableNameList` of default categories). Saves via `notifier.upsert(...)`.
- `state/group_type_templates_notifier.dart` (`GroupTypeTemplatesNotifier extends ChangeNotifier`) wraps `GroupTypeTemplateService` (`caravella_core`): `load()` (catches `StateError` if prefs unavailable), `upsert(template)`/`delete(id)` (both call the service then reload).

These templates plug into the group-type selector during group creation — see [Group Management § group types and templates](APP_GROUP_MANAGEMENT.md#group-types-and-templates).

## What's New

`whats_new_page.dart` (`WhatsNewPage`) loads a locale-specific changelog asset (`assets/docs/CHANGELOG_<lang>.md`, falling back to English) and renders it with `gpt_markdown`. The assets hold only the last two minor versions (e.g. 2.5.x and 2.4.x, patches included; `test/whats_new_page_test.dart` fails otherwise); an **All versions** row at the bottom opens the full history on the website (`WhatsNewPage.allVersionsUrl`, English only). On Android, in Play builds, also embeds the manual "check for updates" card (`GmsIntegrations.instance.appUpdates?.buildUpdateCheckWidget`, i.e. `UpdateCheckWidget` from `play_store_updates`); the F-Droid build has no `appUpdates` and shows no card — see [play_store_updates package](PACKAGE_PLAY_STORE_UPDATES.md) and [caravella_gms](PACKAGE_CARAVELLA_GMS.md).

`whats_new_status.dart` (`WhatsNewStatus`): after an update to a new release (2.5, 2.6; patches bring nothing), Home's first load (`HomePage._checkWhatsNew`, once per session) gets the release to announce from `check(hasData:)` and shows a toast "Updated to 2.5" with a "What's new" action, once; the news then waits in Settings › What's new, with no dot anywhere (since 2.6: `unread`, a `ValueNotifier` cleared when `WhatsNewPage` opens via `markSeen`, no longer marks the settings button or the row).

**One way to get attention (2.6).** Whatever wants the user's attention is said **once, with a toast** (an action on the right: View, Open, Fix), and then **waits where it belongs** — never a dot or a banner: news → Settings › What's new; a sync problem → the group's ochre circle and "To fix" in Synchronization; a group offered by a paired device → its tile on the Groups page; a group received → the group itself with its welcome card. A toast missed while the app was closed comes at the next start. Sync state on demand: pull Home down (only while Wi-Fi or Drive sync is on). The releases are kept in `PreferencesService.whatsNew`. A fresh install (no record and no groups) counts its release as seen; an update from 2.4, which kept no record, with groups in the app is announced.

## Update localization adapter

`update/app_update_localizations.dart` (`AppUpdateLocalizations implements UpdateLocalizations`) maps the app's generated `gen.AppLocalizations` strings onto the `UpdateLocalizations` interface (`caravella_core/lib/integrations/update_localizations.dart`, consumed by `play_store_updates`), used both by `HomePage`'s automatic check and `WhatsNewPage`'s manual widget.

## See also

- [caravella_core reference](PACKAGE_CARAVELLA_CORE.md)
- [play_store_updates package](PACKAGE_PLAY_STORE_UPDATES.md)
- [android_app_functions package](PACKAGE_ANDROID_APP_FUNCTIONS.md)
- [Storage Backend](STORAGE_BACKEND.md) — what backup/restore actually persists

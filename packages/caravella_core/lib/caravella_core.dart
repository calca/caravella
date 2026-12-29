// Caravella Core Package - Main exports
// This file exports all public APIs from the core package

// Configuration
export 'config/app_config.dart';
export 'config/app_icons.dart';

// Data Models
export 'model/budget_status.dart';
export 'model/expense_author.dart';
export 'model/expense_category.dart';
export 'model/expense_details.dart';
export 'model/expense_group.dart';
export 'model/expense_group_color_palette.dart';
export 'model/expense_group_type.dart';
export 'model/group_type_template.dart';
export 'model/expense_location.dart';
export 'model/expense_participant.dart';
export 'model/expense_split.dart';
export 'model/group_budget.dart';
export 'model/group_split.dart';
export 'model/recurring_expense.dart';
export 'model/second_currency.dart';
export 'model/group_settlements.dart';
export 'model/settle_payment.dart';
export 'model/payout.dart';
export 'model/spending_pace.dart';

// Storage and Repository
export 'data/expense_group_repository.dart';
export 'data/expense_group_repository_factory.dart';
export 'data/expense_group_storage_v2.dart';
export 'data/legacy_json_group_reader.dart';
export 'data/sqlite_expense_group_repository.dart';
export 'data/storage_errors.dart';
export 'data/storage_migration_service.dart';
export 'data/storage_performance.dart';

// Services - Logging
export 'services/logging/logger_service.dart';

// Services - Storage
export 'services/backup/backup_archive.dart';
export 'services/import/csv_table.dart';
export 'services/import/csv_import.dart';
export 'services/import/import_draft.dart';
export 'services/import/splitwise_import.dart';
export 'services/export/group_report.dart';
export 'data/newer_format_exception.dart';
export 'services/storage/preferences_service.dart';
export 'services/storage/group_type_template_service.dart';
export 'services/storage/attachments_storage_service.dart';

// Services - User Feedback
export 'services/user/rating_service.dart';

// Services - Media
export 'services/media/file_picker_service.dart';
export 'services/media/image_compression_service.dart';
export 'services/media/location_service_abstraction.dart';
export 'services/media/photo_metadata.dart';
export 'services/media/video_metadata.dart';

// Services - Shortcuts
export 'services/shortcuts/app_shortcuts_service.dart';
export 'services/shortcuts/platform_shortcuts_manager.dart';
export 'services/shortcuts/shortcuts_navigation_service.dart';

// Services - Widgets
export 'services/widgets/app_home_widget_service.dart';
export 'services/widgets/platform_home_widget_manager.dart';
export 'services/widgets/widget_group_summary.dart';

// Sync
export 'sync/device_identity.dart';
export 'sync/file_refs.dart';
export 'sync/file_transfer.dart';
export 'sync/crypto/device_key_manager.dart';
export 'sync/crypto/sync_envelope.dart';
export 'sync/crypto/peer_key_store.dart';
export 'sync/utils/sync_clock.dart';
export 'sync/utils/local_network_info.dart';
export 'sync/models/group_offer.dart';
export 'sync/models/sync_result.dart';
export 'sync/models/sync_status.dart';
export 'sync/models/sync_problem.dart';
export 'sync/sync_problem_log.dart';
export 'sync/models/group_sync_status.dart';
export 'sync/models/paired_device.dart';
export 'sync/models/device_sync_info.dart';
export 'sync/pairing_payload.dart';
export 'sync/sync_dao.dart';
export 'sync/delta_builder.dart';
export 'sync/conflict_resolver.dart';
export 'sync/sync_manager.dart';
export 'sync/channels/cloud_relay_channel.dart';
export 'sync/channels/bluetooth_sync_channel.dart';
export 'sync/channels/lan_sync_channel.dart';
export 'sync/sync_orchestrator.dart';

// State Management
export 'state/app_functions_enabled_notifier.dart';
export 'state/auto_backup_notifier.dart';
export 'state/dynamic_color_notifier.dart';
export 'state/expense_group_notifier.dart';
export 'state/flag_secure_notifier.dart';
export 'state/locale_notifier.dart';
export 'state/theme_mode_notifier.dart';
export 'state/typography_notifier.dart';
export 'state/user_name_notifier.dart';

// Proprietary (Google Mobile Services) integrations — implemented in caravella_gms
export 'integrations/cloud_backup_store.dart';
export 'integrations/gms_integrations.dart';
export 'integrations/receipt_text_rows.dart';
export 'integrations/update_localizations.dart';

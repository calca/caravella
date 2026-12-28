import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_it.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('it'),
    Locale('pt'),
    Locale('zh'),
  ];

  /// Letter indicator for weekly chart badge
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get weeklyChartBadge;

  /// Letter indicator for monthly chart badge
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get monthlyChartBadge;

  /// Label for weekly expenses chart
  ///
  /// In en, this message translates to:
  /// **'Weekly expenses'**
  String get weeklyExpensesChart;

  /// Label for monthly expenses chart
  ///
  /// In en, this message translates to:
  /// **'Monthly expenses'**
  String get monthlyExpensesChart;

  /// Label for date range expenses chart
  ///
  /// In en, this message translates to:
  /// **'Date range expenses'**
  String get dateRangeExpensesChart;

  /// No description provided for @settings_flag_secure_desc.
  ///
  /// In en, this message translates to:
  /// **'Block screenshots and recording'**
  String get settings_flag_secure_desc;

  /// No description provided for @settings_flag_secure_title.
  ///
  /// In en, this message translates to:
  /// **'Secure screen'**
  String get settings_flag_secure_title;

  /// No description provided for @settings_app_functions_title.
  ///
  /// In en, this message translates to:
  /// **'AI agent access'**
  String get settings_app_functions_title;

  /// No description provided for @settings_app_functions_desc.
  ///
  /// In en, this message translates to:
  /// **'Use Gemini and other AI assistants'**
  String get settings_app_functions_desc;

  /// No description provided for @select_currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get select_currency;

  /// Number of days
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String days_count(int count);

  /// No description provided for @weekday_mon.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get weekday_mon;

  /// No description provided for @weekday_tue.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get weekday_tue;

  /// No description provided for @weekday_wed.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get weekday_wed;

  /// No description provided for @weekday_thu.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get weekday_thu;

  /// No description provided for @weekday_fri.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get weekday_fri;

  /// No description provided for @weekday_sat.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get weekday_sat;

  /// No description provided for @weekday_sun.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get weekday_sun;

  /// No description provided for @month_january.
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get month_january;

  /// No description provided for @month_february.
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get month_february;

  /// No description provided for @month_march.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get month_march;

  /// No description provided for @month_april.
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get month_april;

  /// No description provided for @month_may.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get month_may;

  /// No description provided for @month_june.
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get month_june;

  /// No description provided for @month_july.
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get month_july;

  /// No description provided for @month_august.
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get month_august;

  /// No description provided for @month_september.
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get month_september;

  /// No description provided for @month_october.
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get month_october;

  /// No description provided for @month_november.
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get month_november;

  /// No description provided for @month_december.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get month_december;

  /// No description provided for @in_group_prefix.
  ///
  /// In en, this message translates to:
  /// **'in'**
  String get in_group_prefix;

  /// No description provided for @group_total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get group_total;

  /// No description provided for @markdown_save_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the Markdown file'**
  String get markdown_save_error;

  /// No description provided for @share_label.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share_label;

  /// No description provided for @export_share.
  ///
  /// In en, this message translates to:
  /// **'Share and export'**
  String get export_share;

  /// No description provided for @export_options.
  ///
  /// In en, this message translates to:
  /// **'Export expenses'**
  String get export_options;

  /// No description provided for @welcome_v3_title.
  ///
  /// In en, this message translates to:
  /// **'Organize.\nShare.\nSettle.\n '**
  String get welcome_v3_title;

  /// No description provided for @good_morning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get good_morning;

  /// No description provided for @good_afternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get good_afternoon;

  /// No description provided for @good_evening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get good_evening;

  /// CTA label to open the history page and see all groups
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get see_all;

  /// CTA label to view all archived groups from empty state
  ///
  /// In en, this message translates to:
  /// **'View all groups'**
  String get view_all_groups;

  /// No description provided for @no_active_groups.
  ///
  /// In en, this message translates to:
  /// **'No active groups'**
  String get no_active_groups;

  /// No description provided for @create_first_group.
  ///
  /// In en, this message translates to:
  /// **'Create a group'**
  String get create_first_group;

  /// No description provided for @new_expense_group.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get new_expense_group;

  /// No description provided for @new_expense.
  ///
  /// In en, this message translates to:
  /// **'New expense'**
  String get new_expense;

  /// No description provided for @image.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get image;

  /// No description provided for @change_image.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get change_image;

  /// No description provided for @from_gallery.
  ///
  /// In en, this message translates to:
  /// **'From gallery'**
  String get from_gallery;

  /// No description provided for @from_camera.
  ///
  /// In en, this message translates to:
  /// **'From camera'**
  String get from_camera;

  /// No description provided for @color.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get color;

  /// No description provided for @background.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get background;

  /// No description provided for @participants_description.
  ///
  /// In en, this message translates to:
  /// **'People sharing costs'**
  String get participants_description;

  /// No description provided for @categories_description.
  ///
  /// In en, this message translates to:
  /// **'Group expenses by type'**
  String get categories_description;

  /// No description provided for @dates_description.
  ///
  /// In en, this message translates to:
  /// **'Start and end, optional'**
  String get dates_description;

  /// No description provided for @select_period.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get select_period;

  /// No description provided for @suggested_duration.
  ///
  /// In en, this message translates to:
  /// **'Suggested duration'**
  String get suggested_duration;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get clear;

  /// No description provided for @background_color_selected.
  ///
  /// In en, this message translates to:
  /// **'Color selected'**
  String get background_color_selected;

  /// No description provided for @background_tap_to_replace.
  ///
  /// In en, this message translates to:
  /// **'Tap to replace'**
  String get background_tap_to_replace;

  /// No description provided for @background_tap_to_change.
  ///
  /// In en, this message translates to:
  /// **'Tap to change'**
  String get background_tap_to_change;

  /// No description provided for @background_select_image_or_color.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo or a color'**
  String get background_select_image_or_color;

  /// No description provided for @background_random_color.
  ///
  /// In en, this message translates to:
  /// **'Random color'**
  String get background_random_color;

  /// No description provided for @background_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove background'**
  String get background_remove;

  /// No description provided for @crop_image_title.
  ///
  /// In en, this message translates to:
  /// **'Crop the photo'**
  String get crop_image_title;

  /// No description provided for @crop_confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get crop_confirm;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// No description provided for @participants.
  ///
  /// In en, this message translates to:
  /// **'Participants'**
  String get participants;

  /// Pluralized participant count
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {{count} participant} other {{count} participants}}'**
  String participant_count(num count);

  /// No description provided for @participants_label.
  ///
  /// In en, this message translates to:
  /// **'Participants'**
  String get participants_label;

  /// No description provided for @last_7_days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get last_7_days;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @this_month.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get this_month;

  /// Label for recent expenses section
  ///
  /// In en, this message translates to:
  /// **'Recent expenses'**
  String get recent_expenses;

  /// No description provided for @license_link.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get license_link;

  /// No description provided for @add_trip.
  ///
  /// In en, this message translates to:
  /// **'Add a group'**
  String get add_trip;

  /// No description provided for @group.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get group;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @group_name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get group_name;

  /// No description provided for @enter_title.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get enter_title;

  /// No description provided for @group_name_required.
  ///
  /// In en, this message translates to:
  /// **'The group needs a name'**
  String get group_name_required;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @add_expense.
  ///
  /// In en, this message translates to:
  /// **'New expense'**
  String get add_expense;

  /// No description provided for @edit_expense.
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get edit_expense;

  /// No description provided for @expand_form.
  ///
  /// In en, this message translates to:
  /// **'Expand form'**
  String get expand_form;

  /// No description provided for @expand_form_tooltip.
  ///
  /// In en, this message translates to:
  /// **'Add date, place and note'**
  String get expand_form_tooltip;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @invalid_amount.
  ///
  /// In en, this message translates to:
  /// **'Invalid amount'**
  String get invalid_amount;

  /// No description provided for @add_category.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get add_category;

  /// No description provided for @category_name.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get category_name;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @note_hint.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note_hint;

  /// No description provided for @select_both_dates.
  ///
  /// In en, this message translates to:
  /// **'If you select one date, you must select both'**
  String get select_both_dates;

  /// No description provided for @end_date_after_start.
  ///
  /// In en, this message translates to:
  /// **'End date must be after start date'**
  String get end_date_after_start;

  /// No description provided for @expenses_by_participant.
  ///
  /// In en, this message translates to:
  /// **'By participant'**
  String get expenses_by_participant;

  /// No description provided for @expenses_by_category.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get expenses_by_category;

  /// No description provided for @uncategorized.
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get uncategorized;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// No description provided for @no_trips_to_backup.
  ///
  /// In en, this message translates to:
  /// **'No groups to back up'**
  String get no_trips_to_backup;

  /// No description provided for @backup_error.
  ///
  /// In en, this message translates to:
  /// **'Backup failed'**
  String get backup_error;

  /// No description provided for @backup_share_message.
  ///
  /// In en, this message translates to:
  /// **'Here is your Caravella backup'**
  String get backup_share_message;

  /// No description provided for @import_confirm_title.
  ///
  /// In en, this message translates to:
  /// **'Replace your data?'**
  String get import_confirm_title;

  /// No description provided for @import_confirm_message.
  ///
  /// In en, this message translates to:
  /// **'Restore from the file “{file}”? Its groups replace their copies on this phone, and this can’t be undone. Groups that aren’t in the file stay.'**
  String import_confirm_message(Object file);

  /// No description provided for @import_success.
  ///
  /// In en, this message translates to:
  /// **'Data restored'**
  String get import_success;

  /// No description provided for @import_error.
  ///
  /// In en, this message translates to:
  /// **'Restore failed: check the file'**
  String get import_error;

  /// Restore error: the backup was made by a newer app version
  ///
  /// In en, this message translates to:
  /// **'This backup comes from a newer Caravella: update the app to restore it'**
  String get import_error_newer;

  /// No description provided for @settings_flag_secure_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t change screen security'**
  String get settings_flag_secure_error;

  /// No description provided for @settings_debug_logs_title.
  ///
  /// In en, this message translates to:
  /// **'Debug logs'**
  String get settings_debug_logs_title;

  /// No description provided for @settings_debug_logs_desc.
  ///
  /// In en, this message translates to:
  /// **'App logs and errors'**
  String get settings_debug_logs_desc;

  /// No description provided for @developer_link_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the link'**
  String get developer_link_error;

  /// No description provided for @whats_new_load_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load what’s new'**
  String get whats_new_load_error;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @other_settings_desc.
  ///
  /// In en, this message translates to:
  /// **'Notification, location'**
  String get other_settings_desc;

  /// No description provided for @segment_general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get segment_general;

  /// No description provided for @segment_other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get segment_other;

  /// No description provided for @from.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get from;

  /// No description provided for @to.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get to;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @participant_name.
  ///
  /// In en, this message translates to:
  /// **'Participant name'**
  String get participant_name;

  /// No description provided for @edit_participant.
  ///
  /// In en, this message translates to:
  /// **'Edit participant'**
  String get edit_participant;

  /// No description provided for @add_participant.
  ///
  /// In en, this message translates to:
  /// **'Add participant'**
  String get add_participant;

  /// No description provided for @edit_category.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get edit_category;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @settings_tab.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings_tab;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @search_groups.
  ///
  /// In en, this message translates to:
  /// **'Search groups and expenses…'**
  String get search_groups;

  /// No description provided for @no_search_results.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get no_search_results;

  /// No description provided for @try_different_search.
  ///
  /// In en, this message translates to:
  /// **'Try searching with different words'**
  String get try_different_search;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @unarchive.
  ///
  /// In en, this message translates to:
  /// **'Remove from archive'**
  String get unarchive;

  /// Action to mark a group as favorite
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get pin;

  /// Action to remove favorite mark from a group
  ///
  /// In en, this message translates to:
  /// **'Remove favorite'**
  String get unpin;

  /// No description provided for @statistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statistics;

  /// No description provided for @period.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get period;

  /// No description provided for @total_expenses.
  ///
  /// In en, this message translates to:
  /// **'Total expenses'**
  String get total_expenses;

  /// No description provided for @number_of_expenses.
  ///
  /// In en, this message translates to:
  /// **'Number of expenses'**
  String get number_of_expenses;

  /// No description provided for @select_expense_date.
  ///
  /// In en, this message translates to:
  /// **'Select expense date'**
  String get select_expense_date;

  /// No description provided for @select_expense_date_short.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get select_expense_date_short;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @delete_group.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get delete_group;

  /// No description provided for @delete_group_confirm.
  ///
  /// In en, this message translates to:
  /// **'The group and all its expenses will be deleted. This can’t be undone.'**
  String get delete_group_confirm;

  /// No description provided for @add_expense_fab.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get add_expense_fab;

  /// No description provided for @pin_group.
  ///
  /// In en, this message translates to:
  /// **'Mark as favorite'**
  String get pin_group;

  /// No description provided for @unpin_group.
  ///
  /// In en, this message translates to:
  /// **'Remove favorite'**
  String get unpin_group;

  /// No description provided for @theme_automatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get theme_automatic;

  /// No description provided for @theme_light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get theme_light;

  /// No description provided for @theme_dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get theme_dark;

  /// No description provided for @per_day.
  ///
  /// In en, this message translates to:
  /// **'/day'**
  String get per_day;

  /// No description provided for @no_expenses_for_statistics.
  ///
  /// In en, this message translates to:
  /// **'No expenses available for statistics'**
  String get no_expenses_for_statistics;

  /// No description provided for @settlement.
  ///
  /// In en, this message translates to:
  /// **'Settle up'**
  String get settlement;

  /// No description provided for @all_balanced.
  ///
  /// In en, this message translates to:
  /// **'You’re all square'**
  String get all_balanced;

  /// No description provided for @no_expenses_to_export.
  ///
  /// In en, this message translates to:
  /// **'No expenses to export'**
  String get no_expenses_to_export;

  /// No description provided for @expense_name.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get expense_name;

  /// No description provided for @paid_by.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get paid_by;

  /// No description provided for @added_by.
  ///
  /// In en, this message translates to:
  /// **'Added by'**
  String get added_by;

  /// No description provided for @edited_by.
  ///
  /// In en, this message translates to:
  /// **'Edited by'**
  String get edited_by;

  /// No description provided for @expense_added_success.
  ///
  /// In en, this message translates to:
  /// **'Expense added'**
  String get expense_added_success;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// Toast shown after deleting an expense group
  ///
  /// In en, this message translates to:
  /// **'Group deleted'**
  String get group_deleted_success;

  /// No description provided for @csv_save_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the CSV file'**
  String get csv_save_error;

  /// No description provided for @ofx_save_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the OFX file'**
  String get ofx_save_error;

  /// No description provided for @csv_expense_name.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get csv_expense_name;

  /// No description provided for @csv_amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get csv_amount;

  /// No description provided for @csv_paid_by.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get csv_paid_by;

  /// No description provided for @csv_category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get csv_category;

  /// No description provided for @csv_date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get csv_date;

  /// No description provided for @csv_note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get csv_note;

  /// No description provided for @csv_location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get csv_location;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get location;

  /// No description provided for @location_hint.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get location_hint;

  /// No description provided for @get_current_location.
  ///
  /// In en, this message translates to:
  /// **'Use current location'**
  String get get_current_location;

  /// No description provided for @getting_location.
  ///
  /// In en, this message translates to:
  /// **'Finding location…'**
  String get getting_location;

  /// No description provided for @location_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find your location'**
  String get location_error;

  /// No description provided for @address_resolved.
  ///
  /// In en, this message translates to:
  /// **'Address resolved'**
  String get address_resolved;

  /// No description provided for @finding_address.
  ///
  /// In en, this message translates to:
  /// **'Finding address…'**
  String get finding_address;

  /// No description provided for @map_loading.
  ///
  /// In en, this message translates to:
  /// **'Loading the map…'**
  String get map_loading;

  /// No description provided for @map_unavailable_title.
  ///
  /// In en, this message translates to:
  /// **'Map not available'**
  String get map_unavailable_title;

  /// No description provided for @map_unavailable_place_message.
  ///
  /// In en, this message translates to:
  /// **'Check your connection. Your current location still works.'**
  String get map_unavailable_place_message;

  /// No description provided for @map_unavailable_message.
  ///
  /// In en, this message translates to:
  /// **'Check your connection.'**
  String get map_unavailable_message;

  /// No description provided for @map_retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get map_retry;

  /// No description provided for @place_search_failed.
  ///
  /// In en, this message translates to:
  /// **'No connection to the map service. You can still tap the map to put the point.'**
  String get place_search_failed;

  /// No description provided for @place_search_failed_title.
  ///
  /// In en, this message translates to:
  /// **'Can’t search right now'**
  String get place_search_failed_title;

  /// No description provided for @place_you_are_here.
  ///
  /// In en, this message translates to:
  /// **'You are here'**
  String get place_you_are_here;

  /// No description provided for @place_pick_hint.
  ///
  /// In en, this message translates to:
  /// **'Or tap the map, or search a place'**
  String get place_pick_hint;

  /// No description provided for @place_location_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Search a place or tap the map to put the point.'**
  String get place_location_unavailable;

  /// Place search found nothing
  ///
  /// In en, this message translates to:
  /// **'No places found for “{query}”'**
  String place_no_results(String query);

  /// No description provided for @place_no_results_hint.
  ///
  /// In en, this message translates to:
  /// **'Check the spelling, add the city, or tap the map to put the point yourself.'**
  String get place_no_results_hint;

  /// No description provided for @settings_general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settings_general;

  /// No description provided for @settings_auto_location_title.
  ///
  /// In en, this message translates to:
  /// **'Automatic location'**
  String get settings_auto_location_title;

  /// No description provided for @settings_auto_location_desc.
  ///
  /// In en, this message translates to:
  /// **'Saves where new expenses are made'**
  String get settings_auto_location_desc;

  /// No description provided for @settings_language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settings_language;

  /// No description provided for @settings_language_it.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get settings_language_it;

  /// No description provided for @settings_language_en.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settings_language_en;

  /// No description provided for @settings_language_es.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get settings_language_es;

  /// No description provided for @settings_language_pt.
  ///
  /// In en, this message translates to:
  /// **'Portuguese'**
  String get settings_language_pt;

  /// No description provided for @settings_language_zh.
  ///
  /// In en, this message translates to:
  /// **'Chinese (Simplified)'**
  String get settings_language_zh;

  /// No description provided for @settings_select_language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settings_select_language;

  /// No description provided for @settings_theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settings_theme;

  /// No description provided for @settings_appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settings_appearance;

  /// No description provided for @settings_appearance_desc.
  ///
  /// In en, this message translates to:
  /// **'Theme, font, language'**
  String get settings_appearance_desc;

  /// No description provided for @settings_dynamic_color.
  ///
  /// In en, this message translates to:
  /// **'Dynamic color'**
  String get settings_dynamic_color;

  /// No description provided for @settings_dynamic_color_desc.
  ///
  /// In en, this message translates to:
  /// **'Use colors from your wallpaper'**
  String get settings_dynamic_color_desc;

  /// No description provided for @settings_privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settings_privacy;

  /// No description provided for @settings_data.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settings_data;

  /// No description provided for @settings_data_manage.
  ///
  /// In en, this message translates to:
  /// **'Data management'**
  String get settings_data_manage;

  /// No description provided for @settings_invite_friends.
  ///
  /// In en, this message translates to:
  /// **'Invite your friends'**
  String get settings_invite_friends;

  /// No description provided for @settings_invite_friends_desc.
  ///
  /// In en, this message translates to:
  /// **'Share Caravella with anyone'**
  String get settings_invite_friends_desc;

  /// Shared invite text; {link} is the store page of this build (Google Play or F-Droid)
  ///
  /// In en, this message translates to:
  /// **'Hey! I use Caravella to split group expenses with friends, it’s super handy 🎒💸 Give it a try: {link}'**
  String invite_friends_message(String link);

  /// No description provided for @terms_repo_title.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get terms_repo_title;

  /// No description provided for @terms_repo_desc.
  ///
  /// In en, this message translates to:
  /// **'On GitHub, MIT license'**
  String get terms_repo_desc;

  /// No description provided for @terms_issue_title.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get terms_issue_title;

  /// No description provided for @terms_issue_desc.
  ///
  /// In en, this message translates to:
  /// **'Open a report on GitHub'**
  String get terms_issue_desc;

  /// No description provided for @support_developer_title.
  ///
  /// In en, this message translates to:
  /// **'Buy me a coffee'**
  String get support_developer_title;

  /// No description provided for @support_developer_desc.
  ///
  /// In en, this message translates to:
  /// **'Support the app’s development'**
  String get support_developer_desc;

  /// No description provided for @data_title.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get data_title;

  /// No description provided for @data_backup_desc.
  ///
  /// In en, this message translates to:
  /// **'Save your expenses to a file'**
  String get data_backup_desc;

  /// No description provided for @data_restore_title.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get data_restore_title;

  /// No description provided for @data_restore_desc.
  ///
  /// In en, this message translates to:
  /// **'From a backup file'**
  String get data_restore_desc;

  /// No description provided for @auto_backup_title.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup'**
  String get auto_backup_title;

  /// No description provided for @auto_backup_desc.
  ///
  /// In en, this message translates to:
  /// **'Your phone’s system backup'**
  String get auto_backup_desc;

  /// No description provided for @settings_user_name_title.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get settings_user_name_title;

  /// No description provided for @settings_user_name_desc.
  ///
  /// In en, this message translates to:
  /// **'Your name in the app'**
  String get settings_user_name_desc;

  /// No description provided for @settings_user_name_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get settings_user_name_hint;

  /// No description provided for @default_participant_me.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get default_participant_me;

  /// No description provided for @select_category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get select_category;

  /// No description provided for @delete_expense.
  ///
  /// In en, this message translates to:
  /// **'Delete expense'**
  String get delete_expense;

  /// No description provided for @delete_expense_confirm.
  ///
  /// In en, this message translates to:
  /// **'The expense will be deleted. This can’t be undone.'**
  String get delete_expense_confirm;

  /// Action to delete a group
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Label shown before the amount spent today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get spent_today;

  /// No description provided for @welcome_v3_cta.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get welcome_v3_cta;

  /// No description provided for @discard_changes_title.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving?'**
  String get discard_changes_title;

  /// No description provided for @discard_changes_message.
  ///
  /// In en, this message translates to:
  /// **'Changes you haven’t saved will be lost.'**
  String get discard_changes_message;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// Filter label: active groups
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get status_active;

  /// Filter label: archived groups
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get status_archived;

  /// Empty state title for archived groups
  ///
  /// In en, this message translates to:
  /// **'No archived groups'**
  String get no_archived_groups;

  /// Empty state subtitle for archived groups
  ///
  /// In en, this message translates to:
  /// **'Long-press a group and choose Archive: you’ll find it here.'**
  String get no_archived_groups_subtitle;

  /// No description provided for @all_groups_archived_info.
  ///
  /// In en, this message translates to:
  /// **'All your groups are archived. You can bring them back from there or create a new one.'**
  String get all_groups_archived_info;

  /// Semantic label for the welcome screen logo
  ///
  /// In en, this message translates to:
  /// **'Caravella app logo'**
  String get welcome_logo_semantic;

  /// Create new group action label
  ///
  /// In en, this message translates to:
  /// **'Create new group'**
  String get create_new_group;

  /// Back button accessibility label
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get accessibility_back_button;

  /// Groups list section accessibility label
  ///
  /// In en, this message translates to:
  /// **'Groups list'**
  String get accessibility_groups_list;

  /// Welcome screen accessibility label
  ///
  /// In en, this message translates to:
  /// **'Welcome screen'**
  String get accessibility_welcome_screen;

  /// Total expenses accessibility label
  ///
  /// In en, this message translates to:
  /// **'Total expenses: {amount}'**
  String accessibility_total_expenses(Object amount);

  /// Add expense button accessibility label
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get accessibility_add_expense;

  /// Previous month button accessibility label
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get accessibility_previous_month;

  /// Next month button accessibility label
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get accessibility_next_month;

  /// Title for the suggested colors section
  ///
  /// In en, this message translates to:
  /// **'Suggested colors'**
  String get color_suggested_title;

  /// Subtitle explaining the suggested colors section
  ///
  /// In en, this message translates to:
  /// **'Soft tints that adapt to the light and dark theme'**
  String get color_suggested_subtitle;

  /// Subtitle for the random color section
  ///
  /// In en, this message translates to:
  /// **'Let the app pick a color for you'**
  String get color_random_subtitle;

  /// No description provided for @currency_AED.
  ///
  /// In en, this message translates to:
  /// **'United Arab Emirates Dirham'**
  String get currency_AED;

  /// No description provided for @currency_AFN.
  ///
  /// In en, this message translates to:
  /// **'Afghan Afghani'**
  String get currency_AFN;

  /// No description provided for @currency_ALL.
  ///
  /// In en, this message translates to:
  /// **'Albanian Lek'**
  String get currency_ALL;

  /// No description provided for @currency_AMD.
  ///
  /// In en, this message translates to:
  /// **'Armenian Dram'**
  String get currency_AMD;

  /// No description provided for @currency_ANG.
  ///
  /// In en, this message translates to:
  /// **'Netherlands Antillean Guilder'**
  String get currency_ANG;

  /// No description provided for @currency_AOA.
  ///
  /// In en, this message translates to:
  /// **'Angolan Kwanza'**
  String get currency_AOA;

  /// No description provided for @currency_ARS.
  ///
  /// In en, this message translates to:
  /// **'Argentine Peso'**
  String get currency_ARS;

  /// No description provided for @currency_AUD.
  ///
  /// In en, this message translates to:
  /// **'Australian Dollar'**
  String get currency_AUD;

  /// No description provided for @currency_AWG.
  ///
  /// In en, this message translates to:
  /// **'Aruban Florin'**
  String get currency_AWG;

  /// No description provided for @currency_AZN.
  ///
  /// In en, this message translates to:
  /// **'Azerbaijani Manat'**
  String get currency_AZN;

  /// No description provided for @currency_BAM.
  ///
  /// In en, this message translates to:
  /// **'Bosnia and Herzegovina Convertible Mark'**
  String get currency_BAM;

  /// No description provided for @currency_BBD.
  ///
  /// In en, this message translates to:
  /// **'Barbadian Dollar'**
  String get currency_BBD;

  /// No description provided for @currency_BDT.
  ///
  /// In en, this message translates to:
  /// **'Bangladeshi Taka'**
  String get currency_BDT;

  /// No description provided for @currency_BGN.
  ///
  /// In en, this message translates to:
  /// **'Bulgarian Lev'**
  String get currency_BGN;

  /// No description provided for @currency_BHD.
  ///
  /// In en, this message translates to:
  /// **'Bahraini Dinar'**
  String get currency_BHD;

  /// No description provided for @currency_BIF.
  ///
  /// In en, this message translates to:
  /// **'Burundian Franc'**
  String get currency_BIF;

  /// No description provided for @currency_BMD.
  ///
  /// In en, this message translates to:
  /// **'Bermudian Dollar'**
  String get currency_BMD;

  /// No description provided for @currency_BND.
  ///
  /// In en, this message translates to:
  /// **'Brunei Dollar'**
  String get currency_BND;

  /// No description provided for @currency_BOB.
  ///
  /// In en, this message translates to:
  /// **'Bolivian Boliviano'**
  String get currency_BOB;

  /// No description provided for @currency_BRL.
  ///
  /// In en, this message translates to:
  /// **'Brazilian Real'**
  String get currency_BRL;

  /// No description provided for @currency_BSD.
  ///
  /// In en, this message translates to:
  /// **'Bahamian Dollar'**
  String get currency_BSD;

  /// No description provided for @currency_BTN.
  ///
  /// In en, this message translates to:
  /// **'Bhutanese Ngultrum'**
  String get currency_BTN;

  /// No description provided for @currency_BWP.
  ///
  /// In en, this message translates to:
  /// **'Botswana Pula'**
  String get currency_BWP;

  /// No description provided for @currency_BYN.
  ///
  /// In en, this message translates to:
  /// **'Belarusian Ruble'**
  String get currency_BYN;

  /// No description provided for @currency_BZD.
  ///
  /// In en, this message translates to:
  /// **'Belize Dollar'**
  String get currency_BZD;

  /// No description provided for @currency_CAD.
  ///
  /// In en, this message translates to:
  /// **'Canadian Dollar'**
  String get currency_CAD;

  /// No description provided for @currency_CDF.
  ///
  /// In en, this message translates to:
  /// **'Congolese Franc'**
  String get currency_CDF;

  /// No description provided for @currency_CHF.
  ///
  /// In en, this message translates to:
  /// **'Swiss Franc'**
  String get currency_CHF;

  /// No description provided for @currency_CLP.
  ///
  /// In en, this message translates to:
  /// **'Chilean Peso'**
  String get currency_CLP;

  /// No description provided for @currency_CNY.
  ///
  /// In en, this message translates to:
  /// **'Chinese Yuan'**
  String get currency_CNY;

  /// No description provided for @currency_COP.
  ///
  /// In en, this message translates to:
  /// **'Colombian Peso'**
  String get currency_COP;

  /// No description provided for @currency_CRC.
  ///
  /// In en, this message translates to:
  /// **'Costa Rican Colón'**
  String get currency_CRC;

  /// No description provided for @currency_CUP.
  ///
  /// In en, this message translates to:
  /// **'Cuban Peso'**
  String get currency_CUP;

  /// No description provided for @currency_CVE.
  ///
  /// In en, this message translates to:
  /// **'Cape Verdean Escudo'**
  String get currency_CVE;

  /// No description provided for @currency_CZK.
  ///
  /// In en, this message translates to:
  /// **'Czech Koruna'**
  String get currency_CZK;

  /// No description provided for @currency_DJF.
  ///
  /// In en, this message translates to:
  /// **'Djiboutian Franc'**
  String get currency_DJF;

  /// No description provided for @currency_DKK.
  ///
  /// In en, this message translates to:
  /// **'Danish Krone'**
  String get currency_DKK;

  /// No description provided for @currency_DOP.
  ///
  /// In en, this message translates to:
  /// **'Dominican Peso'**
  String get currency_DOP;

  /// No description provided for @currency_DZD.
  ///
  /// In en, this message translates to:
  /// **'Algerian Dinar'**
  String get currency_DZD;

  /// No description provided for @currency_EGP.
  ///
  /// In en, this message translates to:
  /// **'Egyptian Pound'**
  String get currency_EGP;

  /// No description provided for @currency_ERN.
  ///
  /// In en, this message translates to:
  /// **'Eritrean Nakfa'**
  String get currency_ERN;

  /// No description provided for @currency_ETB.
  ///
  /// In en, this message translates to:
  /// **'Ethiopian Birr'**
  String get currency_ETB;

  /// No description provided for @currency_EUR.
  ///
  /// In en, this message translates to:
  /// **'Euro'**
  String get currency_EUR;

  /// No description provided for @currency_FJD.
  ///
  /// In en, this message translates to:
  /// **'Fiji Dollar'**
  String get currency_FJD;

  /// No description provided for @currency_FKP.
  ///
  /// In en, this message translates to:
  /// **'Falkland Islands Pound'**
  String get currency_FKP;

  /// No description provided for @currency_GBP.
  ///
  /// In en, this message translates to:
  /// **'Pound Sterling'**
  String get currency_GBP;

  /// No description provided for @currency_GEL.
  ///
  /// In en, this message translates to:
  /// **'Georgian Lari'**
  String get currency_GEL;

  /// No description provided for @currency_GHS.
  ///
  /// In en, this message translates to:
  /// **'Ghanaian Cedi'**
  String get currency_GHS;

  /// No description provided for @currency_GIP.
  ///
  /// In en, this message translates to:
  /// **'Gibraltar Pound'**
  String get currency_GIP;

  /// No description provided for @currency_GMD.
  ///
  /// In en, this message translates to:
  /// **'Gambian Dalasi'**
  String get currency_GMD;

  /// No description provided for @currency_GNF.
  ///
  /// In en, this message translates to:
  /// **'Guinean Franc'**
  String get currency_GNF;

  /// No description provided for @currency_GTQ.
  ///
  /// In en, this message translates to:
  /// **'Guatemalan Quetzal'**
  String get currency_GTQ;

  /// No description provided for @currency_GYD.
  ///
  /// In en, this message translates to:
  /// **'Guyanese Dollar'**
  String get currency_GYD;

  /// No description provided for @currency_HKD.
  ///
  /// In en, this message translates to:
  /// **'Hong Kong Dollar'**
  String get currency_HKD;

  /// No description provided for @currency_HNL.
  ///
  /// In en, this message translates to:
  /// **'Honduran Lempira'**
  String get currency_HNL;

  /// No description provided for @currency_HTG.
  ///
  /// In en, this message translates to:
  /// **'Haitian Gourde'**
  String get currency_HTG;

  /// No description provided for @currency_HUF.
  ///
  /// In en, this message translates to:
  /// **'Hungarian Forint'**
  String get currency_HUF;

  /// No description provided for @currency_IDR.
  ///
  /// In en, this message translates to:
  /// **'Indonesian Rupiah'**
  String get currency_IDR;

  /// No description provided for @currency_ILS.
  ///
  /// In en, this message translates to:
  /// **'Israeli New Shekel'**
  String get currency_ILS;

  /// No description provided for @currency_INR.
  ///
  /// In en, this message translates to:
  /// **'Indian Rupee'**
  String get currency_INR;

  /// No description provided for @currency_IQD.
  ///
  /// In en, this message translates to:
  /// **'Iraqi Dinar'**
  String get currency_IQD;

  /// No description provided for @currency_IRR.
  ///
  /// In en, this message translates to:
  /// **'Iranian Rial'**
  String get currency_IRR;

  /// No description provided for @currency_ISK.
  ///
  /// In en, this message translates to:
  /// **'Icelandic Króna'**
  String get currency_ISK;

  /// No description provided for @currency_JMD.
  ///
  /// In en, this message translates to:
  /// **'Jamaican Dollar'**
  String get currency_JMD;

  /// No description provided for @currency_JOD.
  ///
  /// In en, this message translates to:
  /// **'Jordanian Dinar'**
  String get currency_JOD;

  /// No description provided for @currency_JPY.
  ///
  /// In en, this message translates to:
  /// **'Japanese Yen'**
  String get currency_JPY;

  /// No description provided for @currency_KES.
  ///
  /// In en, this message translates to:
  /// **'Kenyan Shilling'**
  String get currency_KES;

  /// No description provided for @currency_KGS.
  ///
  /// In en, this message translates to:
  /// **'Kyrgyzstani Som'**
  String get currency_KGS;

  /// No description provided for @currency_KHR.
  ///
  /// In en, this message translates to:
  /// **'Cambodian Riel'**
  String get currency_KHR;

  /// No description provided for @currency_KID.
  ///
  /// In en, this message translates to:
  /// **'Kiribati Dollar'**
  String get currency_KID;

  /// No description provided for @currency_KMF.
  ///
  /// In en, this message translates to:
  /// **'Comorian Franc'**
  String get currency_KMF;

  /// No description provided for @currency_KPW.
  ///
  /// In en, this message translates to:
  /// **'North Korean Won'**
  String get currency_KPW;

  /// No description provided for @currency_KRW.
  ///
  /// In en, this message translates to:
  /// **'South Korean Won'**
  String get currency_KRW;

  /// No description provided for @currency_KWD.
  ///
  /// In en, this message translates to:
  /// **'Kuwaiti Dinar'**
  String get currency_KWD;

  /// No description provided for @currency_KYD.
  ///
  /// In en, this message translates to:
  /// **'Cayman Islands Dollar'**
  String get currency_KYD;

  /// No description provided for @currency_KZT.
  ///
  /// In en, this message translates to:
  /// **'Kazakhstani Tenge'**
  String get currency_KZT;

  /// No description provided for @currency_LAK.
  ///
  /// In en, this message translates to:
  /// **'Lao Kip'**
  String get currency_LAK;

  /// No description provided for @currency_LBP.
  ///
  /// In en, this message translates to:
  /// **'Lebanese Pound'**
  String get currency_LBP;

  /// No description provided for @currency_LKR.
  ///
  /// In en, this message translates to:
  /// **'Sri Lankan Rupee'**
  String get currency_LKR;

  /// No description provided for @currency_LRD.
  ///
  /// In en, this message translates to:
  /// **'Liberian Dollar'**
  String get currency_LRD;

  /// No description provided for @currency_LSL.
  ///
  /// In en, this message translates to:
  /// **'Lesotho Loti'**
  String get currency_LSL;

  /// No description provided for @currency_LYD.
  ///
  /// In en, this message translates to:
  /// **'Libyan Dinar'**
  String get currency_LYD;

  /// No description provided for @currency_MAD.
  ///
  /// In en, this message translates to:
  /// **'Moroccan Dirham'**
  String get currency_MAD;

  /// No description provided for @currency_MDL.
  ///
  /// In en, this message translates to:
  /// **'Moldovan Leu'**
  String get currency_MDL;

  /// No description provided for @currency_MGA.
  ///
  /// In en, this message translates to:
  /// **'Malagasy Ariary'**
  String get currency_MGA;

  /// No description provided for @currency_MKD.
  ///
  /// In en, this message translates to:
  /// **'Macedonian Denar'**
  String get currency_MKD;

  /// No description provided for @currency_MMK.
  ///
  /// In en, this message translates to:
  /// **'Myanmar Kyat'**
  String get currency_MMK;

  /// No description provided for @currency_MNT.
  ///
  /// In en, this message translates to:
  /// **'Mongolian Tögrög'**
  String get currency_MNT;

  /// No description provided for @currency_MOP.
  ///
  /// In en, this message translates to:
  /// **'Macanese Pataca'**
  String get currency_MOP;

  /// No description provided for @currency_MRU.
  ///
  /// In en, this message translates to:
  /// **'Mauritanian Ouguiya'**
  String get currency_MRU;

  /// No description provided for @currency_MUR.
  ///
  /// In en, this message translates to:
  /// **'Mauritian Rupee'**
  String get currency_MUR;

  /// No description provided for @currency_MVR.
  ///
  /// In en, this message translates to:
  /// **'Maldivian Rufiyaa'**
  String get currency_MVR;

  /// No description provided for @currency_MWK.
  ///
  /// In en, this message translates to:
  /// **'Malawian Kwacha'**
  String get currency_MWK;

  /// No description provided for @currency_MXN.
  ///
  /// In en, this message translates to:
  /// **'Mexican Peso'**
  String get currency_MXN;

  /// No description provided for @currency_MYR.
  ///
  /// In en, this message translates to:
  /// **'Malaysian Ringgit'**
  String get currency_MYR;

  /// No description provided for @currency_MZN.
  ///
  /// In en, this message translates to:
  /// **'Mozambican Metical'**
  String get currency_MZN;

  /// No description provided for @currency_NAD.
  ///
  /// In en, this message translates to:
  /// **'Namibian Dollar'**
  String get currency_NAD;

  /// No description provided for @currency_NGN.
  ///
  /// In en, this message translates to:
  /// **'Nigerian Naira'**
  String get currency_NGN;

  /// No description provided for @currency_NIO.
  ///
  /// In en, this message translates to:
  /// **'Nicaraguan Córdoba'**
  String get currency_NIO;

  /// No description provided for @currency_NOK.
  ///
  /// In en, this message translates to:
  /// **'Norwegian Krone'**
  String get currency_NOK;

  /// No description provided for @currency_NPR.
  ///
  /// In en, this message translates to:
  /// **'Nepalese Rupee'**
  String get currency_NPR;

  /// No description provided for @currency_NZD.
  ///
  /// In en, this message translates to:
  /// **'New Zealand Dollar'**
  String get currency_NZD;

  /// No description provided for @currency_OMR.
  ///
  /// In en, this message translates to:
  /// **'Omani Rial'**
  String get currency_OMR;

  /// No description provided for @currency_PAB.
  ///
  /// In en, this message translates to:
  /// **'Panamanian Balboa'**
  String get currency_PAB;

  /// No description provided for @currency_PEN.
  ///
  /// In en, this message translates to:
  /// **'Peruvian Sol'**
  String get currency_PEN;

  /// No description provided for @currency_PGK.
  ///
  /// In en, this message translates to:
  /// **'Papua New Guinean Kina'**
  String get currency_PGK;

  /// No description provided for @currency_PHP.
  ///
  /// In en, this message translates to:
  /// **'Philippine Peso'**
  String get currency_PHP;

  /// No description provided for @currency_PKR.
  ///
  /// In en, this message translates to:
  /// **'Pakistani Rupee'**
  String get currency_PKR;

  /// No description provided for @currency_PLN.
  ///
  /// In en, this message translates to:
  /// **'Polish Zloty'**
  String get currency_PLN;

  /// No description provided for @currency_PYG.
  ///
  /// In en, this message translates to:
  /// **'Paraguayan Guaraní'**
  String get currency_PYG;

  /// No description provided for @currency_QAR.
  ///
  /// In en, this message translates to:
  /// **'Qatari Riyal'**
  String get currency_QAR;

  /// No description provided for @currency_RON.
  ///
  /// In en, this message translates to:
  /// **'Romanian Leu'**
  String get currency_RON;

  /// No description provided for @currency_RSD.
  ///
  /// In en, this message translates to:
  /// **'Serbian Dinar'**
  String get currency_RSD;

  /// No description provided for @currency_RUB.
  ///
  /// In en, this message translates to:
  /// **'Russian Ruble'**
  String get currency_RUB;

  /// No description provided for @currency_RWF.
  ///
  /// In en, this message translates to:
  /// **'Rwandan Franc'**
  String get currency_RWF;

  /// No description provided for @currency_SAR.
  ///
  /// In en, this message translates to:
  /// **'Saudi Riyal'**
  String get currency_SAR;

  /// No description provided for @currency_SBD.
  ///
  /// In en, this message translates to:
  /// **'Solomon Islands Dollar'**
  String get currency_SBD;

  /// No description provided for @currency_SCR.
  ///
  /// In en, this message translates to:
  /// **'Seychellois Rupee'**
  String get currency_SCR;

  /// No description provided for @currency_SDG.
  ///
  /// In en, this message translates to:
  /// **'Sudanese Pound'**
  String get currency_SDG;

  /// No description provided for @currency_SEK.
  ///
  /// In en, this message translates to:
  /// **'Swedish Krona'**
  String get currency_SEK;

  /// No description provided for @currency_SGD.
  ///
  /// In en, this message translates to:
  /// **'Singapore Dollar'**
  String get currency_SGD;

  /// No description provided for @currency_SHP.
  ///
  /// In en, this message translates to:
  /// **'Saint Helena Pound'**
  String get currency_SHP;

  /// No description provided for @currency_SLE.
  ///
  /// In en, this message translates to:
  /// **'Sierra Leonean Leone (new)'**
  String get currency_SLE;

  /// No description provided for @currency_SLL.
  ///
  /// In en, this message translates to:
  /// **'Sierra Leonean Leone (old)'**
  String get currency_SLL;

  /// No description provided for @currency_SOS.
  ///
  /// In en, this message translates to:
  /// **'Somali Shilling'**
  String get currency_SOS;

  /// No description provided for @currency_SRD.
  ///
  /// In en, this message translates to:
  /// **'Surinamese Dollar'**
  String get currency_SRD;

  /// No description provided for @currency_SSP.
  ///
  /// In en, this message translates to:
  /// **'South Sudanese Pound'**
  String get currency_SSP;

  /// No description provided for @currency_STN.
  ///
  /// In en, this message translates to:
  /// **'São Tomé and Príncipe Dobra'**
  String get currency_STN;

  /// No description provided for @currency_SVC.
  ///
  /// In en, this message translates to:
  /// **'Salvadoran Colón (historic)'**
  String get currency_SVC;

  /// No description provided for @currency_SYP.
  ///
  /// In en, this message translates to:
  /// **'Syrian Pound'**
  String get currency_SYP;

  /// No description provided for @currency_SZL.
  ///
  /// In en, this message translates to:
  /// **'Eswatini Lilangeni'**
  String get currency_SZL;

  /// No description provided for @currency_THB.
  ///
  /// In en, this message translates to:
  /// **'Thai Baht'**
  String get currency_THB;

  /// No description provided for @currency_TJS.
  ///
  /// In en, this message translates to:
  /// **'Tajikistani Somoni'**
  String get currency_TJS;

  /// No description provided for @currency_TMT.
  ///
  /// In en, this message translates to:
  /// **'Turkmenistan Manat'**
  String get currency_TMT;

  /// No description provided for @currency_TND.
  ///
  /// In en, this message translates to:
  /// **'Tunisian Dinar'**
  String get currency_TND;

  /// No description provided for @currency_TOP.
  ///
  /// In en, this message translates to:
  /// **'Tongan Paʻanga'**
  String get currency_TOP;

  /// No description provided for @currency_TRY.
  ///
  /// In en, this message translates to:
  /// **'Turkish Lira'**
  String get currency_TRY;

  /// No description provided for @currency_TTD.
  ///
  /// In en, this message translates to:
  /// **'Trinidad and Tobago Dollar'**
  String get currency_TTD;

  /// No description provided for @currency_TVD.
  ///
  /// In en, this message translates to:
  /// **'Tuvaluan Dollar'**
  String get currency_TVD;

  /// No description provided for @currency_TWD.
  ///
  /// In en, this message translates to:
  /// **'New Taiwan Dollar'**
  String get currency_TWD;

  /// No description provided for @currency_TZS.
  ///
  /// In en, this message translates to:
  /// **'Tanzanian Shilling'**
  String get currency_TZS;

  /// No description provided for @currency_UAH.
  ///
  /// In en, this message translates to:
  /// **'Ukrainian Hryvnia'**
  String get currency_UAH;

  /// No description provided for @currency_UGX.
  ///
  /// In en, this message translates to:
  /// **'Ugandan Shilling'**
  String get currency_UGX;

  /// No description provided for @currency_USD.
  ///
  /// In en, this message translates to:
  /// **'United States Dollar'**
  String get currency_USD;

  /// No description provided for @currency_UYU.
  ///
  /// In en, this message translates to:
  /// **'Uruguayan Peso'**
  String get currency_UYU;

  /// No description provided for @currency_UZS.
  ///
  /// In en, this message translates to:
  /// **'Uzbekistani So’m'**
  String get currency_UZS;

  /// No description provided for @currency_VED.
  ///
  /// In en, this message translates to:
  /// **'Venezuelan Digital Bolívar'**
  String get currency_VED;

  /// No description provided for @currency_VES.
  ///
  /// In en, this message translates to:
  /// **'Venezuelan Bolívar'**
  String get currency_VES;

  /// No description provided for @currency_VND.
  ///
  /// In en, this message translates to:
  /// **'Vietnamese Đồng'**
  String get currency_VND;

  /// No description provided for @currency_VUV.
  ///
  /// In en, this message translates to:
  /// **'Vanuatu Vatu'**
  String get currency_VUV;

  /// No description provided for @currency_WST.
  ///
  /// In en, this message translates to:
  /// **'Samoan Tala'**
  String get currency_WST;

  /// No description provided for @currency_XAF.
  ///
  /// In en, this message translates to:
  /// **'CFA Franc BEAC'**
  String get currency_XAF;

  /// No description provided for @currency_XOF.
  ///
  /// In en, this message translates to:
  /// **'CFA Franc BCEAO'**
  String get currency_XOF;

  /// No description provided for @currency_XPF.
  ///
  /// In en, this message translates to:
  /// **'CFP Franc'**
  String get currency_XPF;

  /// No description provided for @currency_YER.
  ///
  /// In en, this message translates to:
  /// **'Yemeni Rial'**
  String get currency_YER;

  /// No description provided for @currency_ZAR.
  ///
  /// In en, this message translates to:
  /// **'South African Rand'**
  String get currency_ZAR;

  /// No description provided for @currency_ZMW.
  ///
  /// In en, this message translates to:
  /// **'Zambian Kwacha'**
  String get currency_ZMW;

  /// No description provided for @currency_ZWL.
  ///
  /// In en, this message translates to:
  /// **'Zimbabwean Dollar'**
  String get currency_ZWL;

  /// No description provided for @search_currency.
  ///
  /// In en, this message translates to:
  /// **'Search currency…'**
  String get search_currency;

  /// Button to clear expense filters
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get clear_filters;

  /// Section label for expense filters
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// Title for empty expenses state
  ///
  /// In en, this message translates to:
  /// **'No expenses yet'**
  String get empty_expenses_title;

  /// Subtitle for empty expenses state
  ///
  /// In en, this message translates to:
  /// **'Add the first one: you’ll find it here.'**
  String get empty_expenses_subtitle;

  /// Button text for adding the first expense in empty state
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get add_first_expense_button;

  /// Tooltip to show the group search bar
  ///
  /// In en, this message translates to:
  /// **'Show search bar'**
  String get show_search;

  /// Title of the page showing the changelog
  ///
  /// In en, this message translates to:
  /// **'What’s new'**
  String get whats_new_title;

  /// Title for the changelog section
  ///
  /// In en, this message translates to:
  /// **'Changelog'**
  String get changelog_title;

  /// Title of the page showing expenses on a map
  ///
  /// In en, this message translates to:
  /// **'Expenses map'**
  String get expenses_map;

  /// Message shown when no expenses have location data
  ///
  /// In en, this message translates to:
  /// **'No places'**
  String get no_locations_available;

  /// Subtitle explaining how to add locations
  ///
  /// In en, this message translates to:
  /// **'Add a place to your expenses to see them on the map'**
  String get no_locations_subtitle;

  /// Label showing number of expenses at a location
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 expense} other{{count} expenses}}'**
  String expense_count(int count);

  /// Label to check for updates from Google Play Store
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get check_for_updates;

  /// Description for update check
  ///
  /// In en, this message translates to:
  /// **'Look for a new version'**
  String get check_for_updates_desc;

  /// Title when an update is available
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get update_available;

  /// Description when an update is available
  ///
  /// In en, this message translates to:
  /// **'A new version of the app is available'**
  String get update_available_desc;

  /// Message when there are no updates
  ///
  /// In en, this message translates to:
  /// **'App up to date'**
  String get no_update_available;

  /// Button to start the update
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get update_now;

  /// Button to postpone the update
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get update_later;

  /// Message while checking for updates
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get checking_for_updates;

  /// Error message during update check
  ///
  /// In en, this message translates to:
  /// **'Couldn’t check for updates'**
  String get update_error;

  /// Message while downloading update
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get update_downloading;

  /// Title shown when a flexible update finished downloading and is ready to install
  ///
  /// In en, this message translates to:
  /// **'Update ready to install'**
  String get update_ready_to_install;

  /// Description shown when a flexible update finished downloading and is ready to install
  ///
  /// In en, this message translates to:
  /// **'The update finished downloading. Install it to finish updating.'**
  String get update_ready_to_install_desc;

  /// Message while installing update
  ///
  /// In en, this message translates to:
  /// **'Installing…'**
  String get update_installing;

  /// Button to install update from bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Install update'**
  String get update_install;

  /// Button label to send a payment reminder to a participant
  ///
  /// In en, this message translates to:
  /// **'Send reminder'**
  String get send_reminder;

  /// Description of the persistent notification setting
  ///
  /// In en, this message translates to:
  /// **'Today’s expenses in a notification'**
  String get notification_enabled_desc;

  /// Label for expense group type
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get group_type;

  /// Group type: travel
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get group_type_travel;

  /// Group type: personal
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get group_type_personal;

  /// Group type: family
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get group_type_family;

  /// Group type: other
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get group_type_other;

  /// Default category for travel group type
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get category_travel_transport;

  /// Default category for travel group type
  ///
  /// In en, this message translates to:
  /// **'Accommodation'**
  String get category_travel_accommodation;

  /// Default category for travel group type
  ///
  /// In en, this message translates to:
  /// **'Restaurants'**
  String get category_travel_restaurants;

  /// Default category for personal group type
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get category_personal_shopping;

  /// Default category for personal group type
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get category_personal_health;

  /// Default category for personal group type
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get category_personal_entertainment;

  /// Default category for family group type
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get category_family_groceries;

  /// Default category for family group type
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get category_family_home;

  /// Default category for family group type
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get category_family_bills;

  /// Default category for other group type
  ///
  /// In en, this message translates to:
  /// **'Miscellaneous'**
  String get category_other_misc;

  /// Default category for other group type
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get category_other_utilities;

  /// Default category for other group type
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get category_other_services;

  /// Label for expense attachments
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get attachments;

  /// Action to delete an attachment
  ///
  /// In en, this message translates to:
  /// **'Delete attachment'**
  String get delete_attachment;

  /// Action to share an attachment
  ///
  /// In en, this message translates to:
  /// **'Share attachment'**
  String get share_attachment;

  /// Delete attachment confirmation dialog title
  ///
  /// In en, this message translates to:
  /// **'Delete the attachment?'**
  String get delete_attachment_confirm_title;

  /// Delete attachment confirmation dialog message
  ///
  /// In en, this message translates to:
  /// **'The attachment will be deleted from the expense.'**
  String get delete_attachment_confirm_message;

  /// Title for choosing attachment source
  ///
  /// In en, this message translates to:
  /// **'Add attachment'**
  String get attachment_source;

  /// Option to choose from files
  ///
  /// In en, this message translates to:
  /// **'From a file'**
  String get from_files;

  /// Generic title for an expense
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense;

  /// Label for persistent notification toggle
  ///
  /// In en, this message translates to:
  /// **'Persistent notification'**
  String get notification_enabled;

  /// Today's spent amount in notification
  ///
  /// In en, this message translates to:
  /// **'Today’s expenses: {amount}'**
  String notification_daily_spent(String amount);

  /// Action button in notification to add expense
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get notification_add_expense;

  /// Action button in notification to disable notifications
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get notification_disable;

  /// Title of group creation wizard
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get wizard_group_creation_title;

  /// Text of button to skip an optional step
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get wizard_skip;

  /// Welcome message in user name step
  ///
  /// In en, this message translates to:
  /// **'Hi!'**
  String get wizard_user_name_welcome;

  /// Label for user name field
  ///
  /// In en, this message translates to:
  /// **'Your name (optional)'**
  String get wizard_user_name_label;

  /// Hint for user name field
  ///
  /// In en, this message translates to:
  /// **'E.g. Alex'**
  String get wizard_user_name_hint;

  /// Title of participants section in combined step
  ///
  /// In en, this message translates to:
  /// **'Who’s participating?'**
  String get wizard_participants_section_title;

  /// Hint for participants section
  ///
  /// In en, this message translates to:
  /// **'Add friends or roommates. You can modify them later.'**
  String get wizard_participants_section_hint;

  /// Section title for dangerous actions like archive and delete
  ///
  /// In en, this message translates to:
  /// **'Danger zone'**
  String get danger_zone;

  /// Description for export options
  ///
  /// In en, this message translates to:
  /// **'Download or share the expenses'**
  String get export_options_desc;

  /// Short description for CSV export format
  ///
  /// In en, this message translates to:
  /// **'Spreadsheet format'**
  String get export_csv_description;

  /// Short description for OFX export format
  ///
  /// In en, this message translates to:
  /// **'Banking format'**
  String get export_ofx_description;

  /// Short description for Markdown export format
  ///
  /// In en, this message translates to:
  /// **'Document format'**
  String get export_markdown_description;

  /// Label for save action button
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save_label;

  /// Title for sync settings page
  ///
  /// In en, this message translates to:
  /// **'Synchronization'**
  String get sync_title;

  /// Subtitle for the sync entry point in Data settings
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi, Bluetooth or Google Drive'**
  String get sync_settings_desc;

  /// Title for the Wi-Fi/Bluetooth (other people's devices) sync sub-page entry
  ///
  /// In en, this message translates to:
  /// **'Sync with others'**
  String get sync_multiuser_title;

  /// Description for the multi-user sync entry
  ///
  /// In en, this message translates to:
  /// **'Groups over Wi-Fi or Bluetooth'**
  String get sync_multiuser_description;

  /// Title for the cloud (own devices) sync sub-page entry
  ///
  /// In en, this message translates to:
  /// **'Sync your devices'**
  String get sync_multidevice_title;

  /// Description for the multi-device sync entry
  ///
  /// In en, this message translates to:
  /// **'Keep your devices in step via Drive'**
  String get sync_multidevice_description;

  /// Title for local LAN sync section
  ///
  /// In en, this message translates to:
  /// **'Sync over Wi-Fi'**
  String get sync_local_title;

  /// Description for LAN sync
  ///
  /// In en, this message translates to:
  /// **'Automatic on the same Wi-Fi'**
  String get sync_local_description;

  /// Title for cloud sync section
  ///
  /// In en, this message translates to:
  /// **'Google Drive'**
  String get sync_cloud_title;

  /// Description for cloud sync
  ///
  /// In en, this message translates to:
  /// **'Sync via Google Drive'**
  String get sync_cloud_description;

  /// Notice explaining that cloud sync applies to all groups at once, shown on the multi-device sync page
  ///
  /// In en, this message translates to:
  /// **'Syncs all your groups together (with Wi-Fi and Bluetooth you choose group by group)'**
  String get sync_cloud_scope_description;

  /// Label for cloud sync toggle
  ///
  /// In en, this message translates to:
  /// **'Turn on synchronization with Google Drive'**
  String get sync_cloud_enable;

  /// Privacy notice for cloud sync
  ///
  /// In en, this message translates to:
  /// **'Your data is saved in your personal Google Drive, not on third-party servers.'**
  String get sync_cloud_privacy;

  /// Shows the linked Google account
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String sync_cloud_signed_in_as(String email);

  /// Error shown when Google sign-in fails or is cancelled
  ///
  /// In en, this message translates to:
  /// **'Google sign-in failed or was cancelled'**
  String get sync_cloud_sign_in_failed;

  /// Title for sync history section
  ///
  /// In en, this message translates to:
  /// **'Synchronization history'**
  String get sync_history_title;

  /// Description on the sync history page when scoped to a single group
  ///
  /// In en, this message translates to:
  /// **'Synchronizations of “{groupTitle}”'**
  String sync_history_group_desc(String groupTitle);

  /// Status during active sync
  ///
  /// In en, this message translates to:
  /// **'Synchronizing…'**
  String get sync_status_syncing;

  /// Button to trigger manual sync
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get sync_now;

  /// Shows last sync time
  ///
  /// In en, this message translates to:
  /// **'Last synchronization: {time}'**
  String sync_last_sync(String time);

  /// Title for Bluetooth sync
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get sync_bt_title;

  /// Description for Bluetooth sync
  ///
  /// In en, this message translates to:
  /// **'Manual, with nearby devices'**
  String get sync_bt_description;

  /// Status while searching for BT peers
  ///
  /// In en, this message translates to:
  /// **'Looking for nearby devices…'**
  String get sync_bt_searching;

  /// Status while advertising this device for another to discover and connect to
  ///
  /// In en, this message translates to:
  /// **'Waiting for a nearby device…'**
  String get sync_bt_advertise_waiting;

  /// Button to sync with a BT peer
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get sync_bt_sync_with;

  /// Status when BT sync is done
  ///
  /// In en, this message translates to:
  /// **'Sync completed'**
  String get sync_bt_completed;

  /// Summary after sync
  ///
  /// In en, this message translates to:
  /// **'Received {received} changes, sent {sent}'**
  String sync_bt_received_sent(int received, int sent);

  /// Status when BT sync fails
  ///
  /// In en, this message translates to:
  /// **'Sync failed'**
  String get sync_bt_error;

  /// Generic explanation shown under sync_bt_error for connection/timeout/decryption failures — deliberately does not surface raw exception text to the user
  ///
  /// In en, this message translates to:
  /// **'Couldn’t connect. Check that the phone’s Bluetooth is on and try again.'**
  String get sync_bt_error_detail;

  /// Button to retry BT sync
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sync_bt_retry;

  /// Error shown when Bluetooth/nearby-device permissions are denied
  ///
  /// In en, this message translates to:
  /// **'Caravella doesn’t have the “Nearby devices” and “Location” permissions: allow them in your phone settings'**
  String get sync_bt_permission_denied;

  /// Empty state for sync history
  ///
  /// In en, this message translates to:
  /// **'No synchronizations'**
  String get sync_history_empty;

  /// LAN channel name
  ///
  /// In en, this message translates to:
  /// **'LAN'**
  String get sync_channel_lan;

  /// Switch title under "Groups are exchanged over"
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get sync_channel_bluetooth;

  /// Cloud channel name
  ///
  /// In en, this message translates to:
  /// **'Cloud'**
  String get sync_channel_cloud;

  /// Records exchanged summary
  ///
  /// In en, this message translates to:
  /// **'{sent} sent, {received} received'**
  String sync_records_exchanged(int sent, int received);

  /// Tooltip for shared group icon
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get sync_group_shared;

  /// Label for enabling sync on a group
  ///
  /// In en, this message translates to:
  /// **'Share this group'**
  String get sync_group_enable;

  /// Description for the group sync toggle
  ///
  /// In en, this message translates to:
  /// **'With the devices you invite'**
  String get sync_group_enable_desc;

  /// Shown instead of sync_group_enable_desc when neither Wi-Fi nor Bluetooth sync is turned on app-wide
  ///
  /// In en, this message translates to:
  /// **'Sync over Wi-Fi and over Bluetooth are both off in Sync with others'**
  String get sync_group_needs_channel;

  /// Button to show this device's pairing QR code
  ///
  /// In en, this message translates to:
  /// **'Show QR code'**
  String get sync_qr_show_button;

  /// Button to scan another device's pairing QR code
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get sync_qr_scan_button;

  /// Title for the QR pairing display sheet
  ///
  /// In en, this message translates to:
  /// **'Pair a device'**
  String get sync_qr_show_title;

  /// Instructions for the QR pairing display sheet
  ///
  /// In en, this message translates to:
  /// **'Scan this code from another device on the same Wi-Fi network to pair it for sync'**
  String get sync_qr_show_description;

  /// Shows which group this pairing code shares
  ///
  /// In en, this message translates to:
  /// **'Sharing “{groupTitle}”'**
  String sync_qr_sharing_group(String groupTitle);

  /// Countdown showing how long the pairing QR code remains valid
  ///
  /// In en, this message translates to:
  /// **'Expires in {time}'**
  String sync_qr_expires_in(String time);

  /// Title shown when the pairing QR code has expired
  ///
  /// In en, this message translates to:
  /// **'Code expired'**
  String get sync_qr_expired_title;

  /// Description shown when the pairing QR code has expired
  ///
  /// In en, this message translates to:
  /// **'Generate a new code to keep pairing'**
  String get sync_qr_expired_desc;

  /// Button to generate a fresh pairing QR code after the previous one expired
  ///
  /// In en, this message translates to:
  /// **'Generate new code'**
  String get sync_qr_regenerate_button;

  /// Shown when no local network address is available for pairing
  ///
  /// In en, this message translates to:
  /// **'Connect the phone to a Wi-Fi network to create the QR code'**
  String get sync_qr_no_network;

  /// Title for the QR pairing scan page
  ///
  /// In en, this message translates to:
  /// **'Scan the pairing code'**
  String get sync_qr_scan_title;

  /// Instructions for the QR pairing scan page
  ///
  /// In en, this message translates to:
  /// **'Scan the QR on the other device'**
  String get sync_qr_scan_description;

  /// Success message after pairing with a scanned device
  ///
  /// In en, this message translates to:
  /// **'Paired with {deviceName}'**
  String sync_qr_pair_success(String deviceName);

  /// Error message when QR pairing fails
  ///
  /// In en, this message translates to:
  /// **'Pairing failed — make sure both devices are on the same Wi-Fi network'**
  String get sync_qr_pair_failed;

  /// Error message when a scanned pairing QR code is past its validity window
  ///
  /// In en, this message translates to:
  /// **'This pairing code has expired — ask the other device to show a new one'**
  String get sync_qr_pair_expired;

  /// Error message when a scanned pairing QR code's host is an Android emulator's unreachable NAT address
  ///
  /// In en, this message translates to:
  /// **'This code was generated on an Android emulator, which can’t be reached from other devices — pair using two physical devices on the same Wi-Fi network instead'**
  String get sync_qr_pair_emulator_host;

  /// Inline warning on the QR display sheet when this device's own address is an Android emulator's NAT address
  ///
  /// In en, this message translates to:
  /// **'This device is an Android emulator — its address usually isn’t reachable from other devices, so pairing may fail'**
  String get sync_qr_emulator_warning;

  /// Title for the list of devices paired for LAN sync
  ///
  /// In en, this message translates to:
  /// **'Paired devices'**
  String get sync_paired_devices_title;

  /// Empty state for the paired devices list
  ///
  /// In en, this message translates to:
  /// **'No paired devices yet'**
  String get sync_paired_devices_empty;

  /// Button to remove a device pairing
  ///
  /// In en, this message translates to:
  /// **'Remove pairing'**
  String get sync_paired_devices_remove;

  /// Title for the expense search page
  ///
  /// In en, this message translates to:
  /// **'Search expenses'**
  String get search_expenses;

  /// Hint text for search input using the group name
  ///
  /// In en, this message translates to:
  /// **'Search in {groupName}'**
  String search_in_group(String groupName);

  /// Filter label for expenses with attachments
  ///
  /// In en, this message translates to:
  /// **'With attachment'**
  String get has_attachment;

  /// Filter label for expenses with location data
  ///
  /// In en, this message translates to:
  /// **'With a place'**
  String get has_location;

  /// Shown when search returns no matching expenses
  ///
  /// In en, this message translates to:
  /// **'No expenses found'**
  String get search_no_results;

  /// Helper text when expense search has no results
  ///
  /// In en, this message translates to:
  /// **'Try different search terms or adjust filters'**
  String get search_no_results_hint;

  /// Label for the button to activate voice input
  ///
  /// In en, this message translates to:
  /// **'Add by voice'**
  String get voice_input_button;

  /// Message shown during voice recording
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get voice_input_listening;

  /// Hint to start speaking
  ///
  /// In en, this message translates to:
  /// **'Tap to speak'**
  String get voice_input_tap_to_speak;

  /// Message shown during voice text processing
  ///
  /// In en, this message translates to:
  /// **'Processing…'**
  String get voice_input_processing;

  /// Error message for voice recognition issues
  ///
  /// In en, this message translates to:
  /// **'Voice recognition error'**
  String get voice_input_error;

  /// Message when user denies microphone permission
  ///
  /// In en, this message translates to:
  /// **'Microphone not allowed: turn it on in your phone settings'**
  String get voice_input_permission_denied;

  /// Message when voice recognition is not available on the device
  ///
  /// In en, this message translates to:
  /// **'Voice recognition not available'**
  String get voice_input_not_available;

  /// Message when voice recognition heard nothing or timed out with no match
  ///
  /// In en, this message translates to:
  /// **'I didn’t catch that. Try again.'**
  String get voice_input_no_speech;

  /// Example hint for using voice input
  ///
  /// In en, this message translates to:
  /// **'Try saying: “50 dollars for dinner at the restaurant”'**
  String get voice_input_hint;

  /// Label for the voice add expense CTA on home card
  ///
  /// In en, this message translates to:
  /// **'Add by voice'**
  String get voice_add_expense;

  /// Confirmation message when expense is saved via voice
  ///
  /// In en, this message translates to:
  /// **'Expense saved'**
  String get voice_expense_saved;

  /// Message when voice input lacks required fields
  ///
  /// In en, this message translates to:
  /// **'Some details are missing: complete the expense'**
  String get voice_expense_needs_more_info;

  /// Option to search for a background image on Unsplash
  ///
  /// In en, this message translates to:
  /// **'From Unsplash'**
  String get from_unsplash;

  /// Hint text in the Unsplash search bar
  ///
  /// In en, this message translates to:
  /// **'Search photos on Unsplash…'**
  String get unsplash_search_hint;

  /// Message when Unsplash search returns no results
  ///
  /// In en, this message translates to:
  /// **'No images found'**
  String get unsplash_no_results;

  /// Loading label while downloading an Unsplash photo
  ///
  /// In en, this message translates to:
  /// **'Downloading photo…'**
  String get unsplash_downloading;

  /// Error message when Unsplash search or download fails
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the images'**
  String get unsplash_error;

  /// Attribution prefix before the Unsplash brand link at the bottom of the search page
  ///
  /// In en, this message translates to:
  /// **'Photos by'**
  String get unsplash_photos_by;

  /// Button to confirm selection of an Unsplash photo in the preview sheet
  ///
  /// In en, this message translates to:
  /// **'Use this photo'**
  String get unsplash_use_photo;

  /// Button to scan a receipt with OCR
  ///
  /// In en, this message translates to:
  /// **'Scan receipt'**
  String get scan_receipt;

  /// Message during OCR receipt scanning
  ///
  /// In en, this message translates to:
  /// **'Reading receipt…'**
  String get scanning_receipt;

  /// Error message when OCR scanning fails
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read the receipt'**
  String get receipt_scan_error;

  /// Message when OCR finds no text in the image
  ///
  /// In en, this message translates to:
  /// **'No text found in image'**
  String get no_text_found;

  /// No description provided for @settings_group_templates_manage_title.
  ///
  /// In en, this message translates to:
  /// **'Group templates'**
  String get settings_group_templates_manage_title;

  /// No description provided for @settings_group_templates_manage_desc.
  ///
  /// In en, this message translates to:
  /// **'Create and edit your templates'**
  String get settings_group_templates_manage_desc;

  /// No description provided for @settings_group_templates_page_title.
  ///
  /// In en, this message translates to:
  /// **'Group templates'**
  String get settings_group_templates_page_title;

  /// No description provided for @settings_group_templates_empty_state.
  ///
  /// In en, this message translates to:
  /// **'No templates'**
  String get settings_group_templates_empty_state;

  /// No description provided for @settings_group_templates_add_title.
  ///
  /// In en, this message translates to:
  /// **'New template'**
  String get settings_group_templates_add_title;

  /// No description provided for @settings_group_templates_edit_title.
  ///
  /// In en, this message translates to:
  /// **'Edit template'**
  String get settings_group_templates_edit_title;

  /// No description provided for @settings_group_templates_name_label.
  ///
  /// In en, this message translates to:
  /// **'Template name'**
  String get settings_group_templates_name_label;

  /// No description provided for @settings_group_templates_name_hint.
  ///
  /// In en, this message translates to:
  /// **'E.g. Ski week'**
  String get settings_group_templates_name_hint;

  /// No description provided for @settings_group_templates_icon_label.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get settings_group_templates_icon_label;

  /// No description provided for @settings_group_templates_categories_label.
  ///
  /// In en, this message translates to:
  /// **'Default categories'**
  String get settings_group_templates_categories_label;

  /// No description provided for @settings_group_templates_delete_title.
  ///
  /// In en, this message translates to:
  /// **'Delete template'**
  String get settings_group_templates_delete_title;

  /// No description provided for @settings_group_templates_delete_message.
  ///
  /// In en, this message translates to:
  /// **'The template “{templateName}” will be deleted.'**
  String settings_group_templates_delete_message(String templateName);

  /// Tooltip/semantics label of the button that clears a group's start and end dates
  ///
  /// In en, this message translates to:
  /// **'Remove dates'**
  String get clear_dates;

  /// Screen reader label of an expenses-map pin for a single expense
  ///
  /// In en, this message translates to:
  /// **'{name}, {amount}'**
  String accessibility_map_marker_expense(String name, String amount);

  /// Screen reader label of an expenses-map pin grouping several expenses at one place
  ///
  /// In en, this message translates to:
  /// **'{count} expenses, {place}'**
  String accessibility_map_marker_group(int count, String place);

  /// Floating navigation: Home tab
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get nav_home;

  /// Floating navigation: Groups tab (all expense groups)
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get nav_groups;

  /// Home quick action: open the expenses map of the featured group
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get quick_action_map;

  /// Home quick action: search the expenses of the featured group
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get quick_action_search;

  /// Label of the round button next to the floating navigation on Home: adds an expense to the featured group
  ///
  /// In en, this message translates to:
  /// **'New expense in {group}'**
  String new_expense_in_group(String group);

  /// Line above the Groups page title
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0 {No active groups} one {1 active group} other {{count} active groups}}'**
  String groups_active_count(int count);

  /// Title of the getting-started checklist on the Home card of a group with no expenses
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get get_started_title;

  /// Progress under the getting-started title
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String get_started_progress(int done, int total);

  /// Getting-started step, always done
  ///
  /// In en, this message translates to:
  /// **'Create the group'**
  String get get_started_create_group;

  /// Getting-started step: opens the new expense sheet
  ///
  /// In en, this message translates to:
  /// **'Add the first expense'**
  String get get_started_first_expense;

  /// Getting-started step: opens the group participants; done with two or more
  ///
  /// In en, this message translates to:
  /// **'Add the participants'**
  String get get_started_participants;

  /// Screen reader label of a completed getting-started step
  ///
  /// In en, this message translates to:
  /// **'{step}, done'**
  String get_started_step_done(String step);

  /// Group page view: what each participant gets back or owes
  ///
  /// In en, this message translates to:
  /// **'Balances'**
  String get balances;

  /// Heading of the suggested payments that settle the group
  ///
  /// In en, this message translates to:
  /// **'Settle up'**
  String get settle_up;

  /// Balances view when nobody owes anything
  ///
  /// In en, this message translates to:
  /// **'All settled up'**
  String get all_settled_up;

  /// Screen reader label of a positive balance
  ///
  /// In en, this message translates to:
  /// **'{name} gets back {amount}'**
  String balance_gets_back(String name, String amount);

  /// Screen reader label of a negative balance
  ///
  /// In en, this message translates to:
  /// **'{name} owes {amount}'**
  String balance_owes(String name, String amount);

  /// Screen reader label of a zero balance: owes nothing, gets nothing back
  ///
  /// In en, this message translates to:
  /// **'{name} is even'**
  String balance_even(String name);

  /// Screen reader label of a suggested payment
  ///
  /// In en, this message translates to:
  /// **'{from} pays {to} {amount}'**
  String settlement_pays(String from, String to, String amount);

  /// Number of distinct places on the group map card
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 place} other {{count} places}}'**
  String places_count(int count);

  /// Tooltip of the group page menu button (favorite, map, sync, share, settings)
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get more_options;

  /// Statistics card: the single largest expense of the group
  ///
  /// In en, this message translates to:
  /// **'Highest expense'**
  String get highest_expense;

  /// Statistics card: the day with the highest total spending
  ///
  /// In en, this message translates to:
  /// **'Most expensive day'**
  String get most_expensive_day;

  /// Title of the group statistics chart of daily spending over the group period
  ///
  /// In en, this message translates to:
  /// **'Day by day'**
  String get chart_day_by_day;

  /// Title of the group statistics chart of the current week
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get this_week;

  /// Header of the group page expenses of the previous calendar week
  ///
  /// In en, this message translates to:
  /// **'Last week'**
  String get last_week;

  /// Home quick action under the group card: new expense from a receipt photo
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get quick_action_scan;

  /// Home quick action under the group card: add an expense by voice
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get quick_action_voice;

  /// Screen reader state of the Shared badge while a sync runs
  ///
  /// In en, this message translates to:
  /// **'syncing'**
  String get sync_state_syncing;

  /// Screen reader state of the Shared badge after a failed sync; the badge opens the sync page
  ///
  /// In en, this message translates to:
  /// **'sync failed, tap for details'**
  String get sync_state_error;

  /// Button under the settle-up payments: shares a text summary of the balances
  ///
  /// In en, this message translates to:
  /// **'Share balances'**
  String get share_balances;

  /// First line of the shared balances summary
  ///
  /// In en, this message translates to:
  /// **'{group} · balances'**
  String balances_share_title(String group);

  /// Last line of the shared balances summary
  ///
  /// In en, this message translates to:
  /// **'Total {total} · {perPerson} per person'**
  String balances_share_footer(String total, String perPerson);

  /// Reminder shared to the participant who has to pay
  ///
  /// In en, this message translates to:
  /// **'Hi {from}! For “{group}” you owe {amount} to {to}.'**
  String balance_reminder_message(
    String from,
    String group,
    String amount,
    String to,
  );

  /// Title of the group statistics chart with one point per week (groups up to ~6 months)
  ///
  /// In en, this message translates to:
  /// **'Week by week'**
  String get chart_week_by_week;

  /// Title of the group statistics chart with one point per month (long groups)
  ///
  /// In en, this message translates to:
  /// **'Month by month'**
  String get chart_month_by_month;

  /// Spoken action of the profile card at the top of the settings pages
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// Group search: recent queries shown before typing
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get recent_searches;

  /// Group search: group types shown before typing
  ///
  /// In en, this message translates to:
  /// **'By type'**
  String get by_type;

  /// Group search filter: favorite groups only
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// Group search status filter: active and archived
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all_groups;

  /// Group search filters: active / archived section
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status_label;

  /// Button closing the search filters sheet
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No results} =1{Show 1 result} other{Show {count} results}}'**
  String show_results(int count);

  /// Label above the date, place, attachments and note pills in the expense form
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get expense_details_section;

  /// Primary button that saves a new expense
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get add_expense_button;

  /// Time of the last Android cloud backup
  ///
  /// In en, this message translates to:
  /// **'Last backup: {date}'**
  String auto_backup_last(String date);

  /// Android backup is on but has not run yet
  ///
  /// In en, this message translates to:
  /// **'No backup yet'**
  String get auto_backup_never;

  /// Android backup switch turned off
  ///
  /// In en, this message translates to:
  /// **'Off: data left out of backups'**
  String get auto_backup_off;

  /// Settings → Data, Google Drive backup
  ///
  /// In en, this message translates to:
  /// **'Connect Google Drive'**
  String get drive_backup_connect;

  /// Settings → Data, Google Drive backup
  ///
  /// In en, this message translates to:
  /// **'Backups in a private folder'**
  String get drive_backup_connect_desc;

  /// Settings → Data, Google Drive backup
  ///
  /// In en, this message translates to:
  /// **'Back up to Drive now'**
  String get drive_backup_now;

  /// Settings → Data, Google Drive backup
  ///
  /// In en, this message translates to:
  /// **'No backup on Drive yet'**
  String get drive_backup_none;

  /// Settings → Data, Google Drive backup
  ///
  /// In en, this message translates to:
  /// **'Restore from Drive'**
  String get drive_backup_restore;

  /// Settings → Data, Google Drive backup
  ///
  /// In en, this message translates to:
  /// **'Choose one of the last 5 backups'**
  String get drive_backup_restore_desc;

  /// Settings → Data, Google Drive backup
  ///
  /// In en, this message translates to:
  /// **'Weekly backup'**
  String get drive_backup_weekly;

  /// Settings → Data, Google Drive backup
  ///
  /// In en, this message translates to:
  /// **'Every week, when you open the app'**
  String get drive_backup_weekly_desc;

  /// Settings → Data, Google Drive backup
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get drive_backup_disconnect;

  /// Settings → Data, Google Drive backup
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach Google Drive'**
  String get drive_backup_error;

  /// Quick-add sheet: opens the full expense page (date, place, attachments, note)
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get expense_more_details;

  /// Home quick action without receipt reading (F-Droid build)
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get quick_action_photo;

  /// Home quick action without receipt reading (F-Droid build)
  ///
  /// In en, this message translates to:
  /// **'New expense from a receipt photo'**
  String get photo_add_expense;

  /// Home quick action without receipt reading (F-Droid build)
  ///
  /// In en, this message translates to:
  /// **'Couldn’t take the receipt photo'**
  String get receipt_photo_error;

  /// Group photo crop page: under the 3:2 frame
  ///
  /// In en, this message translates to:
  /// **'Drag and pinch to choose the part to keep'**
  String get crop_hint;

  /// No description provided for @crop_preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get crop_preview;

  /// No description provided for @crop_use_photo.
  ///
  /// In en, this message translates to:
  /// **'Use this photo'**
  String get crop_use_photo;

  /// No description provided for @welcome_tagline.
  ///
  /// In en, this message translates to:
  /// **'Expenses for trips, home and friends, split fairly. Everything stays on your phone.'**
  String get welcome_tagline;

  /// No description provided for @wizard_name_title.
  ///
  /// In en, this message translates to:
  /// **'What’s your name?'**
  String get wizard_name_title;

  /// No description provided for @wizard_name_note.
  ///
  /// In en, this message translates to:
  /// **'It stays on your phone. You’ll be the first participant of your groups.'**
  String get wizard_name_note;

  /// No description provided for @wizard_type_title.
  ///
  /// In en, this message translates to:
  /// **'What kind of group?'**
  String get wizard_type_title;

  /// No description provided for @wizard_type_note.
  ///
  /// In en, this message translates to:
  /// **'It sets the starting categories: you can change them anytime.'**
  String get wizard_type_note;

  /// No description provided for @group_type_personal_desc.
  ///
  /// In en, this message translates to:
  /// **'Just your own spending'**
  String get group_type_personal_desc;

  /// No description provided for @group_type_family_desc.
  ///
  /// In en, this message translates to:
  /// **'Home, family, flatmates'**
  String get group_type_family_desc;

  /// No description provided for @group_type_travel_desc.
  ///
  /// In en, this message translates to:
  /// **'Holidays, weekends, trips'**
  String get group_type_travel_desc;

  /// No description provided for @group_type_other_desc.
  ///
  /// In en, this message translates to:
  /// **'Dinners, events, gifts'**
  String get group_type_other_desc;

  /// No description provided for @wizard_details_title.
  ///
  /// In en, this message translates to:
  /// **'What shall we call it?'**
  String get wizard_details_title;

  /// No description provided for @wizard_details_note.
  ///
  /// In en, this message translates to:
  /// **'Dates feed the spending chart. You can change everything later.'**
  String get wizard_details_note;

  /// No description provided for @wizard_people_you.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String wizard_people_you(String name);

  /// No description provided for @wizard_people_add_hint.
  ///
  /// In en, this message translates to:
  /// **'A friend’s name'**
  String get wizard_people_add_hint;

  /// No description provided for @wizard_people_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String wizard_people_remove(String name);

  /// No description provided for @wizard_dates_add.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get wizard_dates_add;

  /// No description provided for @wizard_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get wizard_continue;

  /// No description provided for @wizard_create.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get wizard_create;

  /// No description provided for @attachment_take_photo.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get attachment_take_photo;

  /// No description provided for @attachment_record_video.
  ///
  /// In en, this message translates to:
  /// **'Record a video'**
  String get attachment_record_video;

  /// No description provided for @place_search_action.
  ///
  /// In en, this message translates to:
  /// **'Search for a place'**
  String get place_search_action;

  /// No description provided for @background_photo.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get background_photo;

  /// No description provided for @background_none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get background_none;

  /// Statistics: title of the card with the group's average spending over its whole period
  ///
  /// In en, this message translates to:
  /// **'Spending pace'**
  String get stats_pace_title;

  /// Statistics pace card: unit after the average amount (e.g. '135.48 € per day')
  ///
  /// In en, this message translates to:
  /// **'per day'**
  String get stats_per_day;

  /// Statistics pace card: unit after the average amount for groups longer than two months
  ///
  /// In en, this message translates to:
  /// **'per month'**
  String get stats_per_month;

  /// Statistics pace card: what the daily average is computed over; range is the formatted period
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Over 1 day} other{Average over {count} days}} · {range}'**
  String stats_pace_days(int count, String range);

  /// Statistics pace card: what the monthly average is computed over; range is the formatted period
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Over 1 month} other{Average over {count} months}} · {range}'**
  String stats_pace_months(int count, String range);

  /// Statistics pace card: average amount of one expense, already formatted with currency
  ///
  /// In en, this message translates to:
  /// **'{amount} per expense'**
  String stats_per_expense(String amount);

  /// Statistics pace card: how many days of the period have at least one expense
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{active} of 1 day} other{{active} of {total} days}} with expenses'**
  String stats_active_days(int active, int total);

  /// Statistics pace card: how many months of the period have at least one expense
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{active} of 1 month} other{{active} of {total} months}} with expenses'**
  String stats_active_months(int active, int total);

  /// Statistics card for long groups: the month with the highest total spending
  ///
  /// In en, this message translates to:
  /// **'Most expensive month'**
  String get most_expensive_month;

  /// Statistics: unit after a category's average per month, for groups longer than two months
  ///
  /// In en, this message translates to:
  /// **'/month'**
  String get per_month;

  /// Statistics map card when no expense has a place and the group's automatic location is off; tapping opens the setting
  ///
  /// In en, this message translates to:
  /// **'Turn on automatic location to see expenses on the map'**
  String get map_location_off;

  /// Statistics map card when automatic location is on but no expense has a place yet (not tappable)
  ///
  /// In en, this message translates to:
  /// **'No expenses with a place yet'**
  String get map_no_places;

  /// Groups page, Active with no groups: line under the title, above the Create a group button
  ///
  /// In en, this message translates to:
  /// **'Create one for a trip, a shared flat or an event.'**
  String get no_active_groups_subtitle;

  /// Group settings: subtitle of the greyed-out Export row when the group has no expenses
  ///
  /// In en, this message translates to:
  /// **'No expenses to export yet'**
  String get export_options_empty;

  /// Screen reader state of a shared group's Shared badge (green dot)
  ///
  /// In en, this message translates to:
  /// **'synced in the last 24 hours'**
  String get sync_badge_ok;

  /// Screen reader state of a shared group's Shared badge (ochre dot)
  ///
  /// In en, this message translates to:
  /// **'last sync failed'**
  String get sync_badge_failed;

  /// Screen reader state of a shared group's Shared badge (hollow grey dot)
  ///
  /// In en, this message translates to:
  /// **'not synced in the last 24 hours'**
  String get sync_badge_stale;

  /// Toast when a group arrives from another device for the first time; from is that device's name
  ///
  /// In en, this message translates to:
  /// **'{from} shared “{title}” with you'**
  String sync_group_received(String from, String title);

  /// Same toast when the sending device's name is unknown
  ///
  /// In en, this message translates to:
  /// **'“{title}” was shared with you'**
  String sync_group_received_anon(String title);

  /// Toast when the other device took this group off this one ("Take off" there); from is that device's name. The group stays on this phone
  ///
  /// In en, this message translates to:
  /// **'{from} stopped sharing “{title}” with this phone. Your copy stays here.'**
  String sync_group_unshared(String from, String title);

  /// Toast when the other device forgot this one ("Forget this device" there); this phone forgets it too and keeps its groups; from is that device's name
  ///
  /// In en, this message translates to:
  /// **'{from} removed this phone from its devices. Your groups stay here as they are.'**
  String sync_device_forgot_you(String from);

  /// Title of the one-time card on a group received from another device
  ///
  /// In en, this message translates to:
  /// **'You joined this group'**
  String get group_welcome_title;

  /// Welcome card text; people and expenses are already pluralized ('4 participants', '12 expenses'), total is a formatted amount
  ///
  /// In en, this message translates to:
  /// **'Shared by {from}: {people}, {expenses}, {total} so far. Expenses you add here reach the other devices too.'**
  String group_welcome_body(
    String from,
    String people,
    String expenses,
    String total,
  );

  /// Welcome card text when the sending device's name is unknown
  ///
  /// In en, this message translates to:
  /// **'{people}, {expenses}, {total} so far. Expenses you add here reach the other devices too.'**
  String group_welcome_body_anon(String people, String expenses, String total);

  /// Action on a toast that opens what it talks about (e.g. a group shared with you)
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get toast_open;

  /// Statistics pace card: the group's total divided by its participants, already formatted with currency
  ///
  /// In en, this message translates to:
  /// **'{amount} per person'**
  String stats_per_person(String amount);

  /// Balances: title of the card with each participant's equal share of the total
  ///
  /// In en, this message translates to:
  /// **'Share per person'**
  String get balances_share_per_person;

  /// Balances: under 'Share per person', how it's computed: the group total divided by the number of people
  ///
  /// In en, this message translates to:
  /// **'The total divided by {count}'**
  String balances_share_basis(int count);

  /// Accessibility label of the button removing an attachment from an expense
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String attachment_remove(String name);

  /// Safe main button of the leave-without-saving dialog: stays on the form
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keep_editing;

  /// Title of the dialog confirming an expense deletion
  ///
  /// In en, this message translates to:
  /// **'Delete the expense?'**
  String get delete_expense_confirm_title;

  /// Title of the dialog confirming a group deletion
  ///
  /// In en, this message translates to:
  /// **'Delete the group?'**
  String get delete_group_confirm_title;

  /// Title of the dialog confirming a group template deletion
  ///
  /// In en, this message translates to:
  /// **'Delete the template?'**
  String get settings_group_templates_delete_confirm_title;

  /// Red button confirming a backup restore, which replaces all current groups
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get import_replace;

  /// Toast when trying to add more attachments than allowed
  ///
  /// In en, this message translates to:
  /// **'You can add up to {count} attachments'**
  String attachment_limit(int count);

  /// Toast when adding an attachment fails
  ///
  /// In en, this message translates to:
  /// **'Couldn’t add the attachment'**
  String get attachment_add_error;

  /// Toast when sharing an attachment fails
  ///
  /// In en, this message translates to:
  /// **'Couldn’t share the attachment'**
  String get attachment_share_error;

  /// Shown in the attachment viewer when an image, PDF or video cannot be opened
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the file'**
  String get attachment_open_error;

  /// Toast when the location permission is denied
  ///
  /// In en, this message translates to:
  /// **'Allow location access to add the place'**
  String get location_permission_denied;

  /// Toast when the device location service is off
  ///
  /// In en, this message translates to:
  /// **'Location is off: turn it on to add the place'**
  String get location_service_disabled;

  /// Shown at the end of the Unsplash results when loading the next page fails
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load more photos'**
  String get unsplash_load_more_error;

  /// Button to retry loading the next page of Unsplash results
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get unsplash_retry;

  /// No description provided for @settings_app_section.
  ///
  /// In en, this message translates to:
  /// **'Caravella'**
  String get settings_app_section;

  /// No description provided for @settings_project_section.
  ///
  /// In en, this message translates to:
  /// **'Open source project'**
  String get settings_project_section;

  /// No description provided for @settings_rate_title.
  ///
  /// In en, this message translates to:
  /// **'Rate Caravella'**
  String get settings_rate_title;

  /// No description provided for @settings_rate_desc.
  ///
  /// In en, this message translates to:
  /// **'Leave a review on Google Play'**
  String get settings_rate_desc;

  /// No description provided for @settings_fdroid_title.
  ///
  /// In en, this message translates to:
  /// **'Caravella on F-Droid'**
  String get settings_fdroid_title;

  /// No description provided for @settings_fdroid_desc.
  ///
  /// In en, this message translates to:
  /// **'The app’s page in the F-Droid catalog'**
  String get settings_fdroid_desc;

  /// No description provided for @settings_whats_new_version.
  ///
  /// In en, this message translates to:
  /// **'What’s new in version {version}'**
  String settings_whats_new_version(String version);

  /// No description provided for @settings_whats_new_desc.
  ///
  /// In en, this message translates to:
  /// **'What changed in this version'**
  String get settings_whats_new_desc;

  /// No description provided for @settings_footer_version.
  ///
  /// In en, this message translates to:
  /// **'Caravella {version}'**
  String settings_footer_version(String version);

  /// No description provided for @settings_made_by.
  ///
  /// In en, this message translates to:
  /// **'Made by {name}'**
  String settings_made_by(String name);

  /// No description provided for @duplicate_participant_name.
  ///
  /// In en, this message translates to:
  /// **'There’s already someone with this name'**
  String get duplicate_participant_name;

  /// No description provided for @duplicate_category_name.
  ///
  /// In en, this message translates to:
  /// **'There’s already a category with this name'**
  String get duplicate_category_name;

  /// Under a person in group settings whose delete button is greyed out: they paid some expenses
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Paid for 1 expense, so can’t be deleted} other{Paid for {count} expenses, so can’t be deleted}}'**
  String cannot_delete_participant_paid(int count);

  /// Under a category in group settings whose delete button is greyed out: some expenses use it
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Used by 1 expense, so can’t be deleted} other{Used by {count} expenses, so can’t be deleted}}'**
  String cannot_delete_category_used(int count);

  /// In the expense's empty Place pill, after trying to get the current location: device location is off. Keep it short
  ///
  /// In en, this message translates to:
  /// **'Location is off'**
  String get location_off_short;

  /// In the expense's empty Place pill: location permission not given. Keep it short
  ///
  /// In en, this message translates to:
  /// **'Location not allowed'**
  String get location_not_allowed_short;

  /// In the expense's empty Place pill: no position found. Keep it short
  ///
  /// In en, this message translates to:
  /// **'Location not found'**
  String get location_not_found_short;

  /// No description provided for @sync_qr_scan_again.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get sync_qr_scan_again;

  /// No description provided for @permission_camera_title.
  ///
  /// In en, this message translates to:
  /// **'Allow the camera?'**
  String get permission_camera_title;

  /// No description provided for @permission_camera_message.
  ///
  /// In en, this message translates to:
  /// **'Caravella uses the camera to read receipts. Access is turned off: you can turn it on in your phone’s settings.'**
  String get permission_camera_message;

  /// No description provided for @permission_camera_qr_message.
  ///
  /// In en, this message translates to:
  /// **'Caravella uses the camera to read the QR code on the other phone. Access is turned off: you can turn it on in your phone’s settings.'**
  String get permission_camera_qr_message;

  /// No description provided for @permission_photos_title.
  ///
  /// In en, this message translates to:
  /// **'Allow access to photos?'**
  String get permission_photos_title;

  /// No description provided for @permission_photos_message.
  ///
  /// In en, this message translates to:
  /// **'Caravella needs your photos to read a receipt you already took. Access is turned off: you can turn it on in your phone’s settings.'**
  String get permission_photos_message;

  /// No description provided for @permission_notifications_title.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications?'**
  String get permission_notifications_title;

  /// No description provided for @permission_notifications_message.
  ///
  /// In en, this message translates to:
  /// **'To keep the group in your notifications Caravella needs to show them. They’re turned off: you can turn them on in your phone’s settings.'**
  String get permission_notifications_message;

  /// No description provided for @permission_location_title.
  ///
  /// In en, this message translates to:
  /// **'Allow location?'**
  String get permission_location_title;

  /// No description provided for @permission_location_message.
  ///
  /// In en, this message translates to:
  /// **'Caravella uses your location to add where an expense happened. Access is turned off: you can turn it on in your phone’s settings.'**
  String get permission_location_message;

  /// No description provided for @permission_open_settings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get permission_open_settings;

  /// No description provided for @permission_not_now.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get permission_not_now;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @group_archived_toast.
  ///
  /// In en, this message translates to:
  /// **'“{title}” archived'**
  String group_archived_toast(String title);

  /// No description provided for @group_unarchived_toast.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is back from the archive'**
  String group_unarchived_toast(String title);

  /// No description provided for @group_deleted_toast.
  ///
  /// In en, this message translates to:
  /// **'“{title}” deleted'**
  String group_deleted_toast(String title);

  /// Toast when another device deleted the shared group whose page was open here; the page closes
  ///
  /// In en, this message translates to:
  /// **'“{title}” was deleted on another device'**
  String group_deleted_elsewhere(String title);

  /// No description provided for @group_save_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the group'**
  String get group_save_error;

  /// No description provided for @template_save_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the template'**
  String get template_save_error;

  /// No description provided for @template_delete_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t delete the template'**
  String get template_delete_error;

  /// No description provided for @groups_load_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the groups'**
  String get groups_load_error;

  /// No description provided for @group_not_found_toast.
  ///
  /// In en, this message translates to:
  /// **'This group isn’t here any more'**
  String get group_not_found_toast;

  /// No description provided for @add_name_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t add it, try again'**
  String get add_name_error;

  /// Toast after an export is saved where the folder's name isn't known (Google Drive…)
  ///
  /// In en, this message translates to:
  /// **'“{file}” saved'**
  String file_saved(String file);

  /// Toast after an export is saved: the file's name and the folder's name (not the full path)
  ///
  /// In en, this message translates to:
  /// **'“{file}” saved in {folder}'**
  String file_saved_in(String file, String folder);

  /// No description provided for @sync_to_fix_title.
  ///
  /// In en, this message translates to:
  /// **'To fix'**
  String get sync_to_fix_title;

  /// No description provided for @sync_unknown_device.
  ///
  /// In en, this message translates to:
  /// **'Unknown device'**
  String get sync_unknown_device;

  /// Settings → Sync, To fix: a device sent a group this device doesn't share with it
  ///
  /// In en, this message translates to:
  /// **'{device} sent this group, but it isn’t shared with that device here: share it again'**
  String sync_problem_not_shared(String device);

  /// No description provided for @sync_problem_unreadable.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t be read: update Caravella on both devices'**
  String get sync_problem_unreadable;

  /// No description provided for @sync_problem_not_paired.
  ///
  /// In en, this message translates to:
  /// **'Not paired any more: pair it again from Settings › Synchronization'**
  String get sync_problem_not_paired;

  /// No description provided for @sync_problem_peer_error.
  ///
  /// In en, this message translates to:
  /// **'The other device answered with an error: try again later'**
  String get sync_problem_peer_error;

  /// No description provided for @sync_problem_cloud.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach Google Drive: check the connection'**
  String get sync_problem_cloud;

  /// No description provided for @sync_problem_failed.
  ///
  /// In en, this message translates to:
  /// **'Sync didn’t go through'**
  String get sync_problem_failed;

  /// No description provided for @sync_history_failed.
  ///
  /// In en, this message translates to:
  /// **'didn’t go through'**
  String get sync_history_failed;

  /// Subtitle of the Unsplash row in the background sheet: the search will start from the group name
  ///
  /// In en, this message translates to:
  /// **'Search \"{name}\"'**
  String background_unsplash_search(String name);

  /// Subtitle of the Color row in group creation: the color a trip gets if nothing is chosen
  ///
  /// In en, this message translates to:
  /// **'Now: sky blue, chosen for trips'**
  String get background_default_travel;

  /// Subtitle of the Color row in group creation: the color a family group gets if nothing is chosen
  ///
  /// In en, this message translates to:
  /// **'Now: sage green, chosen for families'**
  String get background_default_family;

  /// Subtitle of the Color row in group creation: the color a personal group gets if nothing is chosen
  ///
  /// In en, this message translates to:
  /// **'Now: lavender, chosen for personal groups'**
  String get background_default_personal;

  /// Subtitle of the Color row in group creation: the color any other group gets if nothing is chosen
  ///
  /// In en, this message translates to:
  /// **'Now: apricot, chosen for this kind of group'**
  String get background_default_other;

  /// Invite/Join sync flow: sync invite button
  ///
  /// In en, this message translates to:
  /// **'Invite a device'**
  String get sync_invite_button;

  /// Invite/Join sync flow: sync invite button desc
  ///
  /// In en, this message translates to:
  /// **'With the QR code, or over Bluetooth if you’re close'**
  String get sync_invite_button_desc;

  /// Invite/Join sync flow: sync invite button desc wifi
  ///
  /// In en, this message translates to:
  /// **'With the QR code, on the same Wi-Fi'**
  String get sync_invite_button_desc_wifi;

  /// Invite/Join sync flow: sync invite title
  ///
  /// In en, this message translates to:
  /// **'Invite to «{title}»'**
  String sync_invite_title(String title);

  /// Invite/Join sync flow: sync invite other phone
  ///
  /// In en, this message translates to:
  /// **'On the other phone: Settings › Synchronization › Join a group'**
  String get sync_invite_other_phone;

  /// Invite/Join sync flow: sync invite nearby title
  ///
  /// In en, this message translates to:
  /// **'Visible to nearby phones'**
  String get sync_invite_nearby_title;

  /// Invite/Join sync flow: sync invite nearby desc
  ///
  /// In en, this message translates to:
  /// **'Without the same Wi-Fi, they find you over Bluetooth'**
  String get sync_invite_nearby_desc;

  /// Invite/Join sync flow: sync invite nearby syncing
  ///
  /// In en, this message translates to:
  /// **'Syncing with {device}…'**
  String sync_invite_nearby_syncing(String device);

  /// Invite/Join sync flow: sync invite closes
  ///
  /// In en, this message translates to:
  /// **'Closes by itself when the other phone joins'**
  String get sync_invite_closes;

  /// Invite/Join sync flow: sync invite qr off
  ///
  /// In en, this message translates to:
  /// **'For the QR code, turn on “Sync over Wi-Fi” in Sync with others'**
  String get sync_invite_qr_off;

  /// Invite/Join sync flow: sync join button
  ///
  /// In en, this message translates to:
  /// **'Join a group'**
  String get sync_join_button;

  /// Invite/Join sync flow: sync join button desc
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code or pick a nearby phone'**
  String get sync_join_button_desc;

  /// Invite/Join sync flow: sync join scan hint
  ///
  /// In en, this message translates to:
  /// **'Point at the QR code on the other phone'**
  String get sync_join_scan_hint;

  /// Invite/Join sync flow: sync join nearby title
  ///
  /// In en, this message translates to:
  /// **'Or a nearby phone'**
  String get sync_join_nearby_title;

  /// Invite/Join sync flow: sync join searching
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get sync_join_searching;

  /// Invite/Join sync flow: sync join nearby hint
  ///
  /// In en, this message translates to:
  /// **'Phones with “Invite” open show up here'**
  String get sync_join_nearby_hint;

  /// Invite/Join sync flow: sync join peer paired
  ///
  /// In en, this message translates to:
  /// **'Already paired · updates the groups'**
  String get sync_join_peer_paired;

  /// Invite/Join sync flow: sync join action
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get sync_join_action;

  /// Invite/Join sync flow: sync join update
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get sync_join_update;

  /// Invite/Join sync flow: sync join done
  ///
  /// In en, this message translates to:
  /// **'Synced with {device}'**
  String sync_join_done(String device);

  /// Invite/Join sync flow: sync join qr off
  ///
  /// In en, this message translates to:
  /// **'To join with the QR code, turn on “Sync over Wi-Fi”'**
  String get sync_join_qr_off;

  /// Invite/Join sync flow: sync join turn on
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get sync_join_turn_on;

  /// Sync privacy switches: sync privacy section
  ///
  /// In en, this message translates to:
  /// **'How Caravella can sync'**
  String get sync_privacy_section;

  /// Sync privacy switches: sync wifi switch desc
  ///
  /// In en, this message translates to:
  /// **'On the same network, shared groups update by themselves'**
  String get sync_wifi_switch_desc;

  /// Sync privacy switches: sync bt switch desc
  ///
  /// In en, this message translates to:
  /// **'Only while “Invite a device” or “Join a group” is open'**
  String get sync_bt_switch_desc;

  /// Sync privacy switches: sync privacy footer
  ///
  /// In en, this message translates to:
  /// **'With both off, Caravella isn’t visible to other phones and receives nothing. Your phone’s Wi-Fi and Bluetooth don’t change.'**
  String get sync_privacy_footer;

  /// Sync privacy switches: sync group open settings
  ///
  /// In en, this message translates to:
  /// **'Turn on in Settings'**
  String get sync_group_open_settings;

  /// Sync privacy switches: sync bt off title
  ///
  /// In en, this message translates to:
  /// **'Bluetooth sync is off'**
  String get sync_bt_off_title;

  /// Sync privacy switches: sync bt off desc
  ///
  /// In en, this message translates to:
  /// **'Needed when the phones aren’t on the same Wi-Fi network'**
  String get sync_bt_off_desc;

  /// Sync privacy switches: sync bt switch title
  ///
  /// In en, this message translates to:
  /// **'Sync over Bluetooth'**
  String get sync_bt_switch_title;

  /// Sync privacy switches: sync join turn on wifi
  ///
  /// In en, this message translates to:
  /// **'Turn on Wi-Fi sync'**
  String get sync_join_turn_on_wifi;

  /// Paired devices: sync shared with
  ///
  /// In en, this message translates to:
  /// **'Shared with'**
  String get sync_shared_with;

  /// Paired devices: sync device synced now
  ///
  /// In en, this message translates to:
  /// **'Updated just now'**
  String get sync_device_synced_now;

  /// Paired devices: sync device synced ago
  ///
  /// In en, this message translates to:
  /// **'Updated {ago} ago'**
  String sync_device_synced_ago(String ago);

  /// Paired devices: sync device never
  ///
  /// In en, this message translates to:
  /// **'Never updated · paired {date}'**
  String sync_device_never(String date);

  /// Paired devices: sync device failed
  ///
  /// In en, this message translates to:
  /// **'Last exchange didn’t go through'**
  String get sync_device_failed;

  /// Paired devices: sync device tap hint
  ///
  /// In en, this message translates to:
  /// **'Tap a device to update it or take it off the group.'**
  String get sync_device_tap_hint;

  /// Paired devices: sync device last update
  ///
  /// In en, this message translates to:
  /// **'Last update'**
  String get sync_device_last_update;

  /// Paired devices: sync device paired on
  ///
  /// In en, this message translates to:
  /// **'Paired'**
  String get sync_device_paired_on;

  /// Paired devices: sync device groups
  ///
  /// In en, this message translates to:
  /// **'Shared groups'**
  String get sync_device_groups;

  /// Paired devices: sync device never short
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get sync_device_never_short;

  /// Paired devices: sync device update now
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get sync_device_update_now;

  /// Paired devices: sync device update hint
  ///
  /// In en, this message translates to:
  /// **'On the same Wi-Fi. Otherwise open “Join a group” next to the other phone.'**
  String get sync_device_update_hint;

  /// Paired devices: sync device update wifi off
  ///
  /// In en, this message translates to:
  /// **'Turn on “Sync over Wi-Fi” to update from here, or open “Join a group” next to the other phone.'**
  String get sync_device_update_wifi_off;

  /// Paired devices: sync device unreachable
  ///
  /// In en, this message translates to:
  /// **'{device} isn’t on your Wi-Fi network right now'**
  String sync_device_unreachable(String device);

  /// Paired devices: sync device remove from
  ///
  /// In en, this message translates to:
  /// **'Take off «{group}»'**
  String sync_device_remove_from(String group);

  /// Paired devices: sync device remove title
  ///
  /// In en, this message translates to:
  /// **'Take {device} off «{group}»?'**
  String sync_device_remove_title(String device, String group);

  /// Paired devices: sync device remove body
  ///
  /// In en, this message translates to:
  /// **'It won’t receive this group’s changes any more, and you won’t receive its. The expenses it already has stay on its phone.'**
  String get sync_device_remove_body;

  /// Paired devices: sync device remove confirm
  ///
  /// In en, this message translates to:
  /// **'Take off'**
  String get sync_device_remove_confirm;

  /// Paired devices: sync device forget
  ///
  /// In en, this message translates to:
  /// **'Forget this device'**
  String get sync_device_forget;

  /// Paired devices: sync device forget title
  ///
  /// In en, this message translates to:
  /// **'Forget {device}?'**
  String sync_device_forget_title(String device);

  /// Paired devices: sync device forget body
  ///
  /// In en, this message translates to:
  /// **'It’s taken off every shared group. To sync again you’ll have to invite it.'**
  String get sync_device_forget_body;

  /// Paired devices: sync device forget confirm
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get sync_device_forget_confirm;

  /// Paired devices: sync device removed
  ///
  /// In en, this message translates to:
  /// **'{device} taken off the group'**
  String sync_device_removed(String device);

  /// Paired devices: sync device forgotten
  ///
  /// In en, this message translates to:
  /// **'{device} forgotten'**
  String sync_device_forgotten(String device);

  /// Paired devices: sync device forget hint
  ///
  /// In en, this message translates to:
  /// **'Tap a device to update it, or to forget it: that takes it off every group.'**
  String get sync_device_forget_hint;

  /// Paired device sheet: hint under Update now when Bluetooth is available as a fallback
  ///
  /// In en, this message translates to:
  /// **'On the same Wi-Fi, or side by side over Bluetooth.'**
  String get sync_device_update_hint_bt;

  /// Paired device sheet: hint under Update now when Sync over Wi-Fi is off and the update will use Bluetooth
  ///
  /// In en, this message translates to:
  /// **'Sync over Wi-Fi is off: this updates over Bluetooth, with the phones side by side.'**
  String get sync_update_bt_hint;

  /// Update now progress: name of the Wi-Fi step
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get sync_update_step_wifi;

  /// Update now progress: the Wi-Fi step was skipped because Sync over Wi-Fi is off
  ///
  /// In en, this message translates to:
  /// **'Skipped · Sync over Wi-Fi is off'**
  String get sync_update_wifi_skipped_off;

  /// Update now progress: the Wi-Fi step was skipped because the other phone did not answer on this network
  ///
  /// In en, this message translates to:
  /// **'Skipped · not on your network'**
  String get sync_update_wifi_skipped_away;

  /// Update now progress: name of the Bluetooth step
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get sync_update_step_bluetooth;

  /// Update now progress: asks the user to keep the two phones close while searching over Bluetooth
  ///
  /// In en, this message translates to:
  /// **'Keep the phones close'**
  String get sync_update_bt_close;

  /// Update now progress: the other phone was found over Bluetooth and data is being exchanged
  ///
  /// In en, this message translates to:
  /// **'Found · exchanging expenses'**
  String get sync_update_bt_found;

  /// Update now progress: result of the Bluetooth exchange
  ///
  /// In en, this message translates to:
  /// **'Received {received}, sent {sent}'**
  String sync_update_bt_done(int received, int sent);

  /// Update now over Bluetooth: what to do on the other phone, when opened from a group. Arrows separate menu levels
  ///
  /// In en, this message translates to:
  /// **'On {device} open Caravella › {group} › Sync, tap your phone, then Update now'**
  String sync_update_bt_instruction_group(String device, String group);

  /// Update now over Bluetooth: what to do on the other phone, when opened from Settings. Arrows separate menu levels
  ///
  /// In en, this message translates to:
  /// **'On {device} open Caravella › Settings › Synchronization › Sync with others, tap your phone, then Update now'**
  String sync_update_bt_instruction_settings(String device);

  /// Group sync page, Shared with: sync shared empty title
  ///
  /// In en, this message translates to:
  /// **'Shared with no one yet'**
  String get sync_shared_empty_title;

  /// Group sync page, Shared with: sync shared empty body
  ///
  /// In en, this message translates to:
  /// **'Invite the people you split expenses with: you’ll all see the same expenses, each on your own phone.'**
  String get sync_shared_empty_body;

  /// Group sync page, Shared with: sync invite another
  ///
  /// In en, this message translates to:
  /// **'Invite another device'**
  String get sync_invite_another;

  /// Subtitle of the sync entry when the build only has these channels
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get sync_settings_desc_wifi;

  /// Subtitle of the sync entry when the build only has these channels
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi or Bluetooth'**
  String get sync_settings_desc_wifi_bt;

  /// Subtitle of the sync entry when the build only has these channels
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi or Google Drive'**
  String get sync_settings_desc_wifi_drive;

  /// Sync with others subtitle in builds without Bluetooth sync (F-Droid)
  ///
  /// In en, this message translates to:
  /// **'Groups over Wi-Fi'**
  String get sync_multiuser_description_wifi;

  /// Footer under the only (Wi-Fi) privacy switch in builds without Bluetooth sync (F-Droid)
  ///
  /// In en, this message translates to:
  /// **'With it off, Caravella isn’t visible to other phones and receives nothing. Your phone’s Wi-Fi doesn’t change.'**
  String get sync_privacy_footer_wifi;

  /// Settle up: button (tooltip) ticking a suggested payment as paid, in full
  ///
  /// In en, this message translates to:
  /// **'Mark as paid'**
  String get settle_mark_paid;

  /// Settle up: button (tooltip) unticking a payment back to not paid
  ///
  /// In en, this message translates to:
  /// **'Mark as not paid'**
  String get settle_mark_unpaid;

  /// Settle up: under a payment ticked as paid
  ///
  /// In en, this message translates to:
  /// **'Paid · {date}'**
  String settle_paid_on(String date);

  /// Screen reader label of a payment ticked as paid
  ///
  /// In en, this message translates to:
  /// **'{from} paid {to} {amount}'**
  String settlement_paid(String from, String to, String amount);

  /// Balances: under each participant, the total of the expenses they paid
  ///
  /// In en, this message translates to:
  /// **'Paid {amount} in all'**
  String balance_paid_total(String amount);

  /// Group settings: the budget row, and the title of its sheet
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budget;

  /// Group settings: under Budget when the group has none
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get budget_none;

  /// Budget sheet: what the budget is for
  ///
  /// In en, this message translates to:
  /// **'How much you plan to spend. Statistics shows how it’s going.'**
  String get budget_sheet_description;

  /// Budget period: one amount for the whole group
  ///
  /// In en, this message translates to:
  /// **'In total'**
  String get budget_period_total;

  /// Budget period: an amount for each calendar month
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get budget_period_monthly;

  /// Budget period: an amount for each week
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get budget_period_weekly;

  /// Budget period: an amount for each day
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get budget_period_daily;

  /// Budget sheet: label of the amount for a total budget
  ///
  /// In en, this message translates to:
  /// **'Amount for the whole group'**
  String get budget_amount_total;

  /// Budget sheet: label of the amount for a monthly budget
  ///
  /// In en, this message translates to:
  /// **'Amount per month'**
  String get budget_amount_monthly;

  /// Budget sheet: label of the amount for a weekly budget
  ///
  /// In en, this message translates to:
  /// **'Amount per week'**
  String get budget_amount_weekly;

  /// Budget sheet: label of the amount for a daily budget
  ///
  /// In en, this message translates to:
  /// **'Amount per day'**
  String get budget_amount_daily;

  /// Budget sheet: button removing the group's budget
  ///
  /// In en, this message translates to:
  /// **'Remove budget'**
  String get budget_remove;

  /// Budget detail sheet: button opening the budget settings
  ///
  /// In en, this message translates to:
  /// **'Change budget'**
  String get budget_change;

  /// Budget detail: spent today out of today's share
  ///
  /// In en, this message translates to:
  /// **'{spent} spent of {share} planned'**
  String budget_spent_of_share(String spent, String share);

  /// Budget detail: after the amount left in the period
  ///
  /// In en, this message translates to:
  /// **'left'**
  String get budget_left;

  /// Budget detail: after the amount spent over the budget of the period
  ///
  /// In en, this message translates to:
  /// **'over budget'**
  String get budget_over;

  /// Screen reader label of the budget bar
  ///
  /// In en, this message translates to:
  /// **'{spent}% of the budget spent, {elapsed}% of the period gone'**
  String budget_bar_semantics(int spent, int elapsed);

  /// Screen reader label of the budget bar when the period has no marker (a daily budget)
  ///
  /// In en, this message translates to:
  /// **'{spent}% of the budget spent'**
  String budget_bar_semantics_spent(int spent);

  /// Budget detail, total budget on a group without dates
  ///
  /// In en, this message translates to:
  /// **'Set the group’s dates to see how much you can spend each day.'**
  String get budget_set_dates_hint;

  /// Budget detail: next to the title, the budget's amount for the whole group
  ///
  /// In en, this message translates to:
  /// **'{amount} in total'**
  String budget_rate_total(String amount);

  /// Budget detail: next to the title, the monthly amount
  ///
  /// In en, this message translates to:
  /// **'{amount} a month'**
  String budget_rate_monthly(String amount);

  /// Budget detail: next to the title, the weekly amount
  ///
  /// In en, this message translates to:
  /// **'{amount} a week'**
  String budget_rate_weekly(String amount);

  /// Budget detail: next to the title, the daily amount
  ///
  /// In en, this message translates to:
  /// **'{amount} a day'**
  String budget_rate_daily(String amount);

  /// Budget detail: the budget of the period is spent
  ///
  /// In en, this message translates to:
  /// **'The budget has run out'**
  String get budget_run_out;

  /// Budget detail: average spent per day so far in the period
  ///
  /// In en, this message translates to:
  /// **'So far {amount} a day'**
  String budget_so_far_per_day(String amount);

  /// Statistics, budget card: spending in line with the budget so far
  ///
  /// In en, this message translates to:
  /// **'on track'**
  String get budget_on_track;

  /// Statistics, budget card: spending above the budget so far (kept calm on purpose)
  ///
  /// In en, this message translates to:
  /// **'a bit above plan'**
  String get budget_above_plan;

  /// Statistics, budget card: the group has no budget; tapping sets one
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get budget_not_set;

  /// Budget detail: small caps title of the comparison with the previous months
  ///
  /// In en, this message translates to:
  /// **'The months before'**
  String get budget_past_months;

  /// Budget detail: small caps title of the comparison with the previous weeks
  ///
  /// In en, this message translates to:
  /// **'The weeks before'**
  String get budget_past_weeks;

  /// Budget detail: small caps title of the comparison with the previous days
  ///
  /// In en, this message translates to:
  /// **'The days before'**
  String get budget_past_days;

  /// Screen reader label of a past period in the budget comparison
  ///
  /// In en, this message translates to:
  /// **'{period}: {spent} of {budget}'**
  String budget_past_semantics(String period, String spent, String budget);

  /// Budget detail: heading of the card with the daily pace
  ///
  /// In en, this message translates to:
  /// **'To stay within budget'**
  String get budget_stay_within;

  /// Budget detail: under the amount that can be spent each day until the end of the period
  ///
  /// In en, this message translates to:
  /// **'a day from now to the end'**
  String get budget_per_day_to_end;

  /// Budget detail: under the average spent per day so far
  ///
  /// In en, this message translates to:
  /// **'a day so far'**
  String get budget_per_day_so_far;

  /// Budget detail: a forecast, the day the budget runs out if spending goes on at the same pace; date with weekday
  ///
  /// In en, this message translates to:
  /// **'At this pace the budget runs out around {date}'**
  String budget_pace_runs_out(String date);

  /// Budget detail: the same pace stays within the budget until the end of the period
  ///
  /// In en, this message translates to:
  /// **'At this pace the budget lasts to the end'**
  String get budget_pace_lasts;

  /// Budget detail: days left in the period, today included
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{last day} other{{count} days left}}'**
  String budget_days_left(int count);

  /// Budget detail, budget spent: the day the next period starts; date with weekday
  ///
  /// In en, this message translates to:
  /// **'Starts again on {date}'**
  String budget_restarts(String date);

  /// Budget detail, budget spent: how far the next period is
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{tomorrow} other{in {count} days}}'**
  String budget_restarts_in(int count);

  /// Budget detail: spent so far in the period, under the bar
  ///
  /// In en, this message translates to:
  /// **'{amount} spent'**
  String budget_spent(String amount);

  /// Currency sheet: heading of the group's own currency
  ///
  /// In en, this message translates to:
  /// **'Group currency'**
  String get currency_section_group;

  /// Under the group's currency in the currency sheet: what it is used for
  ///
  /// In en, this message translates to:
  /// **'Balances, totals and budget'**
  String get currency_group_hint;

  /// Button to pick another group currency
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get currency_change;

  /// Currency sheet: heading of the second currency expenses can be typed in
  ///
  /// In en, this message translates to:
  /// **'Expenses also in'**
  String get second_currency_section;

  /// Currency sheet: add a second currency
  ///
  /// In en, this message translates to:
  /// **'Add a currency'**
  String get second_currency_add;

  /// Under 'Add a currency'
  ///
  /// In en, this message translates to:
  /// **'For a trip abroad'**
  String get second_currency_add_hint;

  /// Currency sheet, no second currency yet
  ///
  /// In en, this message translates to:
  /// **'Type expenses in the receipt’s currency: the group counts them in {currency}.'**
  String second_currency_empty_hint(String currency);

  /// Under the rate field
  ///
  /// In en, this message translates to:
  /// **'The rate applies to new expenses. You’ll find it on your card statement.'**
  String get second_currency_rate_hint;

  /// Screen reader label of the rate field
  ///
  /// In en, this message translates to:
  /// **'Rate: how many {second} make 1 {group}'**
  String second_currency_rate_label(String group, String second);

  /// Screen reader label of the ✕ removing the second currency
  ///
  /// In en, this message translates to:
  /// **'Remove {currency}'**
  String second_currency_remove(String currency);

  /// Second line under Currency in General settings
  ///
  /// In en, this message translates to:
  /// **'Expenses also in {currency} · {rate}'**
  String second_currency_subtitle(String currency, String rate);

  /// Button closing a sheet
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// Quiet link under the amount: type the amount in this currency
  ///
  /// In en, this message translates to:
  /// **'in {currency}'**
  String entry_in_currency(String currency);

  /// Screen reader label of the link under the amount
  ///
  /// In en, this message translates to:
  /// **'Type the amount in {currency}'**
  String entry_in_currency_label(String currency);

  /// CSV column: the receipt amount of an expense entered in the second currency
  ///
  /// In en, this message translates to:
  /// **'Original amount'**
  String get csv_original_amount;

  /// CSV column: the ISO code of that currency
  ///
  /// In en, this message translates to:
  /// **'Original currency'**
  String get csv_original_currency;

  /// Dialog title when the microphone permission is off
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone?'**
  String get permission_microphone_title;

  /// Dialog text when the microphone permission is off
  ///
  /// In en, this message translates to:
  /// **'Caravella uses the microphone to add expenses by voice. Access is turned off: you can turn it on in your phone’s settings.'**
  String get permission_microphone_message;

  /// Under a name in Balances: what they paid in expenses and what they paid back in Settle up
  ///
  /// In en, this message translates to:
  /// **'Paid {amount} in all · {settled} paid back'**
  String balance_paid_and_settled(String amount, String settled);

  /// Under a name in Balances: what they paid in expenses and what they got back in Settle up
  ///
  /// In en, this message translates to:
  /// **'Paid {amount} in all · {received} received'**
  String balance_paid_and_received(String amount, String received);

  /// Row at the bottom of What's new that opens the full version history on the website
  ///
  /// In en, this message translates to:
  /// **'All versions'**
  String get whats_new_all_versions;

  /// Subtitle of the All versions row: where it opens (the website page is in English only)
  ///
  /// In en, this message translates to:
  /// **'On the Caravella website'**
  String get whats_new_all_versions_desc;

  /// Toast on the first start after an update to a new release ("2.5"), with the What's new action
  ///
  /// In en, this message translates to:
  /// **'Updated to {version}'**
  String whats_new_updated_to(String version);

  /// Screen reader: the dot on the settings button and on the What's new row, news not opened yet
  ///
  /// In en, this message translates to:
  /// **'new features to see'**
  String get whats_new_unread;

  /// Synchronization page: section for groups shared with other people’s phones (Wi-Fi/Bluetooth)
  ///
  /// In en, this message translates to:
  /// **'With other people'**
  String get sync_people_title;

  /// Under the section title
  ///
  /// In en, this message translates to:
  /// **'Groups shared with other people’s phones'**
  String get sync_people_description;

  /// Small heading over the Wi-Fi and Bluetooth switches, inside the people section
  ///
  /// In en, this message translates to:
  /// **'Groups are exchanged over'**
  String get sync_channels_label;

  /// Switch title under "Groups are exchanged over"
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get sync_channel_wifi;

  /// Synchronization page: section for the user’s own devices (Google Drive)
  ///
  /// In en, this message translates to:
  /// **'Your devices'**
  String get sync_own_devices_title;

  /// Title of the sheet picking which group to invite a device to
  ///
  /// In en, this message translates to:
  /// **'Which group?'**
  String get sync_invite_pick_group;

  /// Under the title of the page picking which group to invite a device to
  ///
  /// In en, this message translates to:
  /// **'The device you invite will see this group only.'**
  String get sync_invite_pick_group_desc;

  /// Hint under the people section
  ///
  /// In en, this message translates to:
  /// **'Each group is shared from its own page too: ⋯ › Synchronization.'**
  String get sync_share_from_group_hint;

  /// Group sync page, when both Wi-Fi and Bluetooth sync are off
  ///
  /// In en, this message translates to:
  /// **'To exchange this group you need Wi-Fi or Bluetooth sync.'**
  String get sync_group_channels_off;

  /// Same, in builds without Bluetooth
  ///
  /// In en, this message translates to:
  /// **'To exchange this group you need Wi-Fi sync.'**
  String get sync_group_channels_off_wifi;

  /// Button turning Wi-Fi sync on from the group sync page
  ///
  /// In en, this message translates to:
  /// **'Turn on Wi-Fi sync'**
  String get sync_turn_on_wifi;

  /// Button opening the Synchronization page
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get sync_more_options;

  /// Title of the sheet behind the Groups + button: new group or join one
  ///
  /// In en, this message translates to:
  /// **'Add a group'**
  String get groups_add_title;

  /// Notice in the expense form when a sync brings a newer copy of the expense being edited; from is the other device
  ///
  /// In en, this message translates to:
  /// **'{from} just changed this expense'**
  String expense_changed_elsewhere(String from);

  /// Notice in the expense form when a sync deleted the expense being edited
  ///
  /// In en, this message translates to:
  /// **'{from} deleted this expense. Saving it brings it back.'**
  String expense_deleted_elsewhere(String from);

  /// Button: load the other device's copy into the form (the edits here go)
  ///
  /// In en, this message translates to:
  /// **'Show theirs'**
  String get expense_show_theirs;

  /// Button: dismiss the notice and keep editing this copy
  ///
  /// In en, this message translates to:
  /// **'Keep mine'**
  String get expense_keep_mine;

  /// Button: dismiss the notice about a deleted expense and keep editing (saving restores it)
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get expense_keep_it;

  /// Button: close the expense form
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get expense_close_form;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'Already paired'**
  String get sync_offer_section;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get sync_offer_share;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'Request sent · waiting for them to accept'**
  String get sync_offer_pending;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'Not accepted'**
  String get sync_offer_declined;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'Not found on this Wi-Fi'**
  String get sync_offer_unreachable;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'It has an older Caravella: use the QR code'**
  String get sync_offer_unsupported;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'It no longer knows this phone: use the QR code'**
  String get sync_offer_refused;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'The other phone gets a request and chooses whether to accept. You need to be on the same Wi-Fi.'**
  String get sync_offer_hint;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'A new phone'**
  String get sync_offer_new_phone;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'{from} wants to share “{title}”'**
  String sync_offer_received(String from, String title);

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get groups_offer_waiting;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'{from} wants to share it'**
  String groups_offer_from(String from);

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get groups_offer_accept;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get groups_offer_decline;

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach {from}: are you on the same Wi-Fi?'**
  String groups_offer_accept_failed(String from);

  /// #808: sharing another group with a paired device
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get groups_offer_view;

  /// Synchronization page: subtitle of the Invite a device row
  ///
  /// In en, this message translates to:
  /// **'Pick the group, then a QR code or a phone you already sync with'**
  String get sync_invite_row_desc;

  /// Group sync page, first card when Wi-Fi and Bluetooth sync are both off
  ///
  /// In en, this message translates to:
  /// **'The same expenses on every phone'**
  String get sync_share_card_title;

  /// Group sync page, first card when Wi-Fi and Bluetooth sync are both off
  ///
  /// In en, this message translates to:
  /// **'The people with you add expenses from their own phone and you all see them. Just be on the same Wi-Fi, no account needed.'**
  String get sync_group_share_card_body;

  /// Toast said once when a sync problem appears (Home shows nothing else); Fix opens Synchronization
  ///
  /// In en, this message translates to:
  /// **'“{group}” didn’t sync with {device}'**
  String sync_problem_toast_group(String group, String device);

  /// Toast said once when a sync problem appears (Home shows nothing else); Fix opens Synchronization
  ///
  /// In en, this message translates to:
  /// **'Sync with {device} didn’t go through'**
  String sync_problem_toast_device(String device);

  /// Toast said once when a sync problem appears (Home shows nothing else); Fix opens Synchronization
  ///
  /// In en, this message translates to:
  /// **'Google Drive isn’t answering'**
  String get sync_problem_toast_cloud;

  /// Toast said once when a sync problem appears (Home shows nothing else); Fix opens Synchronization
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get sync_problem_fix;

  /// Toast after pulling Home down to sync (2.6)
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get sync_pull_done;

  /// Toast after pulling Home down to sync (2.6)
  ///
  /// In en, this message translates to:
  /// **'No phone found on this Wi-Fi'**
  String get sync_pull_nobody;

  /// Toast after pulling Home down to sync (2.6)
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 thing to fix in sync} other{{count} things to fix in sync}}'**
  String sync_pull_to_fix(int count);

  /// Shown after an attachment's type and size when the file is on another phone of the shared group, not this one; name is that phone's user
  ///
  /// In en, this message translates to:
  /// **'on {name}\'s phone'**
  String attachment_on_phone(String name);

  /// Shown after an attachment's type and size when the file is on another phone whose user is unknown
  ///
  /// In en, this message translates to:
  /// **'on another phone'**
  String get attachment_on_other_phone;

  /// Shown after "Video" for a video attachment that stays on another phone (videos are not sent between phones); name is that phone's user
  ///
  /// In en, this message translates to:
  /// **'stays on {name}\'s phone'**
  String attachment_stays_on_phone(String name);

  /// Toast when tapping an attachment or group photo that is still on another phone
  ///
  /// In en, this message translates to:
  /// **'It arrives the next time your phones sync.'**
  String get attachment_arrives_later;

  /// Toast when tapping a video attachment that is on another phone: videos are not sent between phones
  ///
  /// In en, this message translates to:
  /// **'Videos stay on the phone they were added on.'**
  String get attachment_video_stays;

  /// Edit group, background row: the group photo is on another phone, not this one; name is that phone's user
  ///
  /// In en, this message translates to:
  /// **'Photo on {name}\'s phone'**
  String background_on_phone(String name);

  /// Edit group, background row: the group photo is on another phone whose user is unknown
  ///
  /// In en, this message translates to:
  /// **'Photo on another phone'**
  String get background_on_other_phone;

  /// Attachment row: the file is being received from another phone or Google Drive right now, after its type and size
  ///
  /// In en, this message translates to:
  /// **'arriving…'**
  String get attachment_arriving;

  /// Toast when tapping an attachment that is being received right now
  ///
  /// In en, this message translates to:
  /// **'It’s on its way: it shows here in a moment.'**
  String get attachment_arriving_toast;

  /// Edit group, background row subtitle: the group photo is being received from another phone or Google Drive right now
  ///
  /// In en, this message translates to:
  /// **'Arriving…'**
  String get background_arriving;

  /// Balances › Settle up: last row, and title of the sheet that records a payment between two people (not an expense)
  ///
  /// In en, this message translates to:
  /// **'Record a payment'**
  String get record_payment;

  /// Record a payment sheet: label of the participant who gives the money
  ///
  /// In en, this message translates to:
  /// **'Who gives'**
  String get payment_from;

  /// Record a payment sheet: label of the participant who receives the money
  ///
  /// In en, this message translates to:
  /// **'To whom'**
  String get payment_to;

  /// Record a payment sheet: label of the amount
  ///
  /// In en, this message translates to:
  /// **'How much'**
  String get payment_amount;

  /// Record a payment sheet: label of the payment date
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get payment_date;

  /// Record a payment sheet: explains the payment only moves the two people’s balances
  ///
  /// In en, this message translates to:
  /// **'It’s not an expense: it only changes what {from} and {to} owe or get back.'**
  String payment_not_expense(String from, String to);

  /// Expense form: row saying the expense is split equally among all the group's people (tap to choose)
  ///
  /// In en, this message translates to:
  /// **'Split among everyone'**
  String get split_everyone;

  /// Expense form: row saying the expense is only for these people; names is one to three names
  ///
  /// In en, this message translates to:
  /// **'For {names}'**
  String split_for(String names);

  /// Expense list: after payer and category, the people the expense is only for
  ///
  /// In en, this message translates to:
  /// **'for {names}'**
  String split_for_lower(String names);

  /// Expense form: row saying the expense is split among only count people (four or more)
  ///
  /// In en, this message translates to:
  /// **'Split among {count}'**
  String split_among_count(int count);

  /// Joins the last two names of a list: "Luca and Marco", "Luca, Marco and Sara"
  ///
  /// In en, this message translates to:
  /// **'{first} and {last}'**
  String split_names_and(String first, String last);

  /// Title of the sheet choosing who an expense is split among
  ///
  /// In en, this message translates to:
  /// **'For whom'**
  String get split_title;

  /// Split sheet: the row that selects everyone
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get split_all;

  /// Expense form, next to For whom when it is for one person: their share, e.g. 12.00 € for Luca
  ///
  /// In en, this message translates to:
  /// **'{amount} for {name}'**
  String split_share_one(String amount, String name);

  /// Shared balances summary footer when some expenses are split among only some people, so there is no single share per person
  ///
  /// In en, this message translates to:
  /// **'Total {total}'**
  String balances_share_footer_total(String total);

  /// CSV/Markdown export column: who each expense is split among (only when some expense is for only some people)
  ///
  /// In en, this message translates to:
  /// **'Split among'**
  String get csv_split_among;

  /// Groups + menu: import a group from another app's file
  ///
  /// In en, this message translates to:
  /// **'Import from…'**
  String get import_from;

  /// Title of the sheet choosing where to import a group from
  ///
  /// In en, this message translates to:
  /// **'Import from'**
  String get import_sources_title;

  /// Import sources: Splitwise row subtitle
  ///
  /// In en, this message translates to:
  /// **'A group exported as a spreadsheet'**
  String get import_splitwise_subtitle;

  /// Import sources: generic CSV row
  ///
  /// In en, this message translates to:
  /// **'CSV file'**
  String get import_csv;

  /// Import sources: CSV row subtitle
  ///
  /// In en, this message translates to:
  /// **'From a spreadsheet or another app'**
  String get import_csv_subtitle;

  /// Title of the import preview for a Splitwise file
  ///
  /// In en, this message translates to:
  /// **'Import from Splitwise'**
  String get import_splitwise_title;

  /// Title of the CSV import pages
  ///
  /// In en, this message translates to:
  /// **'Import from CSV file'**
  String get import_csv_title;

  /// CSV import intro page: what a file looks like
  ///
  /// In en, this message translates to:
  /// **'A header line, then one expense per line. The columns are recognized by their name and can be changed afterwards.'**
  String get import_csv_intro;

  /// CSV import intro: section listing the columns
  ///
  /// In en, this message translates to:
  /// **'The columns'**
  String get import_columns_title;

  /// CSV import intro: tag of a column the file must have
  ///
  /// In en, this message translates to:
  /// **'needed'**
  String get import_column_needed;

  /// CSV import intro: tag of a column the file may have
  ///
  /// In en, this message translates to:
  /// **'optional'**
  String get import_column_optional;

  /// CSV import intro: section with the example file
  ///
  /// In en, this message translates to:
  /// **'An example'**
  String get import_example_title;

  /// CSV import intro: Caravella's own export imports too; menu is the Share and export label
  ///
  /// In en, this message translates to:
  /// **'A CSV exported from Caravella works as it is ({menu} › CSV).'**
  String import_own_export(String menu);

  /// CSV import intro: button that opens the file picker
  ///
  /// In en, this message translates to:
  /// **'Choose the file'**
  String get import_choose_file;

  /// CSV import intro: saves the example CSV in a folder
  ///
  /// In en, this message translates to:
  /// **'Download the example'**
  String get import_download_example;

  /// Example CSV: an expense description
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get import_example_groceries;

  /// Example CSV: an expense description
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get import_example_fuel;

  /// Example CSV: an expense description
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get import_example_dinner;

  /// Example CSV: a category
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get import_example_food;

  /// Example CSV: a category
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get import_example_travel;

  /// Toast when the chosen file isn't a Splitwise export
  ///
  /// In en, this message translates to:
  /// **'This isn’t a Splitwise export. In Splitwise: the group › Settings › Export as spreadsheet'**
  String get import_not_splitwise;

  /// Toast when the chosen file has no rows
  ///
  /// In en, this message translates to:
  /// **'This file can’t be read as a CSV'**
  String get import_unreadable;

  /// CSV import: file line under its name
  ///
  /// In en, this message translates to:
  /// **'{rows} rows · separator «{separator}»'**
  String import_file_info(int rows, String separator);

  /// CSV import: section of the field → column choices
  ///
  /// In en, this message translates to:
  /// **'What each column holds'**
  String get import_columns_label;

  /// CSV import: no column for this field
  ///
  /// In en, this message translates to:
  /// **'— none'**
  String get import_column_none;

  /// CSV import: preview of the first rows
  ///
  /// In en, this message translates to:
  /// **'First rows'**
  String get import_first_rows;

  /// CSV import without a paid-by column: the person who paid every expense
  ///
  /// In en, this message translates to:
  /// **'Who paid everything'**
  String get import_payer;

  /// CSV import: hint while required columns are missing
  ///
  /// In en, this message translates to:
  /// **'Choose at least date, description and amount'**
  String get import_needs_columns;

  /// CSV import: go to the preview
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get import_next;

  /// CSV import: the column saying who each expense is for
  ///
  /// In en, this message translates to:
  /// **'Split among'**
  String get import_split_column;

  /// Import preview: label under the number of people
  ///
  /// In en, this message translates to:
  /// **'people'**
  String get import_stat_people;

  /// Import preview: label under the number of expenses
  ///
  /// In en, this message translates to:
  /// **'expenses'**
  String get import_stat_expenses;

  /// Import preview: label under the number of repayments
  ///
  /// In en, this message translates to:
  /// **'repayments'**
  String get import_stat_payments;

  /// Import preview: label under the total
  ///
  /// In en, this message translates to:
  /// **'total'**
  String get import_stat_total;

  /// Import preview warning
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {{count} expense in another currency left out: the file doesn’t convert it.} other {{count} expenses in other currencies left out: the file doesn’t convert them.}}'**
  String import_warn_currency(int count);

  /// Import preview warning
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {{count} expense paid by more than one person: total and balances are right, how much each one paid is an estimate.} other {{count} expenses paid by more than one person: total and balances are right, how much each one paid is an estimate.}}'**
  String import_warn_several(int count);

  /// Import preview warning
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {{count} row without a date or an amount left out.} other {{count} rows without a date or an amount left out.}}'**
  String import_warn_skipped(int count);

  /// CSV import preview: no split column
  ///
  /// In en, this message translates to:
  /// **'Each expense is split among everyone: change “For whom” in the expense if needed.'**
  String get import_warn_everyone;

  /// Import preview: creates the group
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get import_create;

  /// Category of imported expenses without one
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get import_other_category;

  /// Import preview when nothing can be imported
  ///
  /// In en, this message translates to:
  /// **'No expense found in this file'**
  String get import_nothing;

  /// Home-screen widget, the faint word before what was spent today, in the line under the group's total (Today 140,50 €; Today — when nothing)
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get widget_today_caption;

  /// Widget setup sheet title
  ///
  /// In en, this message translates to:
  /// **'Widget'**
  String get widget_config_title;

  /// Widget setup sheet: label above the list of groups
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get widget_config_group;

  /// Widget setup sheet: label of the background opacity slider
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get widget_config_background;

  /// Widget setup sheet: left end of the background slider
  ///
  /// In en, this message translates to:
  /// **'Transparent'**
  String get widget_config_transparent;

  /// Widget setup sheet: right end of the background slider
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get widget_config_solid;

  /// Widget setup sheet: saves and closes
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get widget_config_done;

  /// Widget setup sheet when there is no active group
  ///
  /// In en, this message translates to:
  /// **'No active group yet: create one in the app'**
  String get widget_config_empty;

  /// Widget setup sheet: screen reader label of the live preview
  ///
  /// In en, this message translates to:
  /// **'Widget preview'**
  String get widget_config_preview;

  /// Toast on an attachment from a phone before 2.6 that is not on this one
  ///
  /// In en, this message translates to:
  /// **'It’s on the phone that added it: it arrives once that phone updates Caravella.'**
  String get attachment_needs_update;

  /// Expense page, who added/edited it: authorship_you
  ///
  /// In en, this message translates to:
  /// **'you'**
  String get authorship_you;

  /// Expense page, who added/edited it: authorship_this_phone
  ///
  /// In en, this message translates to:
  /// **'on this phone'**
  String get authorship_this_phone;

  /// Expense page, who added/edited it: authorship_on_phone
  ///
  /// In en, this message translates to:
  /// **'on the phone {device}'**
  String authorship_on_phone(String device);

  /// Expense Details card: the pill adding an attachment, next to Place and Note
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get attachment_short;

  /// Balances, a group with one person: under their name, the amount on the right is what they paid in all
  ///
  /// In en, this message translates to:
  /// **'In all'**
  String get balance_alone_paid;

  /// Balances, a group with one person: under the card
  ///
  /// In en, this message translates to:
  /// **'You’re the only one in this group: add someone to split the expenses.'**
  String get balances_alone_hint;

  /// Payment sheet opened from Settle up: shares a reminder to the person who pays
  ///
  /// In en, this message translates to:
  /// **'Remind {name}'**
  String remind_person(String name);

  /// Tooltip: copy the IBAN or phone number
  ///
  /// In en, this message translates to:
  /// **'Copy {what}'**
  String settle_pay_copy(String what);

  /// Toast after copying
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get settle_pay_copied;

  /// How a person gets paid (#876)
  ///
  /// In en, this message translates to:
  /// **'How does {name} get paid?'**
  String payouts_title(String name);

  /// Payment sheet from Settle up: the box with how the receiver gets paid (#876)
  ///
  /// In en, this message translates to:
  /// **'How to pay {name}'**
  String payouts_box_title(String name);

  /// Button: open PayPal or Revolut with the payment
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get payouts_open;

  /// Button: add how a person gets paid
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get payouts_add_short;

  /// Button under the ways a person gets paid
  ///
  /// In en, this message translates to:
  /// **'Add another way'**
  String get payouts_add_another;

  /// Under How does Anna get paid?: the services
  ///
  /// In en, this message translates to:
  /// **'IBAN, PayPal, Revolut or Satispay'**
  String get payouts_services;

  /// In the ways sheet
  ///
  /// In en, this message translates to:
  /// **'Everyone in the group sees them. Caravella never moves money.'**
  String get payouts_sheet_hint;

  /// PayPal field hint
  ///
  /// In en, this message translates to:
  /// **'Name or paypal.me link'**
  String get payouts_hint_paypal;

  /// Revolut field hint
  ///
  /// In en, this message translates to:
  /// **'@tag or revolut.me link'**
  String get payouts_hint_revolut;

  /// Satispay field hint
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get payouts_hint_satispay;

  /// IBAN field hint
  ///
  /// In en, this message translates to:
  /// **'With or without spaces'**
  String get payouts_hint_iban;

  /// A way that cannot be read
  ///
  /// In en, this message translates to:
  /// **'This doesn’t look right'**
  String get payouts_invalid;

  /// Tooltip: clear one way
  ///
  /// In en, this message translates to:
  /// **'Remove {service}'**
  String payouts_remove(String service);

  /// Expense form: title of the sheet choosing what to add
  ///
  /// In en, this message translates to:
  /// **'What are you adding?'**
  String get kind_sheet_title;

  /// Expense form: tooltip/label of the title that opens the kind sheet
  ///
  /// In en, this message translates to:
  /// **'Change what you are adding'**
  String get kind_change;

  /// Kind sheet: an expense
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get kind_expense;

  /// Kind sheet: what an expense is
  ///
  /// In en, this message translates to:
  /// **'Someone paid for the group'**
  String get kind_expense_hint;

  /// Kind sheet and expense list: money that came back to the group (#877)
  ///
  /// In en, this message translates to:
  /// **'Money in'**
  String get kind_income;

  /// Kind sheet: what money in is
  ///
  /// In en, this message translates to:
  /// **'Money back: a deposit, a refund, a cashback'**
  String get kind_income_hint;

  /// Expense form title for new money in
  ///
  /// In en, this message translates to:
  /// **'New money in'**
  String get new_income;

  /// Expense form title editing money in
  ///
  /// In en, this message translates to:
  /// **'Edit money in'**
  String get edit_income;

  /// Expense form label for money in: who received it (instead of Paid by)
  ///
  /// In en, this message translates to:
  /// **'Received by'**
  String get received_by;

  /// Expense form, money in: what it does to the balances
  ///
  /// In en, this message translates to:
  /// **'{name} holds it: in Balances they owe {amount} to the others.'**
  String income_effect(String name, String amount);

  /// Group statistics, when there is money in: spending minus money back
  ///
  /// In en, this message translates to:
  /// **'{spent} of expenses − {back} back'**
  String spent_net_detail(String spent, String back);

  /// Quick-add sheet button saving money in (#877)
  ///
  /// In en, this message translates to:
  /// **'Add money in'**
  String get add_income_button;

  /// Import preview warning: rows with a negative amount become money in (#877)
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {{count} row comes in as money in (a refund, a deposit back).} other {{count} rows come in as money in (refunds, deposits back).}}'**
  String import_warn_income(int count);

  /// Export sheet: what the PDF format is for
  ///
  /// In en, this message translates to:
  /// **'Report to read and print'**
  String get export_pdf_description;

  /// Title of the PDF report options sheet (#870)
  ///
  /// In en, this message translates to:
  /// **'PDF report'**
  String get pdf_report_title;

  /// PDF report period: the whole group
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get pdf_period_all;

  /// PDF report period: one calendar month
  ///
  /// In en, this message translates to:
  /// **'One month'**
  String get pdf_period_month;

  /// PDF report period: a date range picked by the user
  ///
  /// In en, this message translates to:
  /// **'Dates…'**
  String get pdf_period_dates;

  /// PDF report sheet: what the chosen period holds
  ///
  /// In en, this message translates to:
  /// **'{expenses, plural, one{1 expense} other{{expenses} expenses}} · {total}'**
  String pdf_period_summary(int expenses, String total);

  /// PDF report sheet: nothing in the chosen period
  ///
  /// In en, this message translates to:
  /// **'No expenses in this period'**
  String get pdf_period_empty;

  /// PDF report option: include the receipts and photos
  ///
  /// In en, this message translates to:
  /// **'Receipts and photos'**
  String get pdf_attachments;

  /// Under the receipts option: where they go and the estimated file size
  ///
  /// In en, this message translates to:
  /// **'At the end, small · a heavier file (about {size})'**
  String pdf_attachments_hint(String size);

  /// PDF report: total of the period's expenses
  ///
  /// In en, this message translates to:
  /// **'Total spent'**
  String get pdf_total_spent;

  /// PDF report: money that came back in the period (#877), next to the total spent
  ///
  /// In en, this message translates to:
  /// **'Money in'**
  String get pdf_money_in;

  /// PDF report: heading of the map of the expenses' places (#870)
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get pdf_where;

  /// PDF report sheet: switch to add the map of the expenses
  ///
  /// In en, this message translates to:
  /// **'Map of the expenses'**
  String get pdf_map;

  /// Under the map switch: how many expenses have a place, and where the map comes from
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 expense with a place} other{{count} expenses with a place}} · the map comes from OpenStreetMap'**
  String pdf_map_hint(int count);

  /// Toast: the map could not be downloaded, the PDF was made without it
  ///
  /// In en, this message translates to:
  /// **'No connection: the PDF was made without the map'**
  String get pdf_map_unavailable;

  /// PDF report: expenses heading and count label
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get pdf_expenses;

  /// PDF report: payments made in Settle up
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get pdf_payments;

  /// PDF report: heading of the per-person table
  ///
  /// In en, this message translates to:
  /// **'Per person'**
  String get pdf_by_person;

  /// PDF report table column
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get pdf_person;

  /// PDF report table column: what the person paid
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get pdf_paid;

  /// PDF report table column: the person's share
  ///
  /// In en, this message translates to:
  /// **'Their share'**
  String get pdf_share;

  /// PDF report table column: what the person gets back or owes
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get pdf_balance;

  /// PDF report: nobody owes anything
  ///
  /// In en, this message translates to:
  /// **'Everyone is even'**
  String get pdf_all_even;

  /// PDF report table column: the expense's name
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get pdf_description;

  /// PDF report table column: who paid the expense
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get pdf_paid_by;

  /// PDF report: under an expense split among only some people
  ///
  /// In en, this message translates to:
  /// **'for {names}'**
  String pdf_for_whom(String names);

  /// PDF report header: how many people
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 person} other{{count} people}}'**
  String pdf_people(int count);

  /// PDF report: an attachment not downloaded to this phone
  ///
  /// In en, this message translates to:
  /// **'{name} · not on this phone'**
  String pdf_attachment_missing(String name);

  /// PDF report: an attached file listed by name only (a PDF)
  ///
  /// In en, this message translates to:
  /// **'{name} · not included'**
  String pdf_attachment_listed(String name);

  /// PDF report footer, with the date it was made
  ///
  /// In en, this message translates to:
  /// **'Made with Caravella · {date}'**
  String pdf_footer(String date);

  /// Toast when the PDF couldn't be made or saved
  ///
  /// In en, this message translates to:
  /// **'Couldn’t create the PDF'**
  String get pdf_error;

  /// Appearance: the app's font (#874)
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get settings_font;

  /// Font choice: Montserrat, Caravella's own
  ///
  /// In en, this message translates to:
  /// **'Caravella'**
  String get settings_font_caravella;

  /// Font choice: Atkinson Hyperlegible, easiest to read
  ///
  /// In en, this message translates to:
  /// **'Readable'**
  String get settings_font_readable;

  /// Font choice: the phone's own font
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settings_font_system;

  /// Expense form, For whom: equal shares (first of four segments, keep it short)
  ///
  /// In en, this message translates to:
  /// **'Equally'**
  String get split_mode_equal;

  /// Expense form, For whom: so many shares each (segment, keep it short)
  ///
  /// In en, this message translates to:
  /// **'Shares'**
  String get split_mode_shares;

  /// Expense form, For whom: an exact amount each (segment, keep it short)
  ///
  /// In en, this message translates to:
  /// **'Amounts'**
  String get split_mode_amounts;

  /// Expense form: the row of an expense split in shares
  ///
  /// In en, this message translates to:
  /// **'Split by shares'**
  String get split_by_shares;

  /// Expense form: the row of an expense split in percentages
  ///
  /// In en, this message translates to:
  /// **'Split by percent'**
  String get split_by_percent;

  /// Expense form: the row of an expense split in exact amounts
  ///
  /// In en, this message translates to:
  /// **'Split by amounts'**
  String get split_by_amounts;

  /// After who paid, in the expense list: Anna · Food · by shares
  ///
  /// In en, this message translates to:
  /// **'by shares'**
  String get split_by_shares_lower;

  /// After who paid, in the expense list: Anna · Food · by percent
  ///
  /// In en, this message translates to:
  /// **'by percent'**
  String get split_by_percent_lower;

  /// After who paid, in the expense list: Anna · Food · by amounts
  ///
  /// In en, this message translates to:
  /// **'by amounts'**
  String get split_by_amounts_lower;

  /// Expense form, For whom with shares: how many in all (may be 4.5) and what one is worth
  ///
  /// In en, this message translates to:
  /// **'{count} shares · {amount} each'**
  String split_shares_each(String count, String amount);

  /// Expense form, For whom with percent or amounts: what the fields are
  ///
  /// In en, this message translates to:
  /// **'What each one owes'**
  String get split_each_part;

  /// Screen reader label of the field with a person’s amount or percent
  ///
  /// In en, this message translates to:
  /// **'{name}’s part'**
  String split_part_of(String name);

  /// Under the parts of an expense: what is left to give out (10.00 € or 15%)
  ///
  /// In en, this message translates to:
  /// **'{amount} missing'**
  String split_missing(String amount);

  /// Under the parts of an expense: they add up to more than it (10.00 € or 15%)
  ///
  /// In en, this message translates to:
  /// **'{amount} too much'**
  String split_too_much(String amount);

  /// Button beside what is missing: fills in this person’s part
  ///
  /// In en, this message translates to:
  /// **'Give the rest to {name}'**
  String split_give_rest(String name);

  /// Under the parts of an expense: they add up
  ///
  /// In en, this message translates to:
  /// **'{sum} of {total}'**
  String split_total_ok(String sum, String total);

  /// Tooltip of the minus button
  ///
  /// In en, this message translates to:
  /// **'Fewer shares for {name}'**
  String split_less(String name);

  /// Tooltip of the plus button
  ///
  /// In en, this message translates to:
  /// **'More shares for {name}'**
  String split_more(String name);

  /// Expense form, after the people who may have paid: more than one did
  ///
  /// In en, this message translates to:
  /// **'Several people'**
  String get payers_several;

  /// Expense form, while several payers are picked: back to one
  ///
  /// In en, this message translates to:
  /// **'One person'**
  String get payers_one;

  /// Under a payer whose amount wasn’t typed: it is what the others left
  ///
  /// In en, this message translates to:
  /// **'The rest, by itself'**
  String get payers_rest;

  /// Why a person can’t be removed from the group: a part of their own in unequal splits, or paid some of an expense
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Has a part in 1 expense, so can’t be deleted} other{Has a part in {count} expenses, so can’t be deleted}}'**
  String cannot_delete_participant_split(int count);

  /// Group settings: row and page with how new expenses start split (#878)
  ///
  /// In en, this message translates to:
  /// **'Expense split'**
  String get split_default_title;

  /// Under the default split's options
  ///
  /// In en, this message translates to:
  /// **'New expenses start like this. Those already there don’t change, and in each expense you can choose differently.'**
  String get split_default_hint;

  /// Toast on leaving the page with percentages that don't make 100
  ///
  /// In en, this message translates to:
  /// **'Not saved: the percentages don’t add up to 100'**
  String get split_default_not_saved;

  /// Under a person with no part in the group's default split
  ///
  /// In en, this message translates to:
  /// **'Not in new expenses'**
  String get split_default_left_out;

  /// In the expense list, after payer and category, when the group usually splits in unequal parts and this expense is equal
  ///
  /// In en, this message translates to:
  /// **'equally'**
  String get split_equal_lower;

  /// Expense form: dashed pill that makes the expense repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat_pill;

  /// Expense form row: the expense repeats; also said after a repeating expense in the list
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get repeat_title;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get repeat_never;

  /// Segment after 'Repeats': every week
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get repeat_week;

  /// Segment after 'Repeats': every month
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get repeat_month;

  /// Segment after 'Repeats': every year
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get repeat_year;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get repeat_every_week;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get repeat_every_month;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get repeat_every_year;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Every week, on {day}'**
  String repeat_every_week_on(String day);

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Every month, on day {day}'**
  String repeat_every_month_on(int day);

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Every year, on {date}'**
  String repeat_every_year_on(String date);

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'next: {date}'**
  String repeat_next(String date);

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Until'**
  String get repeat_until;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'until {date}'**
  String repeat_until_day(String date);

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'No end'**
  String get repeat_no_end;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'no more to add'**
  String get repeat_none_next;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Doesn’t repeat any more'**
  String get repeat_never_title;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'No more will be added. Those already in the list stay.'**
  String get repeat_stopped_hint;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'What do you want to change?'**
  String get repeat_change_title;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Only this one'**
  String get repeat_only_this;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'This and the next ones'**
  String get repeat_this_and_next;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'The next ones stay as they were'**
  String get repeat_next_stay;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'The next ones stay at {amount}'**
  String repeat_next_stay_amount(String amount);

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'The next ones change too. Those already added stay as they are'**
  String get repeat_next_change;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'{amount} from {date}. Those already added stay as they are'**
  String repeat_next_change_amount(String amount, String date);

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Repeating expenses'**
  String get repeat_page_title;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'They are added by themselves when you open the app.'**
  String get repeat_page_hint;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None active} other{{count} active}}'**
  String repeat_active_count(int count);

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get repeat_ended;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'ended {date}'**
  String repeat_ended_on(String date);

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 repeating expense added} other{{count} repeating expenses added}}'**
  String repeat_added(int count);

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get repeat_stop;

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Stop “{name}”?'**
  String repeat_stop_title(String name);

  /// Expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'Is in an expense that repeats, so can’t be deleted'**
  String get cannot_delete_participant_repeat;

  /// Toast after archiving a group with expenses that repeat (#602)
  ///
  /// In en, this message translates to:
  /// **'“{title}” archived. Its repeating expenses stop'**
  String group_archived_repeat_toast(String title);

  /// Title of the sheet with the expense date and how it repeats
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get when_title;

  /// Under the date of an expense that does not repeat
  ///
  /// In en, this message translates to:
  /// **'Doesn’t repeat'**
  String get repeat_off;

  /// Beside a person the expense is not split with
  ///
  /// In en, this message translates to:
  /// **'Not included'**
  String get split_left_out;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'it', 'pt', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'it':
      return AppLocalizationsIt();
    case 'pt':
      return AppLocalizationsPt();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

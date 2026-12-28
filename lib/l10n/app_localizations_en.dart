// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get weeklyChartBadge => 'W';

  @override
  String get monthlyChartBadge => 'M';

  @override
  String get weeklyExpensesChart => 'Weekly expenses';

  @override
  String get monthlyExpensesChart => 'Monthly expenses';

  @override
  String get dateRangeExpensesChart => 'Date range expenses';

  @override
  String get settings_flag_secure_desc => 'Block screenshots and recording';

  @override
  String get settings_flag_secure_title => 'Secure screen';

  @override
  String get settings_app_functions_title => 'AI agent access';

  @override
  String get settings_app_functions_desc =>
      'Use Gemini and other AI assistants';

  @override
  String get select_currency => 'Currency';

  @override
  String days_count(int count) {
    return '$count days';
  }

  @override
  String get weekday_mon => 'M';

  @override
  String get weekday_tue => 'T';

  @override
  String get weekday_wed => 'W';

  @override
  String get weekday_thu => 'T';

  @override
  String get weekday_fri => 'F';

  @override
  String get weekday_sat => 'S';

  @override
  String get weekday_sun => 'S';

  @override
  String get month_january => 'January';

  @override
  String get month_february => 'February';

  @override
  String get month_march => 'March';

  @override
  String get month_april => 'April';

  @override
  String get month_may => 'May';

  @override
  String get month_june => 'June';

  @override
  String get month_july => 'July';

  @override
  String get month_august => 'August';

  @override
  String get month_september => 'September';

  @override
  String get month_october => 'October';

  @override
  String get month_november => 'November';

  @override
  String get month_december => 'December';

  @override
  String get in_group_prefix => 'in';

  @override
  String get group_total => 'Total';

  @override
  String get markdown_save_error => 'Couldn’t save the Markdown file';

  @override
  String get share_label => 'Share';

  @override
  String get export_share => 'Share and export';

  @override
  String get export_options => 'Export expenses';

  @override
  String get welcome_v3_title => 'Organize.\nShare.\nSettle.\n ';

  @override
  String get good_morning => 'Good morning';

  @override
  String get good_afternoon => 'Good afternoon';

  @override
  String get good_evening => 'Good evening';

  @override
  String get see_all => 'See all';

  @override
  String get view_all_groups => 'View all groups';

  @override
  String get no_active_groups => 'No active groups';

  @override
  String get create_first_group => 'Create a group';

  @override
  String get new_expense_group => 'New';

  @override
  String get new_expense => 'New expense';

  @override
  String get image => 'Photo';

  @override
  String get change_image => 'Change photo';

  @override
  String get from_gallery => 'From gallery';

  @override
  String get from_camera => 'From camera';

  @override
  String get color => 'Color';

  @override
  String get background => 'Background';

  @override
  String get participants_description => 'People sharing costs';

  @override
  String get categories_description => 'Group expenses by type';

  @override
  String get dates_description => 'Start and end, optional';

  @override
  String get select_period => 'Period';

  @override
  String get suggested_duration => 'Suggested duration';

  @override
  String get confirm => 'Confirm';

  @override
  String get clear => 'Remove';

  @override
  String get background_color_selected => 'Color selected';

  @override
  String get background_tap_to_replace => 'Tap to replace';

  @override
  String get background_tap_to_change => 'Tap to change';

  @override
  String get background_select_image_or_color => 'Choose a photo or a color';

  @override
  String get background_random_color => 'Random color';

  @override
  String get background_remove => 'Remove background';

  @override
  String get crop_image_title => 'Crop the photo';

  @override
  String get crop_confirm => 'Confirm';

  @override
  String get saving => 'Saving…';

  @override
  String get expenses => 'Expenses';

  @override
  String get participants => 'Participants';

  @override
  String participant_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count participants',
      one: '$count participant',
    );
    return '$_temp0';
  }

  @override
  String get participants_label => 'Participants';

  @override
  String get last_7_days => 'Last 7 days';

  @override
  String get today => 'Today';

  @override
  String get this_month => 'This month';

  @override
  String get recent_expenses => 'Recent expenses';

  @override
  String get license_link => 'License';

  @override
  String get add_trip => 'Add a group';

  @override
  String get group => 'Group';

  @override
  String get create => 'Create';

  @override
  String get group_name => 'Name';

  @override
  String get enter_title => 'Enter a name';

  @override
  String get group_name_required => 'The group needs a name';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get add_expense => 'New expense';

  @override
  String get edit_expense => 'Edit expense';

  @override
  String get expand_form => 'Expand form';

  @override
  String get expand_form_tooltip => 'Add date, place and note';

  @override
  String get category => 'Category';

  @override
  String get amount => 'Amount';

  @override
  String get invalid_amount => 'Invalid amount';

  @override
  String get add_category => 'Add category';

  @override
  String get category_name => 'Category name';

  @override
  String get note => 'Note';

  @override
  String get note_hint => 'Note';

  @override
  String get select_both_dates =>
      'If you select one date, you must select both';

  @override
  String get end_date_after_start => 'End date must be after start date';

  @override
  String get expenses_by_participant => 'By participant';

  @override
  String get expenses_by_category => 'By category';

  @override
  String get uncategorized => 'Uncategorized';

  @override
  String get backup => 'Backup';

  @override
  String get no_trips_to_backup => 'No groups to back up';

  @override
  String get backup_error => 'Backup failed';

  @override
  String get backup_share_message => 'Here is your Caravella backup';

  @override
  String get import_confirm_title => 'Replace your data?';

  @override
  String import_confirm_message(Object file) {
    return 'Restore from the file “$file”? Its groups replace their copies on this phone, and this can’t be undone. Groups that aren’t in the file stay.';
  }

  @override
  String get import_success => 'Data restored';

  @override
  String get import_error => 'Restore failed: check the file';

  @override
  String get import_error_newer =>
      'This backup comes from a newer Caravella: update the app to restore it';

  @override
  String get settings_flag_secure_error => 'Couldn’t change screen security';

  @override
  String get settings_debug_logs_title => 'Debug logs';

  @override
  String get settings_debug_logs_desc => 'App logs and errors';

  @override
  String get developer_link_error => 'Couldn’t open the link';

  @override
  String get whats_new_load_error => 'Couldn’t load what’s new';

  @override
  String get categories => 'Categories';

  @override
  String get other_settings_desc => 'Notification, location';

  @override
  String get segment_general => 'General';

  @override
  String get segment_other => 'Other';

  @override
  String get from => 'From';

  @override
  String get to => 'To';

  @override
  String get add => 'Add';

  @override
  String get participant_name => 'Participant name';

  @override
  String get edit_participant => 'Edit participant';

  @override
  String get add_participant => 'Add participant';

  @override
  String get edit_category => 'Edit category';

  @override
  String get currency => 'Currency';

  @override
  String get settings_tab => 'Settings';

  @override
  String get settings => 'Settings';

  @override
  String get history => 'History';

  @override
  String get all => 'All';

  @override
  String get search_groups => 'Search groups and expenses…';

  @override
  String get no_search_results => 'No results';

  @override
  String get try_different_search => 'Try searching with different words';

  @override
  String get active => 'Active';

  @override
  String get archived => 'Archived';

  @override
  String get archive => 'Archive';

  @override
  String get unarchive => 'Remove from archive';

  @override
  String get pin => 'Favorite';

  @override
  String get unpin => 'Remove favorite';

  @override
  String get statistics => 'Statistics';

  @override
  String get period => 'Period';

  @override
  String get total_expenses => 'Total expenses';

  @override
  String get number_of_expenses => 'Number of expenses';

  @override
  String get select_expense_date => 'Select expense date';

  @override
  String get select_expense_date_short => 'Select date';

  @override
  String get date => 'Date';

  @override
  String get delete_group => 'Delete group';

  @override
  String get delete_group_confirm =>
      'The group and all its expenses will be deleted. This can’t be undone.';

  @override
  String get add_expense_fab => 'Add expense';

  @override
  String get pin_group => 'Mark as favorite';

  @override
  String get unpin_group => 'Remove favorite';

  @override
  String get theme_automatic => 'Automatic';

  @override
  String get theme_light => 'Light';

  @override
  String get theme_dark => 'Dark';

  @override
  String get per_day => '/day';

  @override
  String get no_expenses_for_statistics =>
      'No expenses available for statistics';

  @override
  String get settlement => 'Settle up';

  @override
  String get all_balanced => 'You’re all square';

  @override
  String get no_expenses_to_export => 'No expenses to export';

  @override
  String get expense_name => 'Description';

  @override
  String get paid_by => 'Paid by';

  @override
  String get added_by => 'Added by';

  @override
  String get edited_by => 'Edited by';

  @override
  String get expense_added_success => 'Expense added';

  @override
  String get refresh => 'Refresh';

  @override
  String get group_deleted_success => 'Group deleted';

  @override
  String get csv_save_error => 'Couldn’t save the CSV file';

  @override
  String get ofx_save_error => 'Couldn’t save the OFX file';

  @override
  String get csv_expense_name => 'Description';

  @override
  String get csv_amount => 'Amount';

  @override
  String get csv_paid_by => 'Paid by';

  @override
  String get csv_category => 'Category';

  @override
  String get csv_date => 'Date';

  @override
  String get csv_note => 'Note';

  @override
  String get csv_location => 'Location';

  @override
  String get location => 'Place';

  @override
  String get location_hint => 'Place';

  @override
  String get get_current_location => 'Use current location';

  @override
  String get getting_location => 'Finding location…';

  @override
  String get location_error => 'Couldn’t find your location';

  @override
  String get address_resolved => 'Address resolved';

  @override
  String get finding_address => 'Finding address…';

  @override
  String get map_loading => 'Loading the map…';

  @override
  String get map_unavailable_title => 'Map not available';

  @override
  String get map_unavailable_place_message =>
      'Check your connection. Your current location still works.';

  @override
  String get map_unavailable_message => 'Check your connection.';

  @override
  String get map_retry => 'Try again';

  @override
  String get place_search_failed =>
      'No connection to the map service. You can still tap the map to put the point.';

  @override
  String get place_search_failed_title => 'Can’t search right now';

  @override
  String get place_you_are_here => 'You are here';

  @override
  String get place_pick_hint => 'Or tap the map, or search a place';

  @override
  String get place_location_unavailable =>
      'Search a place or tap the map to put the point.';

  @override
  String place_no_results(String query) {
    return 'No places found for “$query”';
  }

  @override
  String get place_no_results_hint =>
      'Check the spelling, add the city, or tap the map to put the point yourself.';

  @override
  String get settings_general => 'General';

  @override
  String get settings_auto_location_title => 'Automatic location';

  @override
  String get settings_auto_location_desc => 'Saves where new expenses are made';

  @override
  String get settings_language => 'Language';

  @override
  String get settings_language_it => 'Italian';

  @override
  String get settings_language_en => 'English';

  @override
  String get settings_language_es => 'Spanish';

  @override
  String get settings_language_pt => 'Portuguese';

  @override
  String get settings_language_zh => 'Chinese (Simplified)';

  @override
  String get settings_select_language => 'Language';

  @override
  String get settings_theme => 'Theme';

  @override
  String get settings_appearance => 'Appearance';

  @override
  String get settings_appearance_desc => 'Theme, font, language';

  @override
  String get settings_dynamic_color => 'Dynamic color';

  @override
  String get settings_dynamic_color_desc => 'Use colors from your wallpaper';

  @override
  String get settings_privacy => 'Privacy';

  @override
  String get settings_data => 'Data';

  @override
  String get settings_data_manage => 'Data management';

  @override
  String get settings_invite_friends => 'Invite your friends';

  @override
  String get settings_invite_friends_desc => 'Share Caravella with anyone';

  @override
  String invite_friends_message(String link) {
    return 'Hey! I use Caravella to split group expenses with friends, it’s super handy 🎒💸 Give it a try: $link';
  }

  @override
  String get terms_repo_title => 'Source code';

  @override
  String get terms_repo_desc => 'On GitHub, MIT license';

  @override
  String get terms_issue_title => 'Report a problem';

  @override
  String get terms_issue_desc => 'Open a report on GitHub';

  @override
  String get support_developer_title => 'Buy me a coffee';

  @override
  String get support_developer_desc => 'Support the app’s development';

  @override
  String get data_title => 'Backup and restore';

  @override
  String get data_backup_desc => 'Save your expenses to a file';

  @override
  String get data_restore_title => 'Restore';

  @override
  String get data_restore_desc => 'From a backup file';

  @override
  String get auto_backup_title => 'Automatic backup';

  @override
  String get auto_backup_desc => 'Your phone’s system backup';

  @override
  String get settings_user_name_title => 'Your name';

  @override
  String get settings_user_name_desc => 'Your name in the app';

  @override
  String get settings_user_name_hint => 'Enter your name';

  @override
  String get default_participant_me => 'Me';

  @override
  String get select_category => 'Category';

  @override
  String get delete_expense => 'Delete expense';

  @override
  String get delete_expense_confirm =>
      'The expense will be deleted. This can’t be undone.';

  @override
  String get delete => 'Delete';

  @override
  String get spent_today => 'Today';

  @override
  String get welcome_v3_cta => 'Get started';

  @override
  String get discard_changes_title => 'Leave without saving?';

  @override
  String get discard_changes_message =>
      'Changes you haven’t saved will be lost.';

  @override
  String get discard => 'Discard';

  @override
  String get status_active => 'Active';

  @override
  String get status_archived => 'Archived';

  @override
  String get no_archived_groups => 'No archived groups';

  @override
  String get no_archived_groups_subtitle =>
      'Long-press a group and choose Archive: you’ll find it here.';

  @override
  String get all_groups_archived_info =>
      'All your groups are archived. You can bring them back from there or create a new one.';

  @override
  String get welcome_logo_semantic => 'Caravella app logo';

  @override
  String get create_new_group => 'Create new group';

  @override
  String get accessibility_back_button => 'Back';

  @override
  String get accessibility_groups_list => 'Groups list';

  @override
  String get accessibility_welcome_screen => 'Welcome screen';

  @override
  String accessibility_total_expenses(Object amount) {
    return 'Total expenses: $amount';
  }

  @override
  String get accessibility_add_expense => 'Add expense';

  @override
  String get accessibility_previous_month => 'Previous month';

  @override
  String get accessibility_next_month => 'Next month';

  @override
  String get color_suggested_title => 'Suggested colors';

  @override
  String get color_suggested_subtitle =>
      'Soft tints that adapt to the light and dark theme';

  @override
  String get color_random_subtitle => 'Let the app pick a color for you';

  @override
  String get currency_AED => 'United Arab Emirates Dirham';

  @override
  String get currency_AFN => 'Afghan Afghani';

  @override
  String get currency_ALL => 'Albanian Lek';

  @override
  String get currency_AMD => 'Armenian Dram';

  @override
  String get currency_ANG => 'Netherlands Antillean Guilder';

  @override
  String get currency_AOA => 'Angolan Kwanza';

  @override
  String get currency_ARS => 'Argentine Peso';

  @override
  String get currency_AUD => 'Australian Dollar';

  @override
  String get currency_AWG => 'Aruban Florin';

  @override
  String get currency_AZN => 'Azerbaijani Manat';

  @override
  String get currency_BAM => 'Bosnia and Herzegovina Convertible Mark';

  @override
  String get currency_BBD => 'Barbadian Dollar';

  @override
  String get currency_BDT => 'Bangladeshi Taka';

  @override
  String get currency_BGN => 'Bulgarian Lev';

  @override
  String get currency_BHD => 'Bahraini Dinar';

  @override
  String get currency_BIF => 'Burundian Franc';

  @override
  String get currency_BMD => 'Bermudian Dollar';

  @override
  String get currency_BND => 'Brunei Dollar';

  @override
  String get currency_BOB => 'Bolivian Boliviano';

  @override
  String get currency_BRL => 'Brazilian Real';

  @override
  String get currency_BSD => 'Bahamian Dollar';

  @override
  String get currency_BTN => 'Bhutanese Ngultrum';

  @override
  String get currency_BWP => 'Botswana Pula';

  @override
  String get currency_BYN => 'Belarusian Ruble';

  @override
  String get currency_BZD => 'Belize Dollar';

  @override
  String get currency_CAD => 'Canadian Dollar';

  @override
  String get currency_CDF => 'Congolese Franc';

  @override
  String get currency_CHF => 'Swiss Franc';

  @override
  String get currency_CLP => 'Chilean Peso';

  @override
  String get currency_CNY => 'Chinese Yuan';

  @override
  String get currency_COP => 'Colombian Peso';

  @override
  String get currency_CRC => 'Costa Rican Colón';

  @override
  String get currency_CUP => 'Cuban Peso';

  @override
  String get currency_CVE => 'Cape Verdean Escudo';

  @override
  String get currency_CZK => 'Czech Koruna';

  @override
  String get currency_DJF => 'Djiboutian Franc';

  @override
  String get currency_DKK => 'Danish Krone';

  @override
  String get currency_DOP => 'Dominican Peso';

  @override
  String get currency_DZD => 'Algerian Dinar';

  @override
  String get currency_EGP => 'Egyptian Pound';

  @override
  String get currency_ERN => 'Eritrean Nakfa';

  @override
  String get currency_ETB => 'Ethiopian Birr';

  @override
  String get currency_EUR => 'Euro';

  @override
  String get currency_FJD => 'Fiji Dollar';

  @override
  String get currency_FKP => 'Falkland Islands Pound';

  @override
  String get currency_GBP => 'Pound Sterling';

  @override
  String get currency_GEL => 'Georgian Lari';

  @override
  String get currency_GHS => 'Ghanaian Cedi';

  @override
  String get currency_GIP => 'Gibraltar Pound';

  @override
  String get currency_GMD => 'Gambian Dalasi';

  @override
  String get currency_GNF => 'Guinean Franc';

  @override
  String get currency_GTQ => 'Guatemalan Quetzal';

  @override
  String get currency_GYD => 'Guyanese Dollar';

  @override
  String get currency_HKD => 'Hong Kong Dollar';

  @override
  String get currency_HNL => 'Honduran Lempira';

  @override
  String get currency_HTG => 'Haitian Gourde';

  @override
  String get currency_HUF => 'Hungarian Forint';

  @override
  String get currency_IDR => 'Indonesian Rupiah';

  @override
  String get currency_ILS => 'Israeli New Shekel';

  @override
  String get currency_INR => 'Indian Rupee';

  @override
  String get currency_IQD => 'Iraqi Dinar';

  @override
  String get currency_IRR => 'Iranian Rial';

  @override
  String get currency_ISK => 'Icelandic Króna';

  @override
  String get currency_JMD => 'Jamaican Dollar';

  @override
  String get currency_JOD => 'Jordanian Dinar';

  @override
  String get currency_JPY => 'Japanese Yen';

  @override
  String get currency_KES => 'Kenyan Shilling';

  @override
  String get currency_KGS => 'Kyrgyzstani Som';

  @override
  String get currency_KHR => 'Cambodian Riel';

  @override
  String get currency_KID => 'Kiribati Dollar';

  @override
  String get currency_KMF => 'Comorian Franc';

  @override
  String get currency_KPW => 'North Korean Won';

  @override
  String get currency_KRW => 'South Korean Won';

  @override
  String get currency_KWD => 'Kuwaiti Dinar';

  @override
  String get currency_KYD => 'Cayman Islands Dollar';

  @override
  String get currency_KZT => 'Kazakhstani Tenge';

  @override
  String get currency_LAK => 'Lao Kip';

  @override
  String get currency_LBP => 'Lebanese Pound';

  @override
  String get currency_LKR => 'Sri Lankan Rupee';

  @override
  String get currency_LRD => 'Liberian Dollar';

  @override
  String get currency_LSL => 'Lesotho Loti';

  @override
  String get currency_LYD => 'Libyan Dinar';

  @override
  String get currency_MAD => 'Moroccan Dirham';

  @override
  String get currency_MDL => 'Moldovan Leu';

  @override
  String get currency_MGA => 'Malagasy Ariary';

  @override
  String get currency_MKD => 'Macedonian Denar';

  @override
  String get currency_MMK => 'Myanmar Kyat';

  @override
  String get currency_MNT => 'Mongolian Tögrög';

  @override
  String get currency_MOP => 'Macanese Pataca';

  @override
  String get currency_MRU => 'Mauritanian Ouguiya';

  @override
  String get currency_MUR => 'Mauritian Rupee';

  @override
  String get currency_MVR => 'Maldivian Rufiyaa';

  @override
  String get currency_MWK => 'Malawian Kwacha';

  @override
  String get currency_MXN => 'Mexican Peso';

  @override
  String get currency_MYR => 'Malaysian Ringgit';

  @override
  String get currency_MZN => 'Mozambican Metical';

  @override
  String get currency_NAD => 'Namibian Dollar';

  @override
  String get currency_NGN => 'Nigerian Naira';

  @override
  String get currency_NIO => 'Nicaraguan Córdoba';

  @override
  String get currency_NOK => 'Norwegian Krone';

  @override
  String get currency_NPR => 'Nepalese Rupee';

  @override
  String get currency_NZD => 'New Zealand Dollar';

  @override
  String get currency_OMR => 'Omani Rial';

  @override
  String get currency_PAB => 'Panamanian Balboa';

  @override
  String get currency_PEN => 'Peruvian Sol';

  @override
  String get currency_PGK => 'Papua New Guinean Kina';

  @override
  String get currency_PHP => 'Philippine Peso';

  @override
  String get currency_PKR => 'Pakistani Rupee';

  @override
  String get currency_PLN => 'Polish Zloty';

  @override
  String get currency_PYG => 'Paraguayan Guaraní';

  @override
  String get currency_QAR => 'Qatari Riyal';

  @override
  String get currency_RON => 'Romanian Leu';

  @override
  String get currency_RSD => 'Serbian Dinar';

  @override
  String get currency_RUB => 'Russian Ruble';

  @override
  String get currency_RWF => 'Rwandan Franc';

  @override
  String get currency_SAR => 'Saudi Riyal';

  @override
  String get currency_SBD => 'Solomon Islands Dollar';

  @override
  String get currency_SCR => 'Seychellois Rupee';

  @override
  String get currency_SDG => 'Sudanese Pound';

  @override
  String get currency_SEK => 'Swedish Krona';

  @override
  String get currency_SGD => 'Singapore Dollar';

  @override
  String get currency_SHP => 'Saint Helena Pound';

  @override
  String get currency_SLE => 'Sierra Leonean Leone (new)';

  @override
  String get currency_SLL => 'Sierra Leonean Leone (old)';

  @override
  String get currency_SOS => 'Somali Shilling';

  @override
  String get currency_SRD => 'Surinamese Dollar';

  @override
  String get currency_SSP => 'South Sudanese Pound';

  @override
  String get currency_STN => 'São Tomé and Príncipe Dobra';

  @override
  String get currency_SVC => 'Salvadoran Colón (historic)';

  @override
  String get currency_SYP => 'Syrian Pound';

  @override
  String get currency_SZL => 'Eswatini Lilangeni';

  @override
  String get currency_THB => 'Thai Baht';

  @override
  String get currency_TJS => 'Tajikistani Somoni';

  @override
  String get currency_TMT => 'Turkmenistan Manat';

  @override
  String get currency_TND => 'Tunisian Dinar';

  @override
  String get currency_TOP => 'Tongan Paʻanga';

  @override
  String get currency_TRY => 'Turkish Lira';

  @override
  String get currency_TTD => 'Trinidad and Tobago Dollar';

  @override
  String get currency_TVD => 'Tuvaluan Dollar';

  @override
  String get currency_TWD => 'New Taiwan Dollar';

  @override
  String get currency_TZS => 'Tanzanian Shilling';

  @override
  String get currency_UAH => 'Ukrainian Hryvnia';

  @override
  String get currency_UGX => 'Ugandan Shilling';

  @override
  String get currency_USD => 'United States Dollar';

  @override
  String get currency_UYU => 'Uruguayan Peso';

  @override
  String get currency_UZS => 'Uzbekistani So’m';

  @override
  String get currency_VED => 'Venezuelan Digital Bolívar';

  @override
  String get currency_VES => 'Venezuelan Bolívar';

  @override
  String get currency_VND => 'Vietnamese Đồng';

  @override
  String get currency_VUV => 'Vanuatu Vatu';

  @override
  String get currency_WST => 'Samoan Tala';

  @override
  String get currency_XAF => 'CFA Franc BEAC';

  @override
  String get currency_XOF => 'CFA Franc BCEAO';

  @override
  String get currency_XPF => 'CFP Franc';

  @override
  String get currency_YER => 'Yemeni Rial';

  @override
  String get currency_ZAR => 'South African Rand';

  @override
  String get currency_ZMW => 'Zambian Kwacha';

  @override
  String get currency_ZWL => 'Zimbabwean Dollar';

  @override
  String get search_currency => 'Search currency…';

  @override
  String get clear_filters => 'Reset';

  @override
  String get filters => 'Filters';

  @override
  String get empty_expenses_title => 'No expenses yet';

  @override
  String get empty_expenses_subtitle =>
      'Add the first one: you’ll find it here.';

  @override
  String get add_first_expense_button => 'Add expense';

  @override
  String get show_search => 'Show search bar';

  @override
  String get whats_new_title => 'What’s new';

  @override
  String get changelog_title => 'Changelog';

  @override
  String get expenses_map => 'Expenses map';

  @override
  String get no_locations_available => 'No places';

  @override
  String get no_locations_subtitle =>
      'Add a place to your expenses to see them on the map';

  @override
  String expense_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses',
      one: '1 expense',
    );
    return '$_temp0';
  }

  @override
  String get check_for_updates => 'Check for updates';

  @override
  String get check_for_updates_desc => 'Look for a new version';

  @override
  String get update_available => 'Update available';

  @override
  String get update_available_desc => 'A new version of the app is available';

  @override
  String get no_update_available => 'App up to date';

  @override
  String get update_now => 'Update now';

  @override
  String get update_later => 'Later';

  @override
  String get checking_for_updates => 'Checking for updates…';

  @override
  String get update_error => 'Couldn’t check for updates';

  @override
  String get update_downloading => 'Downloading…';

  @override
  String get update_ready_to_install => 'Update ready to install';

  @override
  String get update_ready_to_install_desc =>
      'The update finished downloading. Install it to finish updating.';

  @override
  String get update_installing => 'Installing…';

  @override
  String get update_install => 'Install update';

  @override
  String get send_reminder => 'Send reminder';

  @override
  String get notification_enabled_desc => 'Today’s expenses in a notification';

  @override
  String get group_type => 'Type';

  @override
  String get group_type_travel => 'Travel';

  @override
  String get group_type_personal => 'Personal';

  @override
  String get group_type_family => 'Family';

  @override
  String get group_type_other => 'Other';

  @override
  String get category_travel_transport => 'Transport';

  @override
  String get category_travel_accommodation => 'Accommodation';

  @override
  String get category_travel_restaurants => 'Restaurants';

  @override
  String get category_personal_shopping => 'Shopping';

  @override
  String get category_personal_health => 'Health';

  @override
  String get category_personal_entertainment => 'Entertainment';

  @override
  String get category_family_groceries => 'Groceries';

  @override
  String get category_family_home => 'Home';

  @override
  String get category_family_bills => 'Bills';

  @override
  String get category_other_misc => 'Miscellaneous';

  @override
  String get category_other_utilities => 'Utilities';

  @override
  String get category_other_services => 'Services';

  @override
  String get attachments => 'Attachments';

  @override
  String get delete_attachment => 'Delete attachment';

  @override
  String get share_attachment => 'Share attachment';

  @override
  String get delete_attachment_confirm_title => 'Delete the attachment?';

  @override
  String get delete_attachment_confirm_message =>
      'The attachment will be deleted from the expense.';

  @override
  String get attachment_source => 'Add attachment';

  @override
  String get from_files => 'From a file';

  @override
  String get expense => 'Expense';

  @override
  String get notification_enabled => 'Persistent notification';

  @override
  String notification_daily_spent(String amount) {
    return 'Today’s expenses: $amount';
  }

  @override
  String get notification_add_expense => 'Add expense';

  @override
  String get notification_disable => 'Disable';

  @override
  String get wizard_group_creation_title => 'New group';

  @override
  String get wizard_skip => 'Skip';

  @override
  String get wizard_user_name_welcome => 'Hi!';

  @override
  String get wizard_user_name_label => 'Your name (optional)';

  @override
  String get wizard_user_name_hint => 'E.g. Alex';

  @override
  String get wizard_participants_section_title => 'Who’s participating?';

  @override
  String get wizard_participants_section_hint =>
      'Add friends or roommates. You can modify them later.';

  @override
  String get danger_zone => 'Danger zone';

  @override
  String get export_options_desc => 'Download or share the expenses';

  @override
  String get export_csv_description => 'Spreadsheet format';

  @override
  String get export_ofx_description => 'Banking format';

  @override
  String get export_markdown_description => 'Document format';

  @override
  String get save_label => 'Save';

  @override
  String get sync_title => 'Synchronization';

  @override
  String get sync_settings_desc => 'Wi-Fi, Bluetooth or Google Drive';

  @override
  String get sync_multiuser_title => 'Sync with others';

  @override
  String get sync_multiuser_description => 'Groups over Wi-Fi or Bluetooth';

  @override
  String get sync_multidevice_title => 'Sync your devices';

  @override
  String get sync_multidevice_description =>
      'Keep your devices in step via Drive';

  @override
  String get sync_local_title => 'Sync over Wi-Fi';

  @override
  String get sync_local_description => 'Automatic on the same Wi-Fi';

  @override
  String get sync_cloud_title => 'Google Drive';

  @override
  String get sync_cloud_description => 'Sync via Google Drive';

  @override
  String get sync_cloud_scope_description =>
      'Syncs all your groups together (with Wi-Fi and Bluetooth you choose group by group)';

  @override
  String get sync_cloud_enable => 'Turn on synchronization with Google Drive';

  @override
  String get sync_cloud_privacy =>
      'Your data is saved in your personal Google Drive, not on third-party servers.';

  @override
  String sync_cloud_signed_in_as(String email) {
    return 'Signed in as $email';
  }

  @override
  String get sync_cloud_sign_in_failed =>
      'Google sign-in failed or was cancelled';

  @override
  String get sync_history_title => 'Synchronization history';

  @override
  String sync_history_group_desc(String groupTitle) {
    return 'Synchronizations of “$groupTitle”';
  }

  @override
  String get sync_status_syncing => 'Synchronizing…';

  @override
  String get sync_now => 'Sync now';

  @override
  String sync_last_sync(String time) {
    return 'Last synchronization: $time';
  }

  @override
  String get sync_bt_title => 'Bluetooth';

  @override
  String get sync_bt_description => 'Manual, with nearby devices';

  @override
  String get sync_bt_searching => 'Looking for nearby devices…';

  @override
  String get sync_bt_advertise_waiting => 'Waiting for a nearby device…';

  @override
  String get sync_bt_sync_with => 'Sync';

  @override
  String get sync_bt_completed => 'Sync completed';

  @override
  String sync_bt_received_sent(int received, int sent) {
    return 'Received $received changes, sent $sent';
  }

  @override
  String get sync_bt_error => 'Sync failed';

  @override
  String get sync_bt_error_detail =>
      'Couldn’t connect. Check that the phone’s Bluetooth is on and try again.';

  @override
  String get sync_bt_retry => 'Retry';

  @override
  String get sync_bt_permission_denied =>
      'Caravella doesn’t have the “Nearby devices” and “Location” permissions: allow them in your phone settings';

  @override
  String get sync_history_empty => 'No synchronizations';

  @override
  String get sync_channel_lan => 'LAN';

  @override
  String get sync_channel_bluetooth => 'Bluetooth';

  @override
  String get sync_channel_cloud => 'Cloud';

  @override
  String sync_records_exchanged(int sent, int received) {
    return '$sent sent, $received received';
  }

  @override
  String get sync_group_shared => 'Shared';

  @override
  String get sync_group_enable => 'Share this group';

  @override
  String get sync_group_enable_desc => 'With the devices you invite';

  @override
  String get sync_group_needs_channel =>
      'Sync over Wi-Fi and over Bluetooth are both off in Sync with others';

  @override
  String get sync_qr_show_button => 'Show QR code';

  @override
  String get sync_qr_scan_button => 'Scan QR code';

  @override
  String get sync_qr_show_title => 'Pair a device';

  @override
  String get sync_qr_show_description =>
      'Scan this code from another device on the same Wi-Fi network to pair it for sync';

  @override
  String sync_qr_sharing_group(String groupTitle) {
    return 'Sharing “$groupTitle”';
  }

  @override
  String sync_qr_expires_in(String time) {
    return 'Expires in $time';
  }

  @override
  String get sync_qr_expired_title => 'Code expired';

  @override
  String get sync_qr_expired_desc => 'Generate a new code to keep pairing';

  @override
  String get sync_qr_regenerate_button => 'Generate new code';

  @override
  String get sync_qr_no_network =>
      'Connect the phone to a Wi-Fi network to create the QR code';

  @override
  String get sync_qr_scan_title => 'Scan the pairing code';

  @override
  String get sync_qr_scan_description => 'Scan the QR on the other device';

  @override
  String sync_qr_pair_success(String deviceName) {
    return 'Paired with $deviceName';
  }

  @override
  String get sync_qr_pair_failed =>
      'Pairing failed — make sure both devices are on the same Wi-Fi network';

  @override
  String get sync_qr_pair_expired =>
      'This pairing code has expired — ask the other device to show a new one';

  @override
  String get sync_qr_pair_emulator_host =>
      'This code was generated on an Android emulator, which can’t be reached from other devices — pair using two physical devices on the same Wi-Fi network instead';

  @override
  String get sync_qr_emulator_warning =>
      'This device is an Android emulator — its address usually isn’t reachable from other devices, so pairing may fail';

  @override
  String get sync_paired_devices_title => 'Paired devices';

  @override
  String get sync_paired_devices_empty => 'No paired devices yet';

  @override
  String get sync_paired_devices_remove => 'Remove pairing';

  @override
  String get search_expenses => 'Search expenses';

  @override
  String search_in_group(String groupName) {
    return 'Search in $groupName';
  }

  @override
  String get has_attachment => 'With attachment';

  @override
  String get has_location => 'With a place';

  @override
  String get search_no_results => 'No expenses found';

  @override
  String get search_no_results_hint =>
      'Try different search terms or adjust filters';

  @override
  String get voice_input_button => 'Add by voice';

  @override
  String get voice_input_listening => 'Listening…';

  @override
  String get voice_input_tap_to_speak => 'Tap to speak';

  @override
  String get voice_input_processing => 'Processing…';

  @override
  String get voice_input_error => 'Voice recognition error';

  @override
  String get voice_input_permission_denied =>
      'Microphone not allowed: turn it on in your phone settings';

  @override
  String get voice_input_not_available => 'Voice recognition not available';

  @override
  String get voice_input_no_speech => 'I didn’t catch that. Try again.';

  @override
  String get voice_input_hint =>
      'Try saying: “50 dollars for dinner at the restaurant”';

  @override
  String get voice_add_expense => 'Add by voice';

  @override
  String get voice_expense_saved => 'Expense saved';

  @override
  String get voice_expense_needs_more_info =>
      'Some details are missing: complete the expense';

  @override
  String get from_unsplash => 'From Unsplash';

  @override
  String get unsplash_search_hint => 'Search photos on Unsplash…';

  @override
  String get unsplash_no_results => 'No images found';

  @override
  String get unsplash_downloading => 'Downloading photo…';

  @override
  String get unsplash_error => 'Couldn’t load the images';

  @override
  String get unsplash_photos_by => 'Photos by';

  @override
  String get unsplash_use_photo => 'Use this photo';

  @override
  String get scan_receipt => 'Scan receipt';

  @override
  String get scanning_receipt => 'Reading receipt…';

  @override
  String get receipt_scan_error => 'Couldn’t read the receipt';

  @override
  String get no_text_found => 'No text found in image';

  @override
  String get settings_group_templates_manage_title => 'Group templates';

  @override
  String get settings_group_templates_manage_desc =>
      'Create and edit your templates';

  @override
  String get settings_group_templates_page_title => 'Group templates';

  @override
  String get settings_group_templates_empty_state => 'No templates';

  @override
  String get settings_group_templates_add_title => 'New template';

  @override
  String get settings_group_templates_edit_title => 'Edit template';

  @override
  String get settings_group_templates_name_label => 'Template name';

  @override
  String get settings_group_templates_name_hint => 'E.g. Ski week';

  @override
  String get settings_group_templates_icon_label => 'Icon';

  @override
  String get settings_group_templates_categories_label => 'Default categories';

  @override
  String get settings_group_templates_delete_title => 'Delete template';

  @override
  String settings_group_templates_delete_message(String templateName) {
    return 'The template “$templateName” will be deleted.';
  }

  @override
  String get clear_dates => 'Remove dates';

  @override
  String accessibility_map_marker_expense(String name, String amount) {
    return '$name, $amount';
  }

  @override
  String accessibility_map_marker_group(int count, String place) {
    return '$count expenses, $place';
  }

  @override
  String get nav_home => 'Home';

  @override
  String get nav_groups => 'Groups';

  @override
  String get quick_action_map => 'Map';

  @override
  String get quick_action_search => 'Search';

  @override
  String new_expense_in_group(String group) {
    return 'New expense in $group';
  }

  @override
  String groups_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active groups',
      one: '1 active group',
      zero: 'No active groups',
    );
    return '$_temp0';
  }

  @override
  String get get_started_title => 'Get started';

  @override
  String get_started_progress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get get_started_create_group => 'Create the group';

  @override
  String get get_started_first_expense => 'Add the first expense';

  @override
  String get get_started_participants => 'Add the participants';

  @override
  String get_started_step_done(String step) {
    return '$step, done';
  }

  @override
  String get balances => 'Balances';

  @override
  String get settle_up => 'Settle up';

  @override
  String get all_settled_up => 'All settled up';

  @override
  String balance_gets_back(String name, String amount) {
    return '$name gets back $amount';
  }

  @override
  String balance_owes(String name, String amount) {
    return '$name owes $amount';
  }

  @override
  String balance_even(String name) {
    return '$name is even';
  }

  @override
  String settlement_pays(String from, String to, String amount) {
    return '$from pays $to $amount';
  }

  @override
  String places_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
    );
    return '$_temp0';
  }

  @override
  String get more_options => 'More options';

  @override
  String get highest_expense => 'Highest expense';

  @override
  String get most_expensive_day => 'Most expensive day';

  @override
  String get chart_day_by_day => 'Day by day';

  @override
  String get this_week => 'This week';

  @override
  String get last_week => 'Last week';

  @override
  String get quick_action_scan => 'Scan';

  @override
  String get quick_action_voice => 'Voice';

  @override
  String get sync_state_syncing => 'syncing';

  @override
  String get sync_state_error => 'sync failed, tap for details';

  @override
  String get share_balances => 'Share balances';

  @override
  String balances_share_title(String group) {
    return '$group · balances';
  }

  @override
  String balances_share_footer(String total, String perPerson) {
    return 'Total $total · $perPerson per person';
  }

  @override
  String balance_reminder_message(
    String from,
    String group,
    String amount,
    String to,
  ) {
    return 'Hi $from! For “$group” you owe $amount to $to.';
  }

  @override
  String get chart_week_by_week => 'Week by week';

  @override
  String get chart_month_by_month => 'Month by month';

  @override
  String get edit => 'Edit';

  @override
  String get recent_searches => 'Recent searches';

  @override
  String get by_type => 'By type';

  @override
  String get favorites => 'Favorites';

  @override
  String get all_groups => 'All';

  @override
  String get status_label => 'Status';

  @override
  String show_results(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count results',
      one: 'Show 1 result',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String get expense_details_section => 'Details';

  @override
  String get add_expense_button => 'Add expense';

  @override
  String auto_backup_last(String date) {
    return 'Last backup: $date';
  }

  @override
  String get auto_backup_never => 'No backup yet';

  @override
  String get auto_backup_off => 'Off: data left out of backups';

  @override
  String get drive_backup_connect => 'Connect Google Drive';

  @override
  String get drive_backup_connect_desc => 'Backups in a private folder';

  @override
  String get drive_backup_now => 'Back up to Drive now';

  @override
  String get drive_backup_none => 'No backup on Drive yet';

  @override
  String get drive_backup_restore => 'Restore from Drive';

  @override
  String get drive_backup_restore_desc => 'Choose one of the last 5 backups';

  @override
  String get drive_backup_weekly => 'Weekly backup';

  @override
  String get drive_backup_weekly_desc => 'Every week, when you open the app';

  @override
  String get drive_backup_disconnect => 'Disconnect';

  @override
  String get drive_backup_error => 'Couldn’t reach Google Drive';

  @override
  String get expense_more_details => 'More details';

  @override
  String get quick_action_photo => 'Photo';

  @override
  String get photo_add_expense => 'New expense from a receipt photo';

  @override
  String get receipt_photo_error => 'Couldn’t take the receipt photo';

  @override
  String get crop_hint => 'Drag and pinch to choose the part to keep';

  @override
  String get crop_preview => 'Preview';

  @override
  String get crop_use_photo => 'Use this photo';

  @override
  String get welcome_tagline =>
      'Expenses for trips, home and friends, split fairly. Everything stays on your phone.';

  @override
  String get wizard_name_title => 'What’s your name?';

  @override
  String get wizard_name_note =>
      'It stays on your phone. You’ll be the first participant of your groups.';

  @override
  String get wizard_type_title => 'What kind of group?';

  @override
  String get wizard_type_note =>
      'It sets the starting categories: you can change them anytime.';

  @override
  String get group_type_personal_desc => 'Just your own spending';

  @override
  String get group_type_family_desc => 'Home, family, flatmates';

  @override
  String get group_type_travel_desc => 'Holidays, weekends, trips';

  @override
  String get group_type_other_desc => 'Dinners, events, gifts';

  @override
  String get wizard_details_title => 'What shall we call it?';

  @override
  String get wizard_details_note =>
      'Dates feed the spending chart. You can change everything later.';

  @override
  String wizard_people_you(String name) {
    return '$name (you)';
  }

  @override
  String get wizard_people_add_hint => 'A friend’s name';

  @override
  String wizard_people_remove(String name) {
    return 'Remove $name';
  }

  @override
  String get wizard_dates_add => 'Dates';

  @override
  String get wizard_continue => 'Continue';

  @override
  String get wizard_create => 'Create group';

  @override
  String get attachment_take_photo => 'Take a photo';

  @override
  String get attachment_record_video => 'Record a video';

  @override
  String get place_search_action => 'Search for a place';

  @override
  String get background_photo => 'Photo';

  @override
  String get background_none => 'None';

  @override
  String get stats_pace_title => 'Spending pace';

  @override
  String get stats_per_day => 'per day';

  @override
  String get stats_per_month => 'per month';

  @override
  String stats_pace_days(int count, String range) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Average over $count days',
      one: 'Over 1 day',
    );
    return '$_temp0 · $range';
  }

  @override
  String stats_pace_months(int count, String range) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Average over $count months',
      one: 'Over 1 month',
    );
    return '$_temp0 · $range';
  }

  @override
  String stats_per_expense(String amount) {
    return '$amount per expense';
  }

  @override
  String stats_active_days(int active, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$active of $total days',
      one: '$active of 1 day',
    );
    return '$_temp0 with expenses';
  }

  @override
  String stats_active_months(int active, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$active of $total months',
      one: '$active of 1 month',
    );
    return '$_temp0 with expenses';
  }

  @override
  String get most_expensive_month => 'Most expensive month';

  @override
  String get per_month => '/month';

  @override
  String get map_location_off =>
      'Turn on automatic location to see expenses on the map';

  @override
  String get map_no_places => 'No expenses with a place yet';

  @override
  String get no_active_groups_subtitle =>
      'Create one for a trip, a shared flat or an event.';

  @override
  String get export_options_empty => 'No expenses to export yet';

  @override
  String get sync_badge_ok => 'synced in the last 24 hours';

  @override
  String get sync_badge_failed => 'last sync failed';

  @override
  String get sync_badge_stale => 'not synced in the last 24 hours';

  @override
  String sync_group_received(String from, String title) {
    return '$from shared “$title” with you';
  }

  @override
  String sync_group_received_anon(String title) {
    return '“$title” was shared with you';
  }

  @override
  String sync_group_unshared(String from, String title) {
    return '$from stopped sharing “$title” with this phone. Your copy stays here.';
  }

  @override
  String sync_device_forgot_you(String from) {
    return '$from removed this phone from its devices. Your groups stay here as they are.';
  }

  @override
  String get group_welcome_title => 'You joined this group';

  @override
  String group_welcome_body(
    String from,
    String people,
    String expenses,
    String total,
  ) {
    return 'Shared by $from: $people, $expenses, $total so far. Expenses you add here reach the other devices too.';
  }

  @override
  String group_welcome_body_anon(String people, String expenses, String total) {
    return '$people, $expenses, $total so far. Expenses you add here reach the other devices too.';
  }

  @override
  String get toast_open => 'Open';

  @override
  String stats_per_person(String amount) {
    return '$amount per person';
  }

  @override
  String get balances_share_per_person => 'Share per person';

  @override
  String balances_share_basis(int count) {
    return 'The total divided by $count';
  }

  @override
  String attachment_remove(String name) {
    return 'Remove $name';
  }

  @override
  String get keep_editing => 'Keep editing';

  @override
  String get delete_expense_confirm_title => 'Delete the expense?';

  @override
  String get delete_group_confirm_title => 'Delete the group?';

  @override
  String get settings_group_templates_delete_confirm_title =>
      'Delete the template?';

  @override
  String get import_replace => 'Replace';

  @override
  String attachment_limit(int count) {
    return 'You can add up to $count attachments';
  }

  @override
  String get attachment_add_error => 'Couldn’t add the attachment';

  @override
  String get attachment_share_error => 'Couldn’t share the attachment';

  @override
  String get attachment_open_error => 'Couldn’t open the file';

  @override
  String get location_permission_denied =>
      'Allow location access to add the place';

  @override
  String get location_service_disabled =>
      'Location is off: turn it on to add the place';

  @override
  String get unsplash_load_more_error => 'Couldn’t load more photos';

  @override
  String get unsplash_retry => 'Retry';

  @override
  String get settings_app_section => 'Caravella';

  @override
  String get settings_project_section => 'Open source project';

  @override
  String get settings_rate_title => 'Rate Caravella';

  @override
  String get settings_rate_desc => 'Leave a review on Google Play';

  @override
  String get settings_fdroid_title => 'Caravella on F-Droid';

  @override
  String get settings_fdroid_desc => 'The app’s page in the F-Droid catalog';

  @override
  String settings_whats_new_version(String version) {
    return 'What’s new in version $version';
  }

  @override
  String get settings_whats_new_desc => 'What changed in this version';

  @override
  String settings_footer_version(String version) {
    return 'Caravella $version';
  }

  @override
  String settings_made_by(String name) {
    return 'Made by $name';
  }

  @override
  String get duplicate_participant_name =>
      'There’s already someone with this name';

  @override
  String get duplicate_category_name =>
      'There’s already a category with this name';

  @override
  String cannot_delete_participant_paid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paid for $count expenses, so can’t be deleted',
      one: 'Paid for 1 expense, so can’t be deleted',
    );
    return '$_temp0';
  }

  @override
  String cannot_delete_category_used(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Used by $count expenses, so can’t be deleted',
      one: 'Used by 1 expense, so can’t be deleted',
    );
    return '$_temp0';
  }

  @override
  String get location_off_short => 'Location is off';

  @override
  String get location_not_allowed_short => 'Location not allowed';

  @override
  String get location_not_found_short => 'Location not found';

  @override
  String get sync_qr_scan_again => 'Scan again';

  @override
  String get permission_camera_title => 'Allow the camera?';

  @override
  String get permission_camera_message =>
      'Caravella uses the camera to read receipts. Access is turned off: you can turn it on in your phone’s settings.';

  @override
  String get permission_camera_qr_message =>
      'Caravella uses the camera to read the QR code on the other phone. Access is turned off: you can turn it on in your phone’s settings.';

  @override
  String get permission_photos_title => 'Allow access to photos?';

  @override
  String get permission_photos_message =>
      'Caravella needs your photos to read a receipt you already took. Access is turned off: you can turn it on in your phone’s settings.';

  @override
  String get permission_notifications_title => 'Allow notifications?';

  @override
  String get permission_notifications_message =>
      'To keep the group in your notifications Caravella needs to show them. They’re turned off: you can turn them on in your phone’s settings.';

  @override
  String get permission_location_title => 'Allow location?';

  @override
  String get permission_location_message =>
      'Caravella uses your location to add where an expense happened. Access is turned off: you can turn it on in your phone’s settings.';

  @override
  String get permission_open_settings => 'Open settings';

  @override
  String get permission_not_now => 'Not now';

  @override
  String get undo => 'Undo';

  @override
  String group_archived_toast(String title) {
    return '“$title” archived';
  }

  @override
  String group_unarchived_toast(String title) {
    return '“$title” is back from the archive';
  }

  @override
  String group_deleted_toast(String title) {
    return '“$title” deleted';
  }

  @override
  String group_deleted_elsewhere(String title) {
    return '“$title” was deleted on another device';
  }

  @override
  String get group_save_error => 'Couldn’t save the group';

  @override
  String get template_save_error => 'Couldn’t save the template';

  @override
  String get template_delete_error => 'Couldn’t delete the template';

  @override
  String get groups_load_error => 'Couldn’t load the groups';

  @override
  String get group_not_found_toast => 'This group isn’t here any more';

  @override
  String get add_name_error => 'Couldn’t add it, try again';

  @override
  String file_saved(String file) {
    return '“$file” saved';
  }

  @override
  String file_saved_in(String file, String folder) {
    return '“$file” saved in $folder';
  }

  @override
  String get sync_to_fix_title => 'To fix';

  @override
  String get sync_unknown_device => 'Unknown device';

  @override
  String sync_problem_not_shared(String device) {
    return '$device sent this group, but it isn’t shared with that device here: share it again';
  }

  @override
  String get sync_problem_unreadable =>
      'Couldn’t be read: update Caravella on both devices';

  @override
  String get sync_problem_not_paired =>
      'Not paired any more: pair it again from Settings › Synchronization';

  @override
  String get sync_problem_peer_error =>
      'The other device answered with an error: try again later';

  @override
  String get sync_problem_cloud =>
      'Couldn’t reach Google Drive: check the connection';

  @override
  String get sync_problem_failed => 'Sync didn’t go through';

  @override
  String get sync_history_failed => 'didn’t go through';

  @override
  String background_unsplash_search(String name) {
    return 'Search \"$name\"';
  }

  @override
  String get background_default_travel => 'Now: sky blue, chosen for trips';

  @override
  String get background_default_family =>
      'Now: sage green, chosen for families';

  @override
  String get background_default_personal =>
      'Now: lavender, chosen for personal groups';

  @override
  String get background_default_other =>
      'Now: apricot, chosen for this kind of group';

  @override
  String get sync_invite_button => 'Invite a device';

  @override
  String get sync_invite_button_desc =>
      'With the QR code, or over Bluetooth if you’re close';

  @override
  String get sync_invite_button_desc_wifi =>
      'With the QR code, on the same Wi-Fi';

  @override
  String sync_invite_title(String title) {
    return 'Invite to «$title»';
  }

  @override
  String get sync_invite_other_phone =>
      'On the other phone: Settings › Synchronization › Join a group';

  @override
  String get sync_invite_nearby_title => 'Visible to nearby phones';

  @override
  String get sync_invite_nearby_desc =>
      'Without the same Wi-Fi, they find you over Bluetooth';

  @override
  String sync_invite_nearby_syncing(String device) {
    return 'Syncing with $device…';
  }

  @override
  String get sync_invite_closes =>
      'Closes by itself when the other phone joins';

  @override
  String get sync_invite_qr_off =>
      'For the QR code, turn on “Sync over Wi-Fi” in Sync with others';

  @override
  String get sync_join_button => 'Join a group';

  @override
  String get sync_join_button_desc => 'Scan the QR code or pick a nearby phone';

  @override
  String get sync_join_scan_hint => 'Point at the QR code on the other phone';

  @override
  String get sync_join_nearby_title => 'Or a nearby phone';

  @override
  String get sync_join_searching => 'Searching…';

  @override
  String get sync_join_nearby_hint => 'Phones with “Invite” open show up here';

  @override
  String get sync_join_peer_paired => 'Already paired · updates the groups';

  @override
  String get sync_join_action => 'Join';

  @override
  String get sync_join_update => 'Update';

  @override
  String sync_join_done(String device) {
    return 'Synced with $device';
  }

  @override
  String get sync_join_qr_off =>
      'To join with the QR code, turn on “Sync over Wi-Fi”';

  @override
  String get sync_join_turn_on => 'Turn on';

  @override
  String get sync_privacy_section => 'How Caravella can sync';

  @override
  String get sync_wifi_switch_desc =>
      'On the same network, shared groups update by themselves';

  @override
  String get sync_bt_switch_desc =>
      'Only while “Invite a device” or “Join a group” is open';

  @override
  String get sync_privacy_footer =>
      'With both off, Caravella isn’t visible to other phones and receives nothing. Your phone’s Wi-Fi and Bluetooth don’t change.';

  @override
  String get sync_group_open_settings => 'Turn on in Settings';

  @override
  String get sync_bt_off_title => 'Bluetooth sync is off';

  @override
  String get sync_bt_off_desc =>
      'Needed when the phones aren’t on the same Wi-Fi network';

  @override
  String get sync_bt_switch_title => 'Sync over Bluetooth';

  @override
  String get sync_join_turn_on_wifi => 'Turn on Wi-Fi sync';

  @override
  String get sync_shared_with => 'Shared with';

  @override
  String get sync_device_synced_now => 'Updated just now';

  @override
  String sync_device_synced_ago(String ago) {
    return 'Updated $ago ago';
  }

  @override
  String sync_device_never(String date) {
    return 'Never updated · paired $date';
  }

  @override
  String get sync_device_failed => 'Last exchange didn’t go through';

  @override
  String get sync_device_tap_hint =>
      'Tap a device to update it or take it off the group.';

  @override
  String get sync_device_last_update => 'Last update';

  @override
  String get sync_device_paired_on => 'Paired';

  @override
  String get sync_device_groups => 'Shared groups';

  @override
  String get sync_device_never_short => 'Never';

  @override
  String get sync_device_update_now => 'Update now';

  @override
  String get sync_device_update_hint =>
      'On the same Wi-Fi. Otherwise open “Join a group” next to the other phone.';

  @override
  String get sync_device_update_wifi_off =>
      'Turn on “Sync over Wi-Fi” to update from here, or open “Join a group” next to the other phone.';

  @override
  String sync_device_unreachable(String device) {
    return '$device isn’t on your Wi-Fi network right now';
  }

  @override
  String sync_device_remove_from(String group) {
    return 'Take off «$group»';
  }

  @override
  String sync_device_remove_title(String device, String group) {
    return 'Take $device off «$group»?';
  }

  @override
  String get sync_device_remove_body =>
      'It won’t receive this group’s changes any more, and you won’t receive its. The expenses it already has stay on its phone.';

  @override
  String get sync_device_remove_confirm => 'Take off';

  @override
  String get sync_device_forget => 'Forget this device';

  @override
  String sync_device_forget_title(String device) {
    return 'Forget $device?';
  }

  @override
  String get sync_device_forget_body =>
      'It’s taken off every shared group. To sync again you’ll have to invite it.';

  @override
  String get sync_device_forget_confirm => 'Forget';

  @override
  String sync_device_removed(String device) {
    return '$device taken off the group';
  }

  @override
  String sync_device_forgotten(String device) {
    return '$device forgotten';
  }

  @override
  String get sync_device_forget_hint =>
      'Tap a device to update it, or to forget it: that takes it off every group.';

  @override
  String get sync_device_update_hint_bt =>
      'On the same Wi-Fi, or side by side over Bluetooth.';

  @override
  String get sync_update_bt_hint =>
      'Sync over Wi-Fi is off: this updates over Bluetooth, with the phones side by side.';

  @override
  String get sync_update_step_wifi => 'Wi-Fi';

  @override
  String get sync_update_wifi_skipped_off => 'Skipped · Sync over Wi-Fi is off';

  @override
  String get sync_update_wifi_skipped_away => 'Skipped · not on your network';

  @override
  String get sync_update_step_bluetooth => 'Bluetooth';

  @override
  String get sync_update_bt_close => 'Keep the phones close';

  @override
  String get sync_update_bt_found => 'Found · exchanging expenses';

  @override
  String sync_update_bt_done(int received, int sent) {
    return 'Received $received, sent $sent';
  }

  @override
  String sync_update_bt_instruction_group(String device, String group) {
    return 'On $device open Caravella › $group › Sync, tap your phone, then Update now';
  }

  @override
  String sync_update_bt_instruction_settings(String device) {
    return 'On $device open Caravella › Settings › Synchronization › Sync with others, tap your phone, then Update now';
  }

  @override
  String get sync_shared_empty_title => 'Shared with no one yet';

  @override
  String get sync_shared_empty_body =>
      'Invite the people you split expenses with: you’ll all see the same expenses, each on your own phone.';

  @override
  String get sync_invite_another => 'Invite another device';

  @override
  String get sync_settings_desc_wifi => 'Wi-Fi';

  @override
  String get sync_settings_desc_wifi_bt => 'Wi-Fi or Bluetooth';

  @override
  String get sync_settings_desc_wifi_drive => 'Wi-Fi or Google Drive';

  @override
  String get sync_multiuser_description_wifi => 'Groups over Wi-Fi';

  @override
  String get sync_privacy_footer_wifi =>
      'With it off, Caravella isn’t visible to other phones and receives nothing. Your phone’s Wi-Fi doesn’t change.';

  @override
  String get settle_mark_paid => 'Mark as paid';

  @override
  String get settle_mark_unpaid => 'Mark as not paid';

  @override
  String settle_paid_on(String date) {
    return 'Paid · $date';
  }

  @override
  String settlement_paid(String from, String to, String amount) {
    return '$from paid $to $amount';
  }

  @override
  String balance_paid_total(String amount) {
    return 'Paid $amount in all';
  }

  @override
  String get budget => 'Budget';

  @override
  String get budget_none => 'None';

  @override
  String get budget_sheet_description =>
      'How much you plan to spend. Statistics shows how it’s going.';

  @override
  String get budget_period_total => 'In total';

  @override
  String get budget_period_monthly => 'Monthly';

  @override
  String get budget_period_weekly => 'Weekly';

  @override
  String get budget_period_daily => 'Daily';

  @override
  String get budget_amount_total => 'Amount for the whole group';

  @override
  String get budget_amount_monthly => 'Amount per month';

  @override
  String get budget_amount_weekly => 'Amount per week';

  @override
  String get budget_amount_daily => 'Amount per day';

  @override
  String get budget_remove => 'Remove budget';

  @override
  String get budget_change => 'Change budget';

  @override
  String budget_spent_of_share(String spent, String share) {
    return '$spent spent of $share planned';
  }

  @override
  String get budget_left => 'left';

  @override
  String get budget_over => 'over budget';

  @override
  String budget_bar_semantics(int spent, int elapsed) {
    return '$spent% of the budget spent, $elapsed% of the period gone';
  }

  @override
  String budget_bar_semantics_spent(int spent) {
    return '$spent% of the budget spent';
  }

  @override
  String get budget_set_dates_hint =>
      'Set the group’s dates to see how much you can spend each day.';

  @override
  String budget_rate_total(String amount) {
    return '$amount in total';
  }

  @override
  String budget_rate_monthly(String amount) {
    return '$amount a month';
  }

  @override
  String budget_rate_weekly(String amount) {
    return '$amount a week';
  }

  @override
  String budget_rate_daily(String amount) {
    return '$amount a day';
  }

  @override
  String get budget_run_out => 'The budget has run out';

  @override
  String budget_so_far_per_day(String amount) {
    return 'So far $amount a day';
  }

  @override
  String get budget_on_track => 'on track';

  @override
  String get budget_above_plan => 'a bit above plan';

  @override
  String get budget_not_set => 'Not set';

  @override
  String get budget_past_months => 'The months before';

  @override
  String get budget_past_weeks => 'The weeks before';

  @override
  String get budget_past_days => 'The days before';

  @override
  String budget_past_semantics(String period, String spent, String budget) {
    return '$period: $spent of $budget';
  }

  @override
  String get budget_stay_within => 'To stay within budget';

  @override
  String get budget_per_day_to_end => 'a day from now to the end';

  @override
  String get budget_per_day_so_far => 'a day so far';

  @override
  String budget_pace_runs_out(String date) {
    return 'At this pace the budget runs out around $date';
  }

  @override
  String get budget_pace_lasts => 'At this pace the budget lasts to the end';

  @override
  String budget_days_left(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: 'last day',
    );
    return '$_temp0';
  }

  @override
  String budget_restarts(String date) {
    return 'Starts again on $date';
  }

  @override
  String budget_restarts_in(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
      one: 'tomorrow',
    );
    return '$_temp0';
  }

  @override
  String budget_spent(String amount) {
    return '$amount spent';
  }

  @override
  String get currency_section_group => 'Group currency';

  @override
  String get currency_group_hint => 'Balances, totals and budget';

  @override
  String get currency_change => 'Change';

  @override
  String get second_currency_section => 'Expenses also in';

  @override
  String get second_currency_add => 'Add a currency';

  @override
  String get second_currency_add_hint => 'For a trip abroad';

  @override
  String second_currency_empty_hint(String currency) {
    return 'Type expenses in the receipt’s currency: the group counts them in $currency.';
  }

  @override
  String get second_currency_rate_hint =>
      'The rate applies to new expenses. You’ll find it on your card statement.';

  @override
  String second_currency_rate_label(String group, String second) {
    return 'Rate: how many $second make 1 $group';
  }

  @override
  String second_currency_remove(String currency) {
    return 'Remove $currency';
  }

  @override
  String second_currency_subtitle(String currency, String rate) {
    return 'Expenses also in $currency · $rate';
  }

  @override
  String get done => 'Done';

  @override
  String entry_in_currency(String currency) {
    return 'in $currency';
  }

  @override
  String entry_in_currency_label(String currency) {
    return 'Type the amount in $currency';
  }

  @override
  String get csv_original_amount => 'Original amount';

  @override
  String get csv_original_currency => 'Original currency';

  @override
  String get permission_microphone_title => 'Allow the microphone?';

  @override
  String get permission_microphone_message =>
      'Caravella uses the microphone to add expenses by voice. Access is turned off: you can turn it on in your phone’s settings.';

  @override
  String balance_paid_and_settled(String amount, String settled) {
    return 'Paid $amount in all · $settled paid back';
  }

  @override
  String balance_paid_and_received(String amount, String received) {
    return 'Paid $amount in all · $received received';
  }

  @override
  String get whats_new_all_versions => 'All versions';

  @override
  String get whats_new_all_versions_desc => 'On the Caravella website';

  @override
  String whats_new_updated_to(String version) {
    return 'Updated to $version';
  }

  @override
  String get whats_new_unread => 'new features to see';

  @override
  String get sync_people_title => 'With other people';

  @override
  String get sync_people_description =>
      'Groups shared with other people’s phones';

  @override
  String get sync_channels_label => 'Groups are exchanged over';

  @override
  String get sync_channel_wifi => 'Wi-Fi';

  @override
  String get sync_own_devices_title => 'Your devices';

  @override
  String get sync_invite_pick_group => 'Which group?';

  @override
  String get sync_invite_pick_group_desc =>
      'The device you invite will see this group only.';

  @override
  String get sync_share_from_group_hint =>
      'Each group is shared from its own page too: ⋯ › Synchronization.';

  @override
  String get sync_group_channels_off =>
      'To exchange this group you need Wi-Fi or Bluetooth sync.';

  @override
  String get sync_group_channels_off_wifi =>
      'To exchange this group you need Wi-Fi sync.';

  @override
  String get sync_turn_on_wifi => 'Turn on Wi-Fi sync';

  @override
  String get sync_more_options => 'More options';

  @override
  String get groups_add_title => 'Add a group';

  @override
  String expense_changed_elsewhere(String from) {
    return '$from just changed this expense';
  }

  @override
  String expense_deleted_elsewhere(String from) {
    return '$from deleted this expense. Saving it brings it back.';
  }

  @override
  String get expense_show_theirs => 'Show theirs';

  @override
  String get expense_keep_mine => 'Keep mine';

  @override
  String get expense_keep_it => 'Keep it';

  @override
  String get expense_close_form => 'Close';

  @override
  String get sync_offer_section => 'Already paired';

  @override
  String get sync_offer_share => 'Share';

  @override
  String get sync_offer_pending => 'Request sent · waiting for them to accept';

  @override
  String get sync_offer_declined => 'Not accepted';

  @override
  String get sync_offer_unreachable => 'Not found on this Wi-Fi';

  @override
  String get sync_offer_unsupported =>
      'It has an older Caravella: use the QR code';

  @override
  String get sync_offer_refused =>
      'It no longer knows this phone: use the QR code';

  @override
  String get sync_offer_hint =>
      'The other phone gets a request and chooses whether to accept. You need to be on the same Wi-Fi.';

  @override
  String get sync_offer_new_phone => 'A new phone';

  @override
  String sync_offer_received(String from, String title) {
    return '$from wants to share “$title”';
  }

  @override
  String get groups_offer_waiting => 'Waiting';

  @override
  String groups_offer_from(String from) {
    return '$from wants to share it';
  }

  @override
  String get groups_offer_accept => 'Accept';

  @override
  String get groups_offer_decline => 'Decline';

  @override
  String groups_offer_accept_failed(String from) {
    return 'Couldn’t reach $from: are you on the same Wi-Fi?';
  }

  @override
  String get groups_offer_view => 'View';

  @override
  String get sync_invite_row_desc =>
      'Pick the group, then a QR code or a phone you already sync with';

  @override
  String get sync_share_card_title => 'The same expenses on every phone';

  @override
  String get sync_group_share_card_body =>
      'The people with you add expenses from their own phone and you all see them. Just be on the same Wi-Fi, no account needed.';

  @override
  String sync_problem_toast_group(String group, String device) {
    return '“$group” didn’t sync with $device';
  }

  @override
  String sync_problem_toast_device(String device) {
    return 'Sync with $device didn’t go through';
  }

  @override
  String get sync_problem_toast_cloud => 'Google Drive isn’t answering';

  @override
  String get sync_problem_fix => 'Fix';

  @override
  String get sync_pull_done => 'Synced';

  @override
  String get sync_pull_nobody => 'No phone found on this Wi-Fi';

  @override
  String sync_pull_to_fix(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count things to fix in sync',
      one: '1 thing to fix in sync',
    );
    return '$_temp0';
  }

  @override
  String attachment_on_phone(String name) {
    return 'on $name\'s phone';
  }

  @override
  String get attachment_on_other_phone => 'on another phone';

  @override
  String attachment_stays_on_phone(String name) {
    return 'stays on $name\'s phone';
  }

  @override
  String get attachment_arrives_later =>
      'It arrives the next time your phones sync.';

  @override
  String get attachment_video_stays =>
      'Videos stay on the phone they were added on.';

  @override
  String background_on_phone(String name) {
    return 'Photo on $name\'s phone';
  }

  @override
  String get background_on_other_phone => 'Photo on another phone';

  @override
  String get attachment_arriving => 'arriving…';

  @override
  String get attachment_arriving_toast =>
      'It’s on its way: it shows here in a moment.';

  @override
  String get background_arriving => 'Arriving…';

  @override
  String get record_payment => 'Record a payment';

  @override
  String get payment_from => 'Who gives';

  @override
  String get payment_to => 'To whom';

  @override
  String get payment_amount => 'How much';

  @override
  String get payment_date => 'When';

  @override
  String payment_not_expense(String from, String to) {
    return 'It’s not an expense: it only changes what $from and $to owe or get back.';
  }

  @override
  String get split_everyone => 'Split among everyone';

  @override
  String split_for(String names) {
    return 'For $names';
  }

  @override
  String split_for_lower(String names) {
    return 'for $names';
  }

  @override
  String split_among_count(int count) {
    return 'Split among $count';
  }

  @override
  String split_names_and(String first, String last) {
    return '$first and $last';
  }

  @override
  String get split_title => 'For whom';

  @override
  String get split_all => 'Everyone';

  @override
  String split_share_one(String amount, String name) {
    return '$amount for $name';
  }

  @override
  String balances_share_footer_total(String total) {
    return 'Total $total';
  }

  @override
  String get csv_split_among => 'Split among';

  @override
  String get import_from => 'Import from…';

  @override
  String get import_sources_title => 'Import from';

  @override
  String get import_splitwise_subtitle => 'A group exported as a spreadsheet';

  @override
  String get import_csv => 'CSV file';

  @override
  String get import_csv_subtitle => 'From a spreadsheet or another app';

  @override
  String get import_splitwise_title => 'Import from Splitwise';

  @override
  String get import_csv_title => 'Import from CSV file';

  @override
  String get import_csv_intro =>
      'A header line, then one expense per line. The columns are recognized by their name and can be changed afterwards.';

  @override
  String get import_columns_title => 'The columns';

  @override
  String get import_column_needed => 'needed';

  @override
  String get import_column_optional => 'optional';

  @override
  String get import_example_title => 'An example';

  @override
  String import_own_export(String menu) {
    return 'A CSV exported from Caravella works as it is ($menu › CSV).';
  }

  @override
  String get import_choose_file => 'Choose the file';

  @override
  String get import_download_example => 'Download the example';

  @override
  String get import_example_groceries => 'Groceries';

  @override
  String get import_example_fuel => 'Fuel';

  @override
  String get import_example_dinner => 'Dinner';

  @override
  String get import_example_food => 'Food';

  @override
  String get import_example_travel => 'Travel';

  @override
  String get import_not_splitwise =>
      'This isn’t a Splitwise export. In Splitwise: the group › Settings › Export as spreadsheet';

  @override
  String get import_unreadable => 'This file can’t be read as a CSV';

  @override
  String import_file_info(int rows, String separator) {
    return '$rows rows · separator «$separator»';
  }

  @override
  String get import_columns_label => 'What each column holds';

  @override
  String get import_column_none => '— none';

  @override
  String get import_first_rows => 'First rows';

  @override
  String get import_payer => 'Who paid everything';

  @override
  String get import_needs_columns =>
      'Choose at least date, description and amount';

  @override
  String get import_next => 'Next';

  @override
  String get import_split_column => 'Split among';

  @override
  String get import_stat_people => 'people';

  @override
  String get import_stat_expenses => 'expenses';

  @override
  String get import_stat_payments => 'repayments';

  @override
  String get import_stat_total => 'total';

  @override
  String import_warn_currency(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count expenses in other currencies left out: the file doesn’t convert them.',
      one:
          '$count expense in another currency left out: the file doesn’t convert it.',
    );
    return '$_temp0';
  }

  @override
  String import_warn_several(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count expenses paid by more than one person: total and balances are right, how much each one paid is an estimate.',
      one:
          '$count expense paid by more than one person: total and balances are right, how much each one paid is an estimate.',
    );
    return '$_temp0';
  }

  @override
  String import_warn_skipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows without a date or an amount left out.',
      one: '$count row without a date or an amount left out.',
    );
    return '$_temp0';
  }

  @override
  String get import_warn_everyone =>
      'Each expense is split among everyone: change “For whom” in the expense if needed.';

  @override
  String get import_create => 'Create group';

  @override
  String get import_other_category => 'Other';

  @override
  String get import_nothing => 'No expense found in this file';

  @override
  String get widget_today_caption => 'Today';

  @override
  String get widget_config_title => 'Widget';

  @override
  String get widget_config_group => 'Group';

  @override
  String get widget_config_background => 'Background';

  @override
  String get widget_config_transparent => 'Transparent';

  @override
  String get widget_config_solid => 'Solid';

  @override
  String get widget_config_done => 'Done';

  @override
  String get widget_config_empty =>
      'No active group yet: create one in the app';

  @override
  String get widget_config_preview => 'Widget preview';

  @override
  String get attachment_needs_update =>
      'It’s on the phone that added it: it arrives once that phone updates Caravella.';

  @override
  String get authorship_you => 'you';

  @override
  String get authorship_this_phone => 'on this phone';

  @override
  String authorship_on_phone(String device) {
    return 'on the phone $device';
  }

  @override
  String get attachment_short => 'Attachment';

  @override
  String get balance_alone_paid => 'In all';

  @override
  String get balances_alone_hint =>
      'You’re the only one in this group: add someone to split the expenses.';

  @override
  String remind_person(String name) {
    return 'Remind $name';
  }

  @override
  String settle_pay_copy(String what) {
    return 'Copy $what';
  }

  @override
  String get settle_pay_copied => 'Copied';

  @override
  String payouts_title(String name) {
    return 'How does $name get paid?';
  }

  @override
  String payouts_box_title(String name) {
    return 'How to pay $name';
  }

  @override
  String get payouts_open => 'Open';

  @override
  String get payouts_add_short => 'Add';

  @override
  String get payouts_add_another => 'Add another way';

  @override
  String get payouts_services => 'IBAN, PayPal, Revolut or Satispay';

  @override
  String get payouts_sheet_hint =>
      'Everyone in the group sees them. Caravella never moves money.';

  @override
  String get payouts_hint_paypal => 'Name or paypal.me link';

  @override
  String get payouts_hint_revolut => '@tag or revolut.me link';

  @override
  String get payouts_hint_satispay => 'Phone number';

  @override
  String get payouts_hint_iban => 'With or without spaces';

  @override
  String get payouts_invalid => 'This doesn’t look right';

  @override
  String payouts_remove(String service) {
    return 'Remove $service';
  }

  @override
  String get kind_sheet_title => 'What are you adding?';

  @override
  String get kind_change => 'Change what you are adding';

  @override
  String get kind_expense => 'Expense';

  @override
  String get kind_expense_hint => 'Someone paid for the group';

  @override
  String get kind_income => 'Money in';

  @override
  String get kind_income_hint => 'Money back: a deposit, a refund, a cashback';

  @override
  String get new_income => 'New money in';

  @override
  String get edit_income => 'Edit money in';

  @override
  String get received_by => 'Received by';

  @override
  String income_effect(String name, String amount) {
    return '$name holds it: in Balances they owe $amount to the others.';
  }

  @override
  String spent_net_detail(String spent, String back) {
    return '$spent of expenses − $back back';
  }

  @override
  String get add_income_button => 'Add money in';

  @override
  String import_warn_income(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows come in as money in (refunds, deposits back).',
      one: '$count row comes in as money in (a refund, a deposit back).',
    );
    return '$_temp0';
  }

  @override
  String get export_pdf_description => 'Report to read and print';

  @override
  String get pdf_report_title => 'PDF report';

  @override
  String get pdf_period_all => 'All';

  @override
  String get pdf_period_month => 'One month';

  @override
  String get pdf_period_dates => 'Dates…';

  @override
  String pdf_period_summary(int expenses, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      expenses,
      locale: localeName,
      other: '$expenses expenses',
      one: '1 expense',
    );
    return '$_temp0 · $total';
  }

  @override
  String get pdf_period_empty => 'No expenses in this period';

  @override
  String get pdf_attachments => 'Receipts and photos';

  @override
  String pdf_attachments_hint(String size) {
    return 'At the end, small · a heavier file (about $size)';
  }

  @override
  String get pdf_total_spent => 'Total spent';

  @override
  String get pdf_money_in => 'Money in';

  @override
  String get pdf_where => 'Where';

  @override
  String get pdf_map => 'Map of the expenses';

  @override
  String pdf_map_hint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses with a place',
      one: '1 expense with a place',
    );
    return '$_temp0 · the map comes from OpenStreetMap';
  }

  @override
  String get pdf_map_unavailable =>
      'No connection: the PDF was made without the map';

  @override
  String get pdf_expenses => 'Expenses';

  @override
  String get pdf_payments => 'Payments';

  @override
  String get pdf_by_person => 'Per person';

  @override
  String get pdf_person => 'Person';

  @override
  String get pdf_paid => 'Paid';

  @override
  String get pdf_share => 'Their share';

  @override
  String get pdf_balance => 'Balance';

  @override
  String get pdf_all_even => 'Everyone is even';

  @override
  String get pdf_description => 'Description';

  @override
  String get pdf_paid_by => 'Paid by';

  @override
  String pdf_for_whom(String names) {
    return 'for $names';
  }

  @override
  String pdf_people(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String pdf_attachment_missing(String name) {
    return '$name · not on this phone';
  }

  @override
  String pdf_attachment_listed(String name) {
    return '$name · not included';
  }

  @override
  String pdf_footer(String date) {
    return 'Made with Caravella · $date';
  }

  @override
  String get pdf_error => 'Couldn’t create the PDF';

  @override
  String get settings_font => 'Font';

  @override
  String get settings_font_caravella => 'Caravella';

  @override
  String get settings_font_readable => 'Readable';

  @override
  String get settings_font_system => 'System';

  @override
  String get split_mode_equal => 'Equally';

  @override
  String get split_mode_shares => 'Shares';

  @override
  String get split_mode_amounts => 'Amounts';

  @override
  String get split_by_shares => 'Split by shares';

  @override
  String get split_by_percent => 'Split by percent';

  @override
  String get split_by_amounts => 'Split by amounts';

  @override
  String get split_by_shares_lower => 'by shares';

  @override
  String get split_by_percent_lower => 'by percent';

  @override
  String get split_by_amounts_lower => 'by amounts';

  @override
  String split_shares_each(String count, String amount) {
    return '$count shares · $amount each';
  }

  @override
  String get split_each_part => 'What each one owes';

  @override
  String split_part_of(String name) {
    return '$name’s part';
  }

  @override
  String split_missing(String amount) {
    return '$amount missing';
  }

  @override
  String split_too_much(String amount) {
    return '$amount too much';
  }

  @override
  String split_give_rest(String name) {
    return 'Give the rest to $name';
  }

  @override
  String split_total_ok(String sum, String total) {
    return '$sum of $total';
  }

  @override
  String split_less(String name) {
    return 'Fewer shares for $name';
  }

  @override
  String split_more(String name) {
    return 'More shares for $name';
  }

  @override
  String get payers_several => 'Several people';

  @override
  String get payers_one => 'One person';

  @override
  String get payers_rest => 'The rest, by itself';

  @override
  String cannot_delete_participant_split(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Has a part in $count expenses, so can’t be deleted',
      one: 'Has a part in 1 expense, so can’t be deleted',
    );
    return '$_temp0';
  }

  @override
  String get split_default_title => 'Expense split';

  @override
  String get split_default_hint =>
      'New expenses start like this. Those already there don’t change, and in each expense you can choose differently.';

  @override
  String get split_default_not_saved =>
      'Not saved: the percentages don’t add up to 100';

  @override
  String get split_default_left_out => 'Not in new expenses';

  @override
  String get split_equal_lower => 'equally';

  @override
  String get repeat_pill => 'Repeat';

  @override
  String get repeat_title => 'Repeats';

  @override
  String get repeat_never => 'Never';

  @override
  String get repeat_week => 'Week';

  @override
  String get repeat_month => 'Month';

  @override
  String get repeat_year => 'Year';

  @override
  String get repeat_every_week => 'Every week';

  @override
  String get repeat_every_month => 'Every month';

  @override
  String get repeat_every_year => 'Every year';

  @override
  String repeat_every_week_on(String day) {
    return 'Every week, on $day';
  }

  @override
  String repeat_every_month_on(int day) {
    return 'Every month, on day $day';
  }

  @override
  String repeat_every_year_on(String date) {
    return 'Every year, on $date';
  }

  @override
  String repeat_next(String date) {
    return 'next: $date';
  }

  @override
  String get repeat_until => 'Until';

  @override
  String repeat_until_day(String date) {
    return 'until $date';
  }

  @override
  String get repeat_no_end => 'No end';

  @override
  String get repeat_none_next => 'no more to add';

  @override
  String get repeat_never_title => 'Doesn’t repeat any more';

  @override
  String get repeat_stopped_hint =>
      'No more will be added. Those already in the list stay.';

  @override
  String get repeat_change_title => 'What do you want to change?';

  @override
  String get repeat_only_this => 'Only this one';

  @override
  String get repeat_this_and_next => 'This and the next ones';

  @override
  String get repeat_next_stay => 'The next ones stay as they were';

  @override
  String repeat_next_stay_amount(String amount) {
    return 'The next ones stay at $amount';
  }

  @override
  String get repeat_next_change =>
      'The next ones change too. Those already added stay as they are';

  @override
  String repeat_next_change_amount(String amount, String date) {
    return '$amount from $date. Those already added stay as they are';
  }

  @override
  String get repeat_page_title => 'Repeating expenses';

  @override
  String get repeat_page_hint =>
      'They are added by themselves when you open the app.';

  @override
  String repeat_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active',
      zero: 'None active',
    );
    return '$_temp0';
  }

  @override
  String get repeat_ended => 'Ended';

  @override
  String repeat_ended_on(String date) {
    return 'ended $date';
  }

  @override
  String repeat_added(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count repeating expenses added',
      one: '1 repeating expense added',
    );
    return '$_temp0';
  }

  @override
  String get repeat_stop => 'Stop';

  @override
  String repeat_stop_title(String name) {
    return 'Stop “$name”?';
  }

  @override
  String get cannot_delete_participant_repeat =>
      'Is in an expense that repeats, so can’t be deleted';

  @override
  String group_archived_repeat_toast(String title) {
    return '“$title” archived. Its repeating expenses stop';
  }

  @override
  String get when_title => 'When';

  @override
  String get repeat_off => 'Doesn’t repeat';

  @override
  String get split_left_out => 'Not included';
}

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get weeklyChartBadge => 'S';

  @override
  String get monthlyChartBadge => 'M';

  @override
  String get weeklyExpensesChart => 'Gastos semanales';

  @override
  String get monthlyExpensesChart => 'Gastos mensuales';

  @override
  String get dateRangeExpensesChart => 'Gastos por período';

  @override
  String get settings_flag_secure_desc => 'Bloquea capturas y grabación';

  @override
  String get settings_flag_secure_title => 'Pantalla segura';

  @override
  String get settings_app_functions_title => 'Acceso de agentes de IA';

  @override
  String get settings_app_functions_desc => 'Usa Gemini y otros asistentes IA';

  @override
  String get select_currency => 'Moneda';

  @override
  String days_count(int count) {
    return '$count días';
  }

  @override
  String get weekday_mon => 'L';

  @override
  String get weekday_tue => 'M';

  @override
  String get weekday_wed => 'M';

  @override
  String get weekday_thu => 'J';

  @override
  String get weekday_fri => 'V';

  @override
  String get weekday_sat => 'S';

  @override
  String get weekday_sun => 'D';

  @override
  String get month_january => 'Enero';

  @override
  String get month_february => 'Febrero';

  @override
  String get month_march => 'Marzo';

  @override
  String get month_april => 'Abril';

  @override
  String get month_may => 'Mayo';

  @override
  String get month_june => 'Junio';

  @override
  String get month_july => 'Julio';

  @override
  String get month_august => 'Agosto';

  @override
  String get month_september => 'Septiembre';

  @override
  String get month_october => 'Octubre';

  @override
  String get month_november => 'Noviembre';

  @override
  String get month_december => 'Diciembre';

  @override
  String get in_group_prefix => 'en';

  @override
  String get group_total => 'Total';

  @override
  String get markdown_save_error => 'No se pudo guardar el archivo Markdown';

  @override
  String get share_label => 'Compartir';

  @override
  String get export_share => 'Compartir y exportar';

  @override
  String get export_options => 'Exportar gastos';

  @override
  String get welcome_v3_title => 'Organiza.\nComparte.\nLiquida.\n ';

  @override
  String get good_morning => 'Buenos días';

  @override
  String get good_afternoon => 'Buenas tardes';

  @override
  String get good_evening => 'Buenas noches';

  @override
  String get see_all => 'Ver todos';

  @override
  String get view_all_groups => 'Ver todos los grupos';

  @override
  String get no_active_groups => 'No hay grupos activos';

  @override
  String get create_first_group => 'Crear un grupo';

  @override
  String get new_expense_group => 'Nuevo';

  @override
  String get new_expense => 'Nuevo gasto';

  @override
  String get image => 'Foto';

  @override
  String get change_image => 'Cambiar foto';

  @override
  String get from_gallery => 'Desde la galería';

  @override
  String get from_camera => 'Desde la cámara';

  @override
  String get color => 'Color';

  @override
  String get background => 'Fondo';

  @override
  String get participants_description => 'Personas que comparten costos';

  @override
  String get categories_description => 'Agrupar gastos por tipo';

  @override
  String get dates_description => 'Inicio y fin, opcionales';

  @override
  String get select_period => 'Periodo';

  @override
  String get suggested_duration => 'Duración sugerida';

  @override
  String get confirm => 'Confirmar';

  @override
  String get clear => 'Quitar';

  @override
  String get background_color_selected => 'Color seleccionado';

  @override
  String get background_tap_to_replace => 'Tocar para reemplazar';

  @override
  String get background_tap_to_change => 'Tocar para cambiar';

  @override
  String get background_select_image_or_color => 'Elige una foto o un color';

  @override
  String get background_random_color => 'Color aleatorio';

  @override
  String get background_remove => 'Eliminar fondo';

  @override
  String get crop_image_title => 'Recorta la foto';

  @override
  String get crop_confirm => 'Confirmar';

  @override
  String get saving => 'Guardando…';

  @override
  String get expenses => 'Gastos';

  @override
  String get participants => 'Participantes';

  @override
  String participant_count(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count participantes',
      one: '$count participante',
    );
    return '$_temp0';
  }

  @override
  String get participants_label => 'Participantes';

  @override
  String get last_7_days => 'Últimos 7 días';

  @override
  String get today => 'Hoy';

  @override
  String get this_month => 'Este mes';

  @override
  String get recent_expenses => 'Gastos recientes';

  @override
  String get license_link => 'Licencia';

  @override
  String get add_trip => 'Añadir grupo';

  @override
  String get group => 'Grupo';

  @override
  String get create => 'Crear';

  @override
  String get group_name => 'Nombre';

  @override
  String get enter_title => 'Introducir un nombre';

  @override
  String get group_name_required => 'El grupo necesita un nombre';

  @override
  String get save => 'Guardar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get ok => 'OK';

  @override
  String get add_expense => 'Nuevo gasto';

  @override
  String get edit_expense => 'Editar gasto';

  @override
  String get expand_form => 'Expandir formulario';

  @override
  String get expand_form_tooltip => 'Añadir fecha, lugar y nota';

  @override
  String get category => 'Categoría';

  @override
  String get amount => 'Cantidad';

  @override
  String get invalid_amount => 'Cantidad inválida';

  @override
  String get add_category => 'Añadir categoría';

  @override
  String get category_name => 'Nombre de categoría';

  @override
  String get note => 'Nota';

  @override
  String get note_hint => 'Nota';

  @override
  String get select_both_dates =>
      'Si seleccionas una fecha, debes seleccionar ambas';

  @override
  String get end_date_after_start =>
      'La fecha de fin debe ser posterior a la de inicio';

  @override
  String get expenses_by_participant => 'Por participante';

  @override
  String get expenses_by_category => 'Por categoría';

  @override
  String get uncategorized => 'Sin categoría';

  @override
  String get backup => 'Respaldo';

  @override
  String get no_trips_to_backup => 'No hay grupos para guardar';

  @override
  String get backup_error => 'Error en el respaldo';

  @override
  String get backup_share_message => 'Aquí está tu respaldo de Caravella';

  @override
  String get import_confirm_title => '¿Reemplazar tus datos?';

  @override
  String import_confirm_message(Object file) {
    return '¿Restaurar desde el archivo «$file»? Sus grupos sustituyen a sus copias en este teléfono y no se podrá deshacer. Los grupos que no están en el archivo se quedan.';
  }

  @override
  String get import_success => 'Datos restaurados';

  @override
  String get import_error => 'No se pudo restaurar: revisa el archivo';

  @override
  String get import_error_newer =>
      'Esta copia viene de un Caravella más reciente: actualiza la app para restaurarla';

  @override
  String get settings_flag_secure_error =>
      'No se pudo cambiar la protección de pantalla';

  @override
  String get settings_debug_logs_title => 'Registros de depuración';

  @override
  String get settings_debug_logs_desc => 'Registros y errores de la app';

  @override
  String get developer_link_error => 'No se pudo abrir el enlace';

  @override
  String get whats_new_load_error => 'No se pudieron cargar las novedades';

  @override
  String get categories => 'Categorías';

  @override
  String get other_settings_desc => 'Notificación, ubicación';

  @override
  String get segment_general => 'General';

  @override
  String get segment_other => 'Otro';

  @override
  String get from => 'Desde';

  @override
  String get to => 'Hasta';

  @override
  String get add => 'Añadir';

  @override
  String get participant_name => 'Nombre del participante';

  @override
  String get edit_participant => 'Editar participante';

  @override
  String get add_participant => 'Añadir participante';

  @override
  String get edit_category => 'Editar categoría';

  @override
  String get currency => 'Moneda';

  @override
  String get settings_tab => 'Configuración';

  @override
  String get settings => 'Configuración';

  @override
  String get history => 'Historial';

  @override
  String get all => 'Todos';

  @override
  String get search_groups => 'Buscar grupos y gastos…';

  @override
  String get no_search_results => 'Sin resultados';

  @override
  String get try_different_search => 'Intenta buscar con palabras diferentes';

  @override
  String get active => 'Activo';

  @override
  String get archived => 'Archivado';

  @override
  String get archive => 'Archivar';

  @override
  String get unarchive => 'Sacar del archivo';

  @override
  String get pin => 'Favorito';

  @override
  String get unpin => 'Quitar favorito';

  @override
  String get statistics => 'Estadísticas';

  @override
  String get period => 'Período';

  @override
  String get total_expenses => 'Total de gastos';

  @override
  String get number_of_expenses => 'Número de gastos';

  @override
  String get select_expense_date => 'Seleccionar fecha del gasto';

  @override
  String get select_expense_date_short => 'Seleccionar fecha';

  @override
  String get date => 'Fecha';

  @override
  String get delete_group => 'Eliminar grupo';

  @override
  String get delete_group_confirm =>
      'El grupo y todos sus gastos se eliminarán. No se podrá deshacer.';

  @override
  String get add_expense_fab => 'Añadir gasto';

  @override
  String get pin_group => 'Marcar como favorito';

  @override
  String get unpin_group => 'Quitar favorito';

  @override
  String get theme_automatic => 'Automático';

  @override
  String get theme_light => 'Claro';

  @override
  String get theme_dark => 'Oscuro';

  @override
  String get per_day => '/día';

  @override
  String get no_expenses_for_statistics =>
      'No hay gastos disponibles para estadísticas';

  @override
  String get settlement => 'Saldar';

  @override
  String get all_balanced => 'Estáis en paz';

  @override
  String get no_expenses_to_export => 'No hay gastos para exportar';

  @override
  String get expense_name => 'Descripción';

  @override
  String get paid_by => 'Pagado por';

  @override
  String get added_by => 'Añadido por';

  @override
  String get edited_by => 'Editado por';

  @override
  String get expense_added_success => 'Gasto añadido';

  @override
  String get refresh => 'Actualizar';

  @override
  String get group_deleted_success => 'Grupo eliminado';

  @override
  String get csv_save_error => 'No se pudo guardar el archivo CSV';

  @override
  String get ofx_save_error => 'No se pudo guardar el archivo OFX';

  @override
  String get csv_expense_name => 'Descripción';

  @override
  String get csv_amount => 'Cantidad';

  @override
  String get csv_paid_by => 'Pagado por';

  @override
  String get csv_category => 'Categoría';

  @override
  String get csv_date => 'Fecha';

  @override
  String get csv_note => 'Nota';

  @override
  String get csv_location => 'Ubicación';

  @override
  String get location => 'Lugar';

  @override
  String get location_hint => 'Lugar';

  @override
  String get get_current_location => 'Usar ubicación actual';

  @override
  String get getting_location => 'Obteniendo ubicación…';

  @override
  String get location_error => 'No se pudo obtener la ubicación';

  @override
  String get address_resolved => 'Dirección resuelta';

  @override
  String get finding_address => 'Buscando la dirección…';

  @override
  String get map_loading => 'Cargando el mapa…';

  @override
  String get map_unavailable_title => 'Mapa no disponible';

  @override
  String get map_unavailable_place_message =>
      'Comprueba la conexión. Tu ubicación actual sigue funcionando.';

  @override
  String get map_unavailable_message => 'Comprueba la conexión.';

  @override
  String get map_retry => 'Reintentar';

  @override
  String get place_search_failed =>
      'Sin conexión con el servicio de mapas. Aun así puedes tocar el mapa para poner el punto.';

  @override
  String get place_search_failed_title => 'No se puede buscar ahora';

  @override
  String get place_you_are_here => 'Estás aquí';

  @override
  String get place_pick_hint => 'O toca el mapa, o busca un lugar';

  @override
  String get place_location_unavailable =>
      'Busca un lugar o toca el mapa para poner el punto.';

  @override
  String place_no_results(String query) {
    return 'No se encontraron lugares para «$query»';
  }

  @override
  String get place_no_results_hint =>
      'Revisa cómo está escrito, añade la ciudad o toca el mapa para poner el punto tú.';

  @override
  String get settings_general => 'General';

  @override
  String get settings_auto_location_title => 'Ubicación automática';

  @override
  String get settings_auto_location_desc => 'Guarda dónde haces cada gasto';

  @override
  String get settings_language => 'Idioma';

  @override
  String get settings_language_it => 'Italiano';

  @override
  String get settings_language_en => 'Inglés';

  @override
  String get settings_language_es => 'Español';

  @override
  String get settings_language_pt => 'Portugués';

  @override
  String get settings_language_zh => 'Chino (simplificado)';

  @override
  String get settings_select_language => 'Idioma';

  @override
  String get settings_theme => 'Tema';

  @override
  String get settings_appearance => 'Apariencia';

  @override
  String get settings_appearance_desc => 'Tema, fuente, idioma';

  @override
  String get settings_dynamic_color => 'Color dinámico';

  @override
  String get settings_dynamic_color_desc =>
      'Usar colores del fondo de pantalla';

  @override
  String get settings_privacy => 'Privacidad';

  @override
  String get settings_data => 'Datos';

  @override
  String get settings_data_manage => 'Gestión de datos';

  @override
  String get settings_invite_friends => 'Invita a tus amigos';

  @override
  String get settings_invite_friends_desc =>
      'Comparte Caravella con quien quieras';

  @override
  String invite_friends_message(String link) {
    return '¡Hola! Uso Caravella para dividir los gastos en grupo con amigos, es súper cómoda 🎒💸 Pruébala tú también: $link';
  }

  @override
  String get terms_repo_title => 'Código fuente';

  @override
  String get terms_repo_desc => 'En GitHub, licencia MIT';

  @override
  String get terms_issue_title => 'Reportar un problema';

  @override
  String get terms_issue_desc => 'Abre un informe en GitHub';

  @override
  String get support_developer_title => 'Cómprame un café';

  @override
  String get support_developer_desc => 'Apoya el desarrollo de la app';

  @override
  String get data_title => 'Copia de seguridad y restauración';

  @override
  String get data_backup_desc => 'Guarda los gastos en un archivo';

  @override
  String get data_restore_title => 'Restauración';

  @override
  String get data_restore_desc => 'Desde un archivo de copia';

  @override
  String get auto_backup_title => 'Respaldo automático';

  @override
  String get auto_backup_desc => 'Copia del sistema operativo';

  @override
  String get settings_user_name_title => 'Tu nombre';

  @override
  String get settings_user_name_desc => 'Tu nombre en la app';

  @override
  String get settings_user_name_hint => 'Ingresa tu nombre';

  @override
  String get default_participant_me => 'Yo';

  @override
  String get select_category => 'Categoría';

  @override
  String get delete_expense => 'Eliminar gasto';

  @override
  String get delete_expense_confirm =>
      'El gasto se eliminará. No se podrá deshacer.';

  @override
  String get delete => 'Eliminar';

  @override
  String get spent_today => 'Hoy';

  @override
  String get welcome_v3_cta => 'Empezar';

  @override
  String get discard_changes_title => '¿Salir sin guardar?';

  @override
  String get discard_changes_message =>
      'Los cambios que no has guardado se perderán.';

  @override
  String get discard => 'Descartar';

  @override
  String get status_active => 'Activos';

  @override
  String get status_archived => 'Archivados';

  @override
  String get no_archived_groups => 'No hay grupos archivados';

  @override
  String get no_archived_groups_subtitle =>
      'Mantén pulsado un grupo y elige Archivar: lo encontrarás aquí.';

  @override
  String get all_groups_archived_info =>
      'Todos tus grupos están en el archivo. Puedes recuperarlos desde allí o crear uno nuevo.';

  @override
  String get welcome_logo_semantic => 'Logo de la aplicación Caravella';

  @override
  String get create_new_group => 'Crear nuevo grupo';

  @override
  String get accessibility_back_button => 'Atrás';

  @override
  String get accessibility_groups_list => 'Lista de grupos';

  @override
  String get accessibility_welcome_screen => 'Pantalla de bienvenida';

  @override
  String accessibility_total_expenses(Object amount) {
    return 'Gastos totales: $amount';
  }

  @override
  String get accessibility_add_expense => 'Añadir gasto';

  @override
  String get accessibility_previous_month => 'Mes anterior';

  @override
  String get accessibility_next_month => 'Mes siguiente';

  @override
  String get color_suggested_title => 'Colores sugeridos';

  @override
  String get color_suggested_subtitle =>
      'Tonos suaves que se adaptan al tema claro y oscuro';

  @override
  String get color_random_subtitle =>
      'Deja que la aplicación elija un color por ti';

  @override
  String get currency_AED => 'Dírham de Emiratos Árabes Unidos';

  @override
  String get currency_AFN => 'Afghani afgano';

  @override
  String get currency_ALL => 'Lek albanés';

  @override
  String get currency_AMD => 'Dram armenio';

  @override
  String get currency_ANG => 'Florín antillano neerlandés';

  @override
  String get currency_AOA => 'Kwanza angoleño';

  @override
  String get currency_ARS => 'Peso argentino';

  @override
  String get currency_AUD => 'Dólar australiano';

  @override
  String get currency_AWG => 'Florín arubeño';

  @override
  String get currency_AZN => 'Manat azerbaiyano';

  @override
  String get currency_BAM => 'Marco convertible bosnio';

  @override
  String get currency_BBD => 'Dólar de Barbados';

  @override
  String get currency_BDT => 'Taka bangladesí';

  @override
  String get currency_BGN => 'Lev búlgaro';

  @override
  String get currency_BHD => 'Dinar bahreiní';

  @override
  String get currency_BIF => 'Franco burundés';

  @override
  String get currency_BMD => 'Dólar bermudeño';

  @override
  String get currency_BND => 'Dólar de Brunéi';

  @override
  String get currency_BOB => 'Boliviano';

  @override
  String get currency_BRL => 'Real brasileño';

  @override
  String get currency_BSD => 'Dólar bahameño';

  @override
  String get currency_BTN => 'Ngultrum butanés';

  @override
  String get currency_BWP => 'Pula botswanés';

  @override
  String get currency_BYN => 'Rublo bielorruso';

  @override
  String get currency_BZD => 'Dólar beliceño';

  @override
  String get currency_CAD => 'Dólar canadiense';

  @override
  String get currency_CDF => 'Franco congoleño';

  @override
  String get currency_CHF => 'Franco suizo';

  @override
  String get currency_CLP => 'Peso chileno';

  @override
  String get currency_CNY => 'Yuan chino';

  @override
  String get currency_COP => 'Peso colombiano';

  @override
  String get currency_CRC => 'Colón costarricense';

  @override
  String get currency_CUP => 'Peso cubano';

  @override
  String get currency_CVE => 'Escudo caboverdiano';

  @override
  String get currency_CZK => 'Corona checa';

  @override
  String get currency_DJF => 'Franco yibutiano';

  @override
  String get currency_DKK => 'Corona danesa';

  @override
  String get currency_DOP => 'Peso dominicano';

  @override
  String get currency_DZD => 'Dinar argelino';

  @override
  String get currency_EGP => 'Libra egipcia';

  @override
  String get currency_ERN => 'Nakfa eritreo';

  @override
  String get currency_ETB => 'Birr etíope';

  @override
  String get currency_EUR => 'Euro';

  @override
  String get currency_FJD => 'Dólar fiyiano';

  @override
  String get currency_FKP => 'Libra malvinense';

  @override
  String get currency_GBP => 'Libra esterlina';

  @override
  String get currency_GEL => 'Lari georgiano';

  @override
  String get currency_GHS => 'Cedi ghanés';

  @override
  String get currency_GIP => 'Libra gibraltareña';

  @override
  String get currency_GMD => 'Dalasi gambiano';

  @override
  String get currency_GNF => 'Franco guineano';

  @override
  String get currency_GTQ => 'Quetzal guatemalteco';

  @override
  String get currency_GYD => 'Dólar guyanés';

  @override
  String get currency_HKD => 'Dólar de Hong Kong';

  @override
  String get currency_HNL => 'Lempira hondureño';

  @override
  String get currency_HTG => 'Gourde haitiano';

  @override
  String get currency_HUF => 'Florín húngaro';

  @override
  String get currency_IDR => 'Rupia indonesia';

  @override
  String get currency_ILS => 'Nuevo shekel israelí';

  @override
  String get currency_INR => 'Rupia india';

  @override
  String get currency_IQD => 'Dinar iraquí';

  @override
  String get currency_IRR => 'Rial iraní';

  @override
  String get currency_ISK => 'Corona islandesa';

  @override
  String get currency_JMD => 'Dólar jamaiquino';

  @override
  String get currency_JOD => 'Dinar jordano';

  @override
  String get currency_JPY => 'Yen japonés';

  @override
  String get currency_KES => 'Chelín keniano';

  @override
  String get currency_KGS => 'Som kirguís';

  @override
  String get currency_KHR => 'Riel camboyano';

  @override
  String get currency_KID => 'Dólar kiribatí';

  @override
  String get currency_KMF => 'Franco comorense';

  @override
  String get currency_KPW => 'Won norcoreano';

  @override
  String get currency_KRW => 'Won surcoreano';

  @override
  String get currency_KWD => 'Dinar kuwaití';

  @override
  String get currency_KYD => 'Dólar caimán';

  @override
  String get currency_KZT => 'Tenge kazajo';

  @override
  String get currency_LAK => 'Kip laosiano';

  @override
  String get currency_LBP => 'Libra libanesa';

  @override
  String get currency_LKR => 'Rupia de Sri Lanka';

  @override
  String get currency_LRD => 'Dólar liberiano';

  @override
  String get currency_LSL => 'Loti lesothense';

  @override
  String get currency_LYD => 'Dinar libio';

  @override
  String get currency_MAD => 'Dírham marroquí';

  @override
  String get currency_MDL => 'Leu moldavo';

  @override
  String get currency_MGA => 'Ariary malgache';

  @override
  String get currency_MKD => 'Denar macedonio';

  @override
  String get currency_MMK => 'Kyat birmano';

  @override
  String get currency_MNT => 'Tugrik mongol';

  @override
  String get currency_MOP => 'Pataca macaense';

  @override
  String get currency_MRU => 'Ouguiya mauritano';

  @override
  String get currency_MUR => 'Rupia mauriciana';

  @override
  String get currency_MVR => 'Rufiyaa maldiva';

  @override
  String get currency_MWK => 'Kwacha malauí';

  @override
  String get currency_MXN => 'Peso mexicano';

  @override
  String get currency_MYR => 'Ringgit malayo';

  @override
  String get currency_MZN => 'Metical mozambiqueño';

  @override
  String get currency_NAD => 'Dólar namibio';

  @override
  String get currency_NGN => 'Naira nigeriana';

  @override
  String get currency_NIO => 'Córdoba nicaragüense';

  @override
  String get currency_NOK => 'Corona noruega';

  @override
  String get currency_NPR => 'Rupia nepalí';

  @override
  String get currency_NZD => 'Dólar neozelandés';

  @override
  String get currency_OMR => 'Rial omaní';

  @override
  String get currency_PAB => 'Balboa panameño';

  @override
  String get currency_PEN => 'Sol peruano';

  @override
  String get currency_PGK => 'Kina papú';

  @override
  String get currency_PHP => 'Peso filipino';

  @override
  String get currency_PKR => 'Rupia pakistaní';

  @override
  String get currency_PLN => 'Zloty polaco';

  @override
  String get currency_PYG => 'Guaraní paraguayo';

  @override
  String get currency_QAR => 'Riyal catarí';

  @override
  String get currency_RON => 'Leu rumano';

  @override
  String get currency_RSD => 'Dinar serbio';

  @override
  String get currency_RUB => 'Rublo ruso';

  @override
  String get currency_RWF => 'Franco ruandés';

  @override
  String get currency_SAR => 'Riyal saudí';

  @override
  String get currency_SBD => 'Dólar de las Islas Salomón';

  @override
  String get currency_SCR => 'Rupia seychellense';

  @override
  String get currency_SDG => 'Libra sudanesa';

  @override
  String get currency_SEK => 'Corona sueca';

  @override
  String get currency_SGD => 'Dólar singapurense';

  @override
  String get currency_SHP => 'Libra de Santa Elena';

  @override
  String get currency_SLE => 'Leone sierraleonés';

  @override
  String get currency_SLL => 'Leone sierraleonés (anterior)';

  @override
  String get currency_SOS => 'Chelín somalí';

  @override
  String get currency_SRD => 'Dólar surinamés';

  @override
  String get currency_SSP => 'Libra sursudanesa';

  @override
  String get currency_STN => 'Dobra santotomense';

  @override
  String get currency_SVC => 'Colón salvadoreño';

  @override
  String get currency_SYP => 'Libra siria';

  @override
  String get currency_SZL => 'Lilangeni suazi';

  @override
  String get currency_THB => 'Baht tailandés';

  @override
  String get currency_TJS => 'Somoni tayiko';

  @override
  String get currency_TMT => 'Manat turkmeno';

  @override
  String get currency_TND => 'Dinar tunecino';

  @override
  String get currency_TOP => 'Pa’anga tongano';

  @override
  String get currency_TRY => 'Lira turca';

  @override
  String get currency_TTD => 'Dólar trinitense';

  @override
  String get currency_TVD => 'Dólar tuvaluano';

  @override
  String get currency_TWD => 'Dólar taiwanés';

  @override
  String get currency_TZS => 'Chelín tanzano';

  @override
  String get currency_UAH => 'Grivna ucraniana';

  @override
  String get currency_UGX => 'Chelín ugandés';

  @override
  String get currency_USD => 'Dólar estadounidense';

  @override
  String get currency_UYU => 'Peso uruguayo';

  @override
  String get currency_UZS => 'Som uzbeko';

  @override
  String get currency_VED => 'Bolívar venezolano';

  @override
  String get currency_VES => 'Bolívar soberano venezolano';

  @override
  String get currency_VND => 'Dong vietnamita';

  @override
  String get currency_VUV => 'Vatu vanuatuense';

  @override
  String get currency_WST => 'Tala samoano';

  @override
  String get currency_XAF => 'Franco CFA de África Central';

  @override
  String get currency_XOF => 'Franco CFA de África Occidental';

  @override
  String get currency_XPF => 'Franco CFP';

  @override
  String get currency_YER => 'Rial yemení';

  @override
  String get currency_ZAR => 'Rand sudafricano';

  @override
  String get currency_ZMW => 'Kwacha zambiano';

  @override
  String get currency_ZWL => 'Dólar zimbabuense';

  @override
  String get search_currency => 'Buscar moneda…';

  @override
  String get clear_filters => 'Restablecer';

  @override
  String get filters => 'Filtros';

  @override
  String get empty_expenses_title => 'Aún no hay gastos';

  @override
  String get empty_expenses_subtitle =>
      'Añade el primero: lo encontrarás aquí.';

  @override
  String get add_first_expense_button => 'Añadir gasto';

  @override
  String get show_search => 'Mostrar barra de búsqueda';

  @override
  String get whats_new_title => 'Novedades';

  @override
  String get changelog_title => 'Registro de cambios';

  @override
  String get expenses_map => 'Mapa de gastos';

  @override
  String get no_locations_available => 'Sin lugares';

  @override
  String get no_locations_subtitle =>
      'Añade un lugar a tus gastos para verlos en el mapa';

  @override
  String expense_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gastos',
      one: '1 gasto',
    );
    return '$_temp0';
  }

  @override
  String get check_for_updates => 'Buscar actualizaciones';

  @override
  String get check_for_updates_desc => 'Busca una nueva versión';

  @override
  String get update_available => 'Actualización disponible';

  @override
  String get update_available_desc =>
      'Una nueva versión de la app está disponible';

  @override
  String get no_update_available => 'App actualizada';

  @override
  String get update_now => 'Actualizar ahora';

  @override
  String get update_later => 'Más tarde';

  @override
  String get checking_for_updates => 'Buscando actualizaciones…';

  @override
  String get update_error => 'No se pudieron buscar actualizaciones';

  @override
  String get update_downloading => 'Descargando…';

  @override
  String get update_ready_to_install => 'Actualización lista para instalar';

  @override
  String get update_ready_to_install_desc =>
      'La descarga ha finalizado. Instálala para completar la actualización.';

  @override
  String get update_installing => 'Instalando…';

  @override
  String get update_install => 'Instalar actualización';

  @override
  String get send_reminder => 'Enviar recordatorio';

  @override
  String get notification_enabled_desc => 'Gastos de hoy en una notificación';

  @override
  String get group_type => 'Tipo';

  @override
  String get group_type_travel => 'Viaje';

  @override
  String get group_type_personal => 'Personal';

  @override
  String get group_type_family => 'Familia';

  @override
  String get group_type_other => 'Otro';

  @override
  String get category_travel_transport => 'Transporte';

  @override
  String get category_travel_accommodation => 'Alojamiento';

  @override
  String get category_travel_restaurants => 'Restaurantes';

  @override
  String get category_personal_shopping => 'Compras';

  @override
  String get category_personal_health => 'Salud';

  @override
  String get category_personal_entertainment => 'Entretenimiento';

  @override
  String get category_family_groceries => 'Comestibles';

  @override
  String get category_family_home => 'Casa';

  @override
  String get category_family_bills => 'Facturas';

  @override
  String get category_other_misc => 'Varios';

  @override
  String get category_other_utilities => 'Suministros';

  @override
  String get category_other_services => 'Servicios';

  @override
  String get attachments => 'Adjuntos';

  @override
  String get delete_attachment => 'Eliminar adjunto';

  @override
  String get share_attachment => 'Compartir adjunto';

  @override
  String get delete_attachment_confirm_title => '¿Eliminar el adjunto?';

  @override
  String get delete_attachment_confirm_message =>
      'El adjunto se eliminará del gasto.';

  @override
  String get attachment_source => 'Añadir adjunto';

  @override
  String get from_files => 'Desde un archivo';

  @override
  String get expense => 'Gasto';

  @override
  String get notification_enabled => 'Notificación persistente';

  @override
  String notification_daily_spent(String amount) {
    return 'Gastos de hoy: $amount';
  }

  @override
  String get notification_add_expense => 'Añadir gasto';

  @override
  String get notification_disable => 'Desactivar';

  @override
  String get wizard_group_creation_title => 'Nuevo grupo';

  @override
  String get wizard_skip => 'Omitir';

  @override
  String get wizard_user_name_welcome => '¡Hola!';

  @override
  String get wizard_user_name_label => 'Tu nombre (opcional)';

  @override
  String get wizard_user_name_hint => 'Ej. Carlos';

  @override
  String get wizard_participants_section_title => '¿Quién participa?';

  @override
  String get wizard_participants_section_hint =>
      'Añade amigos o compañeros. Puedes modificarlos después.';

  @override
  String get danger_zone => 'Zona de peligro';

  @override
  String get export_options_desc => 'Descarga o comparte los gastos';

  @override
  String get export_csv_description => 'Formato hoja de cálculo';

  @override
  String get export_ofx_description => 'Formato bancario';

  @override
  String get export_markdown_description => 'Formato documento';

  @override
  String get save_label => 'Guardar';

  @override
  String get sync_title => 'Sincronización';

  @override
  String get sync_settings_desc => 'Wi-Fi, Bluetooth o Google Drive';

  @override
  String get sync_multiuser_title => 'Sincroniza con otros';

  @override
  String get sync_multiuser_description => 'Grupos por Wi-Fi o Bluetooth';

  @override
  String get sync_multidevice_title => 'Sincroniza dispositivos';

  @override
  String get sync_multidevice_description =>
      'Sincroniza tus dispositivos con Drive';

  @override
  String get sync_local_title => 'Sincronizar por Wi-Fi';

  @override
  String get sync_local_description => 'Automática en la misma Wi-Fi';

  @override
  String get sync_cloud_title => 'Google Drive';

  @override
  String get sync_cloud_description => 'Sincronización vía Google Drive';

  @override
  String get sync_cloud_scope_description =>
      'Sincroniza todos tus grupos a la vez (con Wi-Fi y Bluetooth eliges grupo por grupo)';

  @override
  String get sync_cloud_enable => 'Activa la sincronización con Google Drive';

  @override
  String get sync_cloud_privacy =>
      'Tus datos se guardan en tu Google Drive personal, no en servidores de terceros.';

  @override
  String sync_cloud_signed_in_as(String email) {
    return 'Sesión iniciada como $email';
  }

  @override
  String get sync_cloud_sign_in_failed =>
      'El inicio de sesión de Google falló o fue cancelado';

  @override
  String get sync_history_title => 'Historial de sincronizaciones';

  @override
  String sync_history_group_desc(String groupTitle) {
    return 'Sincronizaciones de «$groupTitle»';
  }

  @override
  String get sync_status_syncing => 'Sincronizando…';

  @override
  String get sync_now => 'Sincronizar ahora';

  @override
  String sync_last_sync(String time) {
    return 'Última sincronización: $time';
  }

  @override
  String get sync_bt_title => 'Bluetooth';

  @override
  String get sync_bt_description => 'Manual, con dispositivos cercanos';

  @override
  String get sync_bt_searching => 'Buscando dispositivos cercanos…';

  @override
  String get sync_bt_advertise_waiting => 'Esperando un dispositivo cercano…';

  @override
  String get sync_bt_sync_with => 'Sincronizar';

  @override
  String get sync_bt_completed => 'Sincronización completada';

  @override
  String sync_bt_received_sent(int received, int sent) {
    return 'Recibidos $received cambios, enviados $sent';
  }

  @override
  String get sync_bt_error => 'No se pudo sincronizar';

  @override
  String get sync_bt_error_detail =>
      'No se pudo conectar. Comprueba que el Bluetooth del teléfono esté activado e inténtalo de nuevo.';

  @override
  String get sync_bt_retry => 'Reintentar';

  @override
  String get sync_bt_permission_denied =>
      'Caravella no tiene los permisos «Dispositivos cercanos» y «Ubicación»: concédelos en los ajustes del teléfono';

  @override
  String get sync_history_empty => 'Sin sincronizaciones';

  @override
  String get sync_channel_lan => 'LAN';

  @override
  String get sync_channel_bluetooth => 'Bluetooth';

  @override
  String get sync_channel_cloud => 'Nube';

  @override
  String sync_records_exchanged(int sent, int received) {
    return '$sent enviados, $received recibidos';
  }

  @override
  String get sync_group_shared => 'Compartido';

  @override
  String get sync_group_enable => 'Compartir este grupo';

  @override
  String get sync_group_enable_desc => 'Con los dispositivos que invites';

  @override
  String get sync_group_needs_channel =>
      'En Sincroniza con otros la sincronización por Wi-Fi y por Bluetooth está apagada';

  @override
  String get sync_qr_show_button => 'Mostrar código QR';

  @override
  String get sync_qr_scan_button => 'Escanear código QR';

  @override
  String get sync_qr_show_title => 'Emparejar un dispositivo';

  @override
  String get sync_qr_show_description =>
      'Escanea este código desde otro dispositivo en la misma red Wi-Fi para emparejarlo con la sincronización';

  @override
  String sync_qr_sharing_group(String groupTitle) {
    return 'Compartiendo «$groupTitle»';
  }

  @override
  String sync_qr_expires_in(String time) {
    return 'Caduca en $time';
  }

  @override
  String get sync_qr_expired_title => 'Código caducado';

  @override
  String get sync_qr_expired_desc =>
      'Genera un código nuevo para seguir emparejando';

  @override
  String get sync_qr_regenerate_button => 'Generar código nuevo';

  @override
  String get sync_qr_no_network =>
      'Conecta el teléfono a una red Wi-Fi para crear el QR';

  @override
  String get sync_qr_scan_title => 'Escanea el código de emparejamiento';

  @override
  String get sync_qr_scan_description => 'Escanea el QR del otro dispositivo';

  @override
  String sync_qr_pair_success(String deviceName) {
    return 'Emparejado con $deviceName';
  }

  @override
  String get sync_qr_pair_failed =>
      'Error al emparejar — asegúrate de que ambos dispositivos estén en la misma red Wi-Fi';

  @override
  String get sync_qr_pair_expired =>
      'Este código de emparejamiento ha caducado — pide al otro dispositivo que muestre uno nuevo';

  @override
  String get sync_qr_pair_emulator_host =>
      'Este código se generó en un emulador de Android, que no se puede alcanzar desde otros dispositivos — empareja usando dos dispositivos físicos en la misma red Wi-Fi';

  @override
  String get sync_qr_emulator_warning =>
      'Este dispositivo es un emulador de Android — su dirección normalmente no es alcanzable desde otros dispositivos, por lo que el emparejamiento podría fallar';

  @override
  String get sync_paired_devices_title => 'Dispositivos emparejados';

  @override
  String get sync_paired_devices_empty => 'Aún no hay dispositivos emparejados';

  @override
  String get sync_paired_devices_remove => 'Quitar emparejamiento';

  @override
  String get search_expenses => 'Buscar gastos';

  @override
  String search_in_group(String groupName) {
    return 'Buscar en $groupName';
  }

  @override
  String get has_attachment => 'Con adjunto';

  @override
  String get has_location => 'Con lugar';

  @override
  String get search_no_results => 'No se encontraron gastos';

  @override
  String get search_no_results_hint =>
      'Prueba diferentes términos o ajusta los filtros';

  @override
  String get voice_input_button => 'Añadir por voz';

  @override
  String get voice_input_listening => 'Escuchando…';

  @override
  String get voice_input_tap_to_speak => 'Toca para hablar';

  @override
  String get voice_input_processing => 'Procesando…';

  @override
  String get voice_input_error => 'Error de reconocimiento de voz';

  @override
  String get voice_input_permission_denied =>
      'Micrófono no permitido: actívalo en los ajustes del teléfono';

  @override
  String get voice_input_not_available => 'Reconocimiento de voz no disponible';

  @override
  String get voice_input_no_speech =>
      'No he escuchado nada. Inténtalo de nuevo.';

  @override
  String get voice_input_hint =>
      'Prueba a decir: «50 euros por la cena en el restaurante»';

  @override
  String get voice_add_expense => 'Añadir por voz';

  @override
  String get voice_expense_saved => 'Gasto guardado';

  @override
  String get voice_expense_needs_more_info =>
      'Faltan algunos datos: completa el gasto';

  @override
  String get from_unsplash => 'Desde Unsplash';

  @override
  String get unsplash_search_hint => 'Buscar fotos en Unsplash…';

  @override
  String get unsplash_no_results => 'No se encontraron imágenes';

  @override
  String get unsplash_downloading => 'Descargando foto…';

  @override
  String get unsplash_error => 'Error al cargar las imágenes';

  @override
  String get unsplash_photos_by => 'Fotos de';

  @override
  String get unsplash_use_photo => 'Usar esta foto';

  @override
  String get scan_receipt => 'Escanear recibo';

  @override
  String get scanning_receipt => 'Leyendo el recibo…';

  @override
  String get receipt_scan_error => 'No se pudo leer el recibo';

  @override
  String get no_text_found => 'No se encontró texto en la imagen';

  @override
  String get settings_group_templates_manage_title => 'Plantillas de grupo';

  @override
  String get settings_group_templates_manage_desc =>
      'Crea y edita tus plantillas';

  @override
  String get settings_group_templates_page_title => 'Plantillas de grupo';

  @override
  String get settings_group_templates_empty_state => 'Sin plantillas';

  @override
  String get settings_group_templates_add_title => 'Nueva plantilla';

  @override
  String get settings_group_templates_edit_title => 'Editar plantilla';

  @override
  String get settings_group_templates_name_label => 'Nombre de la plantilla';

  @override
  String get settings_group_templates_name_hint => 'Ej. Semana de esquí';

  @override
  String get settings_group_templates_icon_label => 'Icono';

  @override
  String get settings_group_templates_categories_label =>
      'Categorías predeterminadas';

  @override
  String get settings_group_templates_delete_title => 'Eliminar plantilla';

  @override
  String settings_group_templates_delete_message(String templateName) {
    return 'La plantilla «$templateName» se eliminará.';
  }

  @override
  String get clear_dates => 'Quitar fechas';

  @override
  String accessibility_map_marker_expense(String name, String amount) {
    return '$name, $amount';
  }

  @override
  String accessibility_map_marker_group(int count, String place) {
    return '$count gastos, $place';
  }

  @override
  String get nav_home => 'Inicio';

  @override
  String get nav_groups => 'Grupos';

  @override
  String get quick_action_map => 'Mapa';

  @override
  String get quick_action_search => 'Buscar';

  @override
  String new_expense_in_group(String group) {
    return 'Nuevo gasto en $group';
  }

  @override
  String groups_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos activos',
      one: '1 grupo activo',
      zero: 'Ningún grupo activo',
    );
    return '$_temp0';
  }

  @override
  String get get_started_title => 'Primeros pasos';

  @override
  String get_started_progress(int done, int total) {
    return '$done de $total hechos';
  }

  @override
  String get get_started_create_group => 'Crea el grupo';

  @override
  String get get_started_first_expense => 'Añade el primer gasto';

  @override
  String get get_started_participants => 'Añade a los participantes';

  @override
  String get_started_step_done(String step) {
    return '$step, hecho';
  }

  @override
  String get balances => 'Saldos';

  @override
  String get settle_up => 'Para saldar';

  @override
  String get all_settled_up => 'Todo saldado';

  @override
  String balance_gets_back(String name, String amount) {
    return '$name recupera $amount';
  }

  @override
  String balance_owes(String name, String amount) {
    return '$name debe $amount';
  }

  @override
  String balance_even(String name) {
    return '$name está en paz';
  }

  @override
  String settlement_pays(String from, String to, String amount) {
    return '$from paga a $to $amount';
  }

  @override
  String places_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lugares',
      one: '1 lugar',
    );
    return '$_temp0';
  }

  @override
  String get more_options => 'Más opciones';

  @override
  String get highest_expense => 'Gasto más alto';

  @override
  String get most_expensive_day => 'Día más caro';

  @override
  String get chart_day_by_day => 'Día a día';

  @override
  String get this_week => 'Esta semana';

  @override
  String get last_week => 'La semana pasada';

  @override
  String get quick_action_scan => 'Escanear';

  @override
  String get quick_action_voice => 'Voz';

  @override
  String get sync_state_syncing => 'sincronizando';

  @override
  String get sync_state_error =>
      'sincronización fallida, toca para ver detalles';

  @override
  String get share_balances => 'Compartir saldos';

  @override
  String balances_share_title(String group) {
    return '$group · saldos';
  }

  @override
  String balances_share_footer(String total, String perPerson) {
    return 'Total $total · $perPerson por persona';
  }

  @override
  String balance_reminder_message(
    String from,
    String group,
    String amount,
    String to,
  ) {
    return '¡Hola $from! En «$group» debes $amount a $to.';
  }

  @override
  String get chart_week_by_week => 'Semana a semana';

  @override
  String get chart_month_by_month => 'Mes a mes';

  @override
  String get edit => 'Editar';

  @override
  String get recent_searches => 'Búsquedas recientes';

  @override
  String get by_type => 'Por tipo';

  @override
  String get favorites => 'Favoritos';

  @override
  String get all_groups => 'Todos';

  @override
  String get status_label => 'Estado';

  @override
  String show_results(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count resultados',
      one: 'Mostrar 1 resultado',
      zero: 'Sin resultados',
    );
    return '$_temp0';
  }

  @override
  String get expense_details_section => 'Detalles';

  @override
  String get add_expense_button => 'Añadir gasto';

  @override
  String auto_backup_last(String date) {
    return 'Última copia: $date';
  }

  @override
  String get auto_backup_never => 'Aún no hay copia';

  @override
  String get auto_backup_off => 'Apagado: datos fuera de la copia';

  @override
  String get drive_backup_connect => 'Conectar Google Drive';

  @override
  String get drive_backup_connect_desc => 'Copias en una carpeta privada';

  @override
  String get drive_backup_now => 'Guardar en Drive ahora';

  @override
  String get drive_backup_none => 'Aún no hay copias en Drive';

  @override
  String get drive_backup_restore => 'Restaurar desde Drive';

  @override
  String get drive_backup_restore_desc => 'Elige una de las últimas 5 copias';

  @override
  String get drive_backup_weekly => 'Copia semanal';

  @override
  String get drive_backup_weekly_desc => 'Cada semana, al abrir la app';

  @override
  String get drive_backup_disconnect => 'Desconectar';

  @override
  String get drive_backup_error => 'No se pudo conectar con Google Drive';

  @override
  String get expense_more_details => 'Más detalles';

  @override
  String get quick_action_photo => 'Foto';

  @override
  String get photo_add_expense => 'Nuevo gasto con foto del recibo';

  @override
  String get receipt_photo_error => 'No se pudo tomar la foto del recibo';

  @override
  String get crop_hint =>
      'Arrastra y pellizca para elegir la parte que quieres';

  @override
  String get crop_preview => 'Vista previa';

  @override
  String get crop_use_photo => 'Usar esta foto';

  @override
  String get welcome_tagline =>
      'Gastos de viajes, casa y amigos, repartidos de forma justa. Todo se queda en tu teléfono.';

  @override
  String get wizard_name_title => '¿Cómo te llamas?';

  @override
  String get wizard_name_note =>
      'Se queda en tu teléfono. Serás el primer participante de tus grupos.';

  @override
  String get wizard_type_title => '¿Qué tipo de grupo?';

  @override
  String get wizard_type_note =>
      'Define las categorías iniciales: puedes cambiarlas cuando quieras.';

  @override
  String get group_type_personal_desc => 'Solo tus gastos';

  @override
  String get group_type_family_desc => 'Casa, familia, compañeros de piso';

  @override
  String get group_type_travel_desc => 'Vacaciones, findes, excursiones';

  @override
  String get group_type_other_desc => 'Cenas, eventos, regalos';

  @override
  String get wizard_details_title => '¿Cómo lo llamamos?';

  @override
  String get wizard_details_note =>
      'Las fechas sirven para el gráfico de gastos. Puedes cambiarlo todo después.';

  @override
  String wizard_people_you(String name) {
    return '$name (tú)';
  }

  @override
  String get wizard_people_add_hint => 'Nombre de un amigo';

  @override
  String wizard_people_remove(String name) {
    return 'Quitar a $name';
  }

  @override
  String get wizard_dates_add => 'Fechas';

  @override
  String get wizard_continue => 'Continuar';

  @override
  String get wizard_create => 'Crear grupo';

  @override
  String get attachment_take_photo => 'Hacer una foto';

  @override
  String get attachment_record_video => 'Grabar un vídeo';

  @override
  String get place_search_action => 'Buscar un lugar';

  @override
  String get background_photo => 'Foto';

  @override
  String get background_none => 'Ninguno';

  @override
  String get stats_pace_title => 'Ritmo de gasto';

  @override
  String get stats_per_day => 'al día';

  @override
  String get stats_per_month => 'al mes';

  @override
  String stats_pace_days(int count, String range) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Media de $count días',
      one: 'En 1 día',
    );
    return '$_temp0 · $range';
  }

  @override
  String stats_pace_months(int count, String range) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Media de $count meses',
      one: 'En 1 mes',
    );
    return '$_temp0 · $range';
  }

  @override
  String stats_per_expense(String amount) {
    return '$amount por gasto';
  }

  @override
  String stats_active_days(int active, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$active de $total días',
      one: '$active de 1 día',
    );
    return '$_temp0 con gastos';
  }

  @override
  String stats_active_months(int active, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$active de $total meses',
      one: '$active de 1 mes',
    );
    return '$_temp0 con gastos';
  }

  @override
  String get most_expensive_month => 'Mes más caro';

  @override
  String get per_month => '/mes';

  @override
  String get map_location_off =>
      'Activa la ubicación automática para ver los gastos en el mapa';

  @override
  String get map_no_places => 'Aún no hay gastos con un lugar';

  @override
  String get no_active_groups_subtitle =>
      'Crea uno para un viaje, un piso compartido o un evento.';

  @override
  String get export_options_empty => 'Aún no hay gastos para exportar';

  @override
  String get sync_badge_ok => 'sincronizado en las últimas 24 horas';

  @override
  String get sync_badge_failed => 'la última sincronización falló';

  @override
  String get sync_badge_stale => 'sin sincronizar en las últimas 24 horas';

  @override
  String sync_group_received(String from, String title) {
    return '$from ha compartido “$title” contigo';
  }

  @override
  String sync_group_received_anon(String title) {
    return 'Han compartido “$title” contigo';
  }

  @override
  String sync_group_unshared(String from, String title) {
    return '$from dejó de compartir “$title” con este teléfono. Tu copia se queda aquí.';
  }

  @override
  String sync_device_forgot_you(String from) {
    return '$from quitó este teléfono de sus dispositivos. Tus grupos se quedan aquí tal como están.';
  }

  @override
  String get group_welcome_title => 'Te has unido al grupo';

  @override
  String group_welcome_body(
    String from,
    String people,
    String expenses,
    String total,
  ) {
    return 'Compartido por $from: $people, $expenses, $total hasta ahora. Los gastos que añadas aquí llegan también a los otros dispositivos.';
  }

  @override
  String group_welcome_body_anon(String people, String expenses, String total) {
    return '$people, $expenses, $total hasta ahora. Los gastos que añadas aquí llegan también a los otros dispositivos.';
  }

  @override
  String get toast_open => 'Abrir';

  @override
  String stats_per_person(String amount) {
    return '$amount por persona';
  }

  @override
  String get balances_share_per_person => 'Parte por persona';

  @override
  String balances_share_basis(int count) {
    return 'El total dividido entre $count';
  }

  @override
  String attachment_remove(String name) {
    return 'Quitar $name';
  }

  @override
  String get keep_editing => 'Seguir editando';

  @override
  String get delete_expense_confirm_title => '¿Eliminar el gasto?';

  @override
  String get delete_group_confirm_title => '¿Eliminar el grupo?';

  @override
  String get settings_group_templates_delete_confirm_title =>
      '¿Eliminar la plantilla?';

  @override
  String get import_replace => 'Reemplazar';

  @override
  String attachment_limit(int count) {
    return 'Puedes añadir hasta $count adjuntos';
  }

  @override
  String get attachment_add_error => 'No se pudo añadir el adjunto';

  @override
  String get attachment_share_error => 'No se pudo compartir el adjunto';

  @override
  String get attachment_open_error => 'No se pudo abrir el archivo';

  @override
  String get location_permission_denied =>
      'Permite el acceso a la ubicación para añadir el lugar';

  @override
  String get location_service_disabled =>
      'La ubicación está desactivada: actívala para añadir el lugar';

  @override
  String get unsplash_load_more_error => 'No se pudieron cargar más fotos';

  @override
  String get unsplash_retry => 'Reintentar';

  @override
  String get settings_app_section => 'Caravella';

  @override
  String get settings_project_section => 'Proyecto de código abierto';

  @override
  String get settings_rate_title => 'Valora Caravella';

  @override
  String get settings_rate_desc => 'Deja una reseña en Google Play';

  @override
  String get settings_fdroid_title => 'Caravella en F-Droid';

  @override
  String get settings_fdroid_desc =>
      'La página de la app en el catálogo de F-Droid';

  @override
  String settings_whats_new_version(String version) {
    return 'Novedades de la versión $version';
  }

  @override
  String get settings_whats_new_desc => 'Qué ha cambiado en esta versión';

  @override
  String settings_footer_version(String version) {
    return 'Caravella $version';
  }

  @override
  String settings_made_by(String name) {
    return 'Hecha por $name';
  }

  @override
  String get duplicate_participant_name => 'Ya hay alguien con este nombre';

  @override
  String get duplicate_category_name => 'Ya hay una categoría con este nombre';

  @override
  String cannot_delete_participant_paid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pagó $count gastos: no se puede eliminar',
      one: 'Pagó 1 gasto: no se puede eliminar',
    );
    return '$_temp0';
  }

  @override
  String cannot_delete_category_used(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usada en $count gastos: no se puede eliminar',
      one: 'Usada en 1 gasto: no se puede eliminar',
    );
    return '$_temp0';
  }

  @override
  String get location_off_short => 'Ubicación desactivada';

  @override
  String get location_not_allowed_short => 'Ubicación no permitida';

  @override
  String get location_not_found_short => 'Ubicación no encontrada';

  @override
  String get sync_qr_scan_again => 'Escanear de nuevo';

  @override
  String get permission_camera_title => '¿Permitir la cámara?';

  @override
  String get permission_camera_message =>
      'Caravella usa la cámara para leer los tickets. El acceso está desactivado: puedes activarlo en los ajustes del teléfono.';

  @override
  String get permission_camera_qr_message =>
      'Caravella usa la cámara para leer el QR del otro teléfono. El acceso está desactivado: puedes activarlo en los ajustes del teléfono.';

  @override
  String get permission_photos_title => '¿Permitir el acceso a las fotos?';

  @override
  String get permission_photos_message =>
      'Caravella usa tus fotos para leer un ticket que ya fotografiaste. El acceso está desactivado: puedes activarlo en los ajustes del teléfono.';

  @override
  String get permission_notifications_title => '¿Permitir las notificaciones?';

  @override
  String get permission_notifications_message =>
      'Para mantener el grupo en las notificaciones, Caravella tiene que poder mostrarlas. Están desactivadas: puedes activarlas en los ajustes del teléfono.';

  @override
  String get permission_location_title => '¿Permitir la ubicación?';

  @override
  String get permission_location_message =>
      'Caravella usa la ubicación para añadir dónde hiciste un gasto. El acceso está desactivado: puedes activarlo en los ajustes del teléfono.';

  @override
  String get permission_open_settings => 'Abrir ajustes';

  @override
  String get permission_not_now => 'Ahora no';

  @override
  String get undo => 'Deshacer';

  @override
  String group_archived_toast(String title) {
    return '«$title» archivado';
  }

  @override
  String group_unarchived_toast(String title) {
    return '«$title» sacado del archivo';
  }

  @override
  String group_deleted_toast(String title) {
    return '«$title» eliminado';
  }

  @override
  String group_deleted_elsewhere(String title) {
    return '“$title” se eliminó en otro dispositivo';
  }

  @override
  String get group_save_error => 'No se pudo guardar el grupo';

  @override
  String get template_save_error => 'No se pudo guardar la plantilla';

  @override
  String get template_delete_error => 'No se pudo eliminar la plantilla';

  @override
  String get groups_load_error => 'No se pudieron cargar los grupos';

  @override
  String get group_not_found_toast => 'Este grupo ya no está';

  @override
  String get add_name_error => 'No se pudo añadir, inténtalo de nuevo';

  @override
  String file_saved(String file) {
    return '«$file» guardado';
  }

  @override
  String file_saved_in(String file, String folder) {
    return '«$file» guardado en $folder';
  }

  @override
  String get sync_to_fix_title => 'Por resolver';

  @override
  String get sync_unknown_device => 'Dispositivo desconocido';

  @override
  String sync_problem_not_shared(String device) {
    return '$device envió este grupo, pero aquí no está compartido con ese dispositivo: compártelo de nuevo';
  }

  @override
  String get sync_problem_unreadable =>
      'No se pudo leer: actualiza Caravella en ambos dispositivos';

  @override
  String get sync_problem_not_paired =>
      'Ya no está emparejado: vuelve a emparejarlo desde Configuración › Sincronización';

  @override
  String get sync_problem_peer_error =>
      'El otro dispositivo respondió con un error: inténtalo más tarde';

  @override
  String get sync_problem_cloud =>
      'No se pudo acceder a Google Drive: revisa la conexión';

  @override
  String get sync_problem_failed => 'La sincronización no se completó';

  @override
  String get sync_history_failed => 'no se completó';

  @override
  String background_unsplash_search(String name) {
    return 'Buscar «$name»';
  }

  @override
  String get background_default_travel =>
      'Ahora: azul cielo, elegido para los viajes';

  @override
  String get background_default_family =>
      'Ahora: verde salvia, elegido para las familias';

  @override
  String get background_default_personal =>
      'Ahora: lavanda, elegido para los grupos personales';

  @override
  String get background_default_other =>
      'Ahora: albaricoque, elegido para este tipo de grupo';

  @override
  String get sync_invite_button => 'Invitar un dispositivo';

  @override
  String get sync_invite_button_desc =>
      'Con el QR o por Bluetooth, si estáis cerca';

  @override
  String get sync_invite_button_desc_wifi => 'Con el QR, en la misma Wi-Fi';

  @override
  String sync_invite_title(String title) {
    return 'Invitar a «$title»';
  }

  @override
  String get sync_invite_other_phone =>
      'En el otro teléfono: Configuración › Sincronización › Unirse a un grupo';

  @override
  String get sync_invite_nearby_title => 'Visible para teléfonos cercanos';

  @override
  String get sync_invite_nearby_desc =>
      'Sin la misma Wi-Fi, te encuentran por Bluetooth';

  @override
  String sync_invite_nearby_syncing(String device) {
    return 'Sincronizando con $device…';
  }

  @override
  String get sync_invite_closes =>
      'Se cierra solo cuando el otro teléfono se une';

  @override
  String get sync_invite_qr_off =>
      'Para el QR, activa «Sincronizar por Wi-Fi» en Sincroniza con otros';

  @override
  String get sync_join_button => 'Unirse a un grupo';

  @override
  String get sync_join_button_desc =>
      'Escanea el QR o elige un teléfono cercano';

  @override
  String get sync_join_scan_hint => 'Apunta al QR que muestra el otro teléfono';

  @override
  String get sync_join_nearby_title => 'O un teléfono cercano';

  @override
  String get sync_join_searching => 'Buscando…';

  @override
  String get sync_join_nearby_hint =>
      'Aquí aparecen los teléfonos con «Invitar» abierto';

  @override
  String get sync_join_peer_paired => 'Ya vinculado · actualiza los grupos';

  @override
  String get sync_join_action => 'Unirse';

  @override
  String get sync_join_update => 'Actualizar';

  @override
  String sync_join_done(String device) {
    return 'Sincronizado con $device';
  }

  @override
  String get sync_join_qr_off =>
      'Para unirte con el QR, activa «Sincronizar por Wi-Fi»';

  @override
  String get sync_join_turn_on => 'Activar';

  @override
  String get sync_privacy_section => 'Cómo puede sincronizar Caravella';

  @override
  String get sync_wifi_switch_desc =>
      'En la misma red, los grupos compartidos se actualizan solos';

  @override
  String get sync_bt_switch_desc =>
      'Solo mientras «Invitar un dispositivo» o «Unirse a un grupo» están abiertos';

  @override
  String get sync_privacy_footer =>
      'Con las dos apagadas, Caravella no es visible para otros teléfonos y no recibe nada. El Wi-Fi y el Bluetooth del teléfono no cambian.';

  @override
  String get sync_group_open_settings => 'Activar en Configuración';

  @override
  String get sync_bt_off_title => 'Sincronización Bluetooth apagada';

  @override
  String get sync_bt_off_desc =>
      'Hace falta si los teléfonos no están en la misma red Wi-Fi';

  @override
  String get sync_bt_switch_title => 'Sincronizar por Bluetooth';

  @override
  String get sync_join_turn_on_wifi => 'Activar sincronización Wi-Fi';

  @override
  String get sync_shared_with => 'Compartido con';

  @override
  String get sync_device_synced_now => 'Actualizado ahora';

  @override
  String sync_device_synced_ago(String ago) {
    return 'Actualizado hace $ago';
  }

  @override
  String sync_device_never(String date) {
    return 'Nunca actualizado · vinculado $date';
  }

  @override
  String get sync_device_failed => 'El último intercambio no se completó';

  @override
  String get sync_device_tap_hint =>
      'Toca un dispositivo para actualizarlo o quitarlo del grupo.';

  @override
  String get sync_device_last_update => 'Última actualización';

  @override
  String get sync_device_paired_on => 'Vinculado';

  @override
  String get sync_device_groups => 'Grupos compartidos';

  @override
  String get sync_device_never_short => 'Nunca';

  @override
  String get sync_device_update_now => 'Actualizar ahora';

  @override
  String get sync_device_update_hint =>
      'En la misma Wi-Fi. Si no, abre «Unirse a un grupo» junto al otro teléfono.';

  @override
  String get sync_device_update_wifi_off =>
      'Activa «Sincronizar por Wi-Fi» para actualizar desde aquí, o abre «Unirse a un grupo» junto al otro teléfono.';

  @override
  String sync_device_unreachable(String device) {
    return '$device no está ahora en tu red Wi-Fi';
  }

  @override
  String sync_device_remove_from(String group) {
    return 'Quitar de «$group»';
  }

  @override
  String sync_device_remove_title(String device, String group) {
    return '¿Quitar $device de «$group»?';
  }

  @override
  String get sync_device_remove_body =>
      'Ya no recibirá los cambios de este grupo y tú no recibirás los suyos. Los gastos que ya tiene se quedan en su teléfono.';

  @override
  String get sync_device_remove_confirm => 'Quitar';

  @override
  String get sync_device_forget => 'Olvidar el dispositivo';

  @override
  String sync_device_forget_title(String device) {
    return '¿Olvidar $device?';
  }

  @override
  String get sync_device_forget_body =>
      'Se quita de todos los grupos compartidos. Para volver a sincronizar tendrás que invitarlo.';

  @override
  String get sync_device_forget_confirm => 'Olvidar';

  @override
  String sync_device_removed(String device) {
    return '$device quitado del grupo';
  }

  @override
  String sync_device_forgotten(String device) {
    return '$device olvidado';
  }

  @override
  String get sync_device_forget_hint =>
      'Toca un dispositivo para actualizarlo u olvidarlo: se quita de todos los grupos.';

  @override
  String get sync_device_update_hint_bt =>
      'En la misma red Wi-Fi, o juntos por Bluetooth.';

  @override
  String get sync_update_bt_hint =>
      '«Sincronizar por Wi-Fi» está desactivado: se actualizará por Bluetooth, con los teléfonos juntos.';

  @override
  String get sync_update_step_wifi => 'Wi-Fi';

  @override
  String get sync_update_wifi_skipped_off =>
      'Omitido · «Sincronizar por Wi-Fi» está desactivado';

  @override
  String get sync_update_wifi_skipped_away => 'Omitido · no está en tu red';

  @override
  String get sync_update_step_bluetooth => 'Bluetooth';

  @override
  String get sync_update_bt_close => 'Mantén los teléfonos cerca';

  @override
  String get sync_update_bt_found => 'Encontrado · intercambiando gastos';

  @override
  String sync_update_bt_done(int received, int sent) {
    return 'Recibidos $received, enviados $sent';
  }

  @override
  String sync_update_bt_instruction_group(String device, String group) {
    return 'En $device abre Caravella › $group › Sincronización, toca tu teléfono y luego Actualizar ahora';
  }

  @override
  String sync_update_bt_instruction_settings(String device) {
    return 'En $device abre Caravella › Configuración › Sincronización › Sincroniza con otros, toca tu teléfono y luego Actualizar ahora';
  }

  @override
  String get sync_shared_empty_title => 'Todavía con nadie';

  @override
  String get sync_shared_empty_body =>
      'Invita a quienes comparten gastos contigo: veréis los mismos gastos, cada uno en su teléfono.';

  @override
  String get sync_invite_another => 'Invitar otro dispositivo';

  @override
  String get sync_settings_desc_wifi => 'Wi-Fi';

  @override
  String get sync_settings_desc_wifi_bt => 'Wi-Fi o Bluetooth';

  @override
  String get sync_settings_desc_wifi_drive => 'Wi-Fi o Google Drive';

  @override
  String get sync_multiuser_description_wifi => 'Grupos por Wi-Fi';

  @override
  String get sync_privacy_footer_wifi =>
      'Con el interruptor apagado, Caravella no es visible para otros teléfonos y no recibe nada. El Wi-Fi del teléfono no cambia.';

  @override
  String get settle_mark_paid => 'Marcar como pagado';

  @override
  String get settle_mark_unpaid => 'Marcar como pendiente';

  @override
  String settle_paid_on(String date) {
    return 'Pagado · $date';
  }

  @override
  String settlement_paid(String from, String to, String amount) {
    return '$from pagó $amount a $to';
  }

  @override
  String balance_paid_total(String amount) {
    return 'Ha puesto $amount';
  }

  @override
  String get budget => 'Presupuesto';

  @override
  String get budget_none => 'Ninguno';

  @override
  String get budget_sheet_description =>
      'Cuánto pensáis gastar. En Estadísticas veis cómo va.';

  @override
  String get budget_period_total => 'En total';

  @override
  String get budget_period_monthly => 'Al mes';

  @override
  String get budget_period_weekly => 'A la semana';

  @override
  String get budget_period_daily => 'Al día';

  @override
  String get budget_amount_total => 'Importe para todo el grupo';

  @override
  String get budget_amount_monthly => 'Importe al mes';

  @override
  String get budget_amount_weekly => 'Importe a la semana';

  @override
  String get budget_amount_daily => 'Importe al día';

  @override
  String get budget_remove => 'Quitar presupuesto';

  @override
  String get budget_change => 'Cambiar presupuesto';

  @override
  String budget_spent_of_share(String spent, String share) {
    return '$spent gastados de $share previstos';
  }

  @override
  String get budget_left => 'quedan';

  @override
  String get budget_over => 'por encima del presupuesto';

  @override
  String budget_bar_semantics(int spent, int elapsed) {
    return 'Gastado el $spent% del presupuesto, pasado el $elapsed% del periodo';
  }

  @override
  String budget_bar_semantics_spent(int spent) {
    return 'Gastado el $spent% del presupuesto';
  }

  @override
  String get budget_set_dates_hint =>
      'Pon las fechas del grupo para ver cuánto podéis gastar al día.';

  @override
  String budget_rate_total(String amount) {
    return '$amount en total';
  }

  @override
  String budget_rate_monthly(String amount) {
    return '$amount al mes';
  }

  @override
  String budget_rate_weekly(String amount) {
    return '$amount a la semana';
  }

  @override
  String budget_rate_daily(String amount) {
    return '$amount al día';
  }

  @override
  String get budget_run_out => 'El presupuesto se ha acabado';

  @override
  String budget_so_far_per_day(String amount) {
    return 'Hasta ahora $amount al día';
  }

  @override
  String get budget_on_track => 'en línea';

  @override
  String get budget_above_plan => 'un poco por encima de lo previsto';

  @override
  String get budget_not_set => 'Sin definir';

  @override
  String get budget_past_months => 'Los meses anteriores';

  @override
  String get budget_past_weeks => 'Las semanas anteriores';

  @override
  String get budget_past_days => 'Los días anteriores';

  @override
  String budget_past_semantics(String period, String spent, String budget) {
    return '$period: $spent de $budget';
  }

  @override
  String get budget_stay_within => 'Para no pasarte del presupuesto';

  @override
  String get budget_per_day_to_end => 'al día de aquí al final';

  @override
  String get budget_per_day_so_far => 'al día hasta ahora';

  @override
  String budget_pace_runs_out(String date) {
    return 'A este ritmo el presupuesto se acaba hacia el $date';
  }

  @override
  String get budget_pace_lasts =>
      'A este ritmo el presupuesto llega hasta el final';

  @override
  String budget_days_left(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'quedan $count días',
      one: 'último día',
    );
    return '$_temp0';
  }

  @override
  String budget_restarts(String date) {
    return 'Vuelve a empezar el $date';
  }

  @override
  String budget_restarts_in(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dentro de $count días',
      one: 'mañana',
    );
    return '$_temp0';
  }

  @override
  String budget_spent(String amount) {
    return '$amount gastados';
  }

  @override
  String get currency_section_group => 'Del grupo';

  @override
  String get currency_group_hint => 'Saldos, totales y presupuesto';

  @override
  String get currency_change => 'Cambiar';

  @override
  String get second_currency_section => 'Gastos también en';

  @override
  String get second_currency_add => 'Añadir una moneda';

  @override
  String get second_currency_add_hint => 'Para un viaje al extranjero';

  @override
  String second_currency_empty_hint(String currency) {
    return 'Escribe los gastos en la moneda del ticket: el grupo los cuenta en $currency.';
  }

  @override
  String get second_currency_rate_hint =>
      'El tipo de cambio vale para los gastos nuevos. Lo encuentras en el extracto de la tarjeta.';

  @override
  String second_currency_rate_label(String group, String second) {
    return 'Tipo de cambio: cuántos $second son 1 $group';
  }

  @override
  String second_currency_remove(String currency) {
    return 'Quitar $currency';
  }

  @override
  String second_currency_subtitle(String currency, String rate) {
    return 'Gastos también en $currency · $rate';
  }

  @override
  String get done => 'Listo';

  @override
  String entry_in_currency(String currency) {
    return 'en $currency';
  }

  @override
  String entry_in_currency_label(String currency) {
    return 'Escribe el importe en $currency';
  }

  @override
  String get csv_original_amount => 'Importe original';

  @override
  String get csv_original_currency => 'Moneda original';

  @override
  String get permission_microphone_title => '¿Permitir el micrófono?';

  @override
  String get permission_microphone_message =>
      'Caravella usa el micrófono para añadir gastos por voz. El acceso está desactivado: puedes activarlo en los ajustes del teléfono.';

  @override
  String balance_paid_and_settled(String amount, String settled) {
    return 'Ha puesto $amount · ha devuelto $settled';
  }

  @override
  String balance_paid_and_received(String amount, String received) {
    return 'Ha puesto $amount · ha recibido $received';
  }

  @override
  String get whats_new_all_versions => 'Todas las versiones';

  @override
  String get whats_new_all_versions_desc =>
      'En el sitio web de Caravella, en inglés';

  @override
  String whats_new_updated_to(String version) {
    return 'Actualizada a la $version';
  }

  @override
  String get whats_new_unread => 'novedades por ver';

  @override
  String get sync_people_title => 'Con otras personas';

  @override
  String get sync_people_description =>
      'Grupos compartidos con los teléfonos de otros';

  @override
  String get sync_channels_label => 'Los grupos se intercambian por';

  @override
  String get sync_channel_wifi => 'Wi-Fi';

  @override
  String get sync_own_devices_title => 'Tus dispositivos';

  @override
  String get sync_invite_pick_group => '¿Qué grupo?';

  @override
  String get sync_invite_pick_group_desc =>
      'El dispositivo que invites solo verá este grupo.';

  @override
  String get sync_share_from_group_hint =>
      'Cada grupo también se comparte desde su página: ⋯ › Sincronización.';

  @override
  String get sync_group_channels_off =>
      'Para intercambiar este grupo hace falta sincronizar por Wi-Fi o Bluetooth.';

  @override
  String get sync_group_channels_off_wifi =>
      'Para intercambiar este grupo hace falta sincronizar por Wi-Fi.';

  @override
  String get sync_turn_on_wifi => 'Activar sincronización Wi-Fi';

  @override
  String get sync_more_options => 'Más opciones';

  @override
  String get groups_add_title => 'Añadir un grupo';

  @override
  String expense_changed_elsewhere(String from) {
    return '$from acaba de cambiar este gasto';
  }

  @override
  String expense_deleted_elsewhere(String from) {
    return '$from eliminó este gasto. Si lo guardas, vuelve.';
  }

  @override
  String get expense_show_theirs => 'Ver la nueva';

  @override
  String get expense_keep_mine => 'Mantener la mía';

  @override
  String get expense_keep_it => 'Mantenerlo';

  @override
  String get expense_close_form => 'Cerrar';

  @override
  String get sync_offer_section => 'Ya emparejados';

  @override
  String get sync_offer_share => 'Compartir';

  @override
  String get sync_offer_pending => 'Solicitud enviada · esperando a que acepte';

  @override
  String get sync_offer_declined => 'No aceptado';

  @override
  String get sync_offer_unreachable => 'No encontrado en esta Wi-Fi';

  @override
  String get sync_offer_unsupported =>
      'Tiene una versión antigua de Caravella: usa el QR';

  @override
  String get sync_offer_refused => 'Ya no reconoce este teléfono: usa el QR';

  @override
  String get sync_offer_hint =>
      'El otro teléfono recibe una solicitud y decide si la acepta. Tenéis que estar en la misma Wi-Fi.';

  @override
  String get sync_offer_new_phone => 'Un teléfono nuevo';

  @override
  String sync_offer_received(String from, String title) {
    return '$from quiere compartir “$title”';
  }

  @override
  String get groups_offer_waiting => 'En espera';

  @override
  String groups_offer_from(String from) {
    return '$from quiere compartirlo';
  }

  @override
  String get groups_offer_accept => 'Aceptar';

  @override
  String get groups_offer_decline => 'Rechazar';

  @override
  String groups_offer_accept_failed(String from) {
    return 'No se pudo contactar con $from: ¿estáis en la misma Wi-Fi?';
  }

  @override
  String get groups_offer_view => 'Ver';

  @override
  String get sync_invite_row_desc =>
      'Elige el grupo, luego el QR o un teléfono ya emparejado';

  @override
  String get sync_share_card_title => 'Los mismos gastos en cada teléfono';

  @override
  String get sync_group_share_card_body =>
      'Quien está contigo añade gastos desde su teléfono y todos los veis. Basta con estar en la misma Wi-Fi, sin cuenta.';

  @override
  String sync_problem_toast_group(String group, String device) {
    return '“$group” no se sincronizó con $device';
  }

  @override
  String sync_problem_toast_device(String device) {
    return 'La sincronización con $device no se completó';
  }

  @override
  String get sync_problem_toast_cloud => 'Google Drive no responde';

  @override
  String get sync_problem_fix => 'Resolver';

  @override
  String get sync_pull_done => 'Sincronizado';

  @override
  String get sync_pull_nobody => 'No se encontró ningún teléfono en esta Wi-Fi';

  @override
  String sync_pull_to_fix(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cosas por resolver en la sincronización',
      one: '1 cosa por resolver en la sincronización',
    );
    return '$_temp0';
  }

  @override
  String attachment_on_phone(String name) {
    return 'en el teléfono de $name';
  }

  @override
  String get attachment_on_other_phone => 'en otro teléfono';

  @override
  String attachment_stays_on_phone(String name) {
    return 'se queda en el teléfono de $name';
  }

  @override
  String get attachment_arrives_later =>
      'Llegará la próxima vez que vuestros teléfonos se sincronicen.';

  @override
  String get attachment_video_stays =>
      'Los vídeos se quedan en el teléfono donde se añadieron.';

  @override
  String background_on_phone(String name) {
    return 'Foto en el teléfono de $name';
  }

  @override
  String get background_on_other_phone => 'Foto en otro teléfono';

  @override
  String get attachment_arriving => 'llegando…';

  @override
  String get attachment_arriving_toast =>
      'Está llegando: en un momento lo verás aquí.';

  @override
  String get background_arriving => 'Llegando…';

  @override
  String get record_payment => 'Registrar un pago';

  @override
  String get payment_from => 'Quién da';

  @override
  String get payment_to => 'A quién';

  @override
  String get payment_amount => 'Cuánto';

  @override
  String get payment_date => 'Cuándo';

  @override
  String payment_not_expense(String from, String to) {
    return 'No es un gasto: solo cambia lo que $from y $to deben dar o recibir.';
  }

  @override
  String get split_everyone => 'Dividido entre todos';

  @override
  String split_for(String names) {
    return 'Para $names';
  }

  @override
  String split_for_lower(String names) {
    return 'para $names';
  }

  @override
  String split_among_count(int count) {
    return 'Dividido entre $count';
  }

  @override
  String split_names_and(String first, String last) {
    return '$first y $last';
  }

  @override
  String get split_title => 'Para quién';

  @override
  String get split_all => 'Todos';

  @override
  String split_share_one(String amount, String name) {
    return '$amount para $name';
  }

  @override
  String balances_share_footer_total(String total) {
    return 'Total $total';
  }

  @override
  String get csv_split_among => 'Dividido entre';

  @override
  String get import_from => 'Importar de…';

  @override
  String get import_sources_title => 'Importar de';

  @override
  String get import_splitwise_subtitle =>
      'Un grupo exportado como hoja de cálculo';

  @override
  String get import_csv => 'Archivo CSV';

  @override
  String get import_csv_subtitle => 'De una hoja de cálculo o de otra app';

  @override
  String get import_splitwise_title => 'Importar de Splitwise';

  @override
  String get import_csv_title => 'Importar de archivo CSV';

  @override
  String get import_csv_intro =>
      'Una línea de encabezado y luego un gasto por línea. Las columnas se reconocen por su nombre y se pueden cambiar después.';

  @override
  String get import_columns_title => 'Las columnas';

  @override
  String get import_column_needed => 'obligatoria';

  @override
  String get import_column_optional => 'opcional';

  @override
  String get import_example_title => 'Un ejemplo';

  @override
  String import_own_export(String menu) {
    return 'También sirve tal cual un CSV exportado desde Caravella ($menu › CSV).';
  }

  @override
  String get import_choose_file => 'Elegir el archivo';

  @override
  String get import_download_example => 'Descargar el ejemplo';

  @override
  String get import_example_groceries => 'Supermercado';

  @override
  String get import_example_fuel => 'Gasolina';

  @override
  String get import_example_dinner => 'Cena';

  @override
  String get import_example_food => 'Comida';

  @override
  String get import_example_travel => 'Viaje';

  @override
  String get import_not_splitwise =>
      'No es una exportación de Splitwise. En Splitwise: el grupo › Ajustes › Exportar como hoja de cálculo';

  @override
  String get import_unreadable => 'Este archivo no se puede leer como CSV';

  @override
  String import_file_info(int rows, String separator) {
    return '$rows filas · separador «$separator»';
  }

  @override
  String get import_columns_label => 'Qué hay en cada columna';

  @override
  String get import_column_none => '— ninguna';

  @override
  String get import_first_rows => 'Primeras filas';

  @override
  String get import_payer => 'Quién pagó todo';

  @override
  String get import_needs_columns =>
      'Elige al menos fecha, descripción e importe';

  @override
  String get import_next => 'Siguiente';

  @override
  String get import_split_column => 'Dividido entre';

  @override
  String get import_stat_people => 'personas';

  @override
  String get import_stat_expenses => 'gastos';

  @override
  String get import_stat_payments => 'reembolsos';

  @override
  String get import_stat_total => 'total';

  @override
  String import_warn_currency(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count gastos en otras monedas no importados: el archivo no los convierte.',
      one:
          '$count gasto en otra moneda no importado: el archivo no lo convierte.',
    );
    return '$_temp0';
  }

  @override
  String import_warn_several(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count gastos pagados por varias personas: el total y los saldos son correctos; lo que pagó cada una es una estimación.',
      one:
          '$count gasto pagado por varias personas: el total y los saldos son correctos; lo que pagó cada una es una estimación.',
    );
    return '$_temp0';
  }

  @override
  String import_warn_skipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filas sin fecha o importe no importadas.',
      one: '$count fila sin fecha o importe no importada.',
    );
    return '$_temp0';
  }

  @override
  String get import_warn_everyone =>
      'Cada gasto se divide entre todos: cambia «Para quién» en el gasto si hace falta.';

  @override
  String get import_create => 'Crear grupo';

  @override
  String get import_other_category => 'Otros';

  @override
  String get import_nothing => 'No se encontró ningún gasto en este archivo';

  @override
  String get widget_today_caption => 'Hoy';

  @override
  String get widget_config_title => 'Widget';

  @override
  String get widget_config_group => 'Grupo';

  @override
  String get widget_config_background => 'Fondo';

  @override
  String get widget_config_transparent => 'Transparente';

  @override
  String get widget_config_solid => 'Sólido';

  @override
  String get widget_config_done => 'Listo';

  @override
  String get widget_config_empty =>
      'Aún no hay grupos activos: crea uno en la app';

  @override
  String get widget_config_preview => 'Vista previa del widget';

  @override
  String get attachment_needs_update =>
      'Está en el teléfono que lo añadió: llegará cuando ese teléfono actualice Caravella.';

  @override
  String get authorship_you => 'ti';

  @override
  String get authorship_this_phone => 'en este teléfono';

  @override
  String authorship_on_phone(String device) {
    return 'en el teléfono $device';
  }

  @override
  String get attachment_short => 'Adjunto';

  @override
  String get balance_alone_paid => 'En total';

  @override
  String get balances_alone_hint =>
      'Estás solo en el grupo: añade a alguien para dividir los gastos.';

  @override
  String remind_person(String name) {
    return 'Recordar a $name';
  }

  @override
  String settle_pay_copy(String what) {
    return 'Copiar $what';
  }

  @override
  String get settle_pay_copied => 'Copiado';

  @override
  String payouts_title(String name) {
    return '¿Cómo recibe el dinero $name?';
  }

  @override
  String payouts_box_title(String name) {
    return 'Cómo pagar a $name';
  }

  @override
  String get payouts_open => 'Abrir';

  @override
  String get payouts_add_short => 'Añadir';

  @override
  String get payouts_add_another => 'Añadir otro modo';

  @override
  String get payouts_services => 'IBAN, PayPal, Revolut o Satispay';

  @override
  String get payouts_sheet_hint =>
      'Los ve todo el grupo. Caravella nunca mueve dinero.';

  @override
  String get payouts_hint_paypal => 'Nombre o enlace paypal.me';

  @override
  String get payouts_hint_revolut => '@tag o enlace revolut.me';

  @override
  String get payouts_hint_satispay => 'Número de teléfono';

  @override
  String get payouts_hint_iban => 'Con o sin espacios';

  @override
  String get payouts_invalid => 'No parece correcto';

  @override
  String payouts_remove(String service) {
    return 'Quitar $service';
  }

  @override
  String get kind_sheet_title => '¿Qué quieres añadir?';

  @override
  String get kind_change => 'Cambiar lo que añades';

  @override
  String get kind_expense => 'Gasto';

  @override
  String get kind_expense_hint => 'Alguien pagó por el grupo';

  @override
  String get kind_income => 'Ingreso';

  @override
  String get kind_income_hint =>
      'Dinero devuelto: una fianza, un reembolso, un cashback';

  @override
  String get new_income => 'Nuevo ingreso';

  @override
  String get edit_income => 'Editar ingreso';

  @override
  String get received_by => 'Recibido por';

  @override
  String income_effect(String name, String amount) {
    return 'Lo tiene $name: en los saldos debe $amount a los demás.';
  }

  @override
  String spent_net_detail(String spent, String back) {
    return '$spent de gastos − $back devueltos';
  }

  @override
  String get add_income_button => 'Añadir ingreso';

  @override
  String import_warn_income(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count filas entran como ingresos (reembolsos, fianzas devueltas).',
      one:
          '$count fila entra como ingreso (un reembolso, una fianza devuelta).',
    );
    return '$_temp0';
  }

  @override
  String get export_pdf_description => 'Informe para leer e imprimir';

  @override
  String get pdf_report_title => 'Informe PDF';

  @override
  String get pdf_period_all => 'Todo';

  @override
  String get pdf_period_month => 'Un mes';

  @override
  String get pdf_period_dates => 'Fechas…';

  @override
  String pdf_period_summary(int expenses, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      expenses,
      locale: localeName,
      other: '$expenses gastos',
      one: '1 gasto',
    );
    return '$_temp0 · $total';
  }

  @override
  String get pdf_period_empty => 'Ningún gasto en este periodo';

  @override
  String get pdf_attachments => 'Recibos y fotos';

  @override
  String pdf_attachments_hint(String size) {
    return 'Al final, en pequeño · el archivo pesa más (unos $size)';
  }

  @override
  String get pdf_total_spent => 'Gasto total';

  @override
  String get pdf_money_in => 'Ingresos';

  @override
  String get pdf_where => 'Dónde';

  @override
  String get pdf_map => 'Mapa de los gastos';

  @override
  String pdf_map_hint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gastos con lugar',
      one: '1 gasto con lugar',
    );
    return '$_temp0 · el mapa viene de OpenStreetMap';
  }

  @override
  String get pdf_map_unavailable => 'Sin conexión: el PDF salió sin mapa';

  @override
  String get pdf_expenses => 'Gastos';

  @override
  String get pdf_payments => 'Pagos';

  @override
  String get pdf_by_person => 'Por persona';

  @override
  String get pdf_person => 'Persona';

  @override
  String get pdf_paid => 'Pagó';

  @override
  String get pdf_share => 'Su parte';

  @override
  String get pdf_balance => 'Saldo';

  @override
  String get pdf_all_even => 'Todos están en paz';

  @override
  String get pdf_description => 'Descripción';

  @override
  String get pdf_paid_by => 'Pagado por';

  @override
  String pdf_for_whom(String names) {
    return 'para $names';
  }

  @override
  String pdf_people(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String pdf_attachment_missing(String name) {
    return '$name · no está en este teléfono';
  }

  @override
  String pdf_attachment_listed(String name) {
    return '$name · no incluido';
  }

  @override
  String pdf_footer(String date) {
    return 'Creado con Caravella · $date';
  }

  @override
  String get pdf_error => 'No se pudo crear el PDF';

  @override
  String get settings_font => 'Fuente';

  @override
  String get settings_font_caravella => 'Caravella';

  @override
  String get settings_font_readable => 'Legible';

  @override
  String get settings_font_system => 'Sistema';

  @override
  String get split_mode_equal => 'Iguales';

  @override
  String get split_mode_shares => 'Partes';

  @override
  String get split_mode_amounts => 'Importes';

  @override
  String get split_by_shares => 'Dividido por partes';

  @override
  String get split_by_percent => 'Dividido por porcentaje';

  @override
  String get split_by_amounts => 'Dividido por importes';

  @override
  String get split_by_shares_lower => 'por partes';

  @override
  String get split_by_percent_lower => 'por porcentaje';

  @override
  String get split_by_amounts_lower => 'por importes';

  @override
  String split_shares_each(String count, String amount) {
    return '$count partes · $amount cada una';
  }

  @override
  String get split_each_part => 'Lo que le toca a cada uno';

  @override
  String split_part_of(String name) {
    return 'Parte de $name';
  }

  @override
  String split_missing(String amount) {
    return 'Faltan $amount';
  }

  @override
  String split_too_much(String amount) {
    return 'Sobran $amount';
  }

  @override
  String split_give_rest(String name) {
    return 'Dar el resto a $name';
  }

  @override
  String split_total_ok(String sum, String total) {
    return '$sum de $total';
  }

  @override
  String split_less(String name) {
    return 'Menos partes para $name';
  }

  @override
  String split_more(String name) {
    return 'Más partes para $name';
  }

  @override
  String get payers_several => 'Varias personas';

  @override
  String get payers_one => 'Una sola persona';

  @override
  String get payers_rest => 'El resto, automático';

  @override
  String cannot_delete_participant_split(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tiene una parte en $count gastos: no se puede eliminar',
      one: 'Tiene una parte en 1 gasto: no se puede eliminar',
    );
    return '$_temp0';
  }

  @override
  String get split_default_title => 'División de los gastos';

  @override
  String get split_default_hint =>
      'Los gastos nuevos empiezan así. Los que ya están no cambian, y en cada gasto puedes elegir otra cosa.';

  @override
  String get split_default_not_saved =>
      'No se ha guardado: los porcentajes no suman 100';

  @override
  String get split_default_left_out => 'Fuera de los gastos nuevos';

  @override
  String get split_equal_lower => 'a partes iguales';

  @override
  String get repeat_pill => 'Repetir';

  @override
  String get repeat_title => 'Se repite';

  @override
  String get repeat_never => 'Nunca';

  @override
  String get repeat_week => 'Semana';

  @override
  String get repeat_month => 'Mes';

  @override
  String get repeat_year => 'Año';

  @override
  String get repeat_every_week => 'Cada semana';

  @override
  String get repeat_every_month => 'Cada mes';

  @override
  String get repeat_every_year => 'Cada año';

  @override
  String repeat_every_week_on(String day) {
    return 'Cada semana, el $day';
  }

  @override
  String repeat_every_month_on(int day) {
    return 'Cada mes, el día $day';
  }

  @override
  String repeat_every_year_on(String date) {
    return 'Cada año, el $date';
  }

  @override
  String repeat_next(String date) {
    return 'próximo: $date';
  }

  @override
  String get repeat_until => 'Hasta';

  @override
  String repeat_until_day(String date) {
    return 'hasta el $date';
  }

  @override
  String get repeat_no_end => 'Sin fin';

  @override
  String get repeat_none_next => 'ninguno más';

  @override
  String get repeat_never_title => 'Ya no se repite';

  @override
  String get repeat_stopped_hint =>
      'No se añadirán más. Los que ya están en la lista se quedan.';

  @override
  String get repeat_change_title => '¿Qué quieres cambiar?';

  @override
  String get repeat_only_this => 'Solo este';

  @override
  String get repeat_this_and_next => 'Este y los próximos';

  @override
  String get repeat_next_stay => 'Los próximos quedan como estaban';

  @override
  String repeat_next_stay_amount(String amount) {
    return 'Los próximos siguen siendo de $amount';
  }

  @override
  String get repeat_next_change =>
      'También cambian los próximos. Los ya añadidos quedan como están';

  @override
  String repeat_next_change_amount(String amount, String date) {
    return '$amount desde el $date. Los ya añadidos quedan como están';
  }

  @override
  String get repeat_page_title => 'Gastos que se repiten';

  @override
  String get repeat_page_hint => 'Se añaden solos cuando abres la app.';

  @override
  String repeat_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count activos',
      one: '1 activo',
      zero: 'Ninguno activo',
    );
    return '$_temp0';
  }

  @override
  String get repeat_ended => 'Terminados';

  @override
  String repeat_ended_on(String date) {
    return 'terminó el $date';
  }

  @override
  String repeat_added(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añadieron $count gastos que se repiten',
      one: 'Se añadió 1 gasto que se repite',
    );
    return '$_temp0';
  }

  @override
  String get repeat_stop => 'Detener';

  @override
  String repeat_stop_title(String name) {
    return '¿Detener «$name»?';
  }

  @override
  String get cannot_delete_participant_repeat =>
      'Está en un gasto que se repite: no se puede eliminar';

  @override
  String group_archived_repeat_toast(String title) {
    return '«$title» archivado. Sus gastos que se repiten se detienen';
  }

  @override
  String get when_title => 'Cuándo';

  @override
  String get repeat_off => 'No se repite';

  @override
  String get split_left_out => 'No participa';
}

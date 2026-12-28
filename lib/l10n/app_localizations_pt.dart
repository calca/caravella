// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get weeklyChartBadge => 'W';

  @override
  String get monthlyChartBadge => 'M';

  @override
  String get weeklyExpensesChart => 'Despesas semanais';

  @override
  String get monthlyExpensesChart => 'Despesas mensais';

  @override
  String get dateRangeExpensesChart => 'Despesas por período';

  @override
  String get settings_flag_secure_desc => 'Bloqueia capturas e gravação';

  @override
  String get settings_flag_secure_title => 'Tela segura';

  @override
  String get settings_app_functions_title => 'Acesso de agentes de IA';

  @override
  String get settings_app_functions_desc =>
      'Usa o Gemini e outros assistentes IA';

  @override
  String get select_currency => 'Moeda';

  @override
  String days_count(int count) {
    return '$count dias';
  }

  @override
  String get weekday_mon => 'S';

  @override
  String get weekday_tue => 'T';

  @override
  String get weekday_wed => 'Q';

  @override
  String get weekday_thu => 'Q';

  @override
  String get weekday_fri => 'S';

  @override
  String get weekday_sat => 'S';

  @override
  String get weekday_sun => 'D';

  @override
  String get month_january => 'Janeiro';

  @override
  String get month_february => 'Fevereiro';

  @override
  String get month_march => 'Março';

  @override
  String get month_april => 'Abril';

  @override
  String get month_may => 'Maio';

  @override
  String get month_june => 'Junho';

  @override
  String get month_july => 'Julho';

  @override
  String get month_august => 'Agosto';

  @override
  String get month_september => 'Setembro';

  @override
  String get month_october => 'Outubro';

  @override
  String get month_november => 'Novembro';

  @override
  String get month_december => 'Dezembro';

  @override
  String get in_group_prefix => 'em';

  @override
  String get group_total => 'Total';

  @override
  String get markdown_save_error =>
      'Não foi possível salvar o arquivo Markdown';

  @override
  String get share_label => 'Compartilhar';

  @override
  String get export_share => 'Compartilhar e exportar';

  @override
  String get export_options => 'Exportar despesas';

  @override
  String get welcome_v3_title => 'Organize.\nCompartilhe.\nQuite.\n ';

  @override
  String get good_morning => 'Bom dia';

  @override
  String get good_afternoon => 'Boa tarde';

  @override
  String get good_evening => 'Boa noite';

  @override
  String get see_all => 'Ver todas';

  @override
  String get view_all_groups => 'Ver todos os grupos';

  @override
  String get no_active_groups => 'Nenhum grupo ativo';

  @override
  String get create_first_group => 'Criar um grupo';

  @override
  String get new_expense_group => 'Novo';

  @override
  String get new_expense => 'Nova despesa';

  @override
  String get image => 'Foto';

  @override
  String get change_image => 'Alterar foto';

  @override
  String get from_gallery => 'Da galeria';

  @override
  String get from_camera => 'Da câmera';

  @override
  String get color => 'Cor';

  @override
  String get background => 'Fundo';

  @override
  String get participants_description => 'Pessoas que dividem os custos';

  @override
  String get categories_description => 'Agrupe despesas por tipo';

  @override
  String get dates_description => 'Início e fim, opcionais';

  @override
  String get select_period => 'Período';

  @override
  String get suggested_duration => 'Duração sugerida';

  @override
  String get confirm => 'Confirmar';

  @override
  String get clear => 'Remover';

  @override
  String get background_color_selected => 'Cor selecionada';

  @override
  String get background_tap_to_replace => 'Toque para substituir';

  @override
  String get background_tap_to_change => 'Toque para alterar';

  @override
  String get background_select_image_or_color => 'Escolha uma foto ou uma cor';

  @override
  String get background_random_color => 'Cor aleatória';

  @override
  String get background_remove => 'Remover fundo';

  @override
  String get crop_image_title => 'Recorte a foto';

  @override
  String get crop_confirm => 'Confirmar';

  @override
  String get saving => 'Salvando…';

  @override
  String get expenses => 'Despesas';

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
  String get last_7_days => 'Últimos 7 dias';

  @override
  String get today => 'Hoje';

  @override
  String get this_month => 'Este mês';

  @override
  String get recent_expenses => 'Despesas recentes';

  @override
  String get license_link => 'Licença';

  @override
  String get add_trip => 'Adicionar grupo';

  @override
  String get group => 'Grupo';

  @override
  String get create => 'Criar';

  @override
  String get group_name => 'Nome';

  @override
  String get enter_title => 'Digite um nome';

  @override
  String get group_name_required => 'O grupo precisa de um nome';

  @override
  String get save => 'Salvar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get ok => 'OK';

  @override
  String get add_expense => 'Nova despesa';

  @override
  String get edit_expense => 'Editar despesa';

  @override
  String get expand_form => 'Expandir formulário';

  @override
  String get expand_form_tooltip => 'Adicionar data, local e nota';

  @override
  String get category => 'Categoria';

  @override
  String get amount => 'Valor';

  @override
  String get invalid_amount => 'Valor inválido';

  @override
  String get add_category => 'Adicionar categoria';

  @override
  String get category_name => 'Nome da categoria';

  @override
  String get note => 'Nota';

  @override
  String get note_hint => 'Nota';

  @override
  String get select_both_dates => 'Se selecionar uma data, selecione as duas';

  @override
  String get end_date_after_start => 'Data final deve ser após a inicial';

  @override
  String get expenses_by_participant => 'Por participante';

  @override
  String get expenses_by_category => 'Por categoria';

  @override
  String get uncategorized => 'Sem categoria';

  @override
  String get backup => 'Backup';

  @override
  String get no_trips_to_backup => 'Nenhum grupo para salvar';

  @override
  String get backup_error => 'Falha no backup';

  @override
  String get backup_share_message => 'Aqui está o seu backup do Caravella';

  @override
  String get import_confirm_title => 'Substituir seus dados?';

  @override
  String import_confirm_message(Object file) {
    return 'Restaurar do arquivo “$file”? Os grupos dele substituem as cópias neste telefone e não será possível desfazer. Os grupos que não estão no arquivo ficam.';
  }

  @override
  String get import_success => 'Dados restaurados';

  @override
  String get import_error => 'Não foi possível restaurar: verifique o arquivo';

  @override
  String get import_error_newer =>
      'Este backup vem de um Caravella mais recente: atualize o app para restaurá-lo';

  @override
  String get settings_flag_secure_error =>
      'Não foi possível alterar a proteção de tela';

  @override
  String get settings_debug_logs_title => 'Registros de depuração';

  @override
  String get settings_debug_logs_desc => 'Registos e erros da app';

  @override
  String get developer_link_error => 'Não foi possível abrir o link';

  @override
  String get whats_new_load_error => 'Não foi possível carregar as novidades';

  @override
  String get categories => 'Categorias';

  @override
  String get other_settings_desc => 'Notificação, localização';

  @override
  String get segment_general => 'Geral';

  @override
  String get segment_other => 'Outro';

  @override
  String get from => 'De';

  @override
  String get to => 'Até';

  @override
  String get add => 'Adicionar';

  @override
  String get participant_name => 'Nome do participante';

  @override
  String get edit_participant => 'Editar participante';

  @override
  String get add_participant => 'Adicionar participante';

  @override
  String get edit_category => 'Editar categoria';

  @override
  String get currency => 'Moeda';

  @override
  String get settings_tab => 'Configurações';

  @override
  String get settings => 'Configurações';

  @override
  String get history => 'Histórico';

  @override
  String get all => 'Todos';

  @override
  String get search_groups => 'Pesquisar grupos e despesas…';

  @override
  String get no_search_results => 'Nenhum resultado';

  @override
  String get try_different_search => 'Tente pesquisar com palavras diferentes';

  @override
  String get active => 'Ativo';

  @override
  String get archived => 'Arquivado';

  @override
  String get archive => 'Arquivar';

  @override
  String get unarchive => 'Tirar do arquivo';

  @override
  String get pin => 'Favorito';

  @override
  String get unpin => 'Remover favorito';

  @override
  String get statistics => 'Estatísticas';

  @override
  String get period => 'Período';

  @override
  String get total_expenses => 'Total de despesas';

  @override
  String get number_of_expenses => 'Número de despesas';

  @override
  String get select_expense_date => 'Selecionar data da despesa';

  @override
  String get select_expense_date_short => 'Selecionar data';

  @override
  String get date => 'Data';

  @override
  String get delete_group => 'Excluir grupo';

  @override
  String get delete_group_confirm =>
      'O grupo e todas as suas despesas serão excluídos. Não será possível desfazer.';

  @override
  String get add_expense_fab => 'Adicionar despesa';

  @override
  String get pin_group => 'Marcar como favorito';

  @override
  String get unpin_group => 'Remover favorito';

  @override
  String get theme_automatic => 'Automático';

  @override
  String get theme_light => 'Claro';

  @override
  String get theme_dark => 'Escuro';

  @override
  String get per_day => '/dia';

  @override
  String get no_expenses_for_statistics => 'Sem despesas para estatísticas';

  @override
  String get settlement => 'Acertar';

  @override
  String get all_balanced => 'Vocês estão quites';

  @override
  String get no_expenses_to_export => 'Nenhuma despesa para exportar';

  @override
  String get expense_name => 'Descrição';

  @override
  String get paid_by => 'Pago por';

  @override
  String get added_by => 'Adicionado por';

  @override
  String get edited_by => 'Editado por';

  @override
  String get expense_added_success => 'Despesa adicionada';

  @override
  String get refresh => 'Atualizar';

  @override
  String get group_deleted_success => 'Grupo excluído';

  @override
  String get csv_save_error => 'Não foi possível salvar o arquivo CSV';

  @override
  String get ofx_save_error => 'Não foi possível salvar o arquivo OFX';

  @override
  String get csv_expense_name => 'Descrição';

  @override
  String get csv_amount => 'Valor';

  @override
  String get csv_paid_by => 'Pago por';

  @override
  String get csv_category => 'Categoria';

  @override
  String get csv_date => 'Data';

  @override
  String get csv_note => 'Nota';

  @override
  String get csv_location => 'Local';

  @override
  String get location => 'Local';

  @override
  String get location_hint => 'Local';

  @override
  String get get_current_location => 'Usar localização atual';

  @override
  String get getting_location => 'Obtendo localização…';

  @override
  String get location_error => 'Não foi possível obter a localização';

  @override
  String get address_resolved => 'Endereço resolvido';

  @override
  String get finding_address => 'Procurando o endereço…';

  @override
  String get map_loading => 'Carregando o mapa…';

  @override
  String get map_unavailable_title => 'Mapa indisponível';

  @override
  String get map_unavailable_place_message =>
      'Verifique a conexão. Sua localização atual continua funcionando.';

  @override
  String get map_unavailable_message => 'Verifique a conexão.';

  @override
  String get map_retry => 'Tentar novamente';

  @override
  String get place_search_failed =>
      'Sem conexão com o serviço de mapas. Você ainda pode tocar no mapa para marcar o ponto.';

  @override
  String get place_search_failed_title => 'Não é possível buscar agora';

  @override
  String get place_you_are_here => 'Você está aqui';

  @override
  String get place_pick_hint => 'Ou toque no mapa, ou busque um lugar';

  @override
  String get place_location_unavailable =>
      'Busque um lugar ou toque no mapa para marcar o ponto.';

  @override
  String place_no_results(String query) {
    return 'Nenhum lugar encontrado para “$query”';
  }

  @override
  String get place_no_results_hint =>
      'Confira a grafia, adicione a cidade ou toque no mapa para marcar o ponto você mesmo.';

  @override
  String get settings_general => 'Geral';

  @override
  String get settings_auto_location_title => 'Localização automática';

  @override
  String get settings_auto_location_desc => 'Guarda onde fazes cada despesa';

  @override
  String get settings_language => 'Idioma';

  @override
  String get settings_language_it => 'Italiano';

  @override
  String get settings_language_en => 'Inglês';

  @override
  String get settings_language_es => 'Espanhol';

  @override
  String get settings_language_pt => 'Português';

  @override
  String get settings_language_zh => 'Chinês (simplificado)';

  @override
  String get settings_select_language => 'Idioma';

  @override
  String get settings_theme => 'Tema';

  @override
  String get settings_appearance => 'Aparência';

  @override
  String get settings_appearance_desc => 'Tema, fonte, idioma';

  @override
  String get settings_dynamic_color => 'Cor dinâmica';

  @override
  String get settings_dynamic_color_desc => 'Usar cores do papel de parede';

  @override
  String get settings_privacy => 'Privacidade';

  @override
  String get settings_data => 'Dados';

  @override
  String get settings_data_manage => 'Gerenciamento de dados';

  @override
  String get settings_invite_friends => 'Convide seus amigos';

  @override
  String get settings_invite_friends_desc =>
      'Compartilhe o Caravella com quem quiser';

  @override
  String invite_friends_message(String link) {
    return 'Oi! Uso o Caravella para dividir as despesas em grupo com amigos, é super prático 🎒💸 Experimente também: $link';
  }

  @override
  String get terms_repo_title => 'Código-fonte';

  @override
  String get terms_repo_desc => 'No GitHub, licença MIT';

  @override
  String get terms_issue_title => 'Reportar um problema';

  @override
  String get terms_issue_desc => 'Abra um relato no GitHub';

  @override
  String get support_developer_title => 'Pague um café';

  @override
  String get support_developer_desc => 'Apoie o desenvolvimento do app';

  @override
  String get data_title => 'Backup e restauração';

  @override
  String get data_backup_desc => 'Guarda as despesas num ficheiro';

  @override
  String get data_restore_title => 'Restaurar';

  @override
  String get data_restore_desc => 'A partir de um ficheiro';

  @override
  String get auto_backup_title => 'Backup automático';

  @override
  String get auto_backup_desc => 'Backup do sistema operativo';

  @override
  String get settings_user_name_title => 'Seu nome';

  @override
  String get settings_user_name_desc => 'O teu nome na app';

  @override
  String get settings_user_name_hint => 'Insira seu nome';

  @override
  String get default_participant_me => 'Eu';

  @override
  String get select_category => 'Categoria';

  @override
  String get delete_expense => 'Excluir despesa';

  @override
  String get delete_expense_confirm =>
      'A despesa será excluída. Não será possível desfazer.';

  @override
  String get delete => 'Excluir';

  @override
  String get spent_today => 'Hoje';

  @override
  String get welcome_v3_cta => 'Começar';

  @override
  String get discard_changes_title => 'Sair sem salvar?';

  @override
  String get discard_changes_message =>
      'As alterações que você não salvou serão perdidas.';

  @override
  String get discard => 'Descartar';

  @override
  String get status_active => 'Ativos';

  @override
  String get status_archived => 'Arquivados';

  @override
  String get no_archived_groups => 'Nenhum grupo arquivado';

  @override
  String get no_archived_groups_subtitle =>
      'Toque e segure um grupo e escolha Arquivar: ele aparece aqui.';

  @override
  String get all_groups_archived_info =>
      'Todos os seus grupos estão no arquivo. Você pode recuperá-los de lá ou criar um novo.';

  @override
  String get welcome_logo_semantic => 'Logo do app Caravella';

  @override
  String get create_new_group => 'Criar novo grupo';

  @override
  String get accessibility_back_button => 'Voltar';

  @override
  String get accessibility_groups_list => 'Lista de grupos';

  @override
  String get accessibility_welcome_screen => 'Tela de boas-vindas';

  @override
  String accessibility_total_expenses(Object amount) {
    return 'Despesas totais: $amount';
  }

  @override
  String get accessibility_add_expense => 'Adicionar despesa';

  @override
  String get accessibility_previous_month => 'Mês anterior';

  @override
  String get accessibility_next_month => 'Próximo mês';

  @override
  String get color_suggested_title => 'Cores sugeridas';

  @override
  String get color_suggested_subtitle =>
      'Tons suaves que se adaptam ao tema claro e escuro';

  @override
  String get color_random_subtitle => 'Deixe o app escolher uma cor';

  @override
  String get currency_AED => 'Dirham dos Emirados Árabes Unidos';

  @override
  String get currency_AFN => 'Afegane afegão';

  @override
  String get currency_ALL => 'Lek albanês';

  @override
  String get currency_AMD => 'Dram armênio';

  @override
  String get currency_ANG => 'Florim das Antilhas Holandesas';

  @override
  String get currency_AOA => 'Kwanza angolano';

  @override
  String get currency_ARS => 'Peso argentino';

  @override
  String get currency_AUD => 'Dólar australiano';

  @override
  String get currency_AWG => 'Florim arubano';

  @override
  String get currency_AZN => 'Manat azerbaijano';

  @override
  String get currency_BAM => 'Marco conversível da Bósnia e Herzegovina';

  @override
  String get currency_BBD => 'Dólar barbadense';

  @override
  String get currency_BDT => 'Taka bengalês';

  @override
  String get currency_BGN => 'Lev búlgaro';

  @override
  String get currency_BHD => 'Dinar bareinita';

  @override
  String get currency_BIF => 'Franco burundiano';

  @override
  String get currency_BMD => 'Dólar bermudense';

  @override
  String get currency_BND => 'Dólar bruneano';

  @override
  String get currency_BOB => 'Boliviano';

  @override
  String get currency_BRL => 'Real brasileiro';

  @override
  String get currency_BSD => 'Dólar bahamense';

  @override
  String get currency_BTN => 'Ngultrum butanês';

  @override
  String get currency_BWP => 'Pula de Botsuana';

  @override
  String get currency_BYN => 'Rublo bielorrusso';

  @override
  String get currency_BZD => 'Dólar belizenho';

  @override
  String get currency_CAD => 'Dólar canadense';

  @override
  String get currency_CDF => 'Franco congolês';

  @override
  String get currency_CHF => 'Franco suíço';

  @override
  String get currency_CLP => 'Peso chileno';

  @override
  String get currency_CNY => 'Yuan chinês';

  @override
  String get currency_COP => 'Peso colombiano';

  @override
  String get currency_CRC => 'Colón costarriquenho';

  @override
  String get currency_CUP => 'Peso cubano';

  @override
  String get currency_CVE => 'Escudo cabo-verdiano';

  @override
  String get currency_CZK => 'Coroa tcheca';

  @override
  String get currency_DJF => 'Franco djiboutiano';

  @override
  String get currency_DKK => 'Coroa dinamarquesa';

  @override
  String get currency_DOP => 'Peso dominicano';

  @override
  String get currency_DZD => 'Dinar argelino';

  @override
  String get currency_EGP => 'Libra egípcia';

  @override
  String get currency_ERN => 'Nakfa eritreia';

  @override
  String get currency_ETB => 'Birr etíope';

  @override
  String get currency_EUR => 'Euro';

  @override
  String get currency_FJD => 'Dólar fijiano';

  @override
  String get currency_FKP => 'Libra das Ilhas Malvinas';

  @override
  String get currency_GBP => 'Libra esterlina';

  @override
  String get currency_GEL => 'Lari georgiano';

  @override
  String get currency_GHS => 'Cedi ganês';

  @override
  String get currency_GIP => 'Libra de Gibraltar';

  @override
  String get currency_GMD => 'Dalasi gambiano';

  @override
  String get currency_GNF => 'Franco guineano';

  @override
  String get currency_GTQ => 'Quetzal guatemalteco';

  @override
  String get currency_GYD => 'Dólar guianense';

  @override
  String get currency_HKD => 'Dólar de Hong Kong';

  @override
  String get currency_HNL => 'Lempira hondurenha';

  @override
  String get currency_HTG => 'Gourde haitiano';

  @override
  String get currency_HUF => 'Florim húngaro';

  @override
  String get currency_IDR => 'Rupia indonésia';

  @override
  String get currency_ILS => 'Novo shekel israelense';

  @override
  String get currency_INR => 'Rupia indiana';

  @override
  String get currency_IQD => 'Dinar iraquiano';

  @override
  String get currency_IRR => 'Rial iraniano';

  @override
  String get currency_ISK => 'Coroa islandesa';

  @override
  String get currency_JMD => 'Dólar jamaicano';

  @override
  String get currency_JOD => 'Dinar jordaniano';

  @override
  String get currency_JPY => 'Iene japonês';

  @override
  String get currency_KES => 'Xelim queniano';

  @override
  String get currency_KGS => 'Som quirguiz';

  @override
  String get currency_KHR => 'Riel cambojano';

  @override
  String get currency_KID => 'Dólar de Kiribati';

  @override
  String get currency_KMF => 'Franco comoriano';

  @override
  String get currency_KPW => 'Won norte-coreano';

  @override
  String get currency_KRW => 'Won sul-coreano';

  @override
  String get currency_KWD => 'Dinar kuwaitiano';

  @override
  String get currency_KYD => 'Dólar das Ilhas Cayman';

  @override
  String get currency_KZT => 'Tenge cazaque';

  @override
  String get currency_LAK => 'Kip laosiano';

  @override
  String get currency_LBP => 'Libra libanesa';

  @override
  String get currency_LKR => 'Rupia do Sri Lanka';

  @override
  String get currency_LRD => 'Dólar liberiano';

  @override
  String get currency_LSL => 'Loti do Lesoto';

  @override
  String get currency_LYD => 'Dinar líbio';

  @override
  String get currency_MAD => 'Dirham marroquino';

  @override
  String get currency_MDL => 'Leu moldávio';

  @override
  String get currency_MGA => 'Ariary malgaxe';

  @override
  String get currency_MKD => 'Dinar macedônio';

  @override
  String get currency_MMK => 'Kyat de Mianmar';

  @override
  String get currency_MNT => 'Tugrik mongol';

  @override
  String get currency_MOP => 'Pataca macaense';

  @override
  String get currency_MRU => 'Ouguiya mauritana';

  @override
  String get currency_MUR => 'Rupia mauriciana';

  @override
  String get currency_MVR => 'Rufiyaa maldiva';

  @override
  String get currency_MWK => 'Kwacha malawiana';

  @override
  String get currency_MXN => 'Peso mexicano';

  @override
  String get currency_MYR => 'Ringgit malaio';

  @override
  String get currency_MZN => 'Metical moçambicano';

  @override
  String get currency_NAD => 'Dólar namibiano';

  @override
  String get currency_NGN => 'Naira nigeriana';

  @override
  String get currency_NIO => 'Córdoba nicaraguense';

  @override
  String get currency_NOK => 'Coroa norueguesa';

  @override
  String get currency_NPR => 'Rupia nepalesa';

  @override
  String get currency_NZD => 'Dólar neozelandês';

  @override
  String get currency_OMR => 'Rial omanense';

  @override
  String get currency_PAB => 'Balboa panamenho';

  @override
  String get currency_PEN => 'Sol peruano';

  @override
  String get currency_PGK => 'Kina papuásia';

  @override
  String get currency_PHP => 'Peso filipino';

  @override
  String get currency_PKR => 'Rupia paquistanesa';

  @override
  String get currency_PLN => 'Zloty polonês';

  @override
  String get currency_PYG => 'Guarani paraguaio';

  @override
  String get currency_QAR => 'Rial catariano';

  @override
  String get currency_RON => 'Leu romeno';

  @override
  String get currency_RSD => 'Dinar sérvio';

  @override
  String get currency_RUB => 'Rublo russo';

  @override
  String get currency_RWF => 'Franco ruandês';

  @override
  String get currency_SAR => 'Rial saudita';

  @override
  String get currency_SBD => 'Dólar das Ilhas Salomão';

  @override
  String get currency_SCR => 'Rupia seichelense';

  @override
  String get currency_SDG => 'Libra sudanesa';

  @override
  String get currency_SEK => 'Coroa sueca';

  @override
  String get currency_SGD => 'Dólar de Singapura';

  @override
  String get currency_SHP => 'Libra de Santa Helena';

  @override
  String get currency_SLE => 'Leone de Serra Leoa (novo)';

  @override
  String get currency_SLL => 'Leone de Serra Leoa (antigo)';

  @override
  String get currency_SOS => 'Xelim somali';

  @override
  String get currency_SRD => 'Dólar surinamês';

  @override
  String get currency_SSP => 'Libra sul-sudanesa';

  @override
  String get currency_STN => 'Dobra de São Tomé e Príncipe';

  @override
  String get currency_SVC => 'Colón salvadorenho (histórico)';

  @override
  String get currency_SYP => 'Libra síria';

  @override
  String get currency_SZL => 'Lilangeni suazi';

  @override
  String get currency_THB => 'Baht tailandês';

  @override
  String get currency_TJS => 'Somoni tadjique';

  @override
  String get currency_TMT => 'Manat turcomeno';

  @override
  String get currency_TND => 'Dinar tunisiano';

  @override
  String get currency_TOP => 'Paʻanga tonganesa';

  @override
  String get currency_TRY => 'Lira turca';

  @override
  String get currency_TTD => 'Dólar de Trinidad e Tobago';

  @override
  String get currency_TVD => 'Dólar tuvaluano';

  @override
  String get currency_TWD => 'Novo dólar taiwanês';

  @override
  String get currency_TZS => 'Xelim tanzaniano';

  @override
  String get currency_UAH => 'Hryvnia ucraniana';

  @override
  String get currency_UGX => 'Xelim ugandense';

  @override
  String get currency_USD => 'Dólar americano';

  @override
  String get currency_UYU => 'Peso uruguaio';

  @override
  String get currency_UZS => 'Som uzbeque';

  @override
  String get currency_VED => 'Bolívar digital venezuelano';

  @override
  String get currency_VES => 'Bolívar venezuelano';

  @override
  String get currency_VND => 'Dong vietnamita';

  @override
  String get currency_VUV => 'Vatu de Vanuatu';

  @override
  String get currency_WST => 'Tala samoano';

  @override
  String get currency_XAF => 'Franco CFA (BEAC)';

  @override
  String get currency_XOF => 'Franco CFA (BCEAO)';

  @override
  String get currency_XPF => 'Franco CFP';

  @override
  String get currency_YER => 'Rial iemenita';

  @override
  String get currency_ZAR => 'Rand sul-africano';

  @override
  String get currency_ZMW => 'Kwacha zambiano';

  @override
  String get currency_ZWL => 'Dólar zimbabuano';

  @override
  String get search_currency => 'Pesquisar moeda…';

  @override
  String get clear_filters => 'Redefinir';

  @override
  String get filters => 'Filtros';

  @override
  String get empty_expenses_title => 'Ainda não há despesas';

  @override
  String get empty_expenses_subtitle =>
      'Adicione a primeira: você a encontrará aqui.';

  @override
  String get add_first_expense_button => 'Adicionar despesa';

  @override
  String get show_search => 'Mostrar barra de pesquisa';

  @override
  String get whats_new_title => 'Novidades';

  @override
  String get changelog_title => 'Histórico de versões';

  @override
  String get expenses_map => 'Mapa das despesas';

  @override
  String get no_locations_available => 'Nenhum lugar';

  @override
  String get no_locations_subtitle =>
      'Adicione um lugar às despesas para vê-las no mapa';

  @override
  String expense_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count despesas',
      one: '1 despesa',
    );
    return '$_temp0';
  }

  @override
  String get check_for_updates => 'Verificar atualizações';

  @override
  String get check_for_updates_desc => 'Procura uma nova versão';

  @override
  String get update_available => 'Atualização disponível';

  @override
  String get update_available_desc =>
      'Uma nova versão do aplicativo está disponível';

  @override
  String get no_update_available => 'App atualizado';

  @override
  String get update_now => 'Atualizar agora';

  @override
  String get update_later => 'Mais tarde';

  @override
  String get checking_for_updates => 'Verificando atualizações…';

  @override
  String get update_error => 'Não foi possível verificar atualizações';

  @override
  String get update_downloading => 'Baixando…';

  @override
  String get update_ready_to_install => 'Atualização pronta para instalar';

  @override
  String get update_ready_to_install_desc =>
      'O download foi concluído. Instale para concluir a atualização.';

  @override
  String get update_installing => 'Instalando…';

  @override
  String get update_install => 'Instalar atualização';

  @override
  String get send_reminder => 'Enviar lembrete';

  @override
  String get notification_enabled_desc => 'Despesas de hoje numa notificação';

  @override
  String get group_type => 'Tipo';

  @override
  String get group_type_travel => 'Viagem';

  @override
  String get group_type_personal => 'Pessoal';

  @override
  String get group_type_family => 'Família';

  @override
  String get group_type_other => 'Outro';

  @override
  String get category_travel_transport => 'Transporte';

  @override
  String get category_travel_accommodation => 'Acomodação';

  @override
  String get category_travel_restaurants => 'Restaurantes';

  @override
  String get category_personal_shopping => 'Compras';

  @override
  String get category_personal_health => 'Saúde';

  @override
  String get category_personal_entertainment => 'Entretenimento';

  @override
  String get category_family_groceries => 'Supermercado';

  @override
  String get category_family_home => 'Casa';

  @override
  String get category_family_bills => 'Contas';

  @override
  String get category_other_misc => 'Diversos';

  @override
  String get category_other_utilities => 'Serviços públicos';

  @override
  String get category_other_services => 'Serviços';

  @override
  String get attachments => 'Anexos';

  @override
  String get delete_attachment => 'Excluir anexo';

  @override
  String get share_attachment => 'Compartilhar anexo';

  @override
  String get delete_attachment_confirm_title => 'Excluir o anexo?';

  @override
  String get delete_attachment_confirm_message =>
      'O anexo será excluído da despesa.';

  @override
  String get attachment_source => 'Adicionar anexo';

  @override
  String get from_files => 'De um arquivo';

  @override
  String get expense => 'Despesa';

  @override
  String get notification_enabled => 'Notificação persistente';

  @override
  String notification_daily_spent(String amount) {
    return 'Despesas de hoje: $amount';
  }

  @override
  String get notification_add_expense => 'Adicionar despesa';

  @override
  String get notification_disable => 'Desativar';

  @override
  String get wizard_group_creation_title => 'Novo grupo';

  @override
  String get wizard_skip => 'Pular';

  @override
  String get wizard_user_name_welcome => 'Olá!';

  @override
  String get wizard_user_name_label => 'Seu nome (opcional)';

  @override
  String get wizard_user_name_hint => 'Ex. Pedro';

  @override
  String get wizard_participants_section_title => 'Quem está participando?';

  @override
  String get wizard_participants_section_hint =>
      'Adicione amigos ou colegas de quarto. Você pode modificá-los depois.';

  @override
  String get danger_zone => 'Zona de perigo';

  @override
  String get export_options_desc => 'Descarrega ou partilha as despesas';

  @override
  String get export_csv_description => 'Formato planilha';

  @override
  String get export_ofx_description => 'Formato bancário';

  @override
  String get export_markdown_description => 'Formato documento';

  @override
  String get save_label => 'Salvar';

  @override
  String get sync_title => 'Sincronização';

  @override
  String get sync_settings_desc => 'Wi-Fi, Bluetooth ou Google Drive';

  @override
  String get sync_multiuser_title => 'Sincronizar com outros';

  @override
  String get sync_multiuser_description => 'Grupos por Wi-Fi ou Bluetooth';

  @override
  String get sync_multidevice_title => 'Sincronizar dispositivos';

  @override
  String get sync_multidevice_description =>
      'Sincroniza os teus dispositivos no Drive';

  @override
  String get sync_local_title => 'Sincronizar por Wi-Fi';

  @override
  String get sync_local_description => 'Automática na mesma rede Wi-Fi';

  @override
  String get sync_cloud_title => 'Google Drive';

  @override
  String get sync_cloud_description => 'Sincronização via Google Drive';

  @override
  String get sync_cloud_scope_description =>
      'Sincroniza todos os seus grupos juntos (com Wi-Fi e Bluetooth você escolhe grupo por grupo)';

  @override
  String get sync_cloud_enable => 'Ative a sincronização com o Google Drive';

  @override
  String get sync_cloud_privacy =>
      'Seus dados são salvos no seu Google Drive pessoal, não em servidores de terceiros.';

  @override
  String sync_cloud_signed_in_as(String email) {
    return 'Conectado como $email';
  }

  @override
  String get sync_cloud_sign_in_failed =>
      'Falha ou cancelamento no login do Google';

  @override
  String get sync_history_title => 'Histórico de sincronizações';

  @override
  String sync_history_group_desc(String groupTitle) {
    return 'Sincronizações de “$groupTitle”';
  }

  @override
  String get sync_status_syncing => 'Sincronizando…';

  @override
  String get sync_now => 'Sincronizar agora';

  @override
  String sync_last_sync(String time) {
    return 'Última sincronização: $time';
  }

  @override
  String get sync_bt_title => 'Bluetooth';

  @override
  String get sync_bt_description => 'Manual, com dispositivos próximos';

  @override
  String get sync_bt_searching => 'Procurando dispositivos próximos…';

  @override
  String get sync_bt_advertise_waiting => 'Aguardando um dispositivo próximo…';

  @override
  String get sync_bt_sync_with => 'Sincronizar';

  @override
  String get sync_bt_completed => 'Sincronização concluída';

  @override
  String sync_bt_received_sent(int received, int sent) {
    return 'Recebidas $received alterações, enviadas $sent';
  }

  @override
  String get sync_bt_error => 'Não foi possível sincronizar';

  @override
  String get sync_bt_error_detail =>
      'Não foi possível conectar. Verifique se o Bluetooth do telefone está ligado e tente de novo.';

  @override
  String get sync_bt_retry => 'Tentar novamente';

  @override
  String get sync_bt_permission_denied =>
      'O Caravella não tem as permissões «Dispositivos por perto» e «Localização»: conceda-as nas configurações do telefone';

  @override
  String get sync_history_empty => 'Nenhuma sincronização';

  @override
  String get sync_channel_lan => 'LAN';

  @override
  String get sync_channel_bluetooth => 'Bluetooth';

  @override
  String get sync_channel_cloud => 'Nuvem';

  @override
  String sync_records_exchanged(int sent, int received) {
    return '$sent enviadas, $received recebidas';
  }

  @override
  String get sync_group_shared => 'Compartilhado';

  @override
  String get sync_group_enable => 'Compartilhar este grupo';

  @override
  String get sync_group_enable_desc => 'Com os dispositivos que você convidar';

  @override
  String get sync_group_needs_channel =>
      'Em Sincronizar com outros a sincronização por Wi-Fi e por Bluetooth está desligada';

  @override
  String get sync_qr_show_button => 'Mostrar código QR';

  @override
  String get sync_qr_scan_button => 'Escanear código QR';

  @override
  String get sync_qr_show_title => 'Parear um dispositivo';

  @override
  String get sync_qr_show_description =>
      'Escaneie este código a partir de outro dispositivo na mesma rede Wi-Fi para pareá-lo com a sincronização';

  @override
  String sync_qr_sharing_group(String groupTitle) {
    return 'Compartilhando “$groupTitle”';
  }

  @override
  String sync_qr_expires_in(String time) {
    return 'Expira em $time';
  }

  @override
  String get sync_qr_expired_title => 'Código expirado';

  @override
  String get sync_qr_expired_desc =>
      'Gere um novo código para continuar o pareamento';

  @override
  String get sync_qr_regenerate_button => 'Gerar novo código';

  @override
  String get sync_qr_no_network =>
      'Conecte o telefone a uma rede Wi-Fi para criar o QR';

  @override
  String get sync_qr_scan_title => 'Escaneie o código de pareamento';

  @override
  String get sync_qr_scan_description => 'Lê o QR do outro dispositivo';

  @override
  String sync_qr_pair_success(String deviceName) {
    return 'Pareado com $deviceName';
  }

  @override
  String get sync_qr_pair_failed =>
      'Falha no pareamento — verifique se ambos os dispositivos estão na mesma rede Wi-Fi';

  @override
  String get sync_qr_pair_expired =>
      'Este código de pareamento expirou — peça ao outro dispositivo para mostrar um novo';

  @override
  String get sync_qr_pair_emulator_host =>
      'Este código foi gerado em um emulador Android, que não pode ser alcançado a partir de outros dispositivos — pareie usando dois dispositivos físicos na mesma rede Wi-Fi';

  @override
  String get sync_qr_emulator_warning =>
      'Este dispositivo é um emulador Android — seu endereço normalmente não é alcançável a partir de outros dispositivos, então o pareamento pode falhar';

  @override
  String get sync_paired_devices_title => 'Dispositivos pareados';

  @override
  String get sync_paired_devices_empty => 'Ainda não há dispositivos pareados';

  @override
  String get sync_paired_devices_remove => 'Remover pareamento';

  @override
  String get search_expenses => 'Pesquisar despesas';

  @override
  String search_in_group(String groupName) {
    return 'Pesquisar em $groupName';
  }

  @override
  String get has_attachment => 'Com anexo';

  @override
  String get has_location => 'Com local';

  @override
  String get search_no_results => 'Nenhuma despesa encontrada';

  @override
  String get search_no_results_hint =>
      'Tente termos diferentes ou ajuste os filtros';

  @override
  String get voice_input_button => 'Adicionar por voz';

  @override
  String get voice_input_listening => 'Ouvindo…';

  @override
  String get voice_input_tap_to_speak => 'Toque para falar';

  @override
  String get voice_input_processing => 'Processando…';

  @override
  String get voice_input_error => 'Erro de reconhecimento de voz';

  @override
  String get voice_input_permission_denied =>
      'Microfone não permitido: ative-o nas configurações do telefone';

  @override
  String get voice_input_not_available =>
      'Reconhecimento de voz não disponível';

  @override
  String get voice_input_no_speech => 'Não ouvi nada. Tente novamente.';

  @override
  String get voice_input_hint =>
      'Tente dizer: “50 reais pelo jantar no restaurante”';

  @override
  String get voice_add_expense => 'Adicionar por voz';

  @override
  String get voice_expense_saved => 'Despesa salva';

  @override
  String get voice_expense_needs_more_info =>
      'Faltam alguns dados: complete a despesa';

  @override
  String get from_unsplash => 'Do Unsplash';

  @override
  String get unsplash_search_hint => 'Pesquisar fotos no Unsplash…';

  @override
  String get unsplash_no_results => 'Nenhuma imagem encontrada';

  @override
  String get unsplash_downloading => 'Baixando foto…';

  @override
  String get unsplash_error => 'Falha ao carregar as imagens';

  @override
  String get unsplash_photos_by => 'Fotos de';

  @override
  String get unsplash_use_photo => 'Usar esta foto';

  @override
  String get scan_receipt => 'Escanear recibo';

  @override
  String get scanning_receipt => 'Lendo o recibo…';

  @override
  String get receipt_scan_error => 'Não foi possível ler o recibo';

  @override
  String get no_text_found => 'Nenhum texto encontrado na imagem';

  @override
  String get settings_group_templates_manage_title => 'Modelos de grupo';

  @override
  String get settings_group_templates_manage_desc =>
      'Crie e edite seus modelos';

  @override
  String get settings_group_templates_page_title => 'Modelos de grupo';

  @override
  String get settings_group_templates_empty_state => 'Nenhum modelo';

  @override
  String get settings_group_templates_add_title => 'Novo modelo';

  @override
  String get settings_group_templates_edit_title => 'Editar modelo';

  @override
  String get settings_group_templates_name_label => 'Nome do modelo';

  @override
  String get settings_group_templates_name_hint => 'Ex. Semana de esqui';

  @override
  String get settings_group_templates_icon_label => 'Ícone';

  @override
  String get settings_group_templates_categories_label => 'Categorias padrão';

  @override
  String get settings_group_templates_delete_title => 'Excluir modelo';

  @override
  String settings_group_templates_delete_message(String templateName) {
    return 'O modelo “$templateName” será excluído.';
  }

  @override
  String get clear_dates => 'Remover datas';

  @override
  String accessibility_map_marker_expense(String name, String amount) {
    return '$name, $amount';
  }

  @override
  String accessibility_map_marker_group(int count, String place) {
    return '$count despesas, $place';
  }

  @override
  String get nav_home => 'Início';

  @override
  String get nav_groups => 'Grupos';

  @override
  String get quick_action_map => 'Mapa';

  @override
  String get quick_action_search => 'Buscar';

  @override
  String new_expense_in_group(String group) {
    return 'Nova despesa em $group';
  }

  @override
  String groups_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos ativos',
      one: '1 grupo ativo',
      zero: 'Nenhum grupo ativo',
    );
    return '$_temp0';
  }

  @override
  String get get_started_title => 'Primeiros passos';

  @override
  String get_started_progress(int done, int total) {
    return '$done de $total concluídos';
  }

  @override
  String get get_started_create_group => 'Crie o grupo';

  @override
  String get get_started_first_expense => 'Adicione a primeira despesa';

  @override
  String get get_started_participants => 'Adicione os participantes';

  @override
  String get_started_step_done(String step) {
    return '$step, concluído';
  }

  @override
  String get balances => 'Saldos';

  @override
  String get settle_up => 'Para acertar';

  @override
  String get all_settled_up => 'Tudo acertado';

  @override
  String balance_gets_back(String name, String amount) {
    return '$name recebe $amount';
  }

  @override
  String balance_owes(String name, String amount) {
    return '$name deve $amount';
  }

  @override
  String balance_even(String name) {
    return '$name está quite';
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
      other: '$count locais',
      one: '1 local',
    );
    return '$_temp0';
  }

  @override
  String get more_options => 'Mais opções';

  @override
  String get highest_expense => 'Maior despesa';

  @override
  String get most_expensive_day => 'Dia mais caro';

  @override
  String get chart_day_by_day => 'Dia a dia';

  @override
  String get this_week => 'Esta semana';

  @override
  String get last_week => 'Semana passada';

  @override
  String get quick_action_scan => 'Digitalizar';

  @override
  String get quick_action_voice => 'Voz';

  @override
  String get sync_state_syncing => 'sincronizando';

  @override
  String get sync_state_error => 'falha na sincronização, toque para detalhes';

  @override
  String get share_balances => 'Compartilhar saldos';

  @override
  String balances_share_title(String group) {
    return '$group · saldos';
  }

  @override
  String balances_share_footer(String total, String perPerson) {
    return 'Total $total · $perPerson por pessoa';
  }

  @override
  String balance_reminder_message(
    String from,
    String group,
    String amount,
    String to,
  ) {
    return 'Oi $from! No grupo “$group” você deve $amount a $to.';
  }

  @override
  String get chart_week_by_week => 'Semana a semana';

  @override
  String get chart_month_by_month => 'Mês a mês';

  @override
  String get edit => 'Editar';

  @override
  String get recent_searches => 'Pesquisas recentes';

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
      zero: 'Nenhum resultado',
    );
    return '$_temp0';
  }

  @override
  String get expense_details_section => 'Detalhes';

  @override
  String get add_expense_button => 'Adicionar despesa';

  @override
  String auto_backup_last(String date) {
    return 'Último backup: $date';
  }

  @override
  String get auto_backup_never => 'Ainda sem backup';

  @override
  String get auto_backup_off => 'Desligado: dados fora do backup';

  @override
  String get drive_backup_connect => 'Ligar ao Google Drive';

  @override
  String get drive_backup_connect_desc => 'Backups numa pasta privada';

  @override
  String get drive_backup_now => 'Guardar no Drive agora';

  @override
  String get drive_backup_none => 'Ainda sem backups no Drive';

  @override
  String get drive_backup_restore => 'Restaurar do Drive';

  @override
  String get drive_backup_restore_desc => 'Escolhe um dos últimos 5 backups';

  @override
  String get drive_backup_weekly => 'Backup semanal';

  @override
  String get drive_backup_weekly_desc => 'Todas as semanas, ao abrir';

  @override
  String get drive_backup_disconnect => 'Desligar';

  @override
  String get drive_backup_error => 'Não foi possível aceder ao Google Drive';

  @override
  String get expense_more_details => 'Mais detalhes';

  @override
  String get quick_action_photo => 'Foto';

  @override
  String get photo_add_expense => 'Nova despesa com foto do recibo';

  @override
  String get receipt_photo_error => 'Não foi possível tirar a foto do recibo';

  @override
  String get crop_hint => 'Arraste e aperte para escolher a parte a manter';

  @override
  String get crop_preview => 'Pré-visualização';

  @override
  String get crop_use_photo => 'Usar esta foto';

  @override
  String get welcome_tagline =>
      'Despesas de viagens, casa e amigos, divididas de forma justa. Tudo fica no seu telefone.';

  @override
  String get wizard_name_title => 'Como você se chama?';

  @override
  String get wizard_name_note =>
      'Fica no seu telefone. Você será o primeiro participante dos seus grupos.';

  @override
  String get wizard_type_title => 'Que tipo de grupo?';

  @override
  String get wizard_type_note =>
      'Define as categorias iniciais: você pode mudá-las quando quiser.';

  @override
  String get group_type_personal_desc => 'Só os seus gastos';

  @override
  String get group_type_family_desc => 'Casa, família, colegas de quarto';

  @override
  String get group_type_travel_desc => 'Férias, fins de semana, passeios';

  @override
  String get group_type_other_desc => 'Jantares, eventos, presentes';

  @override
  String get wizard_details_title => 'Como vamos chamá-lo?';

  @override
  String get wizard_details_note =>
      'As datas alimentam o gráfico de gastos. Você pode mudar tudo depois.';

  @override
  String wizard_people_you(String name) {
    return '$name (você)';
  }

  @override
  String get wizard_people_add_hint => 'Nome de um amigo';

  @override
  String wizard_people_remove(String name) {
    return 'Remover $name';
  }

  @override
  String get wizard_dates_add => 'Datas';

  @override
  String get wizard_continue => 'Continuar';

  @override
  String get wizard_create => 'Criar grupo';

  @override
  String get attachment_take_photo => 'Tirar uma foto';

  @override
  String get attachment_record_video => 'Gravar um vídeo';

  @override
  String get place_search_action => 'Procurar um lugar';

  @override
  String get background_photo => 'Foto';

  @override
  String get background_none => 'Nenhum';

  @override
  String get stats_pace_title => 'Ritmo de gastos';

  @override
  String get stats_per_day => 'por dia';

  @override
  String get stats_per_month => 'por mês';

  @override
  String stats_pace_days(int count, String range) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Média de $count dias',
      one: 'Em 1 dia',
    );
    return '$_temp0 · $range';
  }

  @override
  String stats_pace_months(int count, String range) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Média de $count meses',
      one: 'Em 1 mês',
    );
    return '$_temp0 · $range';
  }

  @override
  String stats_per_expense(String amount) {
    return '$amount por despesa';
  }

  @override
  String stats_active_days(int active, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$active de $total dias',
      one: '$active de 1 dia',
    );
    return '$_temp0 com despesas';
  }

  @override
  String stats_active_months(int active, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$active de $total meses',
      one: '$active de 1 mês',
    );
    return '$_temp0 com despesas';
  }

  @override
  String get most_expensive_month => 'Mês mais caro';

  @override
  String get per_month => '/mês';

  @override
  String get map_location_off =>
      'Ative a localização automática para ver as despesas no mapa';

  @override
  String get map_no_places => 'Ainda não há despesas com um local';

  @override
  String get no_active_groups_subtitle =>
      'Crie um para uma viagem, uma casa compartilhada ou um evento.';

  @override
  String get export_options_empty => 'Ainda não há despesas para exportar';

  @override
  String get sync_badge_ok => 'sincronizado nas últimas 24 horas';

  @override
  String get sync_badge_failed => 'a última sincronização falhou';

  @override
  String get sync_badge_stale => 'não sincronizado nas últimas 24 horas';

  @override
  String sync_group_received(String from, String title) {
    return '$from compartilhou “$title” com você';
  }

  @override
  String sync_group_received_anon(String title) {
    return '“$title” foi compartilhado com você';
  }

  @override
  String sync_group_unshared(String from, String title) {
    return '$from parou de compartilhar “$title” com este telefone. Sua cópia fica aqui.';
  }

  @override
  String sync_device_forgot_you(String from) {
    return '$from removeu este telefone dos seus dispositivos. Seus grupos ficam aqui como estão.';
  }

  @override
  String get group_welcome_title => 'Você entrou no grupo';

  @override
  String group_welcome_body(
    String from,
    String people,
    String expenses,
    String total,
  ) {
    return 'Compartilhado por $from: $people, $expenses, $total até agora. As despesas que você adicionar aqui chegam também aos outros dispositivos.';
  }

  @override
  String group_welcome_body_anon(String people, String expenses, String total) {
    return '$people, $expenses, $total até agora. As despesas que você adicionar aqui chegam também aos outros dispositivos.';
  }

  @override
  String get toast_open => 'Abrir';

  @override
  String stats_per_person(String amount) {
    return '$amount por pessoa';
  }

  @override
  String get balances_share_per_person => 'Parte por pessoa';

  @override
  String balances_share_basis(int count) {
    return 'O total dividido por $count';
  }

  @override
  String attachment_remove(String name) {
    return 'Remover $name';
  }

  @override
  String get keep_editing => 'Continuar editando';

  @override
  String get delete_expense_confirm_title => 'Excluir a despesa?';

  @override
  String get delete_group_confirm_title => 'Excluir o grupo?';

  @override
  String get settings_group_templates_delete_confirm_title =>
      'Excluir o modelo?';

  @override
  String get import_replace => 'Substituir';

  @override
  String attachment_limit(int count) {
    return 'Você pode adicionar até $count anexos';
  }

  @override
  String get attachment_add_error => 'Não foi possível adicionar o anexo';

  @override
  String get attachment_share_error => 'Não foi possível compartilhar o anexo';

  @override
  String get attachment_open_error => 'Não foi possível abrir o arquivo';

  @override
  String get location_permission_denied =>
      'Permita o acesso à localização para adicionar o lugar';

  @override
  String get location_service_disabled =>
      'A localização está desativada: ative-a para adicionar o lugar';

  @override
  String get unsplash_load_more_error => 'Não foi possível carregar mais fotos';

  @override
  String get unsplash_retry => 'Tentar novamente';

  @override
  String get settings_app_section => 'Caravella';

  @override
  String get settings_project_section => 'Projeto de código aberto';

  @override
  String get settings_rate_title => 'Avalie o Caravella';

  @override
  String get settings_rate_desc => 'Deixe uma avaliação no Google Play';

  @override
  String get settings_fdroid_title => 'Caravella no F-Droid';

  @override
  String get settings_fdroid_desc => 'A página do app no catálogo do F-Droid';

  @override
  String settings_whats_new_version(String version) {
    return 'Novidades da versão $version';
  }

  @override
  String get settings_whats_new_desc => 'O que mudou nesta versão';

  @override
  String settings_footer_version(String version) {
    return 'Caravella $version';
  }

  @override
  String settings_made_by(String name) {
    return 'Feito por $name';
  }

  @override
  String get duplicate_participant_name => 'Já existe alguém com este nome';

  @override
  String get duplicate_category_name => 'Já existe uma categoria com este nome';

  @override
  String cannot_delete_participant_paid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pagou $count despesas: não pode ser excluído',
      one: 'Pagou 1 despesa: não pode ser excluído',
    );
    return '$_temp0';
  }

  @override
  String cannot_delete_category_used(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usada em $count despesas: não pode ser excluída',
      one: 'Usada em 1 despesa: não pode ser excluída',
    );
    return '$_temp0';
  }

  @override
  String get location_off_short => 'Localização desativada';

  @override
  String get location_not_allowed_short => 'Localização não permitida';

  @override
  String get location_not_found_short => 'Localização não encontrada';

  @override
  String get sync_qr_scan_again => 'Ler de novo';

  @override
  String get permission_camera_title => 'Permitir a câmera?';

  @override
  String get permission_camera_message =>
      'O Caravella usa a câmera para ler recibos. O acesso está desativado: você pode ativá-lo nas configurações do celular.';

  @override
  String get permission_camera_qr_message =>
      'O Caravella usa a câmera para ler o QR do outro telefone. O acesso está desativado: você pode ativá-lo nas configurações do celular.';

  @override
  String get permission_photos_title => 'Permitir acesso às fotos?';

  @override
  String get permission_photos_message =>
      'O Caravella usa suas fotos para ler um recibo já fotografado. O acesso está desativado: você pode ativá-lo nas configurações do celular.';

  @override
  String get permission_notifications_title => 'Permitir notificações?';

  @override
  String get permission_notifications_message =>
      'Para manter o grupo nas notificações, o Caravella precisa poder mostrá-las. Elas estão desativadas: você pode ativá-las nas configurações do celular.';

  @override
  String get permission_location_title => 'Permitir a localização?';

  @override
  String get permission_location_message =>
      'O Caravella usa a localização para adicionar onde você fez uma despesa. O acesso está desativado: você pode ativá-lo nas configurações do celular.';

  @override
  String get permission_open_settings => 'Abrir configurações';

  @override
  String get permission_not_now => 'Agora não';

  @override
  String get undo => 'Desfazer';

  @override
  String group_archived_toast(String title) {
    return '“$title” arquivado';
  }

  @override
  String group_unarchived_toast(String title) {
    return '“$title” saiu do arquivo';
  }

  @override
  String group_deleted_toast(String title) {
    return '“$title” excluído';
  }

  @override
  String group_deleted_elsewhere(String title) {
    return '“$title” foi excluído em outro dispositivo';
  }

  @override
  String get group_save_error => 'Não foi possível salvar o grupo';

  @override
  String get template_save_error => 'Não foi possível salvar o modelo';

  @override
  String get template_delete_error => 'Não foi possível excluir o modelo';

  @override
  String get groups_load_error => 'Não foi possível carregar os grupos';

  @override
  String get group_not_found_toast => 'Este grupo não existe mais';

  @override
  String get add_name_error => 'Não foi possível adicionar, tente de novo';

  @override
  String file_saved(String file) {
    return '“$file” salvo';
  }

  @override
  String file_saved_in(String file, String folder) {
    return '“$file” salvo em $folder';
  }

  @override
  String get sync_to_fix_title => 'Para resolver';

  @override
  String get sync_unknown_device => 'Dispositivo desconhecido';

  @override
  String sync_problem_not_shared(String device) {
    return '$device enviou este grupo, mas aqui ele não está compartilhado com esse dispositivo: compartilhe de novo';
  }

  @override
  String get sync_problem_unreadable =>
      'Não foi possível ler: atualize o Caravella nos dois dispositivos';

  @override
  String get sync_problem_not_paired =>
      'Não está mais pareado: pareie de novo em Configurações › Sincronização';

  @override
  String get sync_problem_peer_error =>
      'O outro dispositivo respondeu com um erro: tente mais tarde';

  @override
  String get sync_problem_cloud =>
      'Não foi possível acessar o Google Drive: verifique a conexão';

  @override
  String get sync_problem_failed => 'A sincronização não foi concluída';

  @override
  String get sync_history_failed => 'não concluída';

  @override
  String background_unsplash_search(String name) {
    return 'Pesquisar \"$name\"';
  }

  @override
  String get background_default_travel =>
      'Agora: azul-céu, escolhido para viagens';

  @override
  String get background_default_family =>
      'Agora: verde-sálvia, escolhido para famílias';

  @override
  String get background_default_personal =>
      'Agora: lavanda, escolhido para grupos pessoais';

  @override
  String get background_default_other =>
      'Agora: damasco, escolhido para este tipo de grupo';

  @override
  String get sync_invite_button => 'Convidar um dispositivo';

  @override
  String get sync_invite_button_desc =>
      'Com o QR ou por Bluetooth, se estiverem perto';

  @override
  String get sync_invite_button_desc_wifi => 'Com o QR, na mesma Wi-Fi';

  @override
  String sync_invite_title(String title) {
    return 'Convidar para «$title»';
  }

  @override
  String get sync_invite_other_phone =>
      'No outro telefone: Configurações › Sincronização › Entrar num grupo';

  @override
  String get sync_invite_nearby_title => 'Visível para telefones próximos';

  @override
  String get sync_invite_nearby_desc =>
      'Sem a mesma Wi-Fi, encontram você por Bluetooth';

  @override
  String sync_invite_nearby_syncing(String device) {
    return 'Sincronizando com $device…';
  }

  @override
  String get sync_invite_closes =>
      'Fecha sozinho quando o outro telefone entrar';

  @override
  String get sync_invite_qr_off =>
      'Para o QR, ative «Sincronizar por Wi-Fi» em Sincronizar com outros';

  @override
  String get sync_join_button => 'Entrar num grupo';

  @override
  String get sync_join_button_desc =>
      'Escaneie o QR ou escolha um telefone próximo';

  @override
  String get sync_join_scan_hint =>
      'Aponte para o QR exibido no outro telefone';

  @override
  String get sync_join_nearby_title => 'Ou um telefone próximo';

  @override
  String get sync_join_searching => 'Procurando…';

  @override
  String get sync_join_nearby_hint =>
      'Aqui aparecem os telefones com «Convidar» aberto';

  @override
  String get sync_join_peer_paired => 'Já emparelhado · atualiza os grupos';

  @override
  String get sync_join_action => 'Entrar';

  @override
  String get sync_join_update => 'Atualizar';

  @override
  String sync_join_done(String device) {
    return 'Sincronizado com $device';
  }

  @override
  String get sync_join_qr_off =>
      'Para entrar com o QR, ative «Sincronizar por Wi-Fi»';

  @override
  String get sync_join_turn_on => 'Ativar';

  @override
  String get sync_privacy_section => 'Como o Caravella pode sincronizar';

  @override
  String get sync_wifi_switch_desc =>
      'Na mesma rede, os grupos compartilhados se atualizam sozinhos';

  @override
  String get sync_bt_switch_desc =>
      'Só enquanto «Convidar um dispositivo» ou «Entrar num grupo» estão abertos';

  @override
  String get sync_privacy_footer =>
      'Com as duas desligadas, o Caravella não fica visível para outros telefones e não recebe nada. O Wi-Fi e o Bluetooth do telefone não mudam.';

  @override
  String get sync_group_open_settings => 'Ativar em Configurações';

  @override
  String get sync_bt_off_title => 'Sincronização Bluetooth desligada';

  @override
  String get sync_bt_off_desc =>
      'Necessária se os telefones não estão na mesma rede Wi-Fi';

  @override
  String get sync_bt_switch_title => 'Sincronizar por Bluetooth';

  @override
  String get sync_join_turn_on_wifi => 'Ativar sincronização Wi-Fi';

  @override
  String get sync_shared_with => 'Compartilhado com';

  @override
  String get sync_device_synced_now => 'Atualizado agora';

  @override
  String sync_device_synced_ago(String ago) {
    return 'Atualizado há $ago';
  }

  @override
  String sync_device_never(String date) {
    return 'Nunca atualizado · pareado $date';
  }

  @override
  String get sync_device_failed => 'A última troca não foi concluída';

  @override
  String get sync_device_tap_hint =>
      'Toque em um dispositivo para atualizá-lo ou tirá-lo do grupo.';

  @override
  String get sync_device_last_update => 'Última atualização';

  @override
  String get sync_device_paired_on => 'Pareado';

  @override
  String get sync_device_groups => 'Grupos compartilhados';

  @override
  String get sync_device_never_short => 'Nunca';

  @override
  String get sync_device_update_now => 'Atualizar agora';

  @override
  String get sync_device_update_hint =>
      'Na mesma Wi-Fi. Senão, abra «Entrar num grupo» perto do outro telefone.';

  @override
  String get sync_device_update_wifi_off =>
      'Ative «Sincronizar por Wi-Fi» para atualizar daqui, ou abra «Entrar num grupo» perto do outro telefone.';

  @override
  String sync_device_unreachable(String device) {
    return '$device não está na sua rede Wi-Fi agora';
  }

  @override
  String sync_device_remove_from(String group) {
    return 'Tirar de «$group»';
  }

  @override
  String sync_device_remove_title(String device, String group) {
    return 'Tirar $device de «$group»?';
  }

  @override
  String get sync_device_remove_body =>
      'Ele não vai mais receber as mudanças deste grupo, e você não vai receber as dele. As despesas que ele já tem ficam no telefone dele.';

  @override
  String get sync_device_remove_confirm => 'Tirar';

  @override
  String get sync_device_forget => 'Esquecer o dispositivo';

  @override
  String sync_device_forget_title(String device) {
    return 'Esquecer $device?';
  }

  @override
  String get sync_device_forget_body =>
      'Ele sai de todos os grupos compartilhados. Para sincronizar de novo, você terá que convidá-lo.';

  @override
  String get sync_device_forget_confirm => 'Esquecer';

  @override
  String sync_device_removed(String device) {
    return '$device tirado do grupo';
  }

  @override
  String sync_device_forgotten(String device) {
    return '$device esquecido';
  }

  @override
  String get sync_device_forget_hint =>
      'Toque em um dispositivo para atualizá-lo ou esquecê-lo: ele sai de todos os grupos.';

  @override
  String get sync_device_update_hint_bt =>
      'Na mesma rede Wi-Fi, ou lado a lado por Bluetooth.';

  @override
  String get sync_update_bt_hint =>
      '«Sincronizar por Wi-Fi» está desativado: a atualização será por Bluetooth, com os telemóveis lado a lado.';

  @override
  String get sync_update_step_wifi => 'Wi-Fi';

  @override
  String get sync_update_wifi_skipped_off =>
      'Ignorado · «Sincronizar por Wi-Fi» está desativado';

  @override
  String get sync_update_wifi_skipped_away => 'Ignorado · não está na sua rede';

  @override
  String get sync_update_step_bluetooth => 'Bluetooth';

  @override
  String get sync_update_bt_close => 'Mantenha os telemóveis perto';

  @override
  String get sync_update_bt_found => 'Encontrado · a trocar despesas';

  @override
  String sync_update_bt_done(int received, int sent) {
    return 'Recebidos $received, enviados $sent';
  }

  @override
  String sync_update_bt_instruction_group(String device, String group) {
    return 'Em $device abra Caravella › $group › Sincronização, toque no seu telemóvel e depois em Atualizar agora';
  }

  @override
  String sync_update_bt_instruction_settings(String device) {
    return 'Em $device abra Caravella › Configurações › Sincronização › Sincronizar com outros, toque no seu telemóvel e depois em Atualizar agora';
  }

  @override
  String get sync_shared_empty_title => 'Ainda com ninguém';

  @override
  String get sync_shared_empty_body =>
      'Convide quem divide as despesas com você: vocês verão as mesmas despesas, cada um no seu telefone.';

  @override
  String get sync_invite_another => 'Convidar outro dispositivo';

  @override
  String get sync_settings_desc_wifi => 'Wi-Fi';

  @override
  String get sync_settings_desc_wifi_bt => 'Wi-Fi ou Bluetooth';

  @override
  String get sync_settings_desc_wifi_drive => 'Wi-Fi ou Google Drive';

  @override
  String get sync_multiuser_description_wifi => 'Grupos por Wi-Fi';

  @override
  String get sync_privacy_footer_wifi =>
      'Com o interruptor desligado, o Caravella não fica visível para outros telefones e não recebe nada. O Wi-Fi do telefone não muda.';

  @override
  String get settle_mark_paid => 'Marcar como pago';

  @override
  String get settle_mark_unpaid => 'Marcar como pendente';

  @override
  String settle_paid_on(String date) {
    return 'Pago · $date';
  }

  @override
  String settlement_paid(String from, String to, String amount) {
    return '$from pagou $amount a $to';
  }

  @override
  String balance_paid_total(String amount) {
    return 'Pagou $amount no total';
  }

  @override
  String get budget => 'Orçamento';

  @override
  String get budget_none => 'Nenhum';

  @override
  String get budget_sheet_description =>
      'Quanto vocês pretendem gastar. Em Estatísticas vocês veem como está indo.';

  @override
  String get budget_period_total => 'No total';

  @override
  String get budget_period_monthly => 'Por mês';

  @override
  String get budget_period_weekly => 'Por semana';

  @override
  String get budget_period_daily => 'Por dia';

  @override
  String get budget_amount_total => 'Valor para o grupo todo';

  @override
  String get budget_amount_monthly => 'Valor por mês';

  @override
  String get budget_amount_weekly => 'Valor por semana';

  @override
  String get budget_amount_daily => 'Valor por dia';

  @override
  String get budget_remove => 'Remover orçamento';

  @override
  String get budget_change => 'Alterar orçamento';

  @override
  String budget_spent_of_share(String spent, String share) {
    return '$spent gastos de $share previstos';
  }

  @override
  String get budget_left => 'restantes';

  @override
  String get budget_over => 'acima do orçamento';

  @override
  String budget_bar_semantics(int spent, int elapsed) {
    return 'Gasto $spent% do orçamento, passou $elapsed% do período';
  }

  @override
  String budget_bar_semantics_spent(int spent) {
    return 'Gasto $spent% do orçamento';
  }

  @override
  String get budget_set_dates_hint =>
      'Defina as datas do grupo para ver quanto podem gastar por dia.';

  @override
  String budget_rate_total(String amount) {
    return '$amount no total';
  }

  @override
  String budget_rate_monthly(String amount) {
    return '$amount por mês';
  }

  @override
  String budget_rate_weekly(String amount) {
    return '$amount por semana';
  }

  @override
  String budget_rate_daily(String amount) {
    return '$amount por dia';
  }

  @override
  String get budget_run_out => 'O orçamento acabou';

  @override
  String budget_so_far_per_day(String amount) {
    return 'Até agora $amount por dia';
  }

  @override
  String get budget_on_track => 'dentro do previsto';

  @override
  String get budget_above_plan => 'um pouco acima do previsto';

  @override
  String get budget_not_set => 'Não definido';

  @override
  String get budget_past_months => 'Os meses anteriores';

  @override
  String get budget_past_weeks => 'As semanas anteriores';

  @override
  String get budget_past_days => 'Os dias anteriores';

  @override
  String budget_past_semantics(String period, String spent, String budget) {
    return '$period: $spent de $budget';
  }

  @override
  String get budget_stay_within => 'Para ficar dentro do orçamento';

  @override
  String get budget_per_day_to_end => 'por dia daqui até o fim';

  @override
  String get budget_per_day_so_far => 'por dia até agora';

  @override
  String budget_pace_runs_out(String date) {
    return 'Neste ritmo o orçamento acaba por volta de $date';
  }

  @override
  String get budget_pace_lasts => 'Neste ritmo o orçamento dá até o fim';

  @override
  String budget_days_left(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'faltam $count dias',
      one: 'último dia',
    );
    return '$_temp0';
  }

  @override
  String budget_restarts(String date) {
    return 'Recomeça em $date';
  }

  @override
  String budget_restarts_in(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'daqui a $count dias',
      one: 'amanhã',
    );
    return '$_temp0';
  }

  @override
  String budget_spent(String amount) {
    return '$amount gastos';
  }

  @override
  String get currency_section_group => 'Do grupo';

  @override
  String get currency_group_hint => 'Saldos, totais e orçamento';

  @override
  String get currency_change => 'Alterar';

  @override
  String get second_currency_section => 'Despesas também em';

  @override
  String get second_currency_add => 'Adicionar uma moeda';

  @override
  String get second_currency_add_hint => 'Para uma viagem ao exterior';

  @override
  String second_currency_empty_hint(String currency) {
    return 'Digite as despesas na moeda do recibo: o grupo as conta em $currency.';
  }

  @override
  String get second_currency_rate_hint =>
      'O câmbio vale para as despesas novas. Você o encontra no extrato do cartão.';

  @override
  String second_currency_rate_label(String group, String second) {
    return 'Câmbio: quantos $second valem 1 $group';
  }

  @override
  String second_currency_remove(String currency) {
    return 'Remover $currency';
  }

  @override
  String second_currency_subtitle(String currency, String rate) {
    return 'Despesas também em $currency · $rate';
  }

  @override
  String get done => 'Pronto';

  @override
  String entry_in_currency(String currency) {
    return 'em $currency';
  }

  @override
  String entry_in_currency_label(String currency) {
    return 'Digite o valor em $currency';
  }

  @override
  String get csv_original_amount => 'Valor original';

  @override
  String get csv_original_currency => 'Moeda original';

  @override
  String get permission_microphone_title => 'Permitir o microfone?';

  @override
  String get permission_microphone_message =>
      'O Caravella usa o microfone para adicionar despesas por voz. O acesso está desativado: você pode ativá-lo nas configurações do celular.';

  @override
  String balance_paid_and_settled(String amount, String settled) {
    return 'Pagou $amount no total · devolveu $settled';
  }

  @override
  String balance_paid_and_received(String amount, String received) {
    return 'Pagou $amount no total · recebeu $received';
  }

  @override
  String get whats_new_all_versions => 'Todas as versões';

  @override
  String get whats_new_all_versions_desc => 'No site do Caravella, em inglês';

  @override
  String whats_new_updated_to(String version) {
    return 'Atualizado para a $version';
  }

  @override
  String get whats_new_unread => 'novidades para ver';

  @override
  String get sync_people_title => 'Com outras pessoas';

  @override
  String get sync_people_description =>
      'Grupos compartilhados com os telefones de outras pessoas';

  @override
  String get sync_channels_label => 'Os grupos são trocados por';

  @override
  String get sync_channel_wifi => 'Wi-Fi';

  @override
  String get sync_own_devices_title => 'Seus dispositivos';

  @override
  String get sync_invite_pick_group => 'Qual grupo?';

  @override
  String get sync_invite_pick_group_desc =>
      'O dispositivo que você convidar verá só este grupo.';

  @override
  String get sync_share_from_group_hint =>
      'Cada grupo também é compartilhado na sua página: ⋯ › Sincronização.';

  @override
  String get sync_group_channels_off =>
      'Para trocar este grupo é preciso sincronizar por Wi-Fi ou Bluetooth.';

  @override
  String get sync_group_channels_off_wifi =>
      'Para trocar este grupo é preciso sincronizar por Wi-Fi.';

  @override
  String get sync_turn_on_wifi => 'Ativar sincronização Wi-Fi';

  @override
  String get sync_more_options => 'Mais opções';

  @override
  String get groups_add_title => 'Adicionar um grupo';

  @override
  String expense_changed_elsewhere(String from) {
    return '$from acabou de alterar esta despesa';
  }

  @override
  String expense_deleted_elsewhere(String from) {
    return '$from excluiu esta despesa. Se você salvar, ela volta.';
  }

  @override
  String get expense_show_theirs => 'Ver a nova';

  @override
  String get expense_keep_mine => 'Manter a minha';

  @override
  String get expense_keep_it => 'Manter';

  @override
  String get expense_close_form => 'Fechar';

  @override
  String get sync_offer_section => 'Já pareados';

  @override
  String get sync_offer_share => 'Compartilhar';

  @override
  String get sync_offer_pending => 'Pedido enviado · aguardando a aceitação';

  @override
  String get sync_offer_declined => 'Não aceito';

  @override
  String get sync_offer_unreachable => 'Não encontrado nesta Wi-Fi';

  @override
  String get sync_offer_unsupported =>
      'Tem uma versão antiga do Caravella: use o QR';

  @override
  String get sync_offer_refused => 'Não reconhece mais este telefone: use o QR';

  @override
  String get sync_offer_hint =>
      'O outro telefone recebe um pedido e escolhe se aceita. Vocês precisam estar na mesma Wi-Fi.';

  @override
  String get sync_offer_new_phone => 'Um telefone novo';

  @override
  String sync_offer_received(String from, String title) {
    return '$from quer compartilhar “$title”';
  }

  @override
  String get groups_offer_waiting => 'Aguardando';

  @override
  String groups_offer_from(String from) {
    return '$from quer compartilhá-lo';
  }

  @override
  String get groups_offer_accept => 'Aceitar';

  @override
  String get groups_offer_decline => 'Recusar';

  @override
  String groups_offer_accept_failed(String from) {
    return 'Não foi possível contatar $from: vocês estão na mesma Wi-Fi?';
  }

  @override
  String get groups_offer_view => 'Ver';

  @override
  String get sync_invite_row_desc =>
      'Escolha o grupo, depois o QR ou um telefone já pareado';

  @override
  String get sync_share_card_title => 'As mesmas despesas em cada telefone';

  @override
  String get sync_group_share_card_body =>
      'Quem está com você adiciona despesas do próprio telefone e todos veem. Basta estar na mesma Wi-Fi, sem conta.';

  @override
  String sync_problem_toast_group(String group, String device) {
    return '“$group” não sincronizou com $device';
  }

  @override
  String sync_problem_toast_device(String device) {
    return 'A sincronização com $device não foi concluída';
  }

  @override
  String get sync_problem_toast_cloud => 'O Google Drive não está respondendo';

  @override
  String get sync_problem_fix => 'Resolver';

  @override
  String get sync_pull_done => 'Sincronizado';

  @override
  String get sync_pull_nobody => 'Nenhum telefone encontrado nesta Wi-Fi';

  @override
  String sync_pull_to_fix(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count coisas para resolver na sincronização',
      one: '1 coisa para resolver na sincronização',
    );
    return '$_temp0';
  }

  @override
  String attachment_on_phone(String name) {
    return 'no telefone de $name';
  }

  @override
  String get attachment_on_other_phone => 'em outro telefone';

  @override
  String attachment_stays_on_phone(String name) {
    return 'fica no telefone de $name';
  }

  @override
  String get attachment_arrives_later =>
      'Chega na próxima vez que os telefones de vocês sincronizarem.';

  @override
  String get attachment_video_stays =>
      'Os vídeos ficam no telefone em que foram adicionados.';

  @override
  String background_on_phone(String name) {
    return 'Foto no telefone de $name';
  }

  @override
  String get background_on_other_phone => 'Foto em outro telefone';

  @override
  String get attachment_arriving => 'chegando…';

  @override
  String get attachment_arriving_toast =>
      'Está chegando: em instantes aparece aqui.';

  @override
  String get background_arriving => 'Chegando…';

  @override
  String get record_payment => 'Registrar um pagamento';

  @override
  String get payment_from => 'Quem dá';

  @override
  String get payment_to => 'Para quem';

  @override
  String get payment_amount => 'Quanto';

  @override
  String get payment_date => 'Quando';

  @override
  String payment_not_expense(String from, String to) {
    return 'Não é uma despesa: só muda quanto $from e $to devem dar ou receber.';
  }

  @override
  String get split_everyone => 'Dividida entre todos';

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
    return 'Dividida entre $count';
  }

  @override
  String split_names_and(String first, String last) {
    return '$first e $last';
  }

  @override
  String get split_title => 'Para quem';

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
  String get csv_split_among => 'Dividida entre';

  @override
  String get import_from => 'Importar de…';

  @override
  String get import_sources_title => 'Importar de';

  @override
  String get import_splitwise_subtitle => 'Um grupo exportado como planilha';

  @override
  String get import_csv => 'Arquivo CSV';

  @override
  String get import_csv_subtitle => 'De uma planilha ou de outro app';

  @override
  String get import_splitwise_title => 'Importar do Splitwise';

  @override
  String get import_csv_title => 'Importar de arquivo CSV';

  @override
  String get import_csv_intro =>
      'Uma linha de cabeçalho e depois uma despesa por linha. As colunas são reconhecidas pelo nome e podem ser alteradas depois.';

  @override
  String get import_columns_title => 'As colunas';

  @override
  String get import_column_needed => 'obrigatória';

  @override
  String get import_column_optional => 'opcional';

  @override
  String get import_example_title => 'Um exemplo';

  @override
  String import_own_export(String menu) {
    return 'Também serve como está um CSV exportado do Caravella ($menu › CSV).';
  }

  @override
  String get import_choose_file => 'Escolher o arquivo';

  @override
  String get import_download_example => 'Baixar o exemplo';

  @override
  String get import_example_groceries => 'Supermercado';

  @override
  String get import_example_fuel => 'Combustível';

  @override
  String get import_example_dinner => 'Jantar';

  @override
  String get import_example_food => 'Comida';

  @override
  String get import_example_travel => 'Viagem';

  @override
  String get import_not_splitwise =>
      'Não é uma exportação do Splitwise. No Splitwise: o grupo › Configurações › Exportar como planilha';

  @override
  String get import_unreadable => 'Este arquivo não pode ser lido como CSV';

  @override
  String import_file_info(int rows, String separator) {
    return '$rows linhas · separador «$separator»';
  }

  @override
  String get import_columns_label => 'O que há em cada coluna';

  @override
  String get import_column_none => '— nenhuma';

  @override
  String get import_first_rows => 'Primeiras linhas';

  @override
  String get import_payer => 'Quem pagou tudo';

  @override
  String get import_needs_columns =>
      'Escolha pelo menos data, descrição e valor';

  @override
  String get import_next => 'Avançar';

  @override
  String get import_split_column => 'Dividida entre';

  @override
  String get import_stat_people => 'pessoas';

  @override
  String get import_stat_expenses => 'despesas';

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
          '$count despesas em outras moedas não importadas: o arquivo não as converte.',
      one:
          '$count despesa em outra moeda não importada: o arquivo não a converte.',
    );
    return '$_temp0';
  }

  @override
  String import_warn_several(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count despesas pagas por mais de uma pessoa: o total e os saldos estão certos; quanto cada uma pagou é uma estimativa.',
      one:
          '$count despesa paga por mais de uma pessoa: o total e os saldos estão certos; quanto cada uma pagou é uma estimativa.',
    );
    return '$_temp0';
  }

  @override
  String import_warn_skipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linhas sem data ou valor não importadas.',
      one: '$count linha sem data ou valor não importada.',
    );
    return '$_temp0';
  }

  @override
  String get import_warn_everyone =>
      'Cada despesa é dividida entre todos: mude “Para quem” na despesa se precisar.';

  @override
  String get import_create => 'Criar grupo';

  @override
  String get import_other_category => 'Outros';

  @override
  String get import_nothing => 'Nenhuma despesa encontrada neste arquivo';

  @override
  String get widget_today_caption => 'Hoje';

  @override
  String get widget_config_title => 'Widget';

  @override
  String get widget_config_group => 'Grupo';

  @override
  String get widget_config_background => 'Fundo';

  @override
  String get widget_config_transparent => 'Transparente';

  @override
  String get widget_config_solid => 'Sólido';

  @override
  String get widget_config_done => 'Pronto';

  @override
  String get widget_config_empty => 'Ainda nenhum grupo ativo: crie um no app';

  @override
  String get widget_config_preview => 'Prévia do widget';

  @override
  String get attachment_needs_update =>
      'Está no telefone que o adicionou: chega quando esse telefone atualizar o Caravella.';

  @override
  String get authorship_you => 'você';

  @override
  String get authorship_this_phone => 'neste telefone';

  @override
  String authorship_on_phone(String device) {
    return 'no telefone $device';
  }

  @override
  String get attachment_short => 'Anexo';

  @override
  String get balance_alone_paid => 'No total';

  @override
  String get balances_alone_hint =>
      'Você está sozinho no grupo: adicione alguém para dividir as despesas.';

  @override
  String remind_person(String name) {
    return 'Lembrar $name';
  }

  @override
  String settle_pay_copy(String what) {
    return 'Copiar $what';
  }

  @override
  String get settle_pay_copied => 'Copiado';

  @override
  String payouts_title(String name) {
    return 'Como $name recebe o dinheiro?';
  }

  @override
  String payouts_box_title(String name) {
    return 'Como pagar a $name';
  }

  @override
  String get payouts_open => 'Abrir';

  @override
  String get payouts_add_short => 'Adicionar';

  @override
  String get payouts_add_another => 'Adicionar outra forma';

  @override
  String get payouts_services => 'IBAN, PayPal, Revolut ou Satispay';

  @override
  String get payouts_sheet_hint =>
      'Todos do grupo veem. O Caravella nunca movimenta dinheiro.';

  @override
  String get payouts_hint_paypal => 'Nome ou link paypal.me';

  @override
  String get payouts_hint_revolut => '@tag ou link revolut.me';

  @override
  String get payouts_hint_satispay => 'Número de telefone';

  @override
  String get payouts_hint_iban => 'Com ou sem espaços';

  @override
  String get payouts_invalid => 'Não parece correto';

  @override
  String payouts_remove(String service) {
    return 'Remover $service';
  }

  @override
  String get kind_sheet_title => 'O que você quer adicionar?';

  @override
  String get kind_change => 'Mudar o que você adiciona';

  @override
  String get kind_expense => 'Despesa';

  @override
  String get kind_expense_hint => 'Alguém pagou pelo grupo';

  @override
  String get kind_income => 'Entrada';

  @override
  String get kind_income_hint =>
      'Dinheiro de volta: caução, reembolso, cashback';

  @override
  String get new_income => 'Nova entrada';

  @override
  String get edit_income => 'Editar entrada';

  @override
  String get received_by => 'Recebido por';

  @override
  String income_effect(String name, String amount) {
    return 'Fica com $name: nos saldos deve $amount aos outros.';
  }

  @override
  String spent_net_detail(String spent, String back) {
    return '$spent de despesas − $back de volta';
  }

  @override
  String get add_income_button => 'Adicionar entrada';

  @override
  String import_warn_income(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count linhas entram como entradas (reembolsos, cauções devolvidas).',
      one:
          '$count linha entra como entrada (um reembolso, uma caução devolvida).',
    );
    return '$_temp0';
  }

  @override
  String get export_pdf_description => 'Relatório para ler e imprimir';

  @override
  String get pdf_report_title => 'Relatório PDF';

  @override
  String get pdf_period_all => 'Tudo';

  @override
  String get pdf_period_month => 'Um mês';

  @override
  String get pdf_period_dates => 'Datas…';

  @override
  String pdf_period_summary(int expenses, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      expenses,
      locale: localeName,
      other: '$expenses despesas',
      one: '1 despesa',
    );
    return '$_temp0 · $total';
  }

  @override
  String get pdf_period_empty => 'Nenhuma despesa neste período';

  @override
  String get pdf_attachments => 'Recibos e fotos';

  @override
  String pdf_attachments_hint(String size) {
    return 'No final, em tamanho pequeno · o arquivo fica mais pesado (cerca de $size)';
  }

  @override
  String get pdf_total_spent => 'Total gasto';

  @override
  String get pdf_money_in => 'Entradas';

  @override
  String get pdf_where => 'Onde';

  @override
  String get pdf_map => 'Mapa das despesas';

  @override
  String pdf_map_hint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count despesas com local',
      one: '1 despesa com local',
    );
    return '$_temp0 · o mapa vem do OpenStreetMap';
  }

  @override
  String get pdf_map_unavailable => 'Sem ligação: o PDF saiu sem mapa';

  @override
  String get pdf_expenses => 'Despesas';

  @override
  String get pdf_payments => 'Pagamentos';

  @override
  String get pdf_by_person => 'Por pessoa';

  @override
  String get pdf_person => 'Pessoa';

  @override
  String get pdf_paid => 'Pagou';

  @override
  String get pdf_share => 'Sua parte';

  @override
  String get pdf_balance => 'Saldo';

  @override
  String get pdf_all_even => 'Todos estão quites';

  @override
  String get pdf_description => 'Descrição';

  @override
  String get pdf_paid_by => 'Pago por';

  @override
  String pdf_for_whom(String names) {
    return 'para $names';
  }

  @override
  String pdf_people(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pessoas',
      one: '1 pessoa',
    );
    return '$_temp0';
  }

  @override
  String pdf_attachment_missing(String name) {
    return '$name · não está neste telefone';
  }

  @override
  String pdf_attachment_listed(String name) {
    return '$name · não incluído';
  }

  @override
  String pdf_footer(String date) {
    return 'Feito com Caravella · $date';
  }

  @override
  String get pdf_error => 'Não foi possível criar o PDF';

  @override
  String get settings_font => 'Fonte';

  @override
  String get settings_font_caravella => 'Caravella';

  @override
  String get settings_font_readable => 'Legível';

  @override
  String get settings_font_system => 'Sistema';

  @override
  String get split_mode_equal => 'Iguais';

  @override
  String get split_mode_shares => 'Cotas';

  @override
  String get split_mode_amounts => 'Valores';

  @override
  String get split_by_shares => 'Dividida por cotas';

  @override
  String get split_by_percent => 'Dividida por porcentagem';

  @override
  String get split_by_amounts => 'Dividida por valores';

  @override
  String get split_by_shares_lower => 'por cotas';

  @override
  String get split_by_percent_lower => 'por porcentagem';

  @override
  String get split_by_amounts_lower => 'por valores';

  @override
  String split_shares_each(String count, String amount) {
    return '$count cotas · $amount cada';
  }

  @override
  String get split_each_part => 'Quanto cabe a cada um';

  @override
  String split_part_of(String name) {
    return 'Parte de $name';
  }

  @override
  String split_missing(String amount) {
    return 'Faltam $amount';
  }

  @override
  String split_too_much(String amount) {
    return '$amount a mais';
  }

  @override
  String split_give_rest(String name) {
    return 'Dar o resto a $name';
  }

  @override
  String split_total_ok(String sum, String total) {
    return '$sum de $total';
  }

  @override
  String split_less(String name) {
    return 'Menos cotas para $name';
  }

  @override
  String split_more(String name) {
    return 'Mais cotas para $name';
  }

  @override
  String get payers_several => 'Várias pessoas';

  @override
  String get payers_one => 'Uma só pessoa';

  @override
  String get payers_rest => 'O resto, automático';

  @override
  String cannot_delete_participant_split(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tem uma parte em $count despesas: não pode ser excluído',
      one: 'Tem uma parte em 1 despesa: não pode ser excluído',
    );
    return '$_temp0';
  }

  @override
  String get split_default_title => 'Divisão das despesas';

  @override
  String get split_default_hint =>
      'As novas despesas começam assim. As que já existem não mudam, e em cada despesa você pode escolher outra divisão.';

  @override
  String get split_default_not_saved =>
      'Não foi salva: as porcentagens não somam 100';

  @override
  String get split_default_left_out => 'Fora das novas despesas';

  @override
  String get split_equal_lower => 'em partes iguais';

  @override
  String get repeat_pill => 'Repetir';

  @override
  String get repeat_title => 'Repete-se';

  @override
  String get repeat_never => 'Nunca';

  @override
  String get repeat_week => 'Semana';

  @override
  String get repeat_month => 'Mês';

  @override
  String get repeat_year => 'Ano';

  @override
  String get repeat_every_week => 'Toda semana';

  @override
  String get repeat_every_month => 'Todo mês';

  @override
  String get repeat_every_year => 'Todo ano';

  @override
  String repeat_every_week_on(String day) {
    return 'Toda semana, $day';
  }

  @override
  String repeat_every_month_on(int day) {
    return 'Todo mês, no dia $day';
  }

  @override
  String repeat_every_year_on(String date) {
    return 'Todo ano, em $date';
  }

  @override
  String repeat_next(String date) {
    return 'próxima: $date';
  }

  @override
  String get repeat_until => 'Até';

  @override
  String repeat_until_day(String date) {
    return 'até $date';
  }

  @override
  String get repeat_no_end => 'Sem fim';

  @override
  String get repeat_none_next => 'nenhuma outra';

  @override
  String get repeat_never_title => 'Não se repete mais';

  @override
  String get repeat_stopped_hint =>
      'Não serão adicionadas outras. As que já estão na lista ficam.';

  @override
  String get repeat_change_title => 'O que você quer mudar?';

  @override
  String get repeat_only_this => 'Só esta';

  @override
  String get repeat_this_and_next => 'Esta e as próximas';

  @override
  String get repeat_next_stay => 'As próximas ficam como estavam';

  @override
  String repeat_next_stay_amount(String amount) {
    return 'As próximas continuam em $amount';
  }

  @override
  String get repeat_next_change =>
      'As próximas também mudam. As já adicionadas ficam como estão';

  @override
  String repeat_next_change_amount(String amount, String date) {
    return '$amount a partir de $date. As já adicionadas ficam como estão';
  }

  @override
  String get repeat_page_title => 'Despesas que se repetem';

  @override
  String get repeat_page_hint =>
      'São adicionadas sozinhas quando você abre o app.';

  @override
  String repeat_active_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ativas',
      one: '1 ativa',
      zero: 'Nenhuma ativa',
    );
    return '$_temp0';
  }

  @override
  String get repeat_ended => 'Encerradas';

  @override
  String repeat_ended_on(String date) {
    return 'terminou em $date';
  }

  @override
  String repeat_added(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count despesas que se repetem adicionadas',
      one: '1 despesa que se repete adicionada',
    );
    return '$_temp0';
  }

  @override
  String get repeat_stop => 'Parar';

  @override
  String repeat_stop_title(String name) {
    return 'Parar “$name”?';
  }

  @override
  String get cannot_delete_participant_repeat =>
      'Está em uma despesa que se repete: não pode ser excluído';

  @override
  String group_archived_repeat_toast(String title) {
    return '“$title” arquivado. As despesas que se repetem param';
  }

  @override
  String get when_title => 'Quando';

  @override
  String get repeat_off => 'Não se repete';

  @override
  String get split_left_out => 'Não participa';
}

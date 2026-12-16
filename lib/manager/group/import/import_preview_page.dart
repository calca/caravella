import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:intl/intl.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../data/currencies.dart';
import '../widgets/currency_selector_sheet.dart';
import 'import_flow.dart';

/// What an import brings (#818), before the group is created: its name
/// (from the file's, changeable), how many people, expenses and
/// repayments, the total, the currency, and what couldn't come as it was.
/// "Create group" creates a new group — nothing else is touched — and
/// returns its id.
class ImportPreviewPage extends StatefulWidget {
  final ImportDraft draft;
  final String fileName;
  final String title;

  /// Whether the file said who each expense is for (a CSV's "split among"
  /// column, or Splitwise); without, each one is for everyone.
  final bool splitColumn;

  const ImportPreviewPage({
    super.key,
    required this.draft,
    required this.fileName,
    required this.title,
    this.splitColumn = true,
  });

  @override
  State<ImportPreviewPage> createState() => _ImportPreviewPageState();
}

class _ImportPreviewPageState extends State<ImportPreviewPage> {
  late final TextEditingController _name = TextEditingController(
    text: groupNameFromFile(widget.fileName),
  );
  late Map<String, String> _currency = _currencyOf(widget.draft.currencyCode);
  bool _saving = false;

  static Map<String, String> _currencyOf(String? code) {
    if (code != null) {
      for (final c in kCurrencies) {
        if (c['code'] == code) return c;
      }
    }
    return const {'symbol': '€', 'code': 'EUR'};
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickCurrency(gen.AppLocalizations gloc) async {
    final picked = await showSheetPage<Map<String, String>>(
      context,
      title: gloc.select_currency,
      builder: (_) => CurrencySelectorSheet(selectedCode: _currency['code']),
    );
    if (picked != null && mounted) setState(() => _currency = picked);
  }

  Future<void> _create(gen.AppLocalizations gloc) async {
    setState(() => _saving = true);
    final group = widget.draft.toGroup(
      title: _name.text.trim(),
      currency: _currency['symbol'] ?? _currency['code'] ?? '€',
      currencyCode: _currency['code'],
    );
    final result = await ExpenseGroupStorageV2.repository.addExpenseGroup(
      group,
    );
    if (!mounted) return;
    if (result.isFailure) {
      LoggerService.error(
        'Imported group not saved: ${result.error}',
        name: 'import',
      );
      setState(() => _saving = false);
      AppToast.show(context, gloc.import_unreadable, type: ToastType.error);
      return;
    }
    LoggerService.info(
      'Imported ${group.expenses.length} expenses into ${group.id}',
      name: 'import',
    );
    Navigator.of(context).pop(group.id);
  }

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final draft = widget.draft;
    final locale = Localizations.localeOf(context).toString();
    final symbol = _currency['symbol'] ?? '';
    final dates = draft.dates;
    final warnings = [
      if (draft.otherCurrencyRows > 0)
        gloc.import_warn_currency(draft.otherCurrencyRows),
      if (draft.splitIntoParts > 0)
        gloc.import_warn_parts(draft.splitIntoParts),
      if (draft.severalPayers > 0)
        gloc.import_warn_several(draft.severalPayers),
      if (draft.incomeRows > 0) gloc.import_warn_income(draft.incomeRows),
      if (draft.skippedRows > 0) gloc.import_warn_skipped(draft.skippedRows),
      if (!widget.splitColumn && draft.expenses.isNotEmpty)
        gloc.import_warn_everyone,
    ];
    final empty = draft.expenses.isEmpty && draft.payments.isEmpty;
    final canCreate = !empty && !_saving && _name.text.trim().isNotEmpty;

    // One line each: a narrow column shrinks the figure and its label
    // instead of breaking "repayments" in the middle; the total, the
    // longest, gets twice the room.
    Widget figure(String value, String label, {int flex = 1}) => Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: AppTextStyles.subtle(context),
              ),
            ),
          ],
        ),
      ),
    );

    return AppSystemUI.edgeToEdge(
      child: SettingsScaffold(
        eyebrow: widget.title,
        title: widget.fileName,
        bottomBar: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton(
            onPressed: canCreate ? () => _create(gloc) : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: Text(gloc.import_create),
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: TextField(
              controller: _name,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: gloc.group_name),
            ),
          ),
          if (empty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Text(
                gloc.import_nothing,
                style: theme.textTheme.bodyLarge,
              ),
            )
          else ...[
            const SizedBox(height: 16),
            BaseCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    figure(
                      '${draft.participants.length}',
                      gloc.import_stat_people,
                    ),
                    figure(
                      '${draft.expenses.length}',
                      gloc.import_stat_expenses,
                    ),
                    if (draft.payments.isNotEmpty)
                      figure(
                        '${draft.payments.length}',
                        gloc.import_stat_payments,
                      ),
                    figure(
                      CurrencyDisplay.formatLocalizedText(
                        draft.total,
                        symbol,
                        Localizations.maybeLocaleOf(context),
                      ),
                      gloc.import_stat_total,
                      flex: 2,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                [
                  draft.participants.map((p) => p.name).join(', '),
                  if (dates != null)
                    '${DateFormat.MMMd(locale).format(dates.$1)} – '
                        '${DateFormat.yMMMd(locale).format(dates.$2)}',
                ].join(' · '),
                style: AppTextStyles.subtle(context),
              ),
            ),
            SettingsGroup(
              children: [
                SettingsTile(
                  icon: Icons.payments_outlined,
                  title: gloc.currency,
                  subtitle: '${_currency['code']} · $symbol',
                  onTap: () => _pickCurrency(gloc),
                ),
              ],
            ),
            for (final w in warnings)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: s.tertiaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 20,
                        color: s.onTertiaryContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          w,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: s.onTertiaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

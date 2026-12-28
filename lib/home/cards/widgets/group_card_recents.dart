import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/manager/expense/widgets/split_row.dart';
import '../../../manager/details/pages/expense_group_detail_page.dart';

class GroupCardRecents extends StatefulWidget {
  final ExpenseGroup group;
  final gen.AppLocalizations localizations;
  final ThemeData theme;

  /// How many recent expenses to show (fetched up to [maxCount]).
  final int count;

  /// Shown at the end of the "Recent expenses" label row.
  final Widget? trailing;

  static const int maxCount = 3;

  const GroupCardRecents({
    super.key,
    required this.group,
    required this.localizations,
    required this.theme,
    this.count = 2,
    this.trailing,
  });

  @override
  State<GroupCardRecents> createState() => _GroupCardRecentsState();
}

class _GroupCardRecentsState extends State<GroupCardRecents> {
  List<ExpenseDetails>? _cachedRecentExpenses;
  String? _cachedGroupId;

  @override
  void initState() {
    super.initState();
    // Until storage answers, the group's own expenses (newest first), so the
    // card has its final size from the first frame.
    _cachedRecentExpenses = _latestInMemory();
  }

  List<ExpenseDetails> _latestInMemory() =>
      ([...widget.group.expenses]..sort((a, b) => b.date.compareTo(a.date)))
          .take(GroupCardRecents.maxCount)
          .toList();

  @override
  void didUpdateWidget(GroupCardRecents oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Clear cache if group changed or expenses changed
    if (oldWidget.group.id != widget.group.id ||
        oldWidget.group.expenses.length != widget.group.expenses.length) {
      _cachedRecentExpenses = _latestInMemory();
      _cachedGroupId = null;
    }
  }

  Future<List<ExpenseDetails>> _getRecentExpenses() async {
    // Use cached result if available and group hasn't changed
    if (_cachedRecentExpenses != null && _cachedGroupId == widget.group.id) {
      return _cachedRecentExpenses!;
    }

    // Fetch from storage API
    final stored = await ExpenseGroupStorageV2.getRecentExpenses(
      widget.group.id,
      limit: GroupCardRecents.maxCount,
    );
    // A group not saved yet (or not found) keeps its own expenses.
    final recentExpenses = stored.isEmpty ? _latestInMemory() : stored;

    // Cache the result
    _cachedRecentExpenses = recentExpenses;
    _cachedGroupId = widget.group.id;

    return recentExpenses;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ExpenseDetails>>(
      future: _getRecentExpenses(),
      builder: (ctx, snapshot) {
        // Handle loading state - keep showing cached data if available
        if (snapshot.connectionState == ConnectionState.waiting) {
          // Show cached data if available, otherwise hide
          if (_cachedRecentExpenses != null &&
              _cachedRecentExpenses!.isNotEmpty) {
            final recent = _cachedRecentExpenses!;
            return _buildRecentsColumn(ctx, recent);
          }
          return const SizedBox.shrink();
        }

        // Handle error state silently (fail gracefully) - keep showing cached data if available
        if (snapshot.hasError || !snapshot.hasData) {
          if (_cachedRecentExpenses != null &&
              _cachedRecentExpenses!.isNotEmpty) {
            final recent = _cachedRecentExpenses!;
            return _buildRecentsColumn(ctx, recent);
          }
          return const SizedBox.shrink();
        }

        final recent = snapshot.data!;
        if (recent.isEmpty) return const SizedBox.shrink();

        return _buildRecentsColumn(ctx, recent);
      },
    );
  }

  Widget _buildRecentsColumn(BuildContext ctx, List<ExpenseDetails> recent) {
    final shown = recent.take(widget.count).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.localizations.recent_expenses.toUpperCase(),
                style: widget.theme.textTheme.labelSmall?.copyWith(
                  // outline is the AA-compliant secondary text color in both
                  // themes.
                  color: widget.theme.colorScheme.outline,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            ?widget.trailing,
          ],
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0, 0.2),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                child: child,
              ),
            );
          },
          child: Column(
            key: ValueKey<String>(shown.map((e) => e.id).join('-')),
            // Always room for [count] rows: the first card on Home fills
            // what's left, so it keeps its height from the first expense
            // to the third.
            children:
                [
                  ...shown,
                  if (shown.isNotEmpty)
                    for (var i = shown.length; i < widget.count; i++)
                      shown.first,
                ].asMap().entries.map((entry) {
                  final index = entry.key;
                  final e = entry.value;
                  final several = SplitText.severalPayers(
                    widget.localizations,
                    e,
                    widget.group.participants,
                  );
                  final row = TweenAnimationBuilder<double>(
                    duration: Duration(milliseconds: 400 + (index * 100)),
                    tween: Tween<double>(begin: 0.0, end: 1.0),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) {
                      return Opacity(
                        opacity: value,
                        child: Transform.translate(
                          offset: Offset(0, 20 * (1 - value)),
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 6.0),
                      child: ExpenseAmountCard(
                        title: e.name ?? '',
                        amount: e.amount ?? 0,
                        checked: true,
                        paidBy: e.paidBy,
                        payers: several?.$1 ?? const [],
                        payersLabel: several?.$2,
                        category: e.isIncome
                            ? gen.AppLocalizations.of(ctx).kind_income
                            : e.category.name,
                        date: e.date,
                        showDate: false,
                        compact: true,
                        fullWidth: true,
                        currency: widget.group.currency,
                        secondaryAmount: switch (e.original) {
                          final o? => CurrencyDisplay.formatLocalizedText(
                            o.amount,
                            o.symbol,
                            Localizations.localeOf(ctx),
                          ),
                          null => null,
                        },
                        onTap: () {
                          Navigator.of(ctx).push(
                            MaterialPageRoute(
                              // The group with this expense open on top.
                              builder: (_) => ExpenseGroupDetailPage(
                                trip: widget.group,
                                openExpenseId: e.id,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                  if (index < shown.length) return row;
                  return ExcludeSemantics(
                    child: IgnorePointer(
                      child: Visibility(
                        visible: false,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: row,
                      ),
                    ),
                  );
                }).toList(),
          ),
        ),
      ],
    );
  }
}

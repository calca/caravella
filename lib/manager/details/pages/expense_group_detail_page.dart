import 'section_swipe.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';

import 'dart:async';
import 'dart:io';

import 'package:provider/provider.dart';

import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;

import '../../../home/cards/widgets/add_expense_controller.dart';
import '../widgets/delete_expense_dialog.dart';
import '../../expense/pages/expense_form_page.dart';
import '../widgets/expense_export_actions.dart';
import '../widgets/grouped_expense_list.dart';
import '../widgets/empty_expense_state.dart';
import '../widgets/group_balances_view.dart';
import '../widgets/group_detail_header.dart';
import '../widgets/group_detail_top_bar.dart';
import '../widgets/group_statistics_view.dart';
import '../widgets/group_welcome_card.dart';
import '../../../services/notification_manager.dart';

import 'group_settings_page.dart';
import '../../group/group_edit_mode.dart';
import '../../group/pages/expense_group_other_page.dart';
import 'expense_search_page.dart';
import '../../../sync/expense_fingerprint.dart';
import '../../../sync/sync_activity.dart';
import '../../group/pages/expense_group_sync_page.dart';
import '../../budget/budget_detail_sheet.dart';
import '../../budget/budget_settings_sheet.dart';

class ExpenseGroupDetailPage extends StatefulWidget {
  final ExpenseGroup trip;

  /// Opens this expense as soon as the group is loaded (a recent expense
  /// tapped on Home): back from it lands on the group.
  final String? openExpenseId;

  const ExpenseGroupDetailPage({
    super.key,
    required this.trip,
    this.openExpenseId,
  });

  @override
  State<ExpenseGroupDetailPage> createState() => _ExpenseGroupDetailPageState();
}

class _ExpenseGroupDetailPageState extends State<ExpenseGroupDetailPage>
    with SingleTickerProviderStateMixin {
  /// Fades the new view in when switching Expenses / Balances / Statistics,
  /// in step with the selector's sliding fill.
  late final AnimationController _sectionFade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: 1,
  );

  void _selectSection(int i) {
    if (i == _section) return;
    setState(() => _section = i);
    if (MediaQuery.disableAnimationsOf(context)) return;
    _sectionFade.forward(from: 0);
  }

  ExpenseGroup? _trip;
  bool _deleted = false;
  ExpenseGroupNotifier? _groupNotifier;
  late final ScrollController _scrollController;
  bool _fabVisible = true; // controllo visibilità totale
  Timer? _fabIdleTimer; // shows the FAB again after a pause
  bool _collapsedTitleVisible = false; // group name in the top bar

  /// How much of the band's tint the top bar has (0 at rest, 1 once
  /// scrolled [_barFillDistance]): only the bar listens to it.
  final ValueNotifier<double> _barFill = ValueNotifier(0);

  /// The bar is mostly filled: the status bar icons follow its color.
  bool _barFilled = false;

  /// Scroll over which the top bar fills with the band's tint.
  static const double _barFillDistance = 96;

  /// The tone of the group's photo, once [PhotoTone.load] has run for it.
  String? _toneLoading;
  String? _newlyAddedExpenseId; // just added, to highlight

  /// Expenses a sync just brought from another phone (new or changed):
  /// they light up for a moment in the list.
  Set<String> _arrivedExpenseIds = const {};
  Timer? _arrivedTimer;

  /// Selected view: 0 expenses, 1 balances, 2 statistics.
  int _section = 0;

  /// Horizontal travel of the current swipe over the content.
  double _swipeDistance = 0;

  /// The header band, measured to know when it has gone under the top bar.
  final GlobalKey _bandKey = GlobalKey();

  /// Scroll offset at which the band (title, its line and the figures) has
  /// gone under the top bar: the bar shows the name from there. Before, the
  /// name showed 56 dp in, with the band's line half cut under it.
  double _bandCollapsedOffset(BuildContext context) {
    final box = _bandKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return double.infinity;
    final barBottom =
        MediaQuery.paddingOf(context).top + GroupDetailTopBar.height;
    // The band's box includes its 14 dp gap below the rounded corners.
    return box.size.height - GroupHeaderBand.bottomGap - barBottom;
  }

  /// Let go with the band half under the bar (its line cut by it), the page
  /// settles to the nearest end: the band whole, or gone under the bar.
  bool _onScrollEnd(ScrollEndNotification n) {
    if (n.depth != 0 || !_scrollController.hasClients) return false;
    final collapsed = _bandCollapsedOffset(context);
    final position = _scrollController.position;
    final end = collapsed.clamp(0.0, position.maxScrollExtent);
    final offset = position.pixels;
    if (offset <= 0 || offset >= end || end <= 0) return false;
    final target = offset < end / 2 ? 0.0 : end;
    // After this frame: animating inside the notification fights the
    // ballistic activity that just ended.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scrollController.jumpTo(target);
      } else {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    });
    return false;
  }

  @override
  void initState() {
    super.initState();
    // Shown at once with the group the caller already has, then refreshed
    // from storage: waiting for the read showed a spinner for the first
    // frames, a dot in the middle of the screen as the page slid in.
    _trip = widget.trip;
    _loadTrip();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _groupNotifier?.removeListener(_onGroupChanged);

    _groupNotifier = context.read<ExpenseGroupNotifier>();
    _seenRevision = _groupNotifier?.revision ?? 0;
    _groupNotifier?.addListener(_onGroupChanged);
  }

  @override
  void dispose() {
    _groupNotifier?.removeListener(_onGroupChanged);
    _groupNotifier = null;
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _barFill.dispose();
    _sectionFade.dispose();
    _fabIdleTimer?.cancel();
    _arrivedTimer?.cancel();
    super.dispose();
  }

  /// Last [ExpenseGroupNotifier.revision] seen: a newer one (e.g. a sync
  /// that changed groups) reloads this group from storage.
  int _seenRevision = 0;

  /// Name of the device that shared this group, while its one-time welcome
  /// is pending ('' when unknown); null once dismissed or for own groups.
  String? get _welcomeFrom => PreferencesService.isInitialized
      ? PreferencesService.instance.sharedGroups.pendingWelcomeFrom(
          widget.trip.id,
        )
      : null;

  Future<void> _dismissWelcome() async {
    await PreferencesService.instance.sharedGroups.clearPendingWelcome(
      widget.trip.id,
    );
    if (mounted) setState(() {});
  }

  void _onGroupChanged() {
    final revision = _groupNotifier?.revision ?? 0;
    if (revision != _seenRevision) {
      _seenRevision = revision;
      // Read now: it's only set while the sync's changes are announced.
      bool fromSync;
      try {
        fromSync = context.read<SyncActivity>().applyingSync;
      } on ProviderNotFoundException {
        fromSync = false;
      }
      unawaited(_reloadFromStorage(fromSync: fromSync));
    }
    final currentGroup = _groupNotifier?.currentGroup;

    // The notifier's current group is this one, changed: show it.
    // Opening the expense form sets this very group as current: nothing
    // changed, and rebuilding the page under the incoming one made it stutter.
    if (currentGroup != null &&
        _trip != null &&
        currentGroup.id == _trip!.id &&
        !identical(currentGroup, _trip)) {
      if (mounted) {
        setState(() {
          _trip = currentGroup;
        });
      }
    }
  }

  Future<void> _loadTrip() async {
    final trip = await ExpenseGroupStorageV2.getTripById(widget.trip.id);
    if (!mounted) return;
    setState(() {
      _trip = trip;
      _deleted = trip == null;
    });
    if (_deleted && mounted) {
      Navigator.of(context).pop(true); // back to Home, which refreshes
      return;
    }
    final openId = widget.openExpenseId;
    if (openId != null && !_openedRequestedExpense) {
      _openedRequestedExpense = true;
      final expense = trip?.expenses.where((e) => e.id == openId).firstOrNull;
      if (expense != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openEditExpense(expense);
        });
      }
    }
  }

  bool _openedRequestedExpense = false;

  Future<void> _reloadFromStorage({bool fromSync = false}) async {
    final old = _trip;
    if (old == null || _deleted) return;
    final fresh = await ExpenseGroupStorageV2.getTripById(old.id);
    if (!mounted) return;
    if (fresh == null) {
      // Gone. Deleted here, the flow that did it closes this page; deleted
      // by another phone (a sync), nothing would: the page stayed on a
      // group that no longer exists, and expenses could still be added.
      if (_groupNotifier?.wasDeletedHere(old.id) ?? false) return;
      _closeDeletedElsewhere(old.title);
      return;
    }
    final arrived = fromSync ? _changedExpenses(old, fresh) : const <String>{};
    setState(() {
      _trip = fresh;
      if (arrived.isNotEmpty) _arrivedExpenseIds = arrived;
    });
    if (arrived.isNotEmpty) {
      _arrivedTimer?.cancel();
      _arrivedTimer = Timer(const Duration(milliseconds: 2500), () {
        if (mounted) setState(() => _arrivedExpenseIds = const {});
      });
    }
  }

  /// Closes this page, and any sheet or page open over it, saying the
  /// group was deleted on another device.
  void _closeDeletedElsewhere(String title) {
    LoggerService.info(
      'Group deleted by another device while open: closing its page',
      name: 'ui.group',
    );
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    AppToast.show(
      context,
      gen.AppLocalizations.of(context).group_deleted_elsewhere(title),
      type: ToastType.info,
      icon: Icons.delete_outline,
    );
    setState(() => _deleted = true);
    if (route != null) navigator.popUntil((r) => r == route);
    if (navigator.canPop()) navigator.pop(true);
  }

  /// The expenses of [fresh] that [old] didn't have, or had otherwise.
  static Set<String> _changedExpenses(ExpenseGroup old, ExpenseGroup fresh) {
    final before = {for (final e in old.expenses) e.id: expenseFingerprint(e)};
    return {
      for (final e in fresh.expenses)
        if (before[e.id] != expenseFingerprint(e)) e.id,
    };
  }

  /// Settle up ticked a payment as paid or back: shown at once, then saved
  /// (and synced with the group).
  Future<void> _savePayments(List<SettlePayment> payments) async {
    final trip = _trip;
    if (trip == null) return;
    setState(() => _trip = trip.copyWith(payments: payments));
    final saved = await ExpenseGroupStorageV2.updateGroupPayments(
      trip.id,
      payments,
    );
    if (!saved) {
      LoggerService.warning('Payments not saved', name: 'ui.balances');
    }
    await _refreshGroup();
    _groupNotifier?.notifyGroupUpdated(trip.id);
  }

  /// How one person gets paid (#876), from Settle up.
  Future<void> _savePayouts(String participantId, List<Payout> payouts) async {
    final trip = _trip;
    if (trip == null) return;
    setState(
      () => _trip = trip.copyWith(
        payouts: {...trip.payouts, participantId: payouts}
          ..removeWhere((_, ways) => ways.isEmpty),
      ),
    );
    final saved = await ExpenseGroupStorageV2.updateParticipantPayouts(
      trip.id,
      participantId,
      payouts,
    );
    if (!saved) {
      LoggerService.warning('Payouts not saved', name: 'ui.balances');
    }
    await _refreshGroup();
    _groupNotifier?.notifyGroupUpdated(trip.id);
  }

  /// The budget card of the statistics: the budget sheet (and from there
  /// its settings), or, without a budget, its settings to set one.
  Future<void> _showBudget() async {
    final trip = _trip;
    if (trip == null) return;
    if (trip.budget == null) {
      final result = await showBudgetSettingsSheet(
        context,
        budget: null,
        currency: trip.currency,
        groupType: trip.groupType,
      );
      if (result != null) await _applyBudget(result);
      return;
    }
    await showBudgetDetailSheet(
      context,
      group: trip,
      onBudgetResult: _applyBudget,
    );
  }

  /// A budget changed or removed from the budget sheet: saved at once.
  Future<void> _applyBudget(BudgetSheetResult result) async {
    final trip = _trip;
    if (trip == null || !mounted) return;
    final budget = switch (result) {
      BudgetSaved(:final budget) => budget,
      BudgetRemoved() => null,
    };
    if (budget == trip.budget) return;
    setState(() => _trip = trip.copyWith(budget: budget));
    final saved = await ExpenseGroupStorageV2.updateGroupBudget(
      trip.id,
      budget,
    );
    if (!saved) LoggerService.warning('Budget not saved', name: 'ui.budget');
    await _refreshGroup();
    _groupNotifier?.notifyGroupUpdated(trip.id);
  }

  Future<void> _refreshGroup() async {
    if (_trip == null) return;
    final refreshed = await ExpenseGroupStorageV2.getTripById(_trip!.id);
    if (!mounted || refreshed == null) return;
    setState(() => _trip = refreshed);
    _groupNotifier?.setCurrentGroup(refreshed);
  }

  void _openSearchPage() {
    if (_trip == null) return;
    ExpenseSearchPage.show(
      context,
      expenses: _trip!.expenses,
      categories: _trip!.categories,
      participants: _trip!.participants,
      usualSplit: _trip!.defaultSplit,
      repeatingIds: _trip!.repeatingIds,
      currency: _trip!.currency,
      groupName: _trip!.title,
      onExpenseTap: _openEditExpense,
    );
  }

  void _showSettingsPage() async {
    if (_trip == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => GroupSettingsPage(
          trip: _trip!,
          onGroupUpdated: _refreshGroup,
          onGroupDeleted: () {
            if (mounted) {
              Navigator.of(context).pop(true); // Return to home
            }
          },
          onExportOptions: () => showExpenseExportOptionsSheet(context, _trip),
        ),
      ),
    );

    // Refresh after returning from settings
    await _refreshGroup();
  }

  void _showSyncPage() async {
    if (_trip == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (ctx) => ExpenseGroupSyncPage(trip: _trip!)),
    );

    // Refresh after returning from sync settings
    await _refreshGroup();
  }

  /// The group's "Other" settings, where automatic location is turned on.
  Future<void> _openLocationSetting() async {
    if (_trip == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ExpenseGroupOtherPage(trip: _trip!, mode: GroupEditMode.edit),
      ),
    );
    await _refreshGroup();
  }

  Future<void> _handlePinToggle() async {
    if (_trip == null) return;

    // Use the notifier to update pin state (handles storage + shortcuts)
    await Provider.of<ExpenseGroupNotifier>(
      context,
      listen: false,
    ).updateGroupPin(_trip!.id, !_trip!.pinned);

    await _refreshGroup();
  }

  void _showDeleteExpenseDialog(ExpenseDetails expense) {
    showDialog(
      context: context,
      builder: (dialogContext) => DeleteExpenseDialog(
        expense: expense,
        onDelete: () async {
          // Capture context before async operations
          final gloc = gen.AppLocalizations.of(dialogContext);

          // Delete attachment files
          for (final attachmentPath in expense.attachments) {
            try {
              await File(attachmentPath).delete();
            } catch (e) {
              // File might not exist, ignore error
            }
          }

          setState(() {
            _trip!.expenses.removeWhere((e) => e.id == expense.id);
          });

          await ExpenseGroupStorageV2.removeExpenseFromGroup(
            _trip!.id,
            expense.id,
          );
          // Home and the home-screen widgets show the totals.
          _groupNotifier?.notifyGroupUpdated(_trip!.id);

          // Update notification if enabled
          await NotificationManager().updateNotificationForGroupById(
            _trip!.id,
            gloc,
          );
        },
      ),
    );
  }

  /// Same quick-add sheet as Home; the controller persists the expense,
  /// refreshes the notifier, updates the notification and prompts for rating.
  /// The page only adds the highlight animation and its own refresh.
  void _showAddExpenseSheet() {
    final trip = _trip;
    if (trip == null) return;
    AddExpenseController(
      group: trip,
      onExpensePersisted: (expense) {
        if (mounted) setState(() => _newlyAddedExpenseId = expense.id);
      },
      onExpenseAdded: () async {
        await _refreshGroup();
        // Clear the id after a short delay so later additions animate again.
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) setState(() => _newlyAddedExpenseId = null);
        });
      },
    ).showAddExpenseSheet(context, trip);
  }

  Future<void> _openEditExpense(ExpenseDetails expense) async {
    if (_trip != null) {
      _groupNotifier?.setCurrentGroup(_trip!);
    }
    // The form closes as soon as Save is tapped and the save runs after:
    // refreshing this page (and the notifier, Home, the notification) in
    // the middle of the closing animation made the list stutter on the way
    // back (rc.4). It waits for the route to be gone first.
    final closed = Completer<void>();
    late final MaterialPageRoute<void> route;
    route = MaterialPageRoute(
      builder: (sheetCtx) => ExpenseFormPage(
        group: _trip!,
        initialExpense: expense,
        onExpenseSaved: (updatedExpense, repeat) async {
          final gloc = gen.AppLocalizations.of(sheetCtx);
          final expenseWithId = updatedExpense.copyWith(id: expense.id);

          // Saved over the stored copy; if another phone deleted it
          // meanwhile ("Keep it" in the form), saving brings it back.
          final stored = await ExpenseGroupStorageV2.getTripById(_trip!.id);
          final exists =
              stored?.expenses.any((e) => e.id == expense.id) ?? false;
          if (exists) {
            await ExpenseGroupStorageV2.updateExpenseToGroup(
              _trip!.id,
              expenseWithId,
              repeat: repeat,
            );
          } else {
            await ExpenseGroupStorageV2.addExpenseToGroup(
              _trip!.id,
              expenseWithId,
              repeat: repeat,
            );
          }

          // Once the form is gone (at most 1 s: it closes on save).
          await closed.future.timeout(
            const Duration(seconds: 1),
            onTimeout: () {},
          );
          if (!mounted) return;
          await _refreshGroup();
          _groupNotifier?.notifyGroupUpdated(_trip!.id);

          // Update notification if enabled
          await NotificationManager().updateNotificationForGroupById(
            _trip!.id,
            gloc,
          );

          // Note: nav.pop() removed - ExpenseFormComponent handles navigation
          // when shouldAutoClose is true to avoid double pop back to home
        },
        onCategoryAdded: (categoryName) async {
          await _groupNotifier?.addCategory(categoryName);
          await _refreshGroup();
        },
        onParticipantAdded: (participantName) async {
          await _groupNotifier?.addParticipant(participantName);
          await _refreshGroup();
        },
        onDelete: () {
          Navigator.of(context).pop();
          _showDeleteExpenseDialog(expense);
        },
      ),
    );
    Navigator.of(context).push(route);
    final animation = route.animation;
    void finish() {
      if (closed.isCompleted) return;
      closed.complete();
      // Also after the animation: it notifies the notifier's listeners.
      if (mounted) _groupNotifier?.clearCurrentGroup();
    }

    void onStatus(AnimationStatus status) {
      if (status != AnimationStatus.dismissed) return;
      animation?.removeStatusListener(onStatus);
      finish();
    }

    animation?.addStatusListener(onStatus);
    // Removed without its animation (e.g. the group deleted elsewhere
    // closes everything): finish once it would have ended.
    route.popped.whenComplete(
      () => Future<void>.delayed(
        route.reverseTransitionDuration + const Duration(milliseconds: 50),
        finish,
      ),
    );
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final direction = _scrollController.position.userScrollDirection;
    if (direction == ScrollDirection.reverse) {
      if (_fabVisible && mounted) setState(() => _fabVisible = false);
      // Show it again after a pause
      _fabIdleTimer?.cancel();
      _fabIdleTimer = Timer(const Duration(milliseconds: 1200), () {
        if (mounted && !_fabVisible) {
          setState(() => _fabVisible = true);
        }
      });
    } else if (direction == ScrollDirection.forward) {
      if (!_fabVisible && mounted) setState(() => _fabVisible = true);
      _fabIdleTimer?.cancel();
    }

    // The group name shows in the top bar once the title has scrolled away
    final shouldShow =
        _scrollController.offset >= _bandCollapsedOffset(context) - 1;
    final fill = (_scrollController.offset / _barFillDistance).clamp(0.0, 1.0);
    _barFill.value = fill;
    final filled = fill >= 0.5;
    if ((shouldShow != _collapsedTitleVisible || filled != _barFilled) &&
        mounted) {
      setState(() {
        _collapsedTitleVisible = shouldShow;
        _barFilled = filled;
      });
    }
  }

  /// The photo's tone and its text color, loading it the first time.
  (Color, Color) _photoTone(String path, Brightness brightness) {
    final tone = PhotoTone.cached(path, brightness);
    if (tone == null && _toneLoading != path) {
      _toneLoading = path;
      unawaited(
        PhotoTone.load(path, brightness).then((_) {
          if (mounted) setState(() {});
        }),
      );
    }
    final t = tone ?? PhotoTone.fallbackDark;
    return (t.tone, t.onTone);
  }

  double _calculateBottomPadding() {
    final expenseCount = _trip?.expenses.length ?? 0;
    if (expenseCount > 5) {
      return 100.0;
    } else {
      // When there are few items, provide a larger bottom padding
      // to ensure the content fills the view vertically, pushing the list up.
      return 400.0;
    }
  }

  Widget _buildAnimatedFab() {
    // Archived groups take no expenses; with none yet, EmptyExpenseState
    // has the call to action.
    if (_trip?.archived == true || _trip?.expenses.isEmpty == true) {
      return const SizedBox.shrink();
    }

    // Only on Expenses, where the new expense shows up: on Balances it
    // would sit over the payments' paid buttons, on Statistics over the
    // charts.
    final shown = _fabVisible && _section == 0;
    return IgnorePointer(
      ignoring: !shown,
      child: ExcludeSemantics(
        excluding: !shown,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
          offset: shown ? Offset.zero : const Offset(0.3, 1.2),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            opacity: shown ? 1 : 0,
            child: AddFab(
              heroTag: 'add-expense-fab',
              tooltip: gen.AppLocalizations.of(context).add_expense,
              onPressed: _showAddExpenseSheet,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_deleted) {
      return const SizedBox.shrink();
    }
    final trip = _trip;
    if (trip == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final gloc = gen.AppLocalizations.of(context);
    final pageColor = s.surfaceContainer;
    final topInset = MediaQuery.paddingOf(context).top;

    // The top bar is in the band's colors: the group's tint, or its photo's
    // tone (the dark fallback until it's known, as the band itself).
    final photo = GroupHeaderBand.photoOf(trip);
    final (barTint, barForeground) = photo == null
        ? GroupHeaderBand.lookOf(trip, s)
        : _photoTone(photo, theme.brightness);
    // Over a photo at rest the status bar sits on the photo's top: its icons
    // follow how light that strip is (white icons over a bright sky were
    // lost in the dark theme); the theme decides until it's measured.
    // Elsewhere they follow the band's text color.
    final topLight = photo == null ? null : PhotoTone.topIsLight(photo);
    final bool? forceStatusBarLight = photo != null && !_barFilled
        ? (topLight == null ? null : !topLight)
        : barForeground.computeLuminance() > 0.5;

    final sections = [gloc.expenses, gloc.balances, gloc.statistics];
    // A group with no expenses has nothing but its empty state to show.
    if (trip.expenses.isEmpty) _section = 0;

    final Widget content = switch (_section) {
      _ when trip.expenses.isEmpty => SliverToBoxAdapter(
        child: SizedBox(
          height: 420,
          child: EmptyExpenseState(onAddFirstExpense: _showAddExpenseSheet),
        ),
      ),
      0 => WeekGroupedExpenseSliver(
        expenses: trip.expenses,
        currency: trip.currency,
        onExpenseTap: _openEditExpense,
        highlightedExpenseId: _newlyAddedExpenseId,
        arrivedExpenseIds: _arrivedExpenseIds,
        participants: trip.participants,
        usualSplit: trip.defaultSplit,
        repeatingIds: trip.repeatingIds,
      ),
      1 => SliverToBoxAdapter(
        child: GroupBalancesView(
          group: trip,
          onPaymentsChanged: _savePayments,
          onPayoutsChanged: _savePayouts,
        ),
      ),
      _ => SliverToBoxAdapter(
        child: GroupStatisticsView(
          group: trip,
          onEnableLocation: _openLocationSetting,
          onOpenBudget: _showBudget,
        ),
      ),
    };

    return AppSystemUI.edgeToEdge(
      forceStatusBarLight: forceStatusBarLight,
      child: Scaffold(
        // No text field here: when a saved expense's page closes with the
        // keyboard going down, the page resized itself (and laid out its
        // list again) on every frame of the way back (rc.5).
        resizeToAvoidBottomInset: false,
        backgroundColor: pageColor,
        body: Stack(
          children: [
            // Swipe left / right over the page to move between Expenses,
            // Balances and Statistics, like tabs.
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragStart: (_) => _swipeDistance = 0,
              onHorizontalDragUpdate: (d) => _swipeDistance += d.delta.dx,
              onHorizontalDragEnd: (d) {
                if (trip.expenses.isEmpty) return;
                final next = sectionAfterSwipe(
                  current: _section,
                  count: sections.length,
                  distance: _swipeDistance,
                  velocity: d.primaryVelocity ?? 0,
                  rtl: Directionality.of(context) == TextDirection.rtl,
                );
                if (next != null) _selectSection(next);
              },
              child: NotificationListener<ScrollEndNotification>(
                onNotification: _onScrollEnd,
                child: CustomScrollView(
                  controller: _scrollController,
                  slivers: [
                    SliverToBoxAdapter(
                      child: GroupHeaderBand(
                        key: _bandKey,
                        group: trip,
                        topInset: topInset,
                        header: (foreground) => GroupDetailHeader(
                          group: trip,
                          foreground: foreground,
                        ),
                      ),
                    ),
                    if (_welcomeFrom case final from?)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        sliver: SliverToBoxAdapter(
                          child: GroupWelcomeCard(
                            group: trip,
                            from: from,
                            onDismiss: _dismissWelcome,
                          ),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverToBoxAdapter(
                        child: PillSegmentedControl(
                          labels: sections,
                          selectedIndex: _section,
                          onChanged: _selectSection,
                          expand: true,
                          disabled: trip.expenses.isEmpty
                              ? const {1, 2}
                              : const {},
                        ),
                      ),
                    ),
                    SliverFadeTransition(
                      opacity: CurvedAnimation(
                        parent: _sectionFade,
                        curve: Curves.easeOutCubic,
                      ),
                      sliver: content,
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(height: _calculateBottomPadding()),
                    ),
                  ],
                ),
              ),
            ),
            // Top bar over the band: round buttons at rest, an opaque bar
            // with the group name once the title has scrolled away.
            ValueListenableBuilder<double>(
              valueListenable: _barFill,
              builder: (context, fill, _) => GroupDetailTopBar(
                title: trip.title,
                fill: fill,
                titleVisible: _collapsedTitleVisible,
                tint: barTint,
                foreground: barForeground,
                overPhoto: photo != null,
                onSearch: trip.expenses.isNotEmpty ? _openSearchPage : null,
                menuItems: [
                  if (!trip.archived)
                    GroupMenuItem(
                      trip.pinned
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      trip.pinned ? gloc.unpin : gloc.pin,
                      _handlePinToggle,
                    ),
                  // The map opens from its card in Statistics; synchronization
                  // is here for every group (a shared one shows its state as
                  // the circle in the line under its name).
                  GroupMenuItem(
                    Icons.sync_rounded,
                    gloc.sync_title,
                    _showSyncPage,
                  ),
                  // Share & export lives in the group's settings
                  // (rarely used, kept out of this menu).
                  GroupMenuItem(
                    Icons.settings_outlined,
                    gloc.settings,
                    _showSettingsPage,
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: _buildAnimatedFab(),
      ),
    );
  }
}

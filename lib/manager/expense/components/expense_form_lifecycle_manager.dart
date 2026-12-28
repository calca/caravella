import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'expense_form_config.dart';
import '../state/expense_form_controller.dart';
import '../state/expense_form_state.dart';
import '../coordination/form_scroll_coordinator.dart';
import '../coordination/route_settled.dart';
import '../location/location_service.dart';

/// Manages lifecycle events for ExpenseFormComponent
///
/// Handles initialization, updates, and cleanup of form-related resources.
class ExpenseFormLifecycleManager with WidgetsBindingObserver {
  final ExpenseFormConfig config;
  final void Function(ExpenseFormController) onControllerReady;

  ExpenseFormController? _controller;
  FormScrollCoordinator? _scrollCoordinator;
  List<ExpenseCategory> _categories = [];
  List<ExpenseParticipant> _participants = [];
  bool _autoLocationEnabled = false;
  ExpenseLocation? _autoRetrievedLocation;
  bool _isRetrievingLocation = false;
  bool _isInitialized = false;

  ExpenseFormLifecycleManager({
    required this.config,
    required this.onControllerReady,
  });

  List<ExpenseCategory> get categories => _categories;
  List<ExpenseParticipant> get participants => _participants;
  bool get isRetrievingLocation => _isRetrievingLocation;
  ExpenseLocation? get autoRetrievedLocation => _autoRetrievedLocation;
  FormScrollCoordinator? get scrollCoordinator => _scrollCoordinator;

  /// Initialize all components synchronously
  void initializeSync(BuildContext context) {
    if (_isInitialized) return;

    _autoLocationEnabled = config.autoLocationEnabled;
    _categories = List.from(config.categories);
    _participants = List.from(config.participants);

    // Initialize controller synchronously
    _controller = ExpenseFormController(
      initialState: _buildInitialState(),
      categories: _categories,
      defaultSplit: config.defaultSplit,
    );

    // Initialize scroll coordinator
    if (config.scrollController != null) {
      _scrollCoordinator = FormScrollCoordinator(
        scrollController: config.scrollController!,
        context: context,
      );
    }

    // Finish initialization to enable state updates
    _controller!.finishInitialization();

    // Register observers
    WidgetsBinding.instance.addObserver(this);

    _isInitialized = true;

    // Notify ready - controller is now fully initialized and ready to use
    onControllerReady(_controller!);

    // Run async initialization tasks in background without blocking UI
    _initializeAsync(context);
  }

  /// Run async initialization tasks in background
  Future<void> _initializeAsync(BuildContext context) async {
    // Handle newly added category
    if (config.newlyAddedCategory != null) {
      await _handleNewlyAddedCategory();
    }

    // Auto-retrieve location if enabled, once the sheet has slid in: the
    // place pill updating mid-slide made the opening jerky.
    if (_shouldAutoRetrieveLocation() && context.mounted) {
      await routeSettled(context);
      if (!context.mounted || !_shouldAutoRetrieveLocation()) return;
      await _retrieveAutoLocation(context);
    }
  }

  /// Handle widget updates
  void handleUpdate(ExpenseFormConfig oldConfig, ExpenseFormConfig newConfig) {
    // Update categories if changed
    if (oldConfig.categories != newConfig.categories) {
      _categories = List.from(newConfig.categories);
      // Controller will pick up new categories on next access
    }

    // Handle auto-location changes
    if (oldConfig.autoLocationEnabled != newConfig.autoLocationEnabled) {
      _autoLocationEnabled = newConfig.autoLocationEnabled;
    }
  }

  /// Update categories list
  void updateCategories(List<ExpenseCategory> categories) {
    _categories = categories;
    // Controller will pick up new categories on next access
  }

  /// Update participants list
  void updateParticipants(List<ExpenseParticipant> participants) {
    _participants = participants;
    // Controller will pick up new participants on next access
  }

  /// Cleanup resources
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _scrollCoordinator?.dispose();
    _scrollCoordinator = null;
    _isInitialized = false;
  }

  // Private helper methods

  ExpenseFormState _buildInitialState() {
    if (config.initialExpense != null) {
      return ExpenseFormState.fromExpense(
        config.initialExpense!,
        config.categories,
        recurring: config.recurring,
      );
    }
    return ExpenseFormState.initial(
      participants: config.participants,
      categories: config.categories,
      entryCurrency: config.startInSecondCurrency
          ? config.secondCurrency
          : null,
      defaultSplit: config.defaultSplit,
    );
  }

  bool _shouldAutoRetrieveLocation() {
    return _autoLocationEnabled &&
        config.isCreateMode &&
        _controller?.state.location == null;
  }

  Future<void> _retrieveAutoLocation(BuildContext context) async {
    if (!context.mounted) return;

    _setRetrieving(true);

    // Resolve the address too: the form's place pill shows the locality.
    final location = await LocationService.getCurrentLocation(
      context,
      resolveAddress: true,
      onStatusChanged: _setRetrieving,
    );

    // The user may have picked a place meanwhile: keep theirs.
    if (_isInitialized &&
        location != null &&
        _controller?.state.location == null) {
      _autoRetrievedLocation = location;
      _controller?.updateLocation(location, byUser: false);
    }

    _setRetrieving(false);
  }

  void _setRetrieving(bool retrieving) {
    _isRetrievingLocation = retrieving;
    if (_isInitialized) _controller?.setLocationRetrieving(retrieving);
  }

  Future<void> _handleNewlyAddedCategory() async {
    final categoryToSelect = _categories.firstWhere(
      (c) => c.id == config.newlyAddedCategory,
      orElse: () => _categories.isNotEmpty
          ? _categories.first
          : ExpenseCategory(id: '', name: '', createdAt: DateTime.now()),
    );

    if (categoryToSelect.id.isNotEmpty) {
      await Future.delayed(const Duration(milliseconds: 100));
      _controller?.updateCategory(categoryToSelect);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Handle app lifecycle changes if needed
  }
}

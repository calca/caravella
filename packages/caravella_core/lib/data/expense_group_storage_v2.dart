// Updated wrapper for ExpenseGroupStorage - removes print statements
import '../services/logging/logger_service.dart';
import '../services/storage/preferences_service.dart';
import '../model/expense_group.dart';
import '../model/settle_payment.dart';
import '../model/payout.dart';
import '../model/group_budget.dart';
import '../model/group_split.dart';
import '../model/recurring_expense.dart';
import '../model/expense_details.dart';
import '../model/expense_participant.dart';
import '../model/expense_category.dart';
import '../model/expense_author.dart';
import '../model/expense_location.dart';
import '../sync/device_identity.dart';
import '../sync/file_refs.dart';
import 'expense_group_repository.dart';
import 'expense_group_repository_factory.dart';
import 'sqlite_expense_group_repository.dart';

/// Backward-compatible wrapper for ExpenseGroupStorage
/// Maintains the same API while using the improved repository internally
class ExpenseGroupStorageV2 {
  static const String fileName = 'expense_group_storage.json';

  // Get repository instance from factory
  static IExpenseGroupRepository get _repository =>
      ExpenseGroupRepositoryFactory.getRepository();

  /// Snapshot of "who" is performing the current create/update, used to
  /// stamp [ExpenseDetails.createdBy]/[ExpenseDetails.updatedBy].
  ///
  /// `deviceId` is empty when [DeviceIdentity] hasn't been initialized yet
  /// (e.g. in tests), mirroring the same guard
  /// `SqliteGroupMapper.groupToMap` uses for the group-level `device_id`
  /// column.
  static ExpenseAuthor _currentAuthor() {
    final deviceInitialized = DeviceIdentity.isInitialized;
    return ExpenseAuthor(
      deviceId: deviceInitialized ? DeviceIdentity.instance.deviceId : '',
      deviceName: deviceInitialized ? DeviceIdentity.instance.deviceName : null,
      userName: PreferencesService.isInitialized
          ? PreferencesService.instance.user.getName()
          : null,
    );
  }

  /// The file another phone has that the placeholder [path] stands for
  /// (#813, see [FileRefs]), or null if [path] isn't one or isn't known.
  static Future<FileRef?> remoteFile(String path) async {
    final hash = FileRefs.hashOf(path);
    final repository = _repository;
    if (hash == null || repository is! SqliteExpenseGroupRepository) {
      return null;
    }
    return FileRefs.remote(await repository.database, hash);
  }

  /// Gets a trip by ID
  static Future<ExpenseGroup?> getTripById(String id) async {
    final result = await _repository.getGroupById(id);
    return result.unwrapOr(null);
  }

  /// Gets an expense by ID within a trip
  static Future<ExpenseDetails?> getExpenseById(
    String tripId,
    String expenseId,
  ) async {
    final result = await _repository.getExpenseById(tripId, expenseId);
    return result.unwrapOr(null);
  }

  /// Returns the currently pinned trip, if exists and not archived
  static Future<ExpenseGroup?> getPinnedTrip() async {
    final result = await _repository.getPinnedGroup();
    return result.unwrapOr(null);
  }

  /// Updates the pinned state of a group. If [pinned] is true, attempts to pin
  /// the group (unpinning others). If false, removes the pin from the group.
  /// This provides a single API that callers can use to toggle pin state.
  static Future<void> updateGroupPin(String groupId, bool pinned) async {
    if (pinned) {
      final result = await _repository.setPinnedGroup(groupId);
      if (result.isFailure) {
        LoggerService.warning(
          'Failed to pin group $groupId: ${result.error}',
          name: 'storage',
        );
      }
    } else {
      final result = await _repository.removePinnedGroup(groupId);
      if (result.isFailure) {
        LoggerService.warning(
          'Failed to remove pin from group $groupId: ${result.error}',
          name: 'storage',
        );
      }
    }
  }

  /// Updates the archived state of a group. If [archived] is true, archives
  /// the group (also unpins it). If false, unarchives the group.
  static Future<void> updateGroupArchive(String groupId, bool archived) async {
    if (archived) {
      final result = await _repository.archiveGroup(groupId);
      if (result.isFailure) {
        LoggerService.warning(
          'Failed to archive group $groupId: ${result.error}',
          name: 'storage',
        );
      }
    } else {
      final result = await _repository.unarchiveGroup(groupId);
      if (result.isFailure) {
        LoggerService.warning(
          'Failed to unarchive group $groupId: ${result.error}',
          name: 'storage',
        );
      }
    }
  }

  /// Names a place saved as bare coordinates: see
  /// [IExpenseGroupRepository.fillExpenseLocation] (not an edit, not synced).
  static Future<void> fillExpenseLocation(
    String groupId,
    String expenseId,
    ExpenseLocation location,
  ) async {
    final result = await _repository.fillExpenseLocation(
      groupId,
      expenseId,
      location,
    );
    if (result.isFailure) {
      LoggerService.warning(
        'Failed to fill in the place of expense $expenseId: ${result.error}',
        name: 'storage',
      );
    }
  }

  /// Returns all archived groups sorted by timestamp (newest first)
  static Future<List<ExpenseGroup>> getArchivedGroups() async {
    final result = await _repository.getArchivedGroups();
    return result.unwrapOr([]);
  }

  /// Returns all active (non-archived) groups sorted by timestamp (newest first)
  static Future<List<ExpenseGroup>> getActiveGroups() async {
    final result = await _repository.getActiveGroups();
    return result.unwrapOr([]);
  }

  /// Returns ALL groups (including archived) sorted by timestamp (newest first)
  /// Whether there is any group, active or archived, without reading them.
  static Future<bool> hasGroups() async {
    final result = await _repository.getGroupCount();
    return result.unwrapOr(0) > 0;
  }

  static Future<List<ExpenseGroup>> getAllGroups() async {
    final result = await _repository.getAllGroups();
    return result.unwrapOr([]);
  }

  /// Saves [payments] (Settle up) on the stored group [groupId], keeping the
  /// rest of it as stored. Returns false when it couldn't.
  static Future<bool> updateGroupPayments(
    String groupId,
    List<SettlePayment> payments,
  ) async {
    final current = await getTripById(groupId);
    if (current == null) return false;
    final result = await _repository.saveGroup(
      current.copyWith(payments: payments),
    );
    if (result.isFailure) {
      LoggerService.warning(
        'Failed to save the payments of group $groupId: ${result.error}',
        name: 'storage',
      );
      return false;
    }
    return true;
  }

  /// Saves how [participantId] gets paid (#876; empty: no ways) on the
  /// stored group [groupId], keeping the rest of it as stored. Returns false
  /// when it couldn't.
  static Future<bool> updateParticipantPayouts(
    String groupId,
    String participantId,
    List<Payout> payouts,
  ) async {
    final current = await getTripById(groupId);
    if (current == null) return false;
    final result = await _repository.saveGroup(
      current.copyWith(
        payouts: {...current.payouts, participantId: payouts}
          ..removeWhere((_, ways) => ways.isEmpty),
      ),
    );
    if (result.isFailure) {
      LoggerService.warning(
        'Failed to save the payouts of group $groupId: ${result.error}',
        name: 'storage',
      );
      return false;
    }
    return true;
  }

  /// Saves [budget] (null: no budget) on the stored group [groupId],
  /// keeping the rest of it as stored. Returns false when it couldn't.
  static Future<bool> updateGroupBudget(
    String groupId,
    GroupBudget? budget,
  ) async {
    final current = await getTripById(groupId);
    if (current == null) return false;
    final result = await _repository.saveGroup(
      current.copyWith(budget: budget),
    );
    if (result.isFailure) {
      LoggerService.warning(
        'Failed to save the budget of group $groupId: ${result.error}',
        name: 'storage',
      );
      return false;
    }
    return true;
  }

  /// Saves how new expenses start split (#878; null: equally) on the stored
  /// group [groupId], keeping the rest of it as stored. Returns false when
  /// it couldn't.
  static Future<bool> updateGroupDefaultSplit(
    String groupId,
    GroupSplit? split,
  ) async {
    final current = await getTripById(groupId);
    if (current == null) return false;
    final result = await _repository.saveGroup(
      current.copyWith(defaultSplit: split),
    );
    if (result.isFailure) {
      LoggerService.warning(
        'Failed to save the default split of group $groupId: ${result.error}',
        name: 'storage',
      );
      return false;
    }
    return true;
  }

  /// Updates only the metadata of a group preserving existing expenses
  static Future<void> updateGroupMetadata(ExpenseGroup updatedGroup) async {
    final result = await _repository.updateGroupMetadata(updatedGroup);
    if (result.isFailure) {
      LoggerService.warning(
        'Warning: Failed to update group metadata ${updatedGroup.id}: ${result.error}',
      );
    }
  }

  /// Gets access to the underlying repository for advanced operations
  static IExpenseGroupRepository get repository => _repository;

  /// Validates a group and returns true if valid
  static bool validateGroup(ExpenseGroup group) {
    final result = _repository.validateGroup(group);
    return result.isSuccess;
  }

  /// Checks data integrity and returns a list of issues found
  static Future<List<String>> checkDataIntegrity() async {
    final result = await _repository.checkDataIntegrity();
    return result.unwrapOr([]);
  }

  /// Adds the expenses that repeat (#602) due by now; returns how many per
  /// group, empty when there were none.
  static Future<Map<String, int>> addDueExpenses([DateTime? now]) async {
    final result = await _repository.addDueExpenses(now ?? DateTime.now());
    if (result.isFailure) {
      LoggerService.warning(
        'Failed to add the expenses that repeat: ${result.error}',
        name: 'storage',
      );
    }
    return result.unwrapOr(const {});
  }

  /// Stops the rule [ruleId] of [groupId]: the expenses it added stay.
  static Future<bool> stopRecurring(String groupId, String ruleId) async {
    final current = await getTripById(groupId);
    if (current == null) return false;
    final at = DateTime.now().millisecondsSinceEpoch;
    final result = await _repository.saveGroup(
      current.copyWith(
        recurring: [
          for (final r in current.recurring) r.id == ruleId ? r.stopped(at) : r,
        ],
      ),
    );
    if (result.isFailure) {
      LoggerService.warning(
        'Failed to stop an expense that repeats: ${result.error}',
        name: 'storage',
      );
    }
    return result.isSuccess;
  }

  /// Puts back the rules of [before] that archiving [before] stopped: Undo.
  static Future<void> restoreRecurring(ExpenseGroup before) async {
    final rules = {
      for (final r in before.activeRecurring)
        r.id: r.copyWith(changedAt: DateTime.now().millisecondsSinceEpoch),
    };
    if (rules.isEmpty) return;
    final current = await getTripById(before.id);
    if (current == null) return;
    final result = await _repository.saveGroup(
      current.copyWith(
        recurring: [for (final r in current.recurring) rules[r.id] ?? r],
      ),
    );
    if (result.isFailure) {
      LoggerService.warning(
        'Failed to put back the expenses that repeat: ${result.error}',
        name: 'storage',
      );
    }
  }

  /// The rules of [group] once [expense] is saved with [repeat] (#602).
  static List<RecurringExpense> _recurring(
    ExpenseGroup group,
    ExpenseDetails expense,
    RepeatEdit? repeat,
  ) => repeat == null
      ? group.recurring
      : RecurringExpense.applied(group, expense, repeat, now: DateTime.now());

  /// Adds a new expense to an existing expense group, repeating as [repeat]
  /// says (#602; null: it doesn't).
  static Future<void> addExpenseToGroup(
    String groupId,
    ExpenseDetails expense, {
    RepeatEdit? repeat,
  }) async {
    final groupResult = await _repository.getGroupById(groupId);
    if (groupResult.isFailure) {
      LoggerService.warning(
        'Warning: Failed to get group $groupId: ${groupResult.error}',
        name: 'storage',
      );
      return;
    }

    final group = groupResult.unwrapOr(null);
    if (group == null) {
      LoggerService.warning(
        'Warning: Group $groupId not found',
        name: 'storage',
      );
      return;
    }

    final author = _currentAuthor();
    final stampedExpense = expense.copyWith(
      createdBy: author,
      updatedBy: author,
    );
    final updatedExpenses = List<ExpenseDetails>.from(group.expenses)
      ..add(stampedExpense);
    final updatedGroup = group.copyWith(
      expenses: updatedExpenses,
      recurring: _recurring(group, stampedExpense, repeat),
    );

    final saveResult = await _repository.saveGroup(updatedGroup);
    if (saveResult.isFailure) {
      LoggerService.warning(
        'Warning: Failed to save group $groupId after adding expense: ${saveResult.error}',
      );
    }
  }

  /// Adds a whole ExpenseGroup to storage. If a group with the same id
  /// already exists it will be replaced; otherwise the group is appended.
  static Future<void> addExpenseGroup(ExpenseGroup group) async {
    final result = await _repository.addExpenseGroup(group);
    if (result.isFailure) {
      LoggerService.warning(
        'Warning: Failed to add group ${group.id}: ${result.error}',
        name: 'storage',
      );
    }
  }

  /// Returns true if the participant with [participantId] is referenced by any
  /// expense in the group identified by [groupId]. If [hintGroup] is provided
  /// it will be used as an optimization to avoid a repository read (useful for
  /// callers that already have the group loaded in memory).
  static Future<bool> isParticipantAssigned(
    String groupId,
    String participantId, [
    ExpenseGroup? hintGroup,
  ]) async {
    final group = hintGroup ?? (await getTripById(groupId));
    if (group == null) return false;
    return group.dependsOn(participantId);
  }

  /// Returns true if the category with [categoryId] is referenced by any
  /// expense in the group identified by [groupId]. Accepts an optional
  /// [hintGroup] to short-circuit a repository lookup.
  static Future<bool> isCategoryAssigned(
    String groupId,
    String categoryId, [
    ExpenseGroup? hintGroup,
  ]) async {
    final group = hintGroup ?? (await getTripById(groupId));
    if (group == null) return false;
    return group.usesCategory(categoryId);
  }

  /// Removes a participant from the group's participants list only if it's
  /// not referenced by any expense. Returns true if the participant was
  /// removed and persisted, false otherwise.
  static Future<bool> removeParticipantIfUnused(
    String groupId,
    String participantId, [
    ExpenseGroup? hintGroup,
  ]) async {
    final group = hintGroup ?? (await getTripById(groupId));
    if (group == null) return false;

    // If the participant is still referenced by any expense, do not remove.
    if (group.dependsOn(participantId)) return false;

    final updatedParticipants = group.participants
        .where((p) => p.id != participantId)
        .toList();
    final updatedGroup = group.copyWith(participants: updatedParticipants);

    final saveResult = await _repository.saveGroup(updatedGroup);
    if (saveResult.isFailure) {
      LoggerService.warning(
        'Warning: Failed to save group $groupId after removing participant: ${saveResult.error}',
      );
      return false;
    }
    return true;
  }

  /// Updates an existing expense in an expense group. [repeat] changes how
  /// it repeats (#602); null leaves that as it is.
  static Future<void> updateExpenseToGroup(
    String groupId,
    ExpenseDetails updatedExpense, {
    RepeatEdit? repeat,
  }) async {
    final groupResult = await _repository.getGroupById(groupId);
    if (groupResult.isFailure) {
      LoggerService.warning(
        'Warning: Failed to get group $groupId: ${groupResult.error}',
        name: 'storage',
      );
      return;
    }

    final group = groupResult.unwrapOr(null);
    if (group == null) {
      LoggerService.warning(
        'Warning: Group $groupId not found',
        name: 'storage',
      );
      return;
    }

    // Find the expense to update by its ID
    final expenseIndex = group.expenses.indexWhere(
      (expense) => expense.id == updatedExpense.id,
    );
    if (expenseIndex == -1) {
      LoggerService.warning(
        'Warning: Expense ${updatedExpense.id} not found in group $groupId',
      );
      return;
    }

    // Preserve the original creation attribution; only "last modified by"
    // is re-stamped on an edit.
    final oldExpense = group.expenses[expenseIndex];
    final stampedExpense = updatedExpense.copyWith(
      createdBy: oldExpense.createdBy,
      updatedBy: _currentAuthor(),
    );

    // Create updated expenses list with the modified expense
    final updatedExpenses = List<ExpenseDetails>.from(group.expenses);
    updatedExpenses[expenseIndex] = stampedExpense;

    final updatedGroup = group.copyWith(
      expenses: updatedExpenses,
      recurring: _recurring(group, stampedExpense, repeat),
    );

    final saveResult = await _repository.saveGroup(updatedGroup);
    if (saveResult.isFailure) {
      LoggerService.warning(
        'Warning: Failed to save group $groupId after updating expense: ${saveResult.error}',
      );
    }
  }

  /// Compare original and updated participant lists and propagate any renames
  /// into expenses in a single repository read/save. This centralizes the
  /// logic so callers do not have to loop and call [updateParticipantReferences]
  /// repeatedly (which would load/save the group multiple times).
  static Future<void> updateParticipantReferencesFromDiff(
    String groupId,
    List<ExpenseParticipant> originalParticipants,
    List<ExpenseParticipant> updatedParticipants,
  ) async {
    // Build a map of participant id -> updated participant for those whose
    // display data changed (name or other fields). If nothing changed, return
    // early.
    final Map<String, ExpenseParticipant> changed = {};
    for (final up in updatedParticipants) {
      final orig = originalParticipants.firstWhere(
        (o) => o.id == up.id,
        orElse: () => up,
      );
      if (orig.name != up.name) {
        changed[up.id] = up.copyWith();
      }
    }
    if (changed.isEmpty) return;

    final groupResult = await _repository.getGroupById(groupId);
    if (groupResult.isFailure) {
      LoggerService.warning(
        'Warning: Failed to get group $groupId: ${groupResult.error}',
        name: 'storage',
      );
      return;
    }
    final group = groupResult.unwrapOr(null);
    if (group == null) {
      LoggerService.warning(
        'Warning: Group $groupId not found',
        name: 'storage',
      );
      return;
    }

    final updatedExpenses = group.expenses.map((e) {
      final replacement = changed[e.paidBy.id];
      if (replacement != null) {
        return e.copyWith(paidBy: replacement.copyWith());
      }
      return e;
    }).toList();

    final updatedGroup = group.copyWith(expenses: updatedExpenses);
    final saveResult = await _repository.saveGroup(updatedGroup);
    if (saveResult.isFailure) {
      LoggerService.warning(
        'Warning: Failed to save group $groupId after updating participant references: ${saveResult.error}',
      );
    }
  }

  /// Compare original and updated category lists and propagate any renames
  /// into expenses in a single repository read/save. Mirrors
  /// [updateParticipantReferencesFromDiff] semantics for categories.
  static Future<void> updateCategoryReferencesFromDiff(
    String groupId,
    List<ExpenseCategory> originalCategories,
    List<ExpenseCategory> updatedCategories,
  ) async {
    final Map<String, ExpenseCategory> changed = {};
    for (final uc in updatedCategories) {
      final oc = originalCategories.firstWhere(
        (o) => o.id == uc.id,
        orElse: () => uc,
      );
      if (oc.name != uc.name) {
        changed[uc.id] = uc.copyWith();
      }
    }
    if (changed.isEmpty) return;

    final groupResult = await _repository.getGroupById(groupId);
    if (groupResult.isFailure) {
      LoggerService.warning(
        'Warning: Failed to get group $groupId: ${groupResult.error}',
        name: 'storage',
      );
      return;
    }
    final group = groupResult.unwrapOr(null);
    if (group == null) {
      LoggerService.warning(
        'Warning: Group $groupId not found',
        name: 'storage',
      );
      return;
    }

    final updatedExpenses = group.expenses.map((e) {
      final replacement = changed[e.category.id];
      if (replacement != null) {
        return e.copyWith(category: replacement.copyWith());
      }
      return e;
    }).toList();

    final updatedGroup = group.copyWith(expenses: updatedExpenses);
    final saveResult = await _repository.saveGroup(updatedGroup);
    if (saveResult.isFailure) {
      LoggerService.warning(
        'Warning: Failed to save group $groupId after updating category references: ${saveResult.error}',
      );
    }
  }

  /// Removes a category from the group's categories list only if it's
  /// not referenced by any expense. Returns true if the category was
  /// removed and persisted, false otherwise.
  static Future<bool> removeCategoryIfUnused(
    String groupId,
    String categoryId, [
    ExpenseGroup? hintGroup,
  ]) async {
    final group = hintGroup ?? (await getTripById(groupId));
    if (group == null) return false;

    if (group.usesCategory(categoryId)) return false;

    final updatedCategories = group.categories
        .where((c) => c.id != categoryId)
        .toList();
    final updatedGroup = group.copyWith(categories: updatedCategories);

    final saveResult = await _repository.saveGroup(updatedGroup);
    if (saveResult.isFailure) {
      LoggerService.warning(
        'Warning: Failed to save group $groupId after removing category: ${saveResult.error}',
      );
      return false;
    }
    return true;
  }

  /// Removes an expense from an expense group
  static Future<void> removeExpenseFromGroup(
    String groupId,
    String expenseId,
  ) async {
    final groupResult = await _repository.getGroupById(groupId);
    if (groupResult.isFailure) {
      LoggerService.warning(
        'Warning: Failed to get group $groupId: ${groupResult.error}',
      );
      return;
    }

    final group = groupResult.unwrapOr(null);
    if (group == null) {
      LoggerService.warning('Warning: Group $groupId not found');
      return;
    }

    final updatedExpenses = group.expenses
        .where((e) => e.id != expenseId)
        .toList();
    final updatedGroup = group.copyWith(expenses: updatedExpenses);

    final saveResult = await _repository.saveGroup(updatedGroup);
    if (saveResult.isFailure) {
      LoggerService.warning(
        'Warning: Failed to save group $groupId after removing expense: ${saveResult.error}',
      );
    }
  }

  /// Deletes a group by its id
  static Future<void> deleteGroup(String groupId) async {
    final result = await _repository.deleteGroup(groupId);
    if (result.isFailure) {
      LoggerService.warning(
        'Warning: Failed to delete group $groupId: ${result.error}',
      );
    }
  }

  /// Returns the most recent expenses from a group, sorted by date (newest first).
  ///
  /// This method provides an efficient way to get recent expenses without
  /// having to load and sort all expenses in the UI layer.
  ///
  /// Parameters:
  /// - [groupId]: The ID of the expense group
  /// - [limit]: Maximum number of recent expenses to return (default: 2)
  ///
  /// Returns an empty list if the group is not found or has no expenses.
  static Future<List<ExpenseDetails>> getRecentExpenses(
    String groupId, {
    int limit = 2,
  }) async {
    final result = await _repository.getRecentExpenses(groupId, limit: limit);
    return result.unwrapOr([]);
  }

  /// Calculates the total amount spent today for a specific group.
  /// Returns 0.0 if the group is not found or has no expenses today.
  static Future<double> getTodaySpending(String groupId) async {
    final result = await _repository.getTodaySpending(groupId);
    return result.unwrapOr(0.0);
  }

  /// Calculates the total amount of all expenses for a specific group.
  /// Returns 0.0 if the group is not found or has no expenses.
  static Future<double> getTotalExpenses(String groupId) async {
    final result = await _repository.getTotalExpenses(groupId);
    return result.unwrapOr(0.0);
  }

  /// Returns the total number of individual expense records across all groups.
  /// Returns 0 if there are no groups or expenses.
  static Future<int> getTotalExpenseCount() async {
    final result = await _repository.getTotalExpenseCount();
    return result.unwrapOr(0);
  }
}

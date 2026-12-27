import 'dart:io';
import 'dart:async';
import 'package:path_provider/path_provider.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:material_ui/material_ui.dart' show Brightness;
// ...existing code...
import 'data/currencies.dart';
import 'data/group_form_state.dart';
import 'group_edit_mode.dart';

/// Controller encapsulates business logic for the group form.
class GroupFormController {
  final GroupFormState state;
  final GroupEditMode mode;
  final ExpenseGroupNotifier? _notifier;

  GroupFormController(this.state, this.mode, [this._notifier]) {
    // No automatic auto-save: saving is performed explicitly (e.g. on back)
  }

  // Auto-save removed: saving performed explicitly (for example on back press)

  void load(ExpenseGroup? group) {
    if (mode == GroupEditMode.create) return; // nothing to load in create mode
    if (group == null) return;
    // controller no longer keeps a separate copy; state holds the original
    state.id = group.id;
    state.title = group.title;
    state.participants
      ..clear()
      ..addAll(group.participants.map((p) => p.copyWith()));
    state.categories
      ..clear()
      ..addAll(group.categories.map((c) => c.copyWith()));
    state.startDate = group.startDate;
    state.endDate = group.endDate;
    // The code when the group has it (2.6), else guessed from the symbol.
    state.currency = switch (group.currencyCode) {
      final code? =>
        kCurrencies.where((c) => c['code'] == code).firstOrNull ??
            _currencyFromGroup(group.currency),
      null => _currencyFromGroup(group.currency),
    };
    state.currencyChosen = false;
    state.secondCurrency = group.secondCurrency;
    state.imagePath = group.file;
    state.color = group.color;
    state.notificationEnabled = group.notificationEnabled;
    state.groupType = group.groupType;
    state.customTemplateIconCodePoint = null;
    state.customTemplateId = null;
    state.autoLocationEnabled = group.autoLocationEnabled;
    // Keep a snapshot in the state to avoid extra repository fetches
    state.setOriginalGroup(group.copyWith());
    state.refresh();
  }

  /// Initializes default categories for the current group type.
  /// Should be called once during wizard initialization in CREATE mode.
  void initializeDefaultCategories(List<String> defaultCategoryNames) {
    if (mode != GroupEditMode.create) return;
    if (state.groupType == null) return;
    if (state.categories.isNotEmpty) return; // Already initialized

    for (final categoryName in defaultCategoryNames) {
      state.addCategory(ExpenseCategory(name: categoryName));
    }
  }

  Map<String, String> _currencyFromGroup(String codeOrSymbol) {
    // Minimal mapping: if code length 3 treat as code.
    if (codeOrSymbol.length == 3 &&
        codeOrSymbol.toUpperCase() == codeOrSymbol) {
      return {
        'symbol': _symbolFor(codeOrSymbol),
        'code': codeOrSymbol,
        'name': codeOrSymbol,
      };
    }
    // Groups keep only the symbol: the most common currency with it ("\$"
    // is shared), rather than Euro for any symbol.
    for (final code in _preferredCodes) {
      final match = kCurrencies.where(
        (c) => c['code'] == code && c['symbol'] == codeOrSymbol,
      );
      if (match.isNotEmpty) return {...match.first, 'name': code};
    }
    for (final c in kCurrencies) {
      if (c['symbol'] == codeOrSymbol) return {...c, 'name': c['code']!};
    }
    return {'symbol': codeOrSymbol, 'code': 'EUR', 'name': 'Euro'};
  }

  static const _preferredCodes = ['EUR', 'USD', 'GBP', 'JPY', 'SEK', 'RUB'];

  String _symbolFor(String code) {
    switch (code) {
      case 'EUR':
        return '€';
      case 'USD':
        return '';
      default:
        return code;
    }
  }

  bool get hasChanges {
    if (mode == GroupEditMode.create) {
      // Participants and categories are left out on purpose: the creation
      // wizard pre-fills them (the user as first participant, the group
      // type's default categories) without any user input, so counting them
      // would flag a freshly opened, untouched wizard as modified.
      return state.title.trim().isNotEmpty ||
          state.startDate != null ||
          state.endDate != null ||
          state.imagePath != null ||
          state.color != null;
    }
    if (state.originalGroup == null) return false;
    final g = state.originalGroup!;
    if (g.title != state.title) return true;
    if (g.startDate != state.startDate || g.endDate != state.endDate) {
      return true;
    }
    if (g.participants.length != state.participants.length) return true;
    for (int i = 0; i < g.participants.length; i++) {
      if (g.participants[i].name != state.participants[i].name) return true;
    }
    if (g.categories.length != state.categories.length) return true;
    for (int i = 0; i < g.categories.length; i++) {
      if (g.categories[i].name != state.categories[i].name) return true;
    }
    if (g.currency != state.currency['code'] &&
        g.currency != state.currency['symbol']) {
      return true;
    }
    if (g.secondCurrency != state.secondCurrency) return true;
    if (g.file != state.imagePath) return true;
    if (g.color != state.color) return true;
    if (g.groupType != state.groupType) return true;
    if (g.autoLocationEnabled != state.autoLocationEnabled) return true;
    if (g.notificationEnabled != state.notificationEnabled) return true;
    return false;
  }

  Future<ExpenseGroup> save() async {
    state.setSaving(true);
    try {
      // If we're in edit mode but the controller was not initialized via
      // load(...), attempt to fetch the original group from storage so
      // subsequent diff-based updates have the correct baseline.
      // If missing the baseline in state, fall back to repository fetch
      if (mode == GroupEditMode.edit &&
          state.originalGroup == null &&
          state.id != null) {
        try {
          final fetched = await ExpenseGroupStorageV2.getTripById(state.id!);
          if (fetched != null) {
            state.setOriginalGroup(fetched.copyWith());
          } else {
            LoggerService.warning(
              'GroupFormController.save: original group not found for id ${state.id}',
              name: 'manager.group',
            );
          }
        } catch (e, st) {
          LoggerService.error(
            'GroupFormController.save: failed to fetch original group',
            name: 'manager.group',
            error: e,
            stackTrace: st,
          );
        }
      }

      final now = DateTime.now();
      final group = (state.originalGroup ?? ExpenseGroup.empty()).copyWith(
        id: state.id,
        title: state.title.trim(),
        // Preserve existing participant IDs when editing: state.participants
        // already contains ExpenseParticipant instances (loaded via copyWith),
        // so reuse their ids by copying them instead of creating brand new ones.
        participants: state.participants.map((e) => e.copyWith()).toList(),
        // Same for categories: preserve ids to keep referential integrity
        categories: state.categories.map((e) => e.copyWith()).toList(),
        startDate: state.startDate,
        endDate: state.endDate,
        currency: state.currency['symbol'] ?? state.currency['code'] ?? 'EUR',
        // The code too (2.6): for a new group, or a currency chosen here; an
        // older group keeps none rather than a guess.
        currencyCode:
            mode == GroupEditMode.create ||
                state.currencyChosen ||
                state.originalGroup?.currencyCode != null
            ? state.currency['code']
            : null,
        secondCurrency: state.secondCurrency,
        file: state.imagePath,
        // A new group with no background chosen gets its type's color.
        color:
            state.color ??
            (mode == GroupEditMode.create && state.imagePath == null
                ? ExpenseGroupColorPalette.defaultIndexFor(state.groupType)
                : null),
        notificationEnabled: state.notificationEnabled,
        groupType: state.groupType,
        autoLocationEnabled: state.autoLocationEnabled,
        timestamp: state.originalGroup?.timestamp ?? now,
      );

      if (mode == GroupEditMode.edit) {
        await ExpenseGroupStorageV2.updateGroupMetadata(group);

        // After updating group metadata, propagate any participant or
        // category renames into the persisted expenses so embedded
        // references show the updated names. Compare with the original
        // loaded group to detect renames.
        if (state.originalGroup != null) {
          final orig = state.originalGroup!;

          // Build lists containing only the participants that were renamed
          // (same id, different display fields). New participants (no
          // matching id in orig) are ignored because they cannot be
          // referenced by existing expenses.
          final List<ExpenseParticipant> changedOrigParticipants = [];
          final List<ExpenseParticipant> changedUpdatedParticipants = [];
          for (final p in state.participants) {
            final idx = orig.participants.indexWhere((op) => op.id == p.id);
            if (idx == -1) continue;
            final origP = orig.participants[idx];
            if (origP.name != p.name) {
              changedOrigParticipants.add(origP);
              changedUpdatedParticipants.add(p.copyWith());
            }
          }
          if (changedOrigParticipants.isNotEmpty) {
            await ExpenseGroupStorageV2.updateParticipantReferencesFromDiff(
              group.id,
              changedOrigParticipants,
              changedUpdatedParticipants,
            );
          }

          // Same for categories
          final List<ExpenseCategory> changedOrigCategories = [];
          final List<ExpenseCategory> changedUpdatedCategories = [];
          for (final c in state.categories) {
            final idx = orig.categories.indexWhere((oc) => oc.id == c.id);
            if (idx == -1) continue;
            final origC = orig.categories[idx];
            if (origC.name != c.name) {
              changedOrigCategories.add(origC);
              changedUpdatedCategories.add(c.copyWith());
            }
          }
          if (changedOrigCategories.isNotEmpty) {
            await ExpenseGroupStorageV2.updateCategoryReferencesFromDiff(
              group.id,
              changedOrigCategories,
              changedUpdatedCategories,
            );
          }
        }
      } else {
        await ExpenseGroupStorageV2.addExpenseGroup(group);
      }

      // Notify listeners globally
      _notifier?.notifyGroupUpdated(group.id);

      // store snapshot in state (single source of truth for original)
      state.setOriginalGroup(group.copyWith());
      return group;
    } finally {
      state.setSaving(false);
    }
  }

  Future<void> deleteGroup() async {
    if (mode == GroupEditMode.create || state.originalGroup == null) return;
    // Use the repository delete API which handles loading/saving atomically
    await ExpenseGroupStorageV2.deleteGroup(state.originalGroup!.id);
    // Notify so the UI updates across the app
    _notifier?.notifyGroupDeleted(state.originalGroup!.id);
  }

  /// Attempt to remove a participant from the current group if it's unused.
  /// Returns true if removal succeeded and the state was updated.
  Future<bool> removeParticipantIfUnused(int index) async {
    if (index < 0 || index >= state.participants.length) return false;
    final participant = state.participants[index];
    // If no original (create mode), we can remove locally.
    if (state.originalGroup == null) {
      state.removeParticipant(index);
      return true;
    }

    final removed = await ExpenseGroupStorageV2.removeParticipantIfUnused(
      state.originalGroup!.id,
      participant.id,
      state.originalGroup!,
    );
    if (removed) {
      state.removeParticipant(index);
    }
    return removed;
  }

  /// Attempt to remove a category from the current group if it's unused.
  /// Returns true if removal succeeded and the state was updated.
  Future<bool> removeCategoryIfUnused(int index) async {
    if (index < 0 || index >= state.categories.length) return false;
    final category = state.categories[index];
    if (state.originalGroup == null) {
      state.removeCategory(index);
      return true;
    }

    final removed = await ExpenseGroupStorageV2.removeCategoryIfUnused(
      state.originalGroup!.id,
      category.id,
      state.originalGroup!,
    );
    if (removed) {
      state.removeCategory(index);
    }
    return removed;
  }

  Future<String?> persistPickedImage(File file) async {
    try {
      state.setLoading(true);
      final dir = await getApplicationDocumentsDirectory();
      final name = 'group_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final target = File('${dir.path}/$name');
      await PhotoMetadata.copy(file, target.path);
      // The card's tone under this photo, measured now and kept, so every
      // card shows it from the first frame.
      await PhotoTone.load(target.path, Brightness.dark);
      state.setImage(target.path);
      return target.path;
    } catch (e, st) {
      LoggerService.error(
        'persistPickedImage error',
        name: 'manager.group',
        error: e,
        stackTrace: st,
      );
      return null;
    } finally {
      state.setLoading(false);
    }
  }

  /// Remove currently selected background (image and/or color) from disk and clear state.
  /// Safe to call even if no background is set.
  Future<void> removeImage() async {
    final path = state.imagePath;
    if (path != null) {
      try {
        final f = File(path);
        if (await f.exists()) {
          await f.delete();
        }
      } catch (e, st) {
        LoggerService.error(
          'removeImage error',
          name: 'manager.group',
          error: e,
          stackTrace: st,
        );
      }
    }
    // Clear both background image and color completely by directly setting the fields
    // to avoid any interdependency logic in the setters
    state.imagePath = null;
    state.color = null;
    state.refresh();
  }

  /// Sets the group type and manages default categories based on edit mode.
  ///
  /// In CREATE mode:
  /// - Removes categories from the previous type (if any)
  /// - Adds categories for the new type
  ///
  /// In EDIT mode:
  /// - Only updates the type, categories are never modified
  ///
  /// [defaultCategoryNames] should be the localized category names to populate.
  /// [previousTypeCategoryNames] are the localized names from the previous type to remove.
  void setGroupType(
    ExpenseGroupType? type, {
    bool autoPopulateCategories = true,
    List<String>? defaultCategoryNames,
    List<String>? previousTypeCategoryNames,
  }) {
    state.setGroupType(type);

    // In edit mode, never modify categories
    if (mode == GroupEditMode.edit) return;

    // In create mode, manage category replacement
    if (autoPopulateCategories && type != null) {
      if (defaultCategoryNames == null) {
        throw ArgumentError(
          'defaultCategoryNames is required when autoPopulateCategories is true',
        );
      }

      // Remove categories from previous type
      if (previousTypeCategoryNames != null) {
        state.categories.removeWhere(
          (category) => previousTypeCategoryNames.contains(category.name),
        );
      }

      // Add new categories if not already present
      for (final categoryName in defaultCategoryNames) {
        if (!state.categories.any((c) => c.name == categoryName)) {
          state.addCategory(ExpenseCategory(name: categoryName));
        }
      }

      state.refresh();
    }
  }

  /// Applies a custom group template in CREATE mode.
  ///
  /// This keeps enum-based built-in behavior intact while allowing users to
  /// prefill categories from a custom template.
  void applyCustomTemplate({
    required String templateId,
    required int iconCodePoint,
    required List<String> templateCategoryNames,
    List<String>? previousTypeCategoryNames,
  }) {
    state.setCustomTemplateSelection(
      templateId: templateId,
      iconCodePoint: iconCodePoint,
    );

    if (mode == GroupEditMode.edit) return;

    if (previousTypeCategoryNames != null) {
      state.categories.removeWhere(
        (category) => previousTypeCategoryNames.contains(category.name),
      );
    }

    state.categories.removeWhere(
      (category) => templateCategoryNames.contains(category.name),
    );

    for (final categoryName in templateCategoryNames) {
      if (!state.categories.any((category) => category.name == categoryName)) {
        state.addCategory(ExpenseCategory(name: categoryName));
      }
    }

    state.refresh();
  }

  void dispose() {
    // Nothing to dispose related to auto-save; keep method for symmetry.
  }
}

import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:sqflite/sqflite.dart';

import 'package:caravella_core/data/sqlite_expense_group_repository.dart';
import 'package:caravella_core/data/sqlite_group_mapper.dart';
import 'package:caravella_core/data/sqlite_group_writer.dart';
import 'package:caravella_core/data/sqlite_tables.dart';
import 'package:caravella_core/model/expense_details.dart';
import 'package:caravella_core/model/expense_group.dart';
import 'package:caravella_core/model/recurring_expense.dart';
import 'package:caravella_core/model/second_currency.dart';
import 'package:caravella_core/services/logging/logger_service.dart';
import 'package:caravella_core/sync/delta_builder.dart';
import 'package:caravella_core/sync/file_refs.dart';
import 'package:caravella_core/sync/models/sync_problem.dart';
import 'package:caravella_core/sync/models/sync_result.dart';
import 'package:caravella_core/sync/sync_dao.dart';
import 'package:caravella_core/sync/utils/sync_clock.dart';

/// Applies incoming sync deltas.
///
/// A group from a 2.5 device carries each expense's last-change time, its
/// deleted expenses and the time of its own fields (`_sync.expenses`,
/// `_sync.deleted_expenses`, `_sync.meta_updated_at`, see [DeltaBuilder]);
/// when this device has the group too, the two are **merged** (#728):
/// * each expense: the newer of the two copies; one only one side has is
///   kept, unless the other side deleted it later than its last change;
/// * the group's own fields (name, dates, people, budget, payments…): from
///   the side that changed them last, plus anyone an expense refers to;
/// * deleted expenses: both sides', remembered to pass on.
/// Nothing is written when the merge changes nothing here.
///
/// Otherwise — a new group, a group deleted here, or a group from an older
/// app — it is **Last Writer Wins** on the group's `updated_at`:
/// * If the group does not exist locally → upsert it.
/// * If the remote timestamp is more recent → overwrite local data.
/// * Otherwise → skip (local copy is newer or identical).
///
/// Soft-deleted groups follow the same LWW logic.
///
/// Either way, files stay this phone's (#813, phase 0): a group arrives
/// with the sender's paths to its photo and attachments, which don't exist
/// here. Since 2.6 it also says what each file is (`_files`): this phone
/// uses its own copy of the same content, or a placeholder for a file the
/// sender has ([_withFiles]); a working file here isn't replaced by one
/// that isn't ([_keepOwnFiles]). Files themselves don't travel yet.
///
/// The entire operation runs inside a single database transaction.
class ConflictResolver {
  static const _tag = 'sync.conflict';

  final SyncDao _syncDao;

  /// Whether a file is on this phone (tests swap it).
  final bool Function(String path) _fileExists;

  /// Creates a [ConflictResolver] backed by the given [syncDao].
  const ConflictResolver({
    required SyncDao syncDao,
    @visibleForTesting bool Function(String path) fileExists = _onDisk,
  }) : _syncDao = syncDao,
       _fileExists = fileExists;

  static bool _onDisk(String path) => File(path).existsSync();

  /// Processes an incoming [delta] received over [channel] and returns a
  /// [SyncResult] with counters of applied / skipped / errored groups.
  ///
  /// The entire merge runs inside a single database transaction for atomicity.
  ///
  /// [checkGrants] false skips the per-group grant check: only for Google
  /// Drive, where every snapshot comes from the user's own devices (the
  /// same Google account), with all their groups.
  Future<SyncResult> applyDelta(
    Database db,
    Map<String, dynamic> delta,
    String channel, {
    bool checkGrants = true,
  }) async {
    final parsed = DeltaBuilder.parseDelta(delta);

    final peerId = parsed['device_id'] as String;
    // Deltas older than schema 2 don't know `payments`, `budget`,
    // `secondCurrency` or an expense's `original`: keep ours.
    final keepLocalPayments = (parsed['schema'] as int? ?? 1) < 2;
    // An app before 2.8 doesn't know unequal parts nor several payers
    // (#878, #879), and one older than schema 3 (2.5) not even who an
    // expense is split among (#733): keep ours.
    final knowsParts = parsed[DeltaBuilder.knowsSplitsKey] == true;
    final keepLocalSplits = !knowsParts && (parsed['schema'] as int? ?? 1) < 3;
    final peerName = parsed['device_name'] as String? ?? 'Unknown';
    final remoteGroups = (parsed['groups'] as List)
        .cast<Map<String, dynamic>>();
    final deletedGroups = (parsed['deleted_groups'] as List)
        .cast<Map<String, dynamic>>();

    int applied = 0;
    int skipped = 0;
    int errors = 0;
    final touchedGroupIds = <String>{};
    final newGroupIds = <String>{};
    final archivedGroupIds = <String>{};
    final unsharedGroupIds = <String>{};
    final problems = <SyncProblem>[];
    // One per error: what went wrong and with which group, for the user.
    void problem(SyncProblemReason reason, [String? groupId]) {
      errors++;
      problems.add(
        SyncProblem(
          reason: reason,
          channel: channel,
          peerId: peerId,
          peerName: parsed['device_name'] as String?,
          groupId: groupId,
          at: DateTime.fromMillisecondsSinceEpoch(
            SyncClock.nowMs(),
            isUtc: true,
          ),
        ),
      );
    }

    LoggerService.info(
      'Applying delta from peer=$peerId ($peerName): '
      '${remoteGroups.length} groups, ${deletedGroups.length} deletions',
      name: _tag,
    );

    await db.transaction((txn) async {
      // ------------------------------------------------------------------
      // 0. Groups the peer took off this device (2.6): stop sharing them
      //    with it too. The copy here stays.
      // ------------------------------------------------------------------
      if (checkGrants && parsed['revoked_groups'] is List) {
        for (final id
            in (parsed['revoked_groups'] as List).whereType<String>()) {
          final removed = await txn.delete(
            SqliteExpenseGroupRepository.tablePairedDeviceGroups,
            where: 'device_id = ? AND group_id = ?',
            whereArgs: [peerId, id],
          );
          if (removed > 0) {
            LoggerService.info(
              'Peer=$peerId stopped sharing group $id with this device',
              name: _tag,
            );
            unsharedGroupIds.add(id);
          }
        }
        // The last device that shared it: local again (#895).
        await SyncDao.unshareIfNoDevice(txn, unsharedGroupIds);
      }

      // ------------------------------------------------------------------
      // 1. Upsert / merge groups
      // ------------------------------------------------------------------
      for (final remoteJson in remoteGroups) {
        String? groupId;
        try {
          final syncMeta =
              remoteJson['_sync'] as Map<String, dynamic>? ?? const {};
          final remoteUpdatedAt = syncMeta['updated_at'] as int? ?? 0;
          final remoteSyncVersion = syncMeta['sync_version'] as int? ?? 0;

          groupId = remoteJson['id'] as String?;
          if (groupId == null) {
            LoggerService.warning('Skipping group with null ID', name: _tag);
            problem(SyncProblemReason.unreadable);
            continue;
          }

          // Defense in depth: independently verify *this* device granted
          // the peer access to this group, rather than trusting that the
          // sender only ever includes groups it was granted — a buggy or
          // compromised peer could otherwise push arbitrary groups.
          if (checkGrants && !await _isGrantedInTxn(txn, peerId, groupId)) {
            // Taken off the peer here: it doesn't know yet (or runs an app
            // before 2.6). Not a problem to fix.
            if (await _isRevokedInTxn(txn, peerId, groupId)) {
              skipped++;
              continue;
            }
            LoggerService.warning(
              'Rejecting group $groupId from peer=$peerId — not granted',
              name: _tag,
            );
            problem(SyncProblemReason.notShared, groupId);
            continue;
          }

          touchedGroupIds.add(groupId);

          // Check if we already have this group locally
          final localRows = await txn.query(
            SqliteExpenseGroupRepository.tableGroups,
            columns: [
              'id',
              'updated_at',
              'meta_updated_at',
              'deleted',
              'device_id',
              'sync_version',
              'payments',
              'budget_amount',
              'budget_period',
              'second_currency',
              'archived',
              'pinned',
              'notification_enabled',
              'auto_location_enabled',
            ],
            where: 'id = ?',
            whereArgs: [groupId],
          );

          final remoteStamps = _times(syncMeta['expenses']);
          final remoteTombstones =
              _times(syncMeta['deleted_expenses']) ?? const <String, int>{};
          final remoteMetaAt =
              syncMeta['meta_updated_at'] as int? ?? remoteUpdatedAt;

          // Both have it and the sender knows expense times: merge.
          if (remoteStamps != null &&
              localRows.isNotEmpty &&
              localRows.first['deleted'] == 0) {
            final changed = await _mergeGroup(
              txn,
              local: localRows.first,
              remoteJson: remoteJson,
              remoteStamps: remoteStamps,
              remoteTombstones: remoteTombstones,
              remoteMetaAt: remoteMetaAt,
              remoteSyncVersion: remoteSyncVersion,
              peerId: peerId,
              keepLocalSplits: keepLocalSplits,
              keepLocalParts: !knowsParts,
            );
            changed ? applied++ : skipped++;
            if (changed) {
              await _noteArchived(txn, localRows.first, archivedGroupIds);
            }
            continue;
          }

          if (localRows.isNotEmpty) {
            final localUpdatedAt = localRows.first['updated_at'] as int? ?? 0;

            if (remoteUpdatedAt <= localUpdatedAt) {
              LoggerService.debug(
                'Skipping group $groupId — local is newer or equal '
                '(local=$localUpdatedAt, remote=$remoteUpdatedAt)',
                name: _tag,
              );
              skipped++;
              continue;
            }
          }

          // Parse the full ExpenseGroup from the remote JSON, with this
          // phone's own switches.
          var group = _keepOwnSwitches(
            await _withFiles(
              txn,
              ExpenseGroup.fromJson(remoteJson),
              remoteJson['_files'],
            ),
            localRows.isEmpty ? null : localRows.first,
          );
          if (localRows.isNotEmpty) {
            final mine = await const SqliteGroupMapper().loadGroupById(
              txn,
              groupId,
            );
            if (mine != null) group = _keepOwnFiles(group, mine);
            if (mine != null && !knowsParts) {
              group = _keepSplits(
                group,
                mine,
                who: keepLocalSplits,
              ).copyWith(defaultSplit: mine.defaultSplit);
            }
            if (mine != null) group = _keepCurrencyCode(group, mine);
            if (mine != null) group = _keepPayouts(group, mine, remoteJson);
            // One by one, whichever group is newer; an app before 2.8 has
            // none and removes none (#602).
            if (mine != null) {
              group = group.copyWith(
                recurring: RecurringExpense.merged(
                  mine.recurring,
                  group.recurring,
                ),
              );
            }
          }

          // A peer on 2.4 doesn't know payments, budgets or second
          // currencies and sends the group without them: keep the ones this
          // device has (payments for people still in it; an expense's
          // original amount while the peer left its amount as it was).
          if (keepLocalPayments && localRows.isNotEmpty) {
            final ids = {for (final p in group.participants) p.id};
            final localExpenses = {
              for (final row in await txn.query(
                SqliteExpenseGroupRepository.tableExpenses,
                columns: ['id', 'amount', 'original'],
                where: 'group_id = ? AND original IS NOT NULL',
                whereArgs: [groupId],
              ))
                row['id'] as String: row,
            };
            group = group.copyWith(
              expenses: [
                for (final e in group.expenses)
                  switch (localExpenses[e.id]) {
                    final row? when row['amount'] == e.amount => e.copyWith(
                      original: SqliteGroupMapper.jsonColumn(
                        row['original'],
                        OriginalAmount.fromJson,
                      ),
                    ),
                    _ => e,
                  },
              ],
              secondCurrency: SqliteGroupMapper.jsonColumn(
                localRows.first['second_currency'],
                SecondCurrency.fromJson,
              ),
              payments: [
                for (final p in SqliteGroupMapper.paymentsFromColumn(
                  localRows.first['payments'],
                ))
                  if (ids.contains(p.fromId) && ids.contains(p.toId)) p,
              ],
              budget: SqliteGroupMapper.budgetFromColumns(localRows.first),
            );
          }

          // Save via the repository's transaction-aware pattern with sync
          // metadata set in the same insert (avoids temporal inconsistency).
          await _saveGroupInTransaction(
            txn,
            group,
            deviceId: peerId,
            updatedAt: remoteUpdatedAt,
            syncVersion: remoteSyncVersion,
            metaUpdatedAt: remoteMetaAt,
            expenseStamps: remoteStamps ?? const {},
          );
          if (remoteStamps != null) {
            await _replaceTombstones(txn, groupId, remoteTombstones);
          }

          applied++;
          if (localRows.isEmpty) newGroupIds.add(groupId);
          if (localRows.isNotEmpty &&
              localRows.first['archived'] == 0 &&
              group.archived) {
            archivedGroupIds.add(groupId);
          }
        } catch (e, st) {
          LoggerService.error(
            'Error applying remote group',
            name: _tag,
            error: e,
            stackTrace: st,
          );
          problem(SyncProblemReason.unreadable, groupId);
        }
      }

      // ------------------------------------------------------------------
      // 2. Handle deleted groups
      // ------------------------------------------------------------------
      for (final entry in deletedGroups) {
        String? groupId;
        try {
          groupId = entry['id'] as String?;
          final remoteUpdatedAt = entry['updated_at'] as int? ?? 0;

          if (groupId == null) {
            problem(SyncProblemReason.unreadable);
            continue;
          }

          if (checkGrants && !await _isGrantedInTxn(txn, peerId, groupId)) {
            if (await _isRevokedInTxn(txn, peerId, groupId)) {
              skipped++;
              continue;
            }
            LoggerService.warning(
              'Rejecting deletion of $groupId from peer=$peerId — not granted',
              name: _tag,
            );
            problem(SyncProblemReason.notShared, groupId);
            continue;
          }

          touchedGroupIds.add(groupId);

          final localRows = await txn.query(
            SqliteExpenseGroupRepository.tableGroups,
            columns: ['id', 'updated_at', 'deleted'],
            where: 'id = ?',
            whereArgs: [groupId],
          );

          if (localRows.isEmpty) {
            // Never had this group — nothing to delete.
            skipped++;
            continue;
          }

          final localUpdatedAt = localRows.first['updated_at'] as int? ?? 0;

          if (remoteUpdatedAt <= localUpdatedAt) {
            skipped++;
            continue;
          }

          await txn.update(
            SqliteExpenseGroupRepository.tableGroups,
            {'deleted': 1, 'updated_at': remoteUpdatedAt},
            where: 'id = ?',
            whereArgs: [groupId],
          );
          applied++;
        } catch (e, st) {
          LoggerService.error(
            'Error applying remote deletion',
            name: _tag,
            error: e,
            stackTrace: st,
          );
          problem(SyncProblemReason.unreadable, groupId);
        }
      }
    });

    // ------------------------------------------------------------------
    // 3. Record sync log & device meta
    // ------------------------------------------------------------------
    await _syncDao.insertSyncLog(
      peerId: peerId,
      channel: channel,
      deltaSent: 0,
      deltaRecv: applied,
    );

    await _syncDao.upsertDeviceMeta(
      deviceId: peerId,
      deviceName: peerName,
      lastSeen: SyncClock.nowMs(),
    );

    // What each side read (2.6 rc): this delta, unless a group couldn't be
    // read here — then the peer sends it again; and how far the peer read
    // this phone's (its `acked`), where the next delta to it starts.
    if (!problems.any((p) => p.reason == SyncProblemReason.unreadable)) {
      await _syncDao.noteReceived(
        peerId,
        parsed['timestamp'] as int,
        reads: parsed['reads'] is int ? parsed['reads'] as int : null,
      );
    }
    if (parsed['acked'] is int) {
      await _syncDao.noteAcked(peerId, parsed['acked'] as int);
    }

    final result = SyncResult(
      applied: applied,
      skipped: skipped,
      errors: errors,
      channel: channel,
      peerId: peerId,
      syncedAt: DateTime.fromMillisecondsSinceEpoch(
        SyncClock.nowMs(),
        isUtc: true,
      ),
      groupIds: touchedGroupIds,
      newGroupIds: newGroupIds,
      archivedGroupIds: archivedGroupIds,
      unsharedGroupIds: unsharedGroupIds,
      peerName: parsed['device_name'] as String?,
      problems: problems,
    );

    LoggerService.info('Delta applied: $result', name: _tag);

    return result;
  }

  // -------------------------------------------------------------------------
  // Internal helpers
  // -------------------------------------------------------------------------

  /// Whether [peerId] has been granted access to [groupId], queried through
  /// the given [txn] rather than [_syncDao]'s own `Database` reference —
  /// querying the outer `Database` from inside an active `db.transaction()`
  /// callback on the same connection can deadlock, so every read/write in
  /// here must go through [txn] (mirrors [_saveGroupInTransaction]).
  Future<bool> _isGrantedInTxn(
    Transaction txn,
    String peerId,
    String groupId,
  ) async {
    final rows = await txn.query(
      SqliteExpenseGroupRepository.tablePairedDeviceGroups,
      columns: ['device_id'],
      where: 'device_id = ? AND group_id = ?',
      whereArgs: [peerId, groupId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Whether this device took [groupId] off [peerId] (see
  /// [SyncDao.revokeGroupAccess]).
  Future<bool> _isRevokedInTxn(
    Transaction txn,
    String peerId,
    String groupId,
  ) async {
    final rows = await txn.query(
      kTableRevokedGroupGrants,
      columns: ['device_id'],
      where: 'device_id = ? AND group_id = ?',
      whereArgs: [peerId, groupId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Saves a full [ExpenseGroup] inside an existing [txn].
  ///
  /// Sync metadata ([deviceId], [updatedAt], [syncVersion],
  /// [metaUpdatedAt]) is set in the same write to avoid a temporal window
  /// with stale values. Expenses get their time from [expenseStamps], else
  /// [updatedAt].
  Future<void> _saveGroupInTransaction(
    Transaction txn,
    ExpenseGroup group, {
    required String deviceId,
    required int updatedAt,
    required int syncVersion,
    int? metaUpdatedAt,
    Map<String, int> expenseStamps = const {},
  }) async {
    // The rows that changed only; an expense the remote copy doesn't have is
    // removed without a tombstone: it is not this device's deletion.
    await SqliteGroupWriter.write(
      txn,
      group,
      _groupRow(
        group,
        deviceId: deviceId,
        updatedAt: updatedAt,
        syncVersion: syncVersion,
        metaUpdatedAt: metaUpdatedAt ?? updatedAt,
      ),
      changedAt: updatedAt,
      expenseStamps: expenseStamps,
      recordDeletions: false,
    );
  }

  /// [theirs] with [mine]'s currency code when it has none for the same
  /// currency: a peer before 2.6 doesn't know codes and sends the group
  /// with the symbol alone.
  static ExpenseGroup _keepCurrencyCode(
    ExpenseGroup theirs,
    ExpenseGroup mine,
  ) =>
      theirs.currencyCode == null &&
          mine.currencyCode != null &&
          theirs.currency == mine.currency
      ? theirs.copyWith(currencyCode: mine.currencyCode)
      : theirs;

  /// [theirs] with how each person gets paid as [mine] has it, when the
  /// peer's group has no `payouts` key: an app before 2.7 (#876) doesn't
  /// know them and sends the group without them. A 2.7 peer always sends
  /// the key, so one who removed them all sends it empty and that counts.
  static ExpenseGroup _keepPayouts(
    ExpenseGroup theirs,
    ExpenseGroup mine,
    Map<String, dynamic> theirJson,
  ) => theirJson.containsKey('payouts') || mine.payouts.isEmpty
      ? theirs
      : theirs.copyWith(payouts: mine.payouts);

  /// [theirs] with how each expense is split and who paid it as [mine] has
  /// it, where the peer's app doesn't know: the unequal parts and several
  /// payers before 2.8 (#878, #879), and with [who] also who it is split
  /// among, before 2.6 (#733). If the peer picked another payer, that one
  /// stands. Expenses it leaves alone stay the same objects.
  static ExpenseGroup _keepSplits(
    ExpenseGroup theirs,
    ExpenseGroup mine, {
    required bool who,
  }) {
    final ours = {
      for (final e in mine.expenses)
        if (e.split != null ||
            e.payers != null ||
            (who && e.sharedWith != null))
          e.id: e,
    };
    if (ours.isEmpty) return theirs;
    ExpenseDetails keep(ExpenseDetails their, ExpenseDetails our) {
      final split = their.split == null && our.split != null;
      final sharedWith =
          who && their.sharedWith == null && our.sharedWith != null;
      final payers =
          their.payers == null &&
          our.payers != null &&
          their.paidBy.id == our.paidBy.id;
      if (!split && !sharedWith && !payers) return their;
      return their.copyWith(
        split: split ? our.split : their.split,
        sharedWith: sharedWith ? our.sharedWith : their.sharedWith,
        payers: payers ? our.payers : their.payers,
      );
    }

    return theirs.copyWith(
      expenses: [
        for (final e in theirs.expenses)
          if (ours[e.id] case final our?) keep(e, our) else e,
      ],
    );
  }

  /// Merges a group both devices have, expense by expense (see the class
  /// doc). Returns whether anything changed here.
  Future<bool> _mergeGroup(
    Transaction txn, {
    required Map<String, Object?> local,
    required Map<String, dynamic> remoteJson,
    required Map<String, int> remoteStamps,
    required Map<String, int> remoteTombstones,
    required int remoteMetaAt,
    required int remoteSyncVersion,
    required String peerId,
    bool keepLocalSplits = false,
    bool keepLocalParts = false,
  }) async {
    final groupId = local['id'] as String;
    const mapper = SqliteGroupMapper();
    final mine = await mapper.loadGroupById(txn, groupId);
    if (mine == null) return false;
    var theirs = await _withFiles(
      txn,
      ExpenseGroup.fromJson(remoteJson),
      remoteJson['_files'],
    );
    // An older app's copy has no split: ours is kept on the expenses it
    // takes, and those count as changed here now (below), so they go back
    // to it with the split — otherwise both phones keep a different copy
    // with the same time, and neither ever gives way.
    final splitKept = <String>{};
    if (keepLocalParts) {
      final before = {for (final e in theirs.expenses) e.id: e};
      theirs = _keepSplits(theirs, mine, who: keepLocalSplits);
      for (final e in theirs.expenses) {
        if (!identical(e, before[e.id])) splitKept.add(e.id);
      }
      theirs = theirs.copyWith(defaultSplit: mine.defaultSplit);
    }
    theirs = _keepCurrencyCode(theirs, mine);
    theirs = _keepPayouts(theirs, mine, remoteJson);

    final myStamps = {
      for (final row in await txn.query(
        SqliteExpenseGroupRepository.tableExpenses,
        columns: ['id', 'updated_at'],
        where: 'group_id = ?',
        whereArgs: [groupId],
      ))
        row['id'] as String: row['updated_at'] as int,
    };
    final myTombstones = {
      for (final row in await txn.query(
        kTableExpenseTombstones,
        where: 'group_id = ?',
        whereArgs: [groupId],
      ))
        row['expense_id'] as String: row['deleted_at'] as int,
    };
    final now = SyncClock.nowMs();
    final myMetaAt =
        local['meta_updated_at'] as int? ?? local['updated_at'] as int? ?? 0;
    final metaFromThem = remoteMetaAt > myMetaAt;
    var changed = metaFromThem;

    // The expenses that repeat (#602): the newer copy of each rule,
    // whichever side the group's own fields come from.
    final recurring = RecurringExpense.merged(mine.recurring, theirs.recurring);
    if (!RecurringExpense.sameList(recurring, mine.recurring)) changed = true;

    // Deleted expenses: the later deletion of each, from both sides.
    final tombstones = {...myTombstones};
    remoteTombstones.forEach((id, at) {
      if (at > (tombstones[id] ?? -1)) {
        tombstones[id] = at;
        changed = true;
      }
    });

    // Each expense: the newer copy, unless deleted after it last changed.
    final myExpenses = {for (final e in mine.expenses) e.id: e};
    final theirExpenses = {for (final e in theirs.expenses) e.id: e};
    final expenses = <ExpenseDetails>[];
    final stamps = <String, int>{};
    for (final id in {...myExpenses.keys, ...theirExpenses.keys}) {
      final my = myExpenses[id];
      final their = theirExpenses[id];
      final myAt = myStamps[id] ?? 0;
      final theirAt = remoteStamps[id] ?? 0;
      final takeTheirs = their != null && (my == null || theirAt > myAt);
      final at = takeTheirs ? theirAt : myAt;
      final deletedAt = tombstones[id];
      if (deletedAt != null && at <= deletedAt) {
        if (my != null) changed = true;
        continue;
      }
      if (takeTheirs) changed = true;
      if (tombstones.remove(id) != null) changed = true;
      expenses.add(takeTheirs ? their : my!);
      stamps[id] = takeTheirs && splitKept.contains(id) ? now : at;
    }
    if (!changed) return false;

    // The group's own fields from the side that changed them last, plus
    // anyone and any category an expense refers to.
    final base = metaFromThem ? theirs : mine;
    final participants = [...base.participants];
    final categories = [...base.categories];
    final known = {
      for (final p in [...theirs.participants, ...mine.participants]) p.id: p,
    };
    for (final e in [
      ...expenses,
      for (final r in recurring)
        if (r.isActive) r.template,
    ]) {
      if (!participants.any((p) => p.id == e.paidBy.id)) {
        participants.add(e.paidBy);
      }
      // And whoever has a part in it, or paid some of it (#878, #879).
      for (final id in [...?e.split?.parts.keys, ...?e.payers?.keys]) {
        if (participants.any((p) => p.id == id)) continue;
        if (known[id] case final p?) participants.add(p);
      }
      if (!categories.any((c) => c.id == e.category.id)) {
        categories.add(e.category);
      }
    }
    final ids = {for (final p in participants) p.id};
    final merged = _keepOwnFiles(
      _keepOwnSwitches(base, local).copyWith(
        expenses: expenses,
        participants: participants,
        categories: categories,
        recurring: recurring,
        payments: [
          for (final p in base.payments)
            if (ids.contains(p.fromId) && ids.contains(p.toId)) p,
        ],
      ),
      mine,
    );

    // A new local change: `updated_at` moves to now, so the merged group
    // goes on to the other devices this one syncs with.
    await SqliteGroupWriter.write(
      txn,
      merged,
      _groupRow(
        merged,
        deviceId: metaFromThem ? peerId : local['device_id'] as String? ?? '',
        updatedAt: now,
        syncVersion: max(local['sync_version'] as int? ?? 0, remoteSyncVersion),
        metaUpdatedAt: max(myMetaAt, remoteMetaAt),
      ),
      changedAt: now,
      expenseStamps: stamps,
      recordDeletions: false,
    );
    await _replaceTombstones(txn, groupId, tombstones);
    return true;
  }

  /// Adds the group of [local] (its row before the merge) to [ids] when the
  /// merge archived it.
  static Future<void> _noteArchived(
    Transaction txn,
    Map<String, Object?> local,
    Set<String> ids,
  ) async {
    if (local['archived'] != 0) return;
    final rows = await txn.query(
      SqliteExpenseGroupRepository.tableGroups,
      columns: ['archived'],
      where: 'id = ?',
      whereArgs: [local['id']],
    );
    if (rows.isNotEmpty && rows.first['archived'] == 1) {
      ids.add(local['id'] as String);
    }
  }

  /// [group] with this phone's own switches: its pin, its notification and
  /// its automatic place, from [local] (its `groups` row), so another
  /// phone's choice doesn't change them here. A group new to this phone
  /// ([local] null) arrives unpinned and without the notification, which
  /// this phone hasn't scheduled; the automatic place is the sender's.
  /// Archiving is not one of them: it is shared (the trip is over for
  /// everyone).
  static ExpenseGroup _keepOwnSwitches(
    ExpenseGroup group,
    Map<String, Object?>? local,
  ) => group.copyWith(
    // Archiving unpins, as it does here.
    pinned: !group.archived && local != null && local['pinned'] == 1,
    notificationEnabled: local != null && local['notification_enabled'] == 1,
    autoLocationEnabled: local == null
        ? group.autoLocationEnabled
        : local['auto_location_enabled'] == 1,
  );

  /// [group] (from the other phone) with its files as this phone has them
  /// (#813, phase 1), by the refs the sender put in `_files`: a path that
  /// exists here stays; otherwise this phone's copy of the same content,
  /// if it has one; otherwise a placeholder for the file the sender's
  /// phone has ([FileRefs.placeholder]), remembered with whose it is. A
  /// path without a ref (an app before 2.6) is left to [_keepOwnFiles].
  Future<ExpenseGroup> _withFiles(
    DatabaseExecutor db,
    ExpenseGroup group,
    Object? files,
  ) async {
    if (files is! Map || files.isEmpty) return group;
    final resolved = <String, String>{};
    Future<String?> resolve(String? path) async {
      if (path == null || _fileExists(path)) return path;
      final known = resolved[path];
      if (known != null) return known;
      final ref = FileRef.tryParse(files[path]);
      if (ref == null) return path;
      final here =
          await FileRefs.localPath(db, ref.sha256, exists: _fileExists) ??
          await _remember(db, ref);
      return resolved[path] = here;
    }

    final file = await resolve(group.file);
    final expenses = [
      for (final e in group.expenses)
        e.attachments.isEmpty
            ? e
            : e.copyWith(
                attachments: [
                  for (final a in e.attachments) (await resolve(a))!,
                ],
              ),
    ];
    if (resolved.isEmpty) return group;
    return group.copyWith(file: file, expenses: expenses);
  }

  static Future<String> _remember(DatabaseExecutor db, FileRef ref) async {
    await FileRefs.rememberRemote(db, ref);
    return FileRefs.placeholder(ref);
  }

  /// [group] (from the other phone) with [mine]'s files where the other
  /// phone's paths don't exist here and [mine]'s do: the group's photo, and
  /// each expense's attachments (as a whole list). A removal (no photo, no
  /// attachments) comes through; so does a path that works here (the file
  /// was this phone's to begin with) and a placeholder for a file another
  /// phone has ([_withFiles]). From an app before 2.6, which sends paths
  /// only, a new photo or attachment doesn't replace this phone's.
  ExpenseGroup _keepOwnFiles(ExpenseGroup group, ExpenseGroup mine) {
    bool works(String? path) =>
        path != null && (FileRefs.isRemote(path) || _fileExists(path));

    final theirFile = group.file;
    final file = theirFile != null && !works(theirFile) && works(mine.file)
        ? mine.file
        : theirFile;

    final myExpenses = {for (final e in mine.expenses) e.id: e};
    var kept = 0;
    ExpenseDetails withOwnFiles(ExpenseDetails e) {
      final my = myExpenses[e.id];
      if (my == null ||
          e.attachments.every(works) ||
          !my.attachments.any(works)) {
        return e;
      }
      kept++;
      return e.copyWith(attachments: my.attachments);
    }

    final expenses = [for (final e in group.expenses) withOwnFiles(e)];
    if (file == theirFile && kept == 0) return group;
    return group.copyWith(file: file, expenses: expenses);
  }

  /// Makes [tombstones] (expense id → deletion time) the group's deleted
  /// expenses.
  Future<void> _replaceTombstones(
    Transaction txn,
    String groupId,
    Map<String, int> tombstones,
  ) async {
    await txn.delete(
      kTableExpenseTombstones,
      where: 'group_id = ?',
      whereArgs: [groupId],
    );
    for (final entry in tombstones.entries) {
      await txn.insert(kTableExpenseTombstones, {
        'expense_id': entry.key,
        'group_id': groupId,
        'deleted_at': entry.value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  /// An id → time map from a delta, or null when the sender sent none (an
  /// app before 2.5) or something unreadable.
  static Map<String, int>? _times(Object? value) {
    if (value is! Map) return null;
    final times = <String, int>{};
    for (final entry in value.entries) {
      final at = entry.value;
      if (entry.key is! String || at is! int) return null;
      times[entry.key as String] = at;
    }
    return times;
  }

  /// The `groups` row for [group] with these sync columns.
  static Map<String, Object?> _groupRow(
    ExpenseGroup group, {
    required String deviceId,
    required int updatedAt,
    required int syncVersion,
    required int metaUpdatedAt,
  }) => {
    'id': group.id,
    'title': group.title,
    'currency': group.currency,
    'currency_code': group.currencyCode,
    'start_date': group.startDate?.millisecondsSinceEpoch,
    'end_date': group.endDate?.millisecondsSinceEpoch,
    'timestamp': group.timestamp.millisecondsSinceEpoch,
    'pinned': group.pinned ? 1 : 0,
    'archived': group.archived ? 1 : 0,
    'file': group.file,
    'color': group.color,
    'notification_enabled': group.notificationEnabled ? 1 : 0,
    'group_type': group.groupType?.toJson(),
    'auto_location_enabled': group.autoLocationEnabled ? 1 : 0,
    'sync_enabled': group.syncEnabled ? 1 : 0,
    'payments': SqliteGroupMapper.paymentsToColumn(group.payments),
    ...SqliteGroupMapper.budgetToColumns(group.budget),
    'second_currency': SqliteGroupMapper.toJsonColumn(
      group.secondCurrency?.toJson(),
    ),
    'payouts': SqliteGroupMapper.payoutsToColumn(group),
    'default_split': SqliteGroupMapper.toJsonColumn(
      group.defaultSplit?.toJson(),
    ),
    'recurring': SqliteGroupMapper.recurringToColumn(group.recurring),
    'device_id': deviceId,
    'updated_at': updatedAt,
    'meta_updated_at': metaUpdatedAt,
    'deleted': 0,
    'sync_version': syncVersion,
  };
}

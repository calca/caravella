import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/manager/group/data/group_form_state.dart';
import 'package:io_caravella_egm/manager/group/group_edit_mode.dart';
import 'package:io_caravella_egm/manager/group/group_form_controller.dart';

import 'helpers/test_database.dart';

/// A group keeps its currency's code (2.6): "$" alone could be USD or AUD.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SqliteExpenseGroupRepository repo;

  setUp(() => repo = useTestDatabase());
  tearDown(() => repo.close());

  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');

  test('a new group keeps the code of the currency chosen', () async {
    final state = GroupFormState()
      ..setTitle('Sydney')
      ..addParticipant(anna)
      ..setCurrency({'symbol': r'$', 'code': 'AUD'});
    final saved = await GroupFormController(state, GroupEditMode.create).save();
    final read = (await repo.getGroupById(saved.id)).unwrap()!;
    expect(read.currency, r'$');
    expect(read.currencyCode, 'AUD');
  });

  test('editing reads the code, not a guess from the symbol', () async {
    final group = ExpenseGroup(
      id: 'g',
      title: 'Sydney',
      currency: r'$',
      currencyCode: 'AUD',
      participants: [anna],
      expenses: const [],
    );
    (await repo.saveGroup(group)).unwrap();
    final state = GroupFormState();
    GroupFormController(state, GroupEditMode.edit).load(group);
    expect(state.currency['code'], 'AUD');
  });

  test('an older group keeps no code unless one is chosen', () async {
    final group = ExpenseGroup(
      id: 'g',
      title: 'Old trip',
      currency: r'$',
      participants: [anna],
      expenses: const [],
    );
    (await repo.saveGroup(group)).unwrap();
    final state = GroupFormState();
    final controller = GroupFormController(state, GroupEditMode.edit)
      ..load(group);
    state.setTitle('Old trip 2026');
    expect((await controller.save()).currencyCode, isNull);

    state.setCurrency({'symbol': r'$', 'code': 'CAD'});
    expect((await controller.save()).currencyCode, 'CAD');
  });
}

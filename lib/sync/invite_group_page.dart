import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;

import '../manager/history/widgets/group_photo_card.dart';

/// Settings › Synchronization › Invite a device, with more than one group:
/// which group to share (a device is invited to one group). The groups as
/// on the Groups page ([GroupPhotoCard]: color or photo, people, and the
/// sync circle of one already shared), the pinned one first. Pops with the
/// group tapped.
class InviteGroupPage extends StatelessWidget {
  final List<ExpenseGroup> groups;

  const InviteGroupPage({super.key, required this.groups});

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final sorted = [
      ...groups.where((g) => g.pinned),
      ...groups.where((g) => !g.pinned),
    ];
    return AppSystemUI.edgeToEdge(
      child: SettingsScaffold(
        eyebrow: gloc.sync_invite_button,
        title: gloc.sync_invite_pick_group,
        description: gloc.sync_invite_pick_group_desc,
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: GroupCardFace.tileHeight(
                MediaQuery.textScalerOf(context),
              ),
            ),
            itemCount: sorted.length,
            itemBuilder: (context, i) => GroupPhotoCard(
              group: sorted[i],
              onTap: () => Navigator.of(context).pop(sorted[i]),
            ),
          ),
        ],
      ),
    );
  }
}

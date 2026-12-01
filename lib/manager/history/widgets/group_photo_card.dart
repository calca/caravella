import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;

import '../../details/pages/expense_group_detail_page.dart';
import '../../details/pages/tabs/usecase/date_range_formatter.dart';
import '../../group/group_type/group_type_localization.dart';
import 'group_options.dart';
import '../../../home/cards/widgets/group_meta_line.dart';

/// Card of the Groups page, a grid tile: a [GroupCardFace] with, under the
/// name, the same line as Home's card ([GroupMetaLine]: the favorite's
/// heart, a shared group's sync circle, the type icon and the people; no
/// dates, too narrow).
///
/// Tap opens the group; long press opens [showGroupOptionsSheet]. With
/// [onTap] (picking a group, e.g. to invite a device to it) a tap does that
/// instead, and there are no options.
class GroupPhotoCard extends StatelessWidget {
  final ExpenseGroup group;
  final Future<void> Function(String groupId, bool archived)? onArchiveToggle;
  final VoidCallback? onChanged;
  final VoidCallback? onTap;

  const GroupPhotoCard({
    super.key,
    required this.group,
    this.onArchiveToggle,
    this.onChanged,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final gloc = gen.AppLocalizations.of(context);
    final radius = GroupCardFace.borderRadiusFor(wide: false);

    final Color? color = GroupLook.colorOf(group, s);
    final type = group.groupType ?? ExpenseGroupType.other;

    final people = gloc.participant_count(group.participants.length);
    final dates = (group.startDate != null || group.endDate != null)
        ? formatDateRange(
            start: group.startDate,
            end: group.endDate,
            locale: Localizations.localeOf(context),
          )
        : null;
    final total = group.getTotalExpenses();

    final open =
        onTap ??
        () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ExpenseGroupDetailPage(trip: group),
          ),
        );
    final archiveToggle = onArchiveToggle;
    final VoidCallback? options = onTap != null || archiveToggle == null
        ? null
        : () => showGroupOptionsSheet(
            context,
            trip: group,
            onArchiveToggle: archiveToggle,
            onDelete: onChanged,
            onPin: onChanged,
          );

    return CardOutline(
      borderRadius: radius,
      child: Semantics(
        button: true,
        label: [
          group.title,
          if (group.pinned) gloc.pin,
          if (group.syncEnabled) gloc.sync_group_shared,
          GroupTypeLocalization.typeName(gloc, type),
          ?dates,
          people,
          CurrencyDisplay.formatLocalizedText(
            total,
            group.currency,
            Localizations.maybeLocaleOf(context),
          ),
        ].join(', '),
        onTap: open,
        onLongPress: options,
        excludeSemantics: true,
        child: Material(
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          color: Colors.transparent,
          child: InkWell(
            onTap: open,
            onLongPress: options,
            child: GroupCardFace(
              title: group.title,
              total: total,
              currency: group.currency,
              photoPath: group.file,
              color: color,
              icon: type.icon,
              meta: (fg) => GroupMetaLine(
                group: group,
                foreground: fg,
                showTypeName: false,
                showDates: false,
                showPeople: true,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../state/split_entry.dart';
import 'split_row.dart';

/// − 1 + for a person's shares: 0 (not for them), ½, 1, 2…
class ShareStepper extends StatelessWidget {
  final String name;
  final int part;
  final Locale? locale;
  final ValueChanged<int> onChanged;

  const ShareStepper({
    super.key,
    required this.name,
    required this.part,
    required this.locale,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget button(IconData icon, String tooltip, {required bool up}) {
      final next = SplitEntry.stepShare(part, up: up);
      return IconButton.outlined(
        icon: Icon(icon, size: 20),
        tooltip: tooltip,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        onPressed: next == part ? null : () => onChanged(next),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove_rounded, gloc.split_less(name), up: false),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 36),
          child: Text(
            SplitText.share(part, locale),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        button(Icons.add_rounded, gloc.split_more(name), up: true),
      ],
    );
  }
}

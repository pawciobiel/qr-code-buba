import 'package:material_ui/material_ui.dart';

import '../link_safety/link_analyzer.dart';
import '../link_safety/scanned_content.dart';
import '../widgets/content_summary.dart';
import '../widgets/mascot.dart';
import 'scanner_page.i18n.dart';

/// Asks which of the codes in view the user wants to check. Returns its text.
Future<String?> chooseCode(
  BuildContext context,
  List<String> texts,
) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 14,
      children: [
        Row(
          spacing: 14,
          children: [
            const Mascot(size: 72),
            Expanded(
              child: Text(
                'There are several codes here. Which one do you want to check?'
                    .i18n,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        for (final text in texts) _CodeTile(text),
      ],
    ),
  ),
);

class _CodeTile extends StatelessWidget {
  const _CodeTile(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final (icon, title) = contentSummary(text);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pop(context, text),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            spacing: 16,
            children: [
              Icon(icon, size: 34),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    // Two codes can lead to the same site.
                    if (ScannedContent.parse(text) is WebContent)
                      Text(
                        revealHidden(text),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import 'scanner_page.i18n.dart';

/// The large round button. Only this button starts a scan.
class ScanButton extends StatelessWidget {
  const ScanButton({super.key, required this.onPressed, this.busy = false});

  final VoidCallback? onPressed;
  final bool busy;

  static const size = 116.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.primary, width: 4),
      ),
      child: FilledButton(
        style: FilledButton.styleFrom(
          shape: const CircleBorder(),
          padding: const EdgeInsets.all(10),
        ),
        onPressed: busy ? () {} : onPressed,
        child: busy
            ? SizedBox.square(
                dimension: 44,
                child: CircularProgressIndicator(
                  color: colors.onPrimary,
                  strokeWidth: 5,
                ),
              )
            : FittedBox(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.qr_code_scanner_rounded, size: 42),
                    Text('Scan'.i18n),
                  ],
                ),
              ),
      ),
    );
  }
}

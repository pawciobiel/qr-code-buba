import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';

import '../history/history.dart';
import '../history/history_page.dart';
import '../result/result_page.dart';
import '../settings/settings_page.dart';
import '../system_settings.dart';
import '../widgets/mascot.dart';
import 'code_chooser.dart';
import 'scan_button.dart';
import 'scan_collector.dart';
import 'scanner_page.i18n.dart';

class ScannerPage extends ConsumerStatefulWidget {
  const ScannerPage({super.key});

  @override
  ConsumerState<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends ConsumerState<ScannerPage> {
  final _controller = ScannerController(
    formats: {BarcodeFormat.qrCode},
    // All codes in view, in each frame: stickers are often side by side.
    maxBarcodes: null,
    detection: DetectionMode.continuous,
    // The scanner ignores a code outside the window. With almost the whole
    // picture as the window, nobody has to aim.
    scanWindow: const ScanWindow.fromRect(
      Rect.fromLTRB(0.04, 0.025, 0.96, 0.975),
    ),
  );
  bool _busy = false;

  /// Nothing happens with a code in view until the user presses "Scan".
  late final _collector = ScanCollector(onDone: _onScanned);

  @override
  void dispose() {
    _collector.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _scan() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(_collector.start);
  }

  void _onDetect(BarcodeCapture capture) =>
      _collector.add(capture.barcodes.map((barcode) => barcode.text));

  Future<void> _onScanned(List<String> texts) async {
    if (!mounted) return;
    setState(() {}); // The button is ready again.
    if (_busy) return;
    if (texts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          // Above the buttons, so that "Scan" is free for the next try.
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(28, 0, 28, 160),
          content: Text(
            'Buba sees no QR code. Come closer and try again.'.i18n,
            style: const TextStyle(fontSize: 18),
          ),
        ),
      );
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    var text = texts.first;
    if (texts.length > 1) {
      _busy = true;
      final chosen = await chooseCode(context, texts);
      _busy = false;
      if (chosen == null || !mounted) return;
      text = chosen;
    }
    unawaited(ref.read(historyProvider.notifier).add(text));
    await _open(ResultPage(text));
  }

  /// The scanner stops by itself while another page covers it.
  Future<void> _open(Widget page) async {
    if (_busy) return;
    _busy = true;
    setState(_collector.cancel);
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
    _busy = false;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(
              children: [
                const Mascot(size: 64),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Point the camera at a QR code and press Scan'.i18n,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  tooltip: 'Settings'.i18n,
                  icon: const Icon(Icons.settings_rounded),
                  onPressed: () => _open(const SettingsPage()),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BarcodeScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                  theme: ScannerTheme(
                    accent: Theme.of(context).colorScheme.primary,
                  ),
                  placeholderBuilder: (_) => const ColoredBox(
                    color: Colors.black,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  errorBuilder: (_, error) =>
                      _CameraError(error, onRetry: _controller.start),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: ValueListenableBuilder(
              valueListenable: _controller,
              builder: (_, state, _) => Row(
                spacing: 14,
                children: [
                  Expanded(
                    child: _BigButton(
                      icon: state.torch == TorchState.on
                          ? Icons.flashlight_off_rounded
                          : Icons.flashlight_on_rounded,
                      label: 'Light'.i18n,
                      selected: state.torch == TorchState.on,
                      onPressed: state.torch == TorchState.unavailable
                          ? null
                          : _controller.toggleTorch,
                    ),
                  ),
                  ScanButton(
                    busy: _collector.isActive,
                    onPressed: state.isScanning ? _scan : null,
                  ),
                  Expanded(
                    child: _BigButton(
                      icon: Icons.history_rounded,
                      label: 'History'.i18n,
                      onPressed: () => _open(const HistoryPage()),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      toggled: selected ? true : null,
      child: FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(72, 92),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          backgroundColor: selected ? colors.primary : colors.primaryContainer,
          foregroundColor: selected
              ? colors.onPrimary
              : colors.onPrimaryContainer,
        ),
        onPressed: onPressed,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 34),
            const SizedBox(height: 6),
            FittedBox(child: Text(label, style: const TextStyle(fontSize: 16))),
          ],
        ),
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError(this.error, {required this.onRetry});

  final ScannerException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final denied = error is CameraPermissionException;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Mascot(mood: MascotMood.worried),
              const SizedBox(height: 16),
              Text(
                denied
                    ? 'Buba needs the camera to see QR codes. Allow the camera in the settings.'
                          .i18n
                    : 'The camera does not work now. Close other apps that use it and try again.'
                          .i18n,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 20),
              if (denied) ...[
                FilledButton(
                  onPressed: openAppSettings,
                  child: Text('Open settings'.i18n),
                ),
                const SizedBox(height: 12),
              ],
              OutlinedButton(onPressed: onRetry, child: Text('Try again'.i18n)),
            ],
          ),
        ),
      ),
    );
  }
}

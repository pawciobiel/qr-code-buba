import 'dart:async';

/// Collects the codes in view after the user presses "Scan".
///
/// The camera reports codes all the time. Before [start], the collector ignores
/// them. One frame can miss a code, so after the first code it waits a moment
/// for others.
class ScanCollector {
  ScanCollector({required this.onDone});

  /// Gets each text once, in the order of the camera. Empty if there was no
  /// code before [timeout].
  final void Function(List<String> texts) onDone;

  static const timeout = Duration(seconds: 5);
  static const settle = Duration(milliseconds: 500);

  final _texts = <String>{};
  Timer? _timer;

  bool get isActive => _timer != null;

  void start() {
    if (isActive) return;
    _texts.clear();
    _timer = Timer(timeout, _finish);
  }

  void add(Iterable<String> texts) {
    if (!isActive) return;
    final first = _texts.isEmpty;
    _texts.addAll(texts.where((text) => text.isNotEmpty));
    if (first && _texts.isNotEmpty) {
      _timer!.cancel();
      _timer = Timer(settle, _finish);
    }
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  void _finish() {
    _timer = null;
    onDone(_texts.toList());
  }
}

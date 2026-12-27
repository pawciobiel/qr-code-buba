import 'package:flutter_test/flutter_test.dart';
import 'package:qr_code_buba/scanner/scan_collector.dart';

void main() {
  late List<List<String>> results;
  late ScanCollector collector;

  setUp(() {
    results = [];
    collector = ScanCollector(onDone: results.add);
  });

  testWidgets('ignores codes before the press', (tester) async {
    collector.add(['https://evil.com']);
    await tester.pump(const Duration(seconds: 10));
    expect(results, isEmpty);

    collector.start();
    await tester.pump(ScanCollector.timeout);
    expect(results, [isEmpty]);
  });

  testWidgets('collects codes from many frames, each once', (tester) async {
    collector
      ..start()
      ..add(['a', '']);
    await tester.pump(const Duration(milliseconds: 100));
    collector.add(['b', 'a']);
    expect(results, isEmpty);
    await tester.pump(ScanCollector.settle);
    expect(results, [
      ['a', 'b'],
    ]);
    expect(collector.isActive, isFalse);
  });

  testWidgets('one press gives one result', (tester) async {
    collector
      ..start()
      ..add(['a']);
    await tester.pump(ScanCollector.settle);
    collector.add(['b']);
    await tester.pump(const Duration(seconds: 10));
    expect(results, hasLength(1));

    collector
      ..start()
      ..add(['b']);
    await tester.pump(ScanCollector.settle);
    expect(results.last, ['b']);
  });

  testWidgets('cancel stops it', (tester) async {
    collector
      ..start()
      ..add(['a'])
      ..cancel();
    await tester.pump(const Duration(seconds: 10));
    expect(results, isEmpty);
  });
}

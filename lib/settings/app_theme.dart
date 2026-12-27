import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

const settingsBox = 'settings';

enum AppTheme {
  green(Color(0xFF2E7D4F), Color(0xFFF1FAF3), Brightness.light),
  pink(Color(0xFFC2376F), Color(0xFFFFF2F7), Brightness.light),
  dark(Color(0xFF7ED9A0), Color(0xFF121714), Brightness.dark);

  const AppTheme(this.seed, this.background, this.brightness);

  final Color seed;
  final Color background;
  final Brightness brightness;

  ThemeData get data {
    final colors = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      primary: seed,
      surface: background,
    );
    // Large targets: the app must be easy with long nails and small hands.
    const size = Size(72, 68);
    const text = TextStyle(fontSize: 19, fontWeight: FontWeight.w700);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
    );
    return ThemeData(
      colorScheme: colors,
      scaffoldBackgroundColor: background,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        toolbarHeight: 72,
        titleTextStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: colors.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: colors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: size,
          textStyle: text,
          shape: shape,
          iconSize: 28,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: size,
          textStyle: text,
          shape: shape,
          iconSize: 28,
          side: BorderSide(color: colors.outline, width: 2),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(60, 60),
          iconSize: 30,
        ),
      ),
    );
  }
}

final appThemeProvider = NotifierProvider<AppThemeNotifier, AppTheme>(
  AppThemeNotifier.new,
);

class AppThemeNotifier extends Notifier<AppTheme> {
  Box<String> get _box => Hive.box(settingsBox);

  @override
  AppTheme build() =>
      AppTheme.values.asNameMap()[_box.get('theme')] ?? AppTheme.green;

  Future<void> select(AppTheme theme) async {
    state = theme;
    await _box.put('theme', theme.name);
  }
}

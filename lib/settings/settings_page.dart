import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n_extension/i18n_extension.dart'
    show I18n, I18nStringExtension;

import '../app.dart';
import '../blocklist/blocklist_provider.dart';
import '../blocklist/blocklist_repository.dart';
import '../blocklist/blocklist_source.dart';
import '../widgets/mascot.dart';
import 'about_page.dart';
import 'app_theme.dart';
import 'settings_page.i18n.dart';
import 'social_media.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(appThemeProvider);
    final forced = I18n.forcedLocale?.toLanguageTag();
    return Scaffold(
      appBar: AppBar(title: Text('Settings'.i18n)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _Title('Colours'.i18n),
            for (final option in AppTheme.values)
              _Option(
                label: switch (option) {
                  AppTheme.green => 'Green'.i18n,
                  AppTheme.pink => 'Pink'.i18n,
                  AppTheme.dark => 'Dark'.i18n,
                },
                leading: CircleAvatar(
                  backgroundColor: option.seed,
                  child: CircleAvatar(
                    radius: 11,
                    backgroundColor: option.background,
                  ),
                ),
                selected: option == theme,
                onTap: () => ref.read(appThemeProvider.notifier).select(option),
              ),
            _Title('Language'.i18n),
            _Option(
              label:
                  appLanguages[forced] ??
                  '${'Same as the phone'.i18n} (${appLanguages[I18n.locale.toLanguageTag()] ?? appLanguages[I18n.locale.languageCode] ?? appLanguages['en']})',
              leading: const Icon(Icons.language_rounded, size: 32),
              selected: false,
              opensList: true,
              onTap: () => _chooseLanguage(context, forced),
            ),
            _Title('Social media and videos'.i18n),
            Card(
              clipBehavior: Clip.antiAlias,
              child: CheckboxListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                checkboxScaleFactor: 1.6,
                value: ref.watch(openSocialMediaProvider),
                onChanged: (open) => ref
                    .read(openSocialMediaProvider.notifier)
                    .set(open: open ?? true),
                title: Text(
                  'Allow social media and video links'.i18n,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'Facebook, Instagram, TikTok, YouTube and others. Buba always warns first.'
                      .i18n,
                  style: const TextStyle(fontSize: 17),
                ),
              ),
            ),
            _Title('Lists of dangerous sites'.i18n),
            const _BlocklistsCard(),
            _Title('Privacy'.i18n),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  spacing: 16,
                  children: [
                    const Mascot(size: 72),
                    Expanded(
                      child: Text(
                        'Your codes stay on this phone. Buba uses the internet only to download the lists of dangerous sites.'
                            .i18n,
                        style: const TextStyle(fontSize: 17),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const AboutPage()),
              ),
              child: Text('About'.i18n),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () =>
                  showLicensePage(context: context, applicationName: appName),
              child: Text('Licences'.i18n),
            ),
          ],
        ),
      ),
    );
  }
}

/// A list of its own: in the settings, all languages would take much space.
Future<void> _chooseLanguage(BuildContext context, String? forced) async {
  final code = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    clipBehavior: Clip.antiAlias,
    builder: (_) => _LanguageList(forced),
  );
  if (code == null || !context.mounted) return;
  if (code.isEmpty) {
    I18n.of(context).resetLocale();
  } else {
    I18n.of(context).locale = code.asLocale;
  }
}

/// Returns the code of the language, or an empty text for that of the phone.
class _LanguageList extends StatefulWidget {
  const _LanguageList(this.forced);

  final String? forced;

  @override
  State<_LanguageList> createState() => _LanguageListState();
}

class _LanguageListState extends State<_LanguageList> {
  final _selected = GlobalKey();

  @override
  void initState() {
    super.initState();
    // The language in use can be far down the list.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _selected.currentContext;
      if (context != null) Scrollable.ensureVisible(context, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    heightFactor: 0.85,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
          child: Text(
            'Language'.i18n,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              16 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              children: [
                for (final MapEntry(key: code, value: name) in {
                  '': 'Same as the phone'.i18n,
                  ...appLanguages,
                }.entries)
                  _Option(
                    key: code == (widget.forced ?? '') ? _selected : null,
                    label: name,
                    selected: code == (widget.forced ?? ''),
                    onTap: () => Navigator.pop(context, code),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _BlocklistsCard extends ConsumerStatefulWidget {
  const _BlocklistsCard();

  @override
  ConsumerState<_BlocklistsCard> createState() => _BlocklistsCardState();
}

class _BlocklistsCardState extends ConsumerState<_BlocklistsCard> {
  bool _loading = false;

  Future<void> _update() async {
    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);
    final failed = await ref
        .read(blocklistProvider.notifier)
        .refresh(force: true);
    if (!mounted) return;
    setState(() => _loading = false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(_result(failed), style: const TextStyle(fontSize: 18)),
      ),
    );
  }

  String _result(Set<String> failed) {
    if (failed.isEmpty) return 'The lists are up to date'.i18n;
    final names = [
      for (final source in blocklistSources)
        if (failed.contains(source.id)) source.name,
    ];
    final on = blocklistSources.length - ref.read(blocklistsOffProvider).length;
    final advice = failed.length < on
        ? 'The other lists are up to date.'.i18n
        : 'Check the internet and try again.'.i18n;
    return '${'Could not download'.i18n}: ${names.join(', ')}. $advice';
  }

  String _status(BuildContext context, HostList? list) {
    final updated = list?.updatedAt;
    if (updated == null) return 'Not downloaded yet'.i18n;
    final date = MaterialLocalizations.of(context).formatMediumDate(updated);
    return '${'Sites'.i18n}: ${list!.length}\n${'Checked'.i18n}: $date';
  }

  @override
  Widget build(BuildContext context) {
    final off = ref.watch(blocklistsOffProvider);
    final lists = ref.watch(blocklistProvider).value?.lists;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final source in blocklistSources)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: CheckboxListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                checkboxScaleFactor: 1.6,
                value: !off.contains(source.id),
                onChanged: (on) => ref
                    .read(blocklistsOffProvider.notifier)
                    .set(source.id, on: on ?? false),
                title: Text(
                  source.name,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  off.contains(source.id)
                      ? 'Off'.i18n
                      : _status(context, lists?[source.id]),
                  style: const TextStyle(fontSize: 17),
                ),
              ),
            ),
          ),
        FilledButton(
          onPressed: _loading || off.length >= blocklistSources.length
              ? null
              : _update,
          child: _loading
              ? const CircularProgressIndicator()
              : Text('Update now'.i18n),
        ),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
    child: Text(
      text,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
    this.opensList = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;

  /// Shows an arrow: the choice is on another page.
  final bool opensList;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: selected,
        button: true,
        child: Card(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              width: 3,
              color: selected ? colors.primary : Colors.transparent,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                spacing: 16,
                children: [
                  if (leading != null)
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: Center(child: leading),
                    ),
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (opensList)
                    const Icon(Icons.expand_more_rounded, size: 32),
                  if (selected)
                    Icon(
                      Icons.check_circle_rounded,
                      color: colors.primary,
                      size: 32,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

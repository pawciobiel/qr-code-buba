import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../blocklist/blocklist_provider.dart';
import '../blocklist/blocklist_source.dart';
import '../link_safety/link_analyzer.dart';
import '../link_safety/link_report.dart';
import '../link_safety/scanned_content.dart';
import '../settings/social_media.dart';
import '../widgets/mascot.dart';
import 'result_page.i18n.dart';

/// Shows what is in a code. Nothing opens until the user presses "Open".
class ResultPage extends ConsumerWidget {
  const ResultPage(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ScannedContent.parse(text);
    if (content is WebContent) {
      final list = ref.watch(blocklistProvider);
      if (list.isLoading && !list.hasValue) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final report = analyzeLink(
        content.link,
        isBlocked: (host) => list.value?.contains(host),
        openSocialMedia: ref.watch(openSocialMediaProvider),
      );
      if (report != null) {
        final hits = list.value?.hits(report.asciiHost) ?? const [];
        return _LinkView(text, report, [
          for (final source in blocklistSources)
            if (hits.contains(source.id)) source.name,
        ]);
      }
    }
    return _ContentView(text, content);
  }
}

class _LinkView extends StatelessWidget {
  const _LinkView(this.text, this.report, this.listNames);

  final String text;
  final LinkReport report;

  /// The lists of dangerous sites with this site.
  final List<String> listNames;

  @override
  Widget build(BuildContext context) {
    final level = report.level;
    return _ResultScaffold(
      copyText: text,
      onOpen: report.canOpen ? () => _open(context) : null,
      children: [
        _Verdict(
          level: level,
          title: switch (level) {
            RiskLevel.ok => 'No danger found'.i18n,
            RiskLevel.caution => 'Be careful'.i18n,
            RiskLevel.danger => 'Dangerous! Do not open'.i18n,
          },
        ),
        if (report.isOffInSettings)
          _Section(
            child: Row(
              spacing: 12,
              children: [
                const Icon(Icons.block_rounded),
                Expanded(
                  child: Text(
                    'Social media and video links are off in the settings. Buba will not open this one.'
                        .i18n,
                    style: const TextStyle(fontSize: 17),
                  ),
                ),
              ],
            ),
          ),
        _Section(
          title: 'This link leads to'.i18n,
          child: Text(
            report.host,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
        ),
        if (report.warnings.isNotEmpty)
          _Section(
            title: 'What to watch out for'.i18n,
            child: Column(
              spacing: 14,
              children: [
                for (final warning in report.warnings)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      Icon(
                        Icons.warning_rounded,
                        color: _levelColor(context, level).$2,
                      ),
                      Expanded(
                        child: Text(
                          warning == LinkWarning.blocklisted &&
                                  listNames.isNotEmpty
                              ? '${warningText(warning)}\n(${listNames.join(', ')})'
                              : warningText(warning),
                          style: const TextStyle(fontSize: 17),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        if (report.parameters.isNotEmpty)
          _Section(
            title: 'Data sent in the link'.i18n,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                for (final parameter in report.parameters)
                  _Field(
                    revealHidden(parameter.name),
                    parameter.value.isEmpty
                        ? '(empty)'.i18n
                        : revealHidden(parameter.value),
                  ),
              ],
            ),
          ),
        _Section(
          title: 'Full address'.i18n,
          child: SelectableText(
            revealHidden(report.uri.toString()),
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ],
    );
  }

  Future<void> _open(BuildContext context) async {
    if (report.level == RiskLevel.caution) {
      final confirmed = await _confirm(context);
      if (!confirmed || !context.mounted) return;
    }
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(
        report.uri,
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      // The message below tells the user.
    }
    if (!opened) {
      messenger.showSnackBar(_message('No app can open this link'.i18n));
    }
  }

  Future<bool> _confirm(BuildContext context) async =>
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (context) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Center(child: Mascot(mood: MascotMood.worried, size: 96)),
              const SizedBox(height: 12),
              Text(
                'Do you know this site and want to open it?'.i18n,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20),
              ),
              const SizedBox(height: 8),
              Text(
                report.host,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('No, go back'.i18n),
              ),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text('Yes, open'.i18n),
              ),
            ],
          ),
        ),
      ) ??
      false;
}

class _ContentView extends StatelessWidget {
  const _ContentView(this.text, this.content);

  final String text;
  final ScannedContent content;

  @override
  Widget build(BuildContext context) {
    final (title, icon, fields) = switch (content) {
      // `analyzeLink` refused it.
      WebContent(:final link) => (
        'This link is broken or fake. Buba will not open it'.i18n,
        Icons.block_rounded,
        [('Full address'.i18n, link)],
      ),
      RefusedContent(:final scheme) => (
        'This code wants to start another app. Buba will not open it'.i18n,
        Icons.block_rounded,
        [('Type'.i18n, scheme), ('Content'.i18n, text)],
      ),
      TextContent(:final text) => (
        'Text'.i18n,
        Icons.notes_rounded,
        [('Content'.i18n, text)],
      ),
      PhoneContent(:final number) => (
        'Phone number'.i18n,
        Icons.phone_rounded,
        [('Number'.i18n, number)],
      ),
      SmsContent(:final number, :final message) => (
        'Text message (SMS)'.i18n,
        Icons.sms_rounded,
        [('Number'.i18n, number), ('Message'.i18n, message)],
      ),
      EmailContent(:final address, :final subject, :final body) => (
        'E-mail'.i18n,
        Icons.mail_rounded,
        [
          ('Address'.i18n, address),
          ('Subject'.i18n, subject),
          ('Message'.i18n, body),
        ],
      ),
      WifiContent(:final name, :final password, :final security) => (
        'Wi-Fi network'.i18n,
        Icons.wifi_rounded,
        [
          ('Name'.i18n, name),
          ('Password'.i18n, password),
          ('Security'.i18n, security),
        ],
      ),
    };
    final wifi = content is WifiContent ? content as WifiContent : null;
    final refused = content is WebContent || content is RefusedContent;
    return _ResultScaffold(
      copyText: wifi != null && wifi.password.isNotEmpty ? wifi.password : text,
      copyLabel: wifi != null && wifi.password.isNotEmpty
          ? 'Copy password'.i18n
          : null,
      children: [
        if (refused)
          _Verdict(level: RiskLevel.danger, title: title)
        else
          _Section(
            child: Row(
              spacing: 16,
              children: [
                const Mascot(size: 72),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(icon, size: 36),
              ],
            ),
          ),
        if (wifi?.isOpen ?? false)
          _Section(
            child: Text(
              'This network has no password. Other people can see what you do there.'
                  .i18n,
              style: const TextStyle(fontSize: 17),
            ),
          ),
        _Section(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              for (final (name, value) in fields)
                if (value.isNotEmpty) _Field(name, revealHidden(value)),
            ],
          ),
        ),
      ],
    );
  }
}

class _ResultScaffold extends StatelessWidget {
  const _ResultScaffold({
    required this.copyText,
    required this.children,
    this.copyLabel,
    this.onOpen,
  });

  final String copyText;
  final String? copyLabel;
  final VoidCallback? onOpen;
  final List<Widget> children;

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: copyText));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(_message('Copied'.i18n));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('QR code'.i18n)),
    body: ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, i) => children[i],
    ),
    bottomNavigationBar: SafeArea(
      minimum: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        // Space between the buttons: a finger that misses hits nothing.
        spacing: 16,
        children: [
          OutlinedButton.icon(
            onPressed: () => _copy(context),
            icon: const Icon(Icons.copy_rounded),
            label: Text(copyLabel ?? 'Copy'.i18n),
          ),
          if (onOpen != null)
            FilledButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text('Open'.i18n),
            ),
        ],
      ),
    ),
  );
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.level, required this.title});

  final RiskLevel level;
  final String title;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = _levelColor(context, level);
    final (icon, mood) = switch (level) {
      RiskLevel.ok => (Icons.check_circle_rounded, MascotMood.happy),
      RiskLevel.caution => (Icons.warning_rounded, MascotMood.worried),
      RiskLevel.danger => (Icons.dangerous_rounded, MascotMood.alarmed),
    };
    return Card(
      color: background,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          spacing: 16,
          children: [
            Mascot(mood: mood, size: 88),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Icon(icon, color: foreground, size: 36),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.child, this.title});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
          ],
          child,
        ],
      ),
    ),
  );
}

/// A name and a value. A tap shows all of a long value.
class _Field extends StatefulWidget {
  const _Field(this.name, this.value);

  final String name;
  final String value;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: () => setState(() => _open = !_open),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.name,
            style: TextStyle(
              fontSize: 15,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            widget.value,
            maxLines: _open ? null : 4,
            overflow: _open ? null : TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}

SnackBar _message(String text) =>
    SnackBar(content: Text(text, style: const TextStyle(fontSize: 18)));

/// Background and foreground.
(Color, Color) _levelColor(BuildContext context, RiskLevel level) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return switch (level) {
    RiskLevel.ok =>
      dark
          ? (const Color(0xFF16402A), const Color(0xFFA6F0C0))
          : (const Color(0xFFD5F3DF), const Color(0xFF0E5A2E)),
    RiskLevel.caution =>
      dark
          ? (const Color(0xFF4A3800), const Color(0xFFFFDD7A))
          : (const Color(0xFFFFF0C2), const Color(0xFF7A4B00)),
    RiskLevel.danger =>
      dark
          ? (const Color(0xFF5C1414), const Color(0xFFFFC9C4))
          : (const Color(0xFFFFDAD6), const Color(0xFF9B1111)),
  };
}

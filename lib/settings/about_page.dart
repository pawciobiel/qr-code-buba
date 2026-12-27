import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app.dart';
import '../widgets/mascot_with_code.dart';
import 'about_page.i18n.dart';

/// The same as in `pubspec.yaml`: a test compares them.
const appVersion = '1.0.1';

const _sourceCode = 'github.com/pawciobiel/qr-code-buba';

/// Google Play asks for this link also in the app.
const _privacyPolicy = '$_sourceCode/blob/master/PRIVACY.md';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  Future<void> _open(BuildContext context, String address) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse('https://$address'),
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      // The message below tells the user.
    }
    if (!opened) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'No app can open this link'.i18n,
            style: const TextStyle(fontSize: 18),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const body = TextStyle(fontSize: 18);
    return Scaffold(
      appBar: AppBar(title: Text('About'.i18n)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Center(child: MascotWithCode(width: 260)),
            const SizedBox(height: 10),
            Text(
              'Show this code to a friend. It opens the page of the project.'
                  .i18n,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            const Text(
              appName,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            Text(
              '${'Version'.i18n} $appVersion',
              textAlign: TextAlign.center,
              style: body,
            ),
            const SizedBox(height: 16),
            _Info(
              Icons.shield_rounded,
              'Buba reads QR codes and shows where a link goes before you open it. It warns about dangerous sites, but it cannot know all of them.'
                  .i18n,
            ),
            _Info(
              Icons.lock_rounded,
              'No ads, no account, no tracking. Your codes stay on this phone.'
                  .i18n,
            ),
            _Info(
              Icons.code_rounded,
              'Buba is free and open source (GNU GPL v3 or later). Everybody can read the code, check it and improve it.'
                  .i18n,
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => _open(context, _sourceCode),
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text('Source code on GitHub'.i18n),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _open(context, _privacyPolicy),
              icon: const Icon(Icons.lock_rounded),
              label: Text('Privacy policy'.i18n),
            ),
            const SizedBox(height: 10),
            const Text(
              _sourceCode,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        spacing: 16,
        children: [
          Icon(icon, size: 30, color: Theme.of(context).colorScheme.primary),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 18))),
        ],
      ),
    ),
  );
}

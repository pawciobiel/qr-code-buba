import 'package:material_ui/material_ui.dart';

import '../link_safety/link_analyzer.dart';
import '../link_safety/scanned_content.dart';

/// An icon and a short title for a code on a list. For Wi-Fi it is only the
/// network name: the password must not be on the list.
(IconData, String) contentSummary(String text) => switch (ScannedContent.parse(
  text,
)) {
  WebContent(:final link) => (
    Icons.link_rounded,
    analyzeLink(link, isBlocked: (_) => null)?.host ?? revealHidden(link),
  ),
  RefusedContent() => (Icons.block_rounded, revealHidden(text)),
  TextContent() => (Icons.notes_rounded, revealHidden(text.trim())),
  PhoneContent(:final number) => (Icons.phone_rounded, revealHidden(number)),
  SmsContent(:final number) => (Icons.sms_rounded, revealHidden(number)),
  EmailContent(:final address) => (Icons.mail_rounded, revealHidden(address)),
  WifiContent(:final name) => (Icons.wifi_rounded, revealHidden(name)),
};

import 'package:flutter/foundation.dart';

/// What the app found in a link that the user must know before opening it.
enum LinkWarning {
  /// The host is on a list of known dangerous sites.
  blocklisted,

  /// No current list of dangerous sites is on the phone.
  blocklistUnavailable,

  /// Plain `http`.
  notEncrypted,

  /// `https://bank.pl@evil.com`: the text before `@` is not the site.
  misleadingUserInfo,

  /// One label mixes alphabets, such as a Cyrillic "а" among Latin letters.
  mixedAlphabets,

  /// The host has letters outside a-z.
  specialLetters,

  /// The host is a number or a name in the local network.
  numericAddress,

  unusualPort,

  /// A social network or a video site: anybody can publish there.
  socialMedia,

  /// The real destination is not visible.
  shortener,

  /// The link leads to a program or an app package.
  programFile,

  /// Another address is hidden in a parameter.
  nestedLink,

  /// A parameter has a long block of encoded data.
  encodedData,

  /// A parameter looks like a password, a token or card data.
  sensitiveParameter,

  /// Invisible characters or characters that reverse the text direction.
  hiddenCharacters,
}

enum RiskLevel { ok, caution, danger }

/// One `name=value` of the link, decoded.
@immutable
class LinkParameter {
  const LinkParameter(this.name, this.value);

  final String name;
  final String value;

  @override
  bool operator ==(Object other) =>
      other is LinkParameter && other.name == name && other.value == value;

  @override
  int get hashCode => Object.hash(name, value);

  @override
  String toString() => '$name=$value';
}

@immutable
class LinkReport {
  const LinkReport({
    required this.uri,
    required this.host,
    required this.asciiHost,
    required this.parameters,
    required this.warnings,
    this.openSocialMedia = true,
  });

  /// Exactly what the browser gets. The host is in the ASCII form.
  final Uri uri;

  /// The host as people read it.
  final String host;
  final String asciiHost;
  final List<LinkParameter> parameters;

  /// In the order of [LinkWarning]: the most important first.
  final List<LinkWarning> warnings;

  /// The choice of the user in the settings.
  final bool openSocialMedia;

  /// The user turned off links like this one.
  bool get isOffInSettings =>
      !openSocialMedia && warnings.contains(LinkWarning.socialMedia);

  RiskLevel get level => warnings.contains(LinkWarning.blocklisted)
      ? RiskLevel.danger
      : warnings.isEmpty
      ? RiskLevel.ok
      : RiskLevel.caution;

  bool get canOpen => level != RiskLevel.danger && !isOffInSettings;
}

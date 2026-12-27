import 'package:i18n_extension/i18n_extension.dart';

extension AboutPageStrings on String {
  String get i18n => localize(this, _t);
}

final _t =
    Translations.byText('en') +
    {'en': 'About', 'pl': 'O aplikacji'} +
    {'en': 'Version', 'pl': 'Wersja'} +
    {
      'en': 'Buba reads QR codes and shows where a link goes before you open it. It warns about dangerous sites, but it cannot know all of them.',
      'pl': 'Buba czyta kody QR i pokazuje, dokąd prowadzi link, zanim go otworzysz. Ostrzega przed niebezpiecznymi stronami, ale nie zna wszystkich.',
    } +
    {
      'en': 'No ads, no account, no tracking. Your codes stay on this phone.',
      'pl': 'Bez reklam, bez konta, bez śledzenia. Twoje kody zostają w tym telefonie.',
    } +
    {
      'en': 'Buba is free and open source (GNU GPL v3 or later). Everybody can read the code, check it and improve it.',
      'pl': 'Buba jest darmowa i open source (GNU GPL v3 lub nowsza). Każdy może przeczytać kod, sprawdzić go i ulepszyć.',
    } +
    {'en': 'Source code on GitHub', 'pl': 'Kod źródłowy na GitHubie'} +
    {
      'en': 'No app can open this link',
      'pl': 'Żadna aplikacja nie może otworzyć tego linku',
    };

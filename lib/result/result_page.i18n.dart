import 'package:i18n_extension/i18n_extension.dart';

import '../link_safety/link_report.dart';

extension ResultPageStrings on String {
  String get i18n => localize(this, _t);
}

String warningText(LinkWarning warning) => switch (warning) {
  LinkWarning.blocklisted =>
    'This site is on a list of dangerous sites. It can steal your money or data.'
        .i18n,
  LinkWarning.blocklistUnavailable =>
    'Buba could not check all lists of dangerous sites. Connect to the internet and look at the lists in the settings.'
        .i18n,
  LinkWarning.notEncrypted =>
    'The connection is not private. Do not type passwords or card numbers there.'
        .i18n,
  LinkWarning.misleadingUserInfo =>
    'The address pretends to be another site. The real site is shown above.'
        .i18n,
  LinkWarning.mixedAlphabets =>
    'The name mixes letters from different alphabets. Fake sites often do this.'
        .i18n,
  LinkWarning.specialLetters =>
    'The name has special letters. Check that it is not a copy of a site you know.'
        .i18n,
  LinkWarning.numericAddress =>
    'The address is a number or a device in the local network, not a normal site.'
        .i18n,
  LinkWarning.unusualPort => 'The address uses an unusual port number.'.i18n,
  LinkWarning.socialMedia =>
    'This is social media or a video site. Anybody can publish there. Do not give your data to strangers.'
        .i18n,
  LinkWarning.shortener =>
    'This is a short link. It hides the site that will really open.'.i18n,
  LinkWarning.programFile =>
    'The link downloads a program. Do not install it if you do not know it.'
        .i18n,
  LinkWarning.nestedLink =>
    'Another address is hidden in the link. You can end up on a different site.'
        .i18n,
  LinkWarning.encodedData =>
    'The link has a long block of coded data. It can identify you.'.i18n,
  LinkWarning.sensitiveParameter =>
    'The link has something like a password or a secret key. Do not share it.'
        .i18n,
  LinkWarning.hiddenCharacters =>
    'The link has invisible characters. They can hide the real content.'.i18n,
};

final _t =
    Translations.byText('en') +
    {'en': 'QR code', 'pl': 'Kod QR'} +
    {'en': 'Copy', 'pl': 'Kopiuj'} +
    {'en': 'Copy password', 'pl': 'Kopiuj hasło'} +
    {'en': 'Copied', 'pl': 'Skopiowano'} +
    {'en': 'Open', 'pl': 'Otwórz'} +
    {'en': 'No danger found', 'pl': 'Nie wykryto zagrożeń'} +
    {'en': 'Be careful', 'pl': 'Uważaj'} +
    {'en': 'Dangerous! Do not open', 'pl': 'Niebezpieczne! Nie otwieraj'} +
    {'en': 'This link leads to', 'pl': 'Ten link prowadzi do'} +
    {'en': 'What to watch out for', 'pl': 'Na co uważać'} +
    {'en': 'Data sent in the link', 'pl': 'Dane wysyłane w linku'} +
    {'en': '(empty)', 'pl': '(puste)'} +
    {'en': 'Full address', 'pl': 'Pełny adres'} +
    {
      'en': 'No app can open this link',
      'pl': 'Żadna aplikacja nie może otworzyć tego linku',
    } +
    {
      'en': 'Do you know this site and want to open it?',
      'pl': 'Czy znasz tę stronę i chcesz ją otworzyć?',
    } +
    {'en': 'No, go back', 'pl': 'Nie, wróć'} +
    {'en': 'Yes, open', 'pl': 'Tak, otwórz'} +
    {
      'en': 'This link is broken or fake. Buba will not open it',
      'pl': 'Ten link jest uszkodzony lub fałszywy. Buba go nie otworzy',
    } +
    {
      'en': 'This code wants to start another app. Buba will not open it',
      'pl': 'Ten kod chce uruchomić inną aplikację. Buba go nie otworzy',
    } +
    {'en': 'Type', 'pl': 'Typ'} +
    {'en': 'Content', 'pl': 'Treść'} +
    {'en': 'Text', 'pl': 'Tekst'} +
    {'en': 'Phone number', 'pl': 'Numer telefonu'} +
    {'en': 'Number', 'pl': 'Numer'} +
    {'en': 'Text message (SMS)', 'pl': 'Wiadomość SMS'} +
    {'en': 'Message', 'pl': 'Wiadomość'} +
    {'en': 'E-mail', 'pl': 'E-mail'} +
    {'en': 'Address', 'pl': 'Adres'} +
    {'en': 'Subject', 'pl': 'Temat'} +
    {'en': 'Wi-Fi network', 'pl': 'Sieć Wi-Fi'} +
    {'en': 'Name', 'pl': 'Nazwa'} +
    {'en': 'Password', 'pl': 'Hasło'} +
    {'en': 'Security', 'pl': 'Zabezpieczenia'} +
    {
      'en': 'This network has no password. Other people can see what you do there.',
      'pl': 'Ta sieć nie ma hasła. Inne osoby mogą widzieć, co w niej robisz.',
    } +
    {
      'en': 'This site is on a list of dangerous sites. It can steal your money or data.',
      'pl': 'Ta strona jest na liście niebezpiecznych stron. Może ukraść Twoje pieniądze lub dane.',
    } +
    {
      'en': 'Buba could not check all lists of dangerous sites. Connect to the internet and look at the lists in the settings.',
      'pl': 'Buba nie może sprawdzić wszystkich list niebezpiecznych stron. Połącz się z internetem i zajrzyj do list w ustawieniach.',
    } +
    {
      'en': 'The connection is not private. Do not type passwords or card numbers there.',
      'pl': 'Połączenie nie jest prywatne. Nie wpisuj tam haseł ani numerów kart.',
    } +
    {
      'en': 'The address pretends to be another site. The real site is shown above.',
      'pl': 'Adres udaje inną stronę. Prawdziwa strona jest pokazana powyżej.',
    } +
    {
      'en': 'The name mixes letters from different alphabets. Fake sites often do this.',
      'pl': 'Nazwa miesza litery z różnych alfabetów. Fałszywe strony często tak robią.',
    } +
    {
      'en': 'The name has special letters. Check that it is not a copy of a site you know.',
      'pl': 'Nazwa ma nietypowe litery. Sprawdź, czy nie udaje strony, którą znasz.',
    } +
    {
      'en': 'The address is a number or a device in the local network, not a normal site.',
      'pl': 'Adres to numer albo urządzenie w sieci lokalnej, a nie zwykła strona.',
    } +
    {
      'en': 'The address uses an unusual port number.',
      'pl': 'Adres używa nietypowego numeru portu.',
    } +
    {
      'en': 'This is social media or a video site. Anybody can publish there. Do not give your data to strangers.',
      'pl': 'To portal społecznościowy lub z filmami. Każdy może tam coś opublikować. Nie podawaj swoich danych obcym.',
    } +
    {
      'en': 'Social media and video links are off in the settings. Buba will not open this one.',
      'pl': 'Linki do portali społecznościowych i filmów są wyłączone w ustawieniach. Buba nie otworzy tego linku.',
    } +
    {
      'en': 'This is a short link. It hides the site that will really open.',
      'pl': 'To jest skrócony link. Ukrywa stronę, która naprawdę się otworzy.',
    } +
    {
      'en': 'The link downloads a program. Do not install it if you do not know it.',
      'pl': 'Link pobiera program. Nie instaluj go, jeśli go nie znasz.',
    } +
    {
      'en': 'Another address is hidden in the link. You can end up on a different site.',
      'pl': 'W linku jest ukryty inny adres. Możesz trafić na zupełnie inną stronę.',
    } +
    {
      'en': 'The link has a long block of coded data. It can identify you.',
      'pl': 'Link ma długi blok zakodowanych danych. Mogą Cię identyfikować.',
    } +
    {
      'en': 'The link has something like a password or a secret key. Do not share it.',
      'pl': 'Link zawiera coś w rodzaju hasła lub tajnego klucza. Nie udostępniaj go.',
    } +
    {
      'en':
          'The link has invisible characters. They can hide the real content.',
      'pl': 'Link ma niewidoczne znaki. Mogą ukrywać prawdziwą treść.',
    };

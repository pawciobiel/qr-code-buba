import 'package:i18n_extension/i18n_extension.dart';

extension SettingsPageStrings on String {
  String get i18n => localize(this, _t);
}

final _t =
    Translations.byText('en') +
    {'en': 'Settings', 'pl': 'Ustawienia'} +
    {'en': 'Colours', 'pl': 'Kolory'} +
    {'en': 'Green', 'pl': 'Zielony'} +
    {'en': 'Pink', 'pl': 'Różowy'} +
    {'en': 'Dark', 'pl': 'Ciemny'} +
    {'en': 'Language', 'pl': 'Język'} +
    {'en': 'Same as the phone', 'pl': 'Taki jak w telefonie'} +
    {'en': 'Social media and videos', 'pl': 'Portale społecznościowe i filmy'} +
    {
      'en': 'Allow social media and video links',
      'pl': 'Pozwól otwierać portale społecznościowe i filmy',
    } +
    {
      'en': 'Facebook, Instagram, TikTok, YouTube and others. Buba always warns first.',
      'pl': 'Facebook, Instagram, TikTok, YouTube i inne. Buba zawsze najpierw ostrzega.',
    } +
    {'en': 'Lists of dangerous sites', 'pl': 'Listy niebezpiecznych stron'} +
    {'en': 'Not downloaded yet', 'pl': 'Jeszcze nie pobrano'} +
    {'en': 'Off', 'pl': 'Wyłączona'} +
    {'en': 'Sites', 'pl': 'Liczba stron'} +
    {'en': 'Checked', 'pl': 'Sprawdzono'} +
    {'en': 'Update now', 'pl': 'Aktualizuj teraz'} +
    {'en': 'The lists are up to date', 'pl': 'Listy są aktualne'} +
    {'en': 'Could not download', 'pl': 'Nie udało się pobrać'} +
    {
      'en': 'The other lists are up to date.',
      'pl': 'Pozostałe listy są aktualne.',
    } +
    {
      'en': 'Check the internet and try again.',
      'pl': 'Sprawdź internet i spróbuj ponownie.',
    } +
    {'en': 'Privacy', 'pl': 'Prywatność'} +
    {
      'en': 'Your codes stay on this phone. Buba uses the internet only to download the lists of dangerous sites.',
      'pl': 'Twoje kody zostają w tym telefonie. Buba używa internetu tylko do pobierania list niebezpiecznych stron.',
    } +
    {'en': 'About', 'pl': 'O aplikacji'} +
    {'en': 'Licences', 'pl': 'Licencje'};

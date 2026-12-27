import 'package:i18n_extension/i18n_extension.dart';

extension ScannerPageStrings on String {
  String get i18n => localize(this, _t);
}

final _t =
    Translations.byText('en') +
    {
      'en': 'Point the camera at a QR code and press Scan',
      'pl': 'Skieruj aparat na kod QR i naciśnij Skanuj',
    } +
    {'en': 'Scan', 'pl': 'Skanuj'} +
    {
      'en': 'Buba sees no QR code. Come closer and try again.',
      'pl': 'Buba nie widzi kodu QR. Podejdź bliżej i spróbuj ponownie.',
    } +
    {
      'en': 'There are several codes here. Which one do you want to check?',
      'pl': 'Jest tu kilka kodów. Który chcesz sprawdzić?',
    } +
    {'en': 'Light', 'pl': 'Latarka'} +
    {'en': 'History', 'pl': 'Historia'} +
    {'en': 'Settings', 'pl': 'Ustawienia'} +
    {
      'en': 'Buba needs the camera to see QR codes. Allow the camera in the settings.',
      'pl': 'Buba potrzebuje aparatu, żeby widzieć kody QR. Zezwól na aparat w ustawieniach.',
    } +
    {
      'en': 'The camera does not work now. Close other apps that use it and try again.',
      'pl': 'Aparat teraz nie działa. Zamknij inne aplikacje, które go używają, i spróbuj ponownie.',
    } +
    {'en': 'Open settings', 'pl': 'Otwórz ustawienia'} +
    {'en': 'Try again', 'pl': 'Spróbuj ponownie'};

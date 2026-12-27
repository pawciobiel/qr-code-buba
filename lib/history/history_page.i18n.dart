import 'package:i18n_extension/i18n_extension.dart';

extension HistoryPageStrings on String {
  String get i18n => localize(this, _t);
}

final _t =
    Translations.byText('en') +
    {'en': 'History', 'pl': 'Historia'} +
    {'en': 'No codes yet', 'pl': 'Nie ma jeszcze kodów'} +
    {'en': 'Delete all', 'pl': 'Usuń wszystko'} +
    {'en': 'Delete the whole history?', 'pl': 'Usunąć całą historię?'} +
    {'en': 'Delete', 'pl': 'Usuń'} +
    {'en': 'Keep', 'pl': 'Zostaw'};

import '../../data/database.dart';

const _maxShopNameLength = 80;
const _maxNoteLength = 500;

String? validateShopName(String? value) {
  final length = (value ?? '').trim().runes.length;
  if (length == 0) return 'Enter a shop name';
  if (length > _maxShopNameLength) {
    return 'Use $_maxShopNameLength characters or fewer';
  }
  return null;
}

String? validateOutcome(VisitOutcome? value) =>
    value == null ? 'Choose an outcome' : null;

String? validateNote(String? value) {
  if ((value ?? '').runes.length > _maxNoteLength) {
    return 'Use $_maxNoteLength characters or fewer';
  }
  return null;
}

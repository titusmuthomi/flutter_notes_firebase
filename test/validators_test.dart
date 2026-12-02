import 'package:flutter_test/flutter_test.dart';
import 'package:tito_notes_firebase/validators.dart';

void main() {
  test('validateEmail', () {
    expect(validateEmail(''), isNotNull);
    expect(validateEmail('nope'), isNotNull);
    expect(validateEmail(' a@b.co '), isNull);
  });

  test('validatePassword', () {
    expect(validatePassword(''), isNotNull);
    expect(validatePassword('12345'), isNotNull);
    expect(validatePassword('123456'), isNull);
  });

  test('validateTitle', () {
    expect(validateTitle('  '), isNotNull);
    expect(validateTitle(null), isNotNull);
    expect(validateTitle('hi'), isNull);
  });

  test('formatDate pads fields', () {
    expect(formatDate(DateTime(2024, 3, 5)), '2024-03-05');
  });

  test('parseTags normalizes, dedupes and drops hashes', () {
    expect(parseTags(''), isEmpty);
    expect(parseTags('Work, #ideas  work,,'), ['work', 'ideas']);
  });
}

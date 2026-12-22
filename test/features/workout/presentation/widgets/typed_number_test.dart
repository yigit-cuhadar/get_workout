import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/workout/presentation/widgets/typed_number.dart';

void main() {
  test('reads the digits and the marks of every language', () {
    for (final (text, value) in const [
      ('82.5', 82.5),
      ('82,5', 82.5),
      ('٨٢٫٥', 82.5),
      ('۸۲٫۵', 82.5),
      ('८२.५', 82.5),
      ('1 000', 1000.0),
      ('1\u00a0000', 1000.0),
      ("1'000,5", 1000.5),
      ('1.000,5', 1000.5),
      ('5.', 5.0),
    ]) {
      expect(typedNumber(text), value, reason: text);
    }
    expect(typedNumber(''), isNull);
    expect(typedNumber('.'), isNull);
  });

  test('lets nothing in that is no weight or count', () {
    String after(String text, {bool decimal = true}) =>
        TypedNumberFormatter(decimal: decimal)
            .formatEditUpdate(
              const TextEditingValue(text: '8'),
              TextEditingValue(text: text),
            )
            .text;
    for (final text in ['NaN', 'Infinity', '-5', '1e3', '1234567']) {
      expect(after(text), '8', reason: text);
    }
    expect(after('82,5'), '82,5');
    expect(after('٨٢'), '٨٢');
    expect(after(''), '');
    expect(after('8.5', decimal: false), '8');
  });
}

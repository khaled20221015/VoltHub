import 'package:flutter/services.dart';

// Formatters shape what is typed into a field while it is being typed, so a
// wrong character never appears in the first place.
//
// Used by: TopUpForm. They are not widgets; they are handed to a text field
// through its inputFormatters list.

/// Keeps digits only, at most 16, in groups of four.
///
///   typed "4242424242424242"  ->  shows "4242 4242 4242 4242"
class CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final capped = digits.length > 16 ? digits.substring(0, 16) : digits;

    final buffer = StringBuffer();

    for (var i = 0; i < capped.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(capped[i]);
    }

    final text = buffer.toString();

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Keeps four digits and puts the slash in.
///
///   typed "0829"  ->  shows "08/29"
class ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final capped = digits.length > 4 ? digits.substring(0, 4) : digits;

    final text = capped.length <= 2
        ? capped
        : '${capped.substring(0, 2)}/${capped.substring(2)}';

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Lets through a money amount: up to 6 digits, then at most 2 decimals.
/// Anything else is refused and the field keeps what it had.
///
///   allowed:      999999   10   10.5   10.50
///   not allowed:  -10      10.555      10.5.5
class MoneyFormatter extends TextInputFormatter {
  static final _allowed = RegExp(r'^\d{0,6}(\.\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    return _allowed.hasMatch(newValue.text) ? newValue : oldValue;
  }
}

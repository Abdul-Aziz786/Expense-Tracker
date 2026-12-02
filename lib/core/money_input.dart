/// Shared money-text policy. Widgets pass raw text to provider commands; the
/// provider uses these helpers to convert it to integer cents.
class MoneyInput {
  const MoneyInput._();

  static int? tryParseCents(String text) {
    final normalized = text.trim().replaceAll(',', '');
    if (normalized.isEmpty) return null;
    final value = double.tryParse(normalized);
    if (value == null || !value.isFinite) return null;
    return (value * 100).round();
  }

  static int parseCents(String text) {
    final cents = tryParseCents(text);
    if (cents == null) throw const FormatException('Enter a Valid Amount');
    return cents;
  }

  static int centsOrZero(String text) => tryParseCents(text) ?? 0;

  static int? optionalCents(String text) =>
      text.trim().isEmpty ? null : (tryParseCents(text) ?? 0);

  static String? validate(String text) {
    final cents = tryParseCents(text);
    if (cents == null || cents <= 0) return 'Enter a Valid Amount';
    return null;
  }

  static String displayText(int cents) => (cents / 100).toStringAsFixed(2);
}

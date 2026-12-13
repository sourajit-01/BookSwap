/// Reusable form validators. Each returns an error message, or null when valid
/// (that is the contract Flutter's `TextFormField.validator` expects).
class Validators {
  static String? required(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) return '$fieldName is required';
    return null;
  }

  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Name is required';
    if (text.length < 2) return 'Name must be at least 2 characters';
    return null;
  }

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email is required';
    if (!_emailPattern.hasMatch(text)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Password is required';
    if (text.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String normalizeIsbn(String value) =>
      value.toUpperCase().replaceAll(RegExp(r'[\s-]+'), '');

  static String? isbn(String? value) {
    final code = normalizeIsbn(value ?? '');
    if (code.isEmpty) return null;
    if (RegExp(r'^[0-9]{9}[0-9X]$').hasMatch(code)) {
      final check = [
        for (var i = 0; i < 10; i++)
          (code[i] == 'X' ? 10 : int.parse(code[i])) * (10 - i),
      ].reduce((a, b) => a + b);
      if (check % 11 == 0) return null;
    }
    if (RegExp(r'^97[89][0-9]{10}$').hasMatch(code)) {
      var sum = 0;
      for (var i = 0; i < 13; i++) {
        sum += int.parse(code[i]) * (i.isEven ? 1 : 3);
      }
      if (sum % 10 == 0) return null;
    }
    return 'Enter a valid ISBN-10 or ISBN-13';
  }

  static String? price(String? value) {
    final number = double.tryParse(value?.trim() ?? '');
    if (number == null || !number.isFinite) return 'Enter a valid price';
    if (number <= 0) return 'Price must be greater than 0';
    return null;
  }

  static String? originalPrice(String? value, String? sellingValue) {
    if (value == null || value.trim().isEmpty) return null;
    final valid = price(value);
    if (valid != null) return valid;
    final selling = double.tryParse(sellingValue?.trim() ?? '');
    if (selling != null &&
        selling.isFinite &&
        double.parse(value.trim()) < selling) {
      return 'Must be at least the selling price';
    }
    return null;
  }

  static String? minLength(String? value, int min, String fieldName) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '$fieldName is required';
    if (text.length < min) return '$fieldName must be at least $min characters';
    return null;
  }
}

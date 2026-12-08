class AppValidators {
  AppValidators._();

  static String? requiredText(
    String? value, {
    String fieldName = 'This field',
    int minLength = 1,
    int maxLength = 200,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$fieldName is required.';
    }
    if (trimmed.length < minLength) {
      return '$fieldName must be at least $minLength characters.';
    }
    if (trimmed.length > maxLength) {
      return '$fieldName cannot exceed $maxLength characters.';
    }
    return null;
  }

  static String? optionalUrl(String? value, {String fieldName = 'URL'}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        !uri.hasScheme ||
        (!uri.isScheme('http') && !uri.isScheme('https'))) {
      return 'Enter a valid http:// or https:// $fieldName.';
    }
    return null;
  }

  static String? semanticVersion(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Version number is required.';
    }
    final regex = RegExp(r'^v?\d+\.\d+\.\d+(-[0-9A-Za-z.-]+)?$');
    if (!regex.hasMatch(trimmed)) {
      return 'Use semantic versioning (e.g., 1.0.0 or 1.2.0-beta.1).';
    }
    return null;
  }
}

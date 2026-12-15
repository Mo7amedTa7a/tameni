/// Supported dual-experience modes in Tameni.
enum AppMode {
  elder('elder'),
  caregiver('caregiver');

  const AppMode(this.code);
  final String code;

  static AppMode fromCode(String? code) {
    for (final mode in values) {
      if (mode.code == code) {
        return mode;
      }
    }
    return AppMode.elder;
  }
}

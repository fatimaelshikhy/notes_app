/// Returns a simplified copy of [text], used only to compare texts in search.
/// Example: 'أحمد' and 'احمد' both become 'احمد'.
String normalizeSearchText(String text) {
  return text
      .trim()
      .toLowerCase()
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');
}

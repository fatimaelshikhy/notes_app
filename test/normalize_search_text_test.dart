import 'package:flutter_test/flutter_test.dart';
import 'package:notes_app/helpers/normalize_search_text.dart';

void main() {
  test('all alef forms become one letter', () {
    for (final word in ['أحمد', 'إحمد', 'آحمد', 'احمد']) {
      expect(normalizeSearchText(word), 'احمد');
    }
  });

  test('taa marbuta and haa become one letter', () {
    expect(normalizeSearchText('مكتبة'), normalizeSearchText('مكتبه'));
  });

  test('alef maqsura and yaa become one letter', () {
    expect(normalizeSearchText('مستشفى'), normalizeSearchText('مستشفي'));
  });

  test('letter case and outer spaces are ignored', () {
    expect(normalizeSearchText('  ShopPing List '), 'shopping list');
  });

  test('empty text and spaces become empty', () {
    expect(normalizeSearchText(''), '');
    expect(normalizeSearchText('   '), '');
  });
}

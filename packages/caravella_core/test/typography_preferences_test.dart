import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// #874: the font choice in SharedPreferences.
void main() {
  test('the choice is saved and read back; unknown values fall back', () async {
    SharedPreferences.setMockInitialValues({});
    expect((await TypographyPreferences.load()).font, AppFont.caravella);
    await TypographyPreferences.saveFont(AppFont.readable);
    final back = await TypographyPreferences.load();
    expect(back.font, AppFont.readable);
    expect(AppFont.parse('comic'), AppFont.caravella);
  });
}

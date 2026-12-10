import 'package:flutter_test/flutter_test.dart';
import 'package:gamezone/core/theme/app_theme.dart';

void main() {
  test('GameZone theme uses dark mode', () {
    expect(AppTheme.darkTheme.brightness.name, 'dark');
  });
}

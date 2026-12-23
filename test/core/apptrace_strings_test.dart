import 'package:apptrace_flutter/apptrace_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTraceStrings', () {
    test('returns English strings by default', () {
      final s = AppTraceStrings.of(AppTraceLanguage.english);
      expect(s.language, AppTraceLanguage.english);
      expect(s.tabFeed, 'Feed');
      expect(s.tabMocks, 'Mocks');
      expect(s.tabSettings, 'Settings');
      expect(s.live, 'Live');
    });

    test('returns Bangla strings for AppTraceLanguage.bangla', () {
      final s = AppTraceStrings.of(AppTraceLanguage.bangla);
      expect(s.language, AppTraceLanguage.bangla);
      expect(s.tabFeed, 'ফিড');
      expect(s.tabMocks, 'মকস');
      expect(s.tabSettings, 'সেটিংস');
      expect(s.live, 'লাইভ');
      expect(s.mockEngineTitle, 'এপিআই মক ইঞ্জিন');
    });

    test('AppTraceSettings supports updating language', () {
      const initial = AppTraceSettings();
      expect(initial.language, AppTraceLanguage.english);

      final updated = initial.copyWith(language: AppTraceLanguage.bangla);
      expect(updated.language, AppTraceLanguage.bangla);
    });
  });
}

import 'package:apptrace_flutter/apptrace_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    AppTrace.init(config: const AppTraceConfig(enabled: true, maxLogs: 50));
    AppTrace.resume();
    AppTrace.clearAll();
    AppTrace.instance.mockStore.clear();
    AppTrace.updateSettings((_) => const AppTraceSettings());
  });

  group('Riverpod providers', () {
    test('appTraceSettingsProvider updates and reflects settings changes', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        container.read(appTraceSettingsProvider).themeMode,
        ThemeMode.system,
      );
      container
          .read(appTraceSettingsProvider.notifier)
          .update(
            (s) => s.copyWith(themeMode: ThemeMode.dark, compactDensity: true),
          );

      final next = container.read(appTraceSettingsProvider);
      expect(next.themeMode, ThemeMode.dark);
      expect(next.compactDensity, isTrue);
    });

    test('appTracePausedProvider handles pause, resume, and toggle', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(appTracePausedProvider.notifier);
      expect(container.read(appTracePausedProvider), isFalse);

      notifier.pause();
      expect(container.read(appTracePausedProvider), isTrue);

      notifier.resume();
      expect(container.read(appTracePausedProvider), isFalse);

      notifier.toggle();
      expect(container.read(appTracePausedProvider), isTrue);
    });

    test(
      'appTraceAlertCountProvider counts failed HTTP + crashes + ANRs',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        AppTrace.instance.store.add(
          NetworkLog(
            id: 'ok',
            method: 'GET',
            url: 'https://a.io/ok',
            requestTime: DateTime(2026, 1, 1),
            statusCode: 200,
          ),
        );
        AppTrace.instance.store.add(
          NetworkLog(
            id: 'err',
            method: 'GET',
            url: 'https://a.io/err',
            requestTime: DateTime(2026, 1, 1),
            statusCode: 500,
          ),
        );
        AppTrace.logEvent('tap_button');
        AppTrace.logCrash(StateError('boom'), StackTrace.current);
        AppTrace.logAnr('blocked', blockedMs: 5000);

        await Future<void>.delayed(Duration.zero);
        expect(container.read(appTraceAlertCountProvider), 3);
      },
    );

    test(
      'repository provider can be overridden with custom implementation',
      () {
        final customStore = InMemoryNetworkLogRepository(maxLogs: 5);
        addTearDown(customStore.dispose);

        final container = ProviderContainer(
          overrides: [
            networkLogRepositoryProvider.overrideWithValue(customStore),
          ],
        );
        addTearDown(container.dispose);

        expect(
          identical(container.read(networkLogRepositoryProvider), customStore),
          isTrue,
        );
      },
    );
  });
}

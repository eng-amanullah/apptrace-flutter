import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';

/// Type-safe, zero-dependency localization table for **English (`en`)** and
/// **Bangla (`bn`)**.
///
/// Additional languages can be added simply by extending [AppTraceLanguage]
/// and providing a corresponding [AppTraceStrings] instance.
class AppTraceStrings {
  final AppTraceLanguage language;

  // Header & navigation
  final String live;
  final String paused;
  final String exportSession;
  final String pauseCapture;
  final String resumeCapture;
  final String clearFeed;
  final String tabFeed;
  final String tabMocks;
  final String tabDb;
  final String tabSettings;

  // Feed tab
  final String bubbleAndNotifActive;
  final String bubbleActive;
  final String notifActive;
  final String overlayDisabled;
  final String customize;
  final String summaryApi;
  final String summaryCrash;
  final String summaryAnr;
  final String summaryEvents;
  final String searchFeedHint;
  final String filterAll;
  final String filterHttp;
  final String filterCrashes;
  final String filterAnr;
  final String filterEvents;
  final String noMatchingActions;

  // Mocks tab
  final String mockEngineTitle;
  final String mockEngineSubtitle;
  final String newRule;
  final String activeSuffix;
  final String noMockRules;
  final String noMockRulesHint;
  final String simulatedDelay;
  final String intercepting;
  final String bypassed;

  // Settings tab
  final String languageTitle;
  final String themeTitle;
  final String themeLight;
  final String themeDark;
  final String themeSystem;
  final String compactDensityTitle;
  final String compactDensitySubtitle;
  final String launcherTitle;
  final String floatingBubbleTitle;
  final String floatingBubbleSubtitle;
  final String persistentNotifTitle;
  final String persistentNotifSubtitle;
  final String vibrateOnAlertTitle;
  final String vibrateOnAlertSubtitle;
  final String bubbleDockPosition;
  final String capturePrivacyTitle;
  final String retentionPeriod;
  final String maxBodyLength;
  final String anrWatchdog;
  final String redactedHeaders;
  final String deviceStudio;
  final String biometricLockTitle;
  final String biometricLockSubtitle;
  final String gracePeriod;
  final String pruneExpired;
  final String mockBadge;

  const AppTraceStrings._({
    required this.language,
    required this.live,
    required this.paused,
    required this.exportSession,
    required this.pauseCapture,
    required this.resumeCapture,
    required this.clearFeed,
    required this.tabFeed,
    required this.tabMocks,
    required this.tabDb,
    required this.tabSettings,
    required this.bubbleAndNotifActive,
    required this.bubbleActive,
    required this.notifActive,
    required this.overlayDisabled,
    required this.customize,
    required this.summaryApi,
    required this.summaryCrash,
    required this.summaryAnr,
    required this.summaryEvents,
    required this.searchFeedHint,
    required this.filterAll,
    required this.filterHttp,
    required this.filterCrashes,
    required this.filterAnr,
    required this.filterEvents,
    required this.noMatchingActions,
    required this.mockEngineTitle,
    required this.mockEngineSubtitle,
    required this.newRule,
    required this.activeSuffix,
    required this.noMockRules,
    required this.noMockRulesHint,
    required this.simulatedDelay,
    required this.intercepting,
    required this.bypassed,
    required this.languageTitle,
    required this.themeTitle,
    required this.themeLight,
    required this.themeDark,
    required this.themeSystem,
    required this.compactDensityTitle,
    required this.compactDensitySubtitle,
    required this.launcherTitle,
    required this.floatingBubbleTitle,
    required this.floatingBubbleSubtitle,
    required this.persistentNotifTitle,
    required this.persistentNotifSubtitle,
    required this.vibrateOnAlertTitle,
    required this.vibrateOnAlertSubtitle,
    required this.bubbleDockPosition,
    required this.capturePrivacyTitle,
    required this.retentionPeriod,
    required this.maxBodyLength,
    required this.anrWatchdog,
    required this.redactedHeaders,
    required this.deviceStudio,
    required this.biometricLockTitle,
    required this.biometricLockSubtitle,
    required this.gracePeriod,
    required this.pruneExpired,
    required this.mockBadge,
  });

  static const AppTraceStrings english = AppTraceStrings._(
    language: AppTraceLanguage.english,
    live: 'Live',
    paused: 'Paused',
    exportSession: 'Export session (HAR / JSON / QA summary)',
    pauseCapture: 'Pause capture',
    resumeCapture: 'Resume capture',
    clearFeed: 'Clear feed',
    tabFeed: 'Feed',
    tabMocks: 'Mocks',
    tabDb: 'DB',
    tabSettings: 'Settings',
    bubbleAndNotifActive: 'Notification & floating bubble active',
    bubbleActive: 'Floating bubble active',
    notifActive: 'Persistent notification active',
    overlayDisabled: 'Overlay & notification disabled',
    customize: 'Customize',
    summaryApi: 'API',
    summaryCrash: 'CRASH',
    summaryAnr: 'ANR',
    summaryEvents: 'EVENTS',
    searchFeedHint: 'Filter URL, status, crash, or event...',
    filterAll: 'All',
    filterHttp: 'HTTP',
    filterCrashes: 'Crashes',
    filterAnr: 'ANR',
    filterEvents: 'Events',
    noMatchingActions: 'No matching actions captured.',
    mockEngineTitle: 'API Mock Engine',
    mockEngineSubtitle:
        'Intercept matching requests and return custom JSON or errors.',
    newRule: 'New Rule',
    activeSuffix: 'active',
    noMockRules: 'No mock rules configured yet.',
    noMockRulesHint: 'Tap "New Rule" to intercept Dio or http requests.',
    simulatedDelay: 'Simulated delay',
    intercepting: 'Intercepting',
    bypassed: 'Bypassed',
    languageTitle: 'Language',
    themeTitle: 'Theme & Appearance',
    themeLight: 'Light',
    themeDark: 'Dark',
    themeSystem: 'System',
    compactDensityTitle: 'Compact Feed Density',
    compactDensitySubtitle: 'Show more transactions per screen',
    launcherTitle: 'Launcher & Notification',
    floatingBubbleTitle: 'Floating In-App Bubble',
    floatingBubbleSubtitle: 'Draggable overlay icon in host app',
    persistentNotifTitle: 'Persistent Notification',
    persistentNotifSubtitle: 'Live HTTP & crash count in shade',
    vibrateOnAlertTitle: 'Vibrate on Crash / ANR',
    vibrateOnAlertSubtitle: 'Trigger haptic feedback on fatal errors or stalls',
    bubbleDockPosition: 'Bubble Dock Position',
    capturePrivacyTitle: 'Capture & Privacy',
    retentionPeriod: 'Retention Period',
    maxBodyLength: 'Max Body Length',
    anrWatchdog: 'ANR Watchdog',
    redactedHeaders: 'Redacted Headers',
    deviceStudio: 'Device Studio',
    biometricLockTitle: 'Biometric Lock',
    biometricLockSubtitle: 'Require authentication before opening Inspector Hub',
    gracePeriod: 'Grace Period',
    pruneExpired: 'Prune Expired',
    mockBadge: 'MOCK',
  );

  static const AppTraceStrings bangla = AppTraceStrings._(
    language: AppTraceLanguage.bangla,
    live: 'লাইভ',
    paused: 'বিরতি',
    exportSession: 'সেশন এক্সপোর্ট (HAR / JSON / QA রিপোর্ট)',
    pauseCapture: 'ক্যাপচার থামান',
    resumeCapture: 'ক্যাপচার চালু করুন',
    clearFeed: 'ফিড মুছুন',
    tabFeed: 'ফিড',
    tabMocks: 'মকস',
    tabDb: 'ডিবি',
    tabSettings: 'সেটিংস',
    bubbleAndNotifActive: 'নোটিফিকেশন ও ফ্লোটিং বাবল চালু',
    bubbleActive: 'ফ্লোটিং বাবল চালু',
    notifActive: 'স্থায়ী নোটিফিকেশন চালু',
    overlayDisabled: 'ওভারলে ও নোটিফিকেশন বন্ধ',
    customize: 'কাস্টমাইজ',
    summaryApi: 'এপিআই',
    summaryCrash: 'ক্র্যাশ',
    summaryAnr: 'এএনআর',
    summaryEvents: 'ইভেন্ট',
    searchFeedHint: 'URL, স্ট্যাটাস, ক্র্যাশ বা ইভেন্ট খুঁজুন...',
    filterAll: 'সব',
    filterHttp: 'HTTP',
    filterCrashes: 'ক্র্যাশ',
    filterAnr: 'ANR',
    filterEvents: 'ইভেন্ট',
    noMatchingActions: 'কোনো মিল থাকা অ্যাকশন পাওয়া যায়নি।',
    mockEngineTitle: 'এপিআই মক ইঞ্জিন',
    mockEngineSubtitle:
        'মিল থাকা রিকোয়েস্ট ইন্টারসেপ্ট করে কাস্টম JSON বা এরর দিন।',
    newRule: 'নতুন রুল',
    activeSuffix: 'সক্রিয়',
    noMockRules: 'এখনও কোনো মক রুল যোগ করা হয়নি।',
    noMockRulesHint:
        'Dio বা http রিকোয়েস্ট ইন্টারসেপ্ট করতে "নতুন রুল"-এ ট্যাপ করুন।',
    simulatedDelay: 'বিলম্ব সময়',
    intercepting: 'সক্রিয়',
    bypassed: 'বাইপাসড',
    languageTitle: 'ভাষা (Language)',
    themeTitle: 'থিম ও অ্যাপিয়ারেন্স',
    themeLight: 'লাইট',
    themeDark: 'ডার্ক',
    themeSystem: 'সিস্টেম',
    compactDensityTitle: 'কমপ্যাক্ট ফিড',
    compactDensitySubtitle: 'এক স্ক্রিনে বেশি ট্রানজ্যাকশন দেখান',
    launcherTitle: 'লঞ্চার ও নোটিফিকেশন',
    floatingBubbleTitle: 'ফ্লোটিং ইন-অ্যাপ বাবল',
    floatingBubbleSubtitle: 'অ্যাপের উপর ড্র্যাগযোগ্য আইকন',
    persistentNotifTitle: 'স্থায়ী নোটিফিকেশন',
    persistentNotifSubtitle: 'নোটিফিকেশন বারে লাইভ HTTP ও ক্র্যাশ সংখ্যা',
    vibrateOnAlertTitle: 'ক্র্যাশ / ANR-এ ভাইব্রেশন',
    vibrateOnAlertSubtitle: 'ক্র্যাশ বা ANR হলে ভাইব্রেট করবে',
    bubbleDockPosition: 'বাবলের অবস্থান',
    capturePrivacyTitle: 'ক্যাপচার ও প্রাইভেসি',
    retentionPeriod: 'সংরক্ষণ সময়কাল',
    maxBodyLength: 'সর্বোচ্চ বডি সাইজ',
    anrWatchdog: 'ANR থ্রেশহোল্ড',
    redactedHeaders: 'গোপনীয় হেডারসমূহ',
    deviceStudio: 'ডিভাইস স্টুডিও',
    biometricLockTitle: 'বায়োমেট্রিক লক',
    biometricLockSubtitle: 'ইনস্পেক্টর খোলার আগে অথেনটিকেশন প্রয়োজন',
    gracePeriod: 'গ্রেস পিরিয়ড',
    pruneExpired: 'পুরোনো লগ মুছুন',
    mockBadge: 'মক',
  );

  /// Returns localized strings for [language].
  static AppTraceStrings of(AppTraceLanguage language) {
    switch (language) {
      case AppTraceLanguage.english:
        return english;
      case AppTraceLanguage.bangla:
        return bangla;
    }
  }
}

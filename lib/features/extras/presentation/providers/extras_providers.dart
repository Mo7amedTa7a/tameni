import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';

class DailyDeed {
  const DailyDeed({
    required this.id,
    required this.titleAr,
    required this.bodyAr,
    required this.titleEn,
    required this.bodyEn,
  });

  factory DailyDeed.fromJson(Map<String, dynamic> json) {
    return DailyDeed(
      id: json['id'] as String? ?? 'deed_local',
      titleAr: json['titleAr'] as String? ?? 'طمأنينة اليوم',
      bodyAr: json['bodyAr'] as String? ??
          'كلمة طيبة واتصال قصير بمن تحب اليوم يملأ يومك طمأنينة.',
      titleEn: json['titleEn'] as String? ?? 'Daily Reassurance',
      bodyEn: json['bodyEn'] as String? ??
          'A short kind message or call with loved ones brightens the day.',
    );
  }

  static const DailyDeed fallback = DailyDeed(
    id: 'deed_fallback',
    titleAr: 'صلة الرحم والاطمئنان',
    bodyAr: 'تذكّر شرب كوب ماء الآن والاطمئنان على من تحب بكلمة طيبة.',
    titleEn: 'Daily Wellness Reminder',
    bodyEn: 'Remember to drink a glass of water and stay connected with family.',
  );

  final String id;
  final String titleAr;
  final String bodyAr;
  final String titleEn;
  final String bodyEn;

  String localizedTitle(Locale locale) =>
      locale.languageCode == 'ar' ? titleAr : titleEn;

  String localizedBody(Locale locale) =>
      locale.languageCode == 'ar' ? bodyAr : bodyEn;
}

class InAppNotificationItem {
  const InAppNotificationItem({
    required this.id,
    required this.type,
    required this.message,
    required this.isRead,
    required this.createdAt,
  });

  factory InAppNotificationItem.fromJson(Map<String, dynamic> json) {
    return InAppNotificationItem(
      id: json['id'] as String? ?? '',
      type: json['type'] as String? ?? 'INFO',
      message: json['message'] as String? ?? '',
      isRead: json['isRead'] == true,
      createdAt: json['createdAt'] is String
          ? DateTime.parse(json['createdAt'] as String).toUtc()
          : DateTime.now().toUtc(),
    );
  }

  final String id;
  final String type;
  final String message;
  final bool isRead;
  final DateTime createdAt;
}

final dailyDeedProvider = FutureProvider<DailyDeed>((ref) async {
  final raw = await ref.read(tameniApiClientProvider).fetchDailyDeed();
  if (raw == null) return DailyDeed.fallback;
  return DailyDeed.fromJson(raw);
});

class NotificationsState {
  const NotificationsState({
    required this.items,
    required this.unreadCount,
  });

  final List<InAppNotificationItem> items;
  final int unreadCount;
}

final notificationsControllerProvider =
    AsyncNotifierProvider<NotificationsController, NotificationsState>(
  NotificationsController.new,
);

class NotificationsController extends AsyncNotifier<NotificationsState> {
  @override
  FutureOr<NotificationsState> build() async => _load();

  Future<NotificationsState> _load() async {
    final store = ref.read(secureStorageProvider);
    final caregiverToken = await store.read(key: StorageKeys.caregiverAuthToken);
    final elderId = (caregiverToken != null && caregiverToken.isNotEmpty
            ? await store.read(key: StorageKeys.pairedElderId)
            : null) ??
        await store.read(key: StorageKeys.elderDeviceId);
    final token =
        caregiverToken ?? (await store.read(key: StorageKeys.authToken));
    if (elderId == null ||
        elderId.isEmpty ||
        token == null ||
        token.isEmpty) {
      return const NotificationsState(
        items: <InAppNotificationItem>[],
        unreadCount: 0,
      );
    }

    final result = await ref.read(tameniApiClientProvider).fetchNotifications(
          elderId: elderId,
          authToken: token,
        );
    return NotificationsState(
      items: result.items
          .map(InAppNotificationItem.fromJson)
          .toList(growable: false),
      unreadCount: result.unreadCount,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<void> markAllRead() async {
    final store = ref.read(secureStorageProvider);
    final caregiverToken = await store.read(key: StorageKeys.caregiverAuthToken);
    final elderId = (caregiverToken != null && caregiverToken.isNotEmpty
            ? await store.read(key: StorageKeys.pairedElderId)
            : null) ??
        await store.read(key: StorageKeys.elderDeviceId);
    final token =
        caregiverToken ?? (await store.read(key: StorageKeys.authToken));
    if (elderId == null || token == null) return;

    await ref.read(tameniApiClientProvider).markNotificationsRead(
          elderId: elderId,
          authToken: token,
        );
    await refresh();
  }
}

/// Manages user-selected application language persisted in encrypted storage.
final localeControllerProvider =
    AsyncNotifierProvider<LocaleController, Locale>(LocaleController.new);

class LocaleController extends AsyncNotifier<Locale> {
  static const List<Locale> supported = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
    Locale('tr'),
    Locale('es'),
    Locale('it'),
  ];

  @override
  FutureOr<Locale> build() async {
    final code = await ref
        .read(secureStorageProvider)
        .read(key: StorageKeys.preferredLocaleCode);
    if (code != null && supported.any((l) => l.languageCode == code)) {
      return Locale(code);
    }
    return const Locale('ar');
  }

  Future<void> setLocale(Locale locale) async {
    await ref.read(secureStorageProvider).write(
          key: StorageKeys.preferredLocaleCode,
          value: locale.languageCode,
        );
    state = AsyncData(locale);
  }
}

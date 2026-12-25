import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';

class SupportMessageItem {
  const SupportMessageItem({
    required this.senderRole,
    required this.body,
    required this.createdAt,
  });

  factory SupportMessageItem.fromJson(Map<String, dynamic> json) {
    return SupportMessageItem(
      senderRole: json['senderRole'] as String? ?? 'elder',
      body: json['body'] as String? ?? '',
      createdAt: json['createdAt'] is String
          ? DateTime.parse(json['createdAt'] as String).toUtc()
          : DateTime.now().toUtc(),
    );
  }

  final String senderRole;
  final String body;
  final DateTime createdAt;
}

class SupportTicketItem {
  const SupportTicketItem({
    required this.ticketId,
    required this.typeCode,
    required this.subject,
    required this.status,
    required this.messages,
    required this.updatedAt,
  });

  factory SupportTicketItem.fromJson(Map<String, dynamic> json) {
    final rawMsgs = json['messages'] as List<dynamic>? ?? const <dynamic>[];
    return SupportTicketItem(
      ticketId: json['ticketId'] as String? ?? '',
      typeCode: json['typeCode'] as String? ?? 'alarm_issue',
      subject: json['subject'] as String? ?? '',
      status: json['status'] as String? ?? 'new',
      messages: rawMsgs
          .whereType<Map<String, dynamic>>()
          .map(SupportMessageItem.fromJson)
          .toList(growable: false),
      updatedAt: json['updatedAt'] is String
          ? DateTime.parse(json['updatedAt'] as String).toUtc()
          : DateTime.now().toUtc(),
    );
  }

  final String ticketId;
  final String typeCode;
  final String subject;
  final String status;
  final List<SupportMessageItem> messages;
  final DateTime updatedAt;
}

final supportControllerProvider =
    AsyncNotifierProvider<SupportController, List<SupportTicketItem>>(
  SupportController.new,
);

class SupportController extends AsyncNotifier<List<SupportTicketItem>> {
  @override
  FutureOr<List<SupportTicketItem>> build() async => _load();

  Future<({String elderId, String token})?> _resolveCreds() async {
    final store = ref.read(secureStorageProvider);
    final caregiverToken = await store.read(key: StorageKeys.caregiverAuthToken);
    final pairedElderId = await store.read(key: StorageKeys.pairedElderId);
    if (caregiverToken != null &&
        caregiverToken.isNotEmpty &&
        pairedElderId != null &&
        pairedElderId.isNotEmpty) {
      return (elderId: pairedElderId, token: caregiverToken);
    }
    final elderId = await store.read(key: StorageKeys.elderDeviceId);
    final token = caregiverToken ?? (await store.read(key: StorageKeys.authToken));
    if (elderId != null &&
        elderId.isNotEmpty &&
        token != null &&
        token.isNotEmpty) {
      return (elderId: elderId, token: token);
    }
    final registered = await ref
        .read(tameniApiClientProvider)
        .registerElderDevice(deviceName: 'Tameni Elder Device');
    if (registered == null) return null;
    await store.write(key: StorageKeys.elderDeviceId, value: registered.elderId);
    await store.write(key: StorageKeys.authToken, value: registered.token);
    return (elderId: registered.elderId, token: registered.token);
  }

  Future<List<SupportTicketItem>> _load() async {
    final creds = await _resolveCreds();
    if (creds == null) return const <SupportTicketItem>[];
    final raw = await ref.read(tameniApiClientProvider).fetchSupportTickets(
          elderId: creds.elderId,
          authToken: creds.token,
        );
    return raw.map(SupportTicketItem.fromJson).toList(growable: false);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  /// Returns `201` on creation, `409` if an open new ticket exists, or `0` on network failure.
  Future<int> createTicket({
    required String typeCode,
    required String subject,
    required String message,
  }) async {
    final creds = await _resolveCreds();
    if (creds == null) return 0;
    final res = await ref.read(tameniApiClientProvider).createSupportTicket(
          elderId: creds.elderId,
          authToken: creds.token,
          typeCode: typeCode,
          subject: subject,
          message: message,
        );
    if (res.statusCode == 201) {
      await refresh();
    }
    return res.statusCode;
  }

  Future<bool> sendReply({
    required String ticketId,
    required String message,
  }) async {
    final creds = await _resolveCreds();
    if (creds == null) return false;
    final updated = await ref.read(tameniApiClientProvider).replySupportTicket(
          elderId: creds.elderId,
          authToken: creds.token,
          ticketId: ticketId,
          message: message,
        );
    if (updated != null) {
      await refresh();
      return true;
    }
    return false;
  }
}

import 'dart:convert';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import 'models.dart';
import 'stores.dart';

class InternTrackRepository {
  InternTrackRepository({
    required this.api,
    required this.tokens,
    required this.store,
  });

  final ApiClient api;
  final TokenStore tokens;
  final KeyValueStore store;

  static const _kUser = 'cache_user';
  static const _kJobs = 'cache_jobs';
  static const _kApplications = 'cache_my_applications';
  static const _kProviderApplications = 'cache_provider_applications';
  static const _kQueue = 'offline_queue';

  Future<AppUser> login(String email, String password) async {
    final res = await api.post('/login', {
      'email': email,
      'password': password,
      'device_name': 'interntrack_app',
    });

    final data = res.body['data'] as Map<String, dynamic>;
    final token = data['token'] as String;
    api.token = token;
    await tokens.saveToken(token);

    final user = AppUser.fromJson(data['user'] as Map<String, dynamic>);
    await store.write(_kUser, jsonEncode(user.toJson()));
    return user;
  }

  Future<AppUser?> restoreSession() async {
    final t = await tokens.readToken();
    final u = await store.read(_kUser);
    if (t == null || u == null) return null;
    api.token = t;
    return AppUser.fromJson(jsonDecode(u) as Map<String, dynamic>);
  }

  Future<void> clearLocalSession() async {
    api.token = null;
    await tokens.clearToken();
    await store.remove(_kUser);
    await store.remove(_kJobs);
    await store.remove(_kApplications);
    await store.remove(_kProviderApplications);
  }

  Future<void> logout() async {
    try {
      if (api.token != null) {
        await api.post('/logout');
      }
    } on ApiException {
      // Tetap hapus sesi lokal meski server tidak terjangkau atau token sudah kedaluwarsa.
    } finally {
      await clearLocalSession();
    }
  }

  Future<Fetched<List<JobPosting>>> jobs() => _cached(
        key: _kJobs,
        fetch: () => api.get('/jobs'),
        parse: (raw) => (raw as List)
            .map((e) => JobPosting.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Future<Fetched<List<JobApplication>>> myApplications() => _cached(
        key: _kApplications,
        fetch: () => api.get('/applications/me'),
        parse: (raw) => (raw as List)
            .map((e) => JobApplication.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Future<Fetched<List<JobApplication>>> providerApplications() => _cached(
        key: _kProviderApplications,
        fetch: () => api.get('/provider/applications'),
        parse: (raw) => (raw as List)
            .map((e) => JobApplication.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Future<JobApplication> updateApplicationStatus({
    required int applicationId,
    required String status,
    String? note,
  }) async {
    final res = await api.patch('/applications/$applicationId/status', {
      'status': status,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    });
    return JobApplication.fromJson(res.body['data'] as Map<String, dynamic>);
  }

  Future<void> deleteJob(int jobId) async {
    await api.delete('/jobs/$jobId');
  }

  Future<SubmitOutcome> submitAction(PendingAction draft) async {
    try {
      return await _sendDraft(draft);
    } on NetworkException {
      final current = await pending();
      await _saveQueue([...current, draft]);
      return SubmitOutcome.queued;
    }
  }

  Future<List<PendingAction>> pending() async {
    final raw = await store.read(_kQueue);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => PendingAction.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> removePending(String clientRef) async {
    final q = await pending();
    q.removeWhere((item) => item.clientRef == clientRef);
    await _saveQueue(q);
  }

  Future<SyncReport> syncPending() async {
    final q = await pending();
    final report = SyncReport();
    final remaining = <PendingAction>[];

    for (var i = 0; i < q.length; i++) {
      final item = q[i];
      if (item.lastError != null) {
        remaining.add(item);
        report.failed++;
        continue;
      }

      try {
        final outcome = await _sendDraft(item);
        if (outcome == SubmitOutcome.alreadyRecorded) {
          report.alreadyRecorded++;
        } else {
          report.sent++;
        }
      } on NetworkException {
        report.offline = true;
        remaining.addAll(q.sublist(i));
        break;
      } on ValidationException catch (e) {
        item.lastError = e.errors.values.expand((x) => x).firstOrNull ?? e.message;
        remaining.add(item);
        report.failed++;
      } on ForbiddenException catch (e) {
        item.lastError = e.message;
        remaining.add(item);
        report.failed++;
      } on NotFoundException catch (e) {
        item.lastError = e.message;
        remaining.add(item);
        report.failed++;
      }
      // UnauthorizedException sengaja tidak ditangkap agar antrean tetap utuh dan user diarahkan login ulang.
    }

    await _saveQueue(remaining);
    report.remaining = remaining.length;
    return report;
  }

  Future<SubmitOutcome> _sendDraft(PendingAction draft) async {
    final ApiResponse res;
    switch (draft.kind) {
      case PendingKind.applyJob:
        res = await api.post('/jobs/${draft.jobId}/applications', draft.payload);
      case PendingKind.createJob:
        res = await api.post('/jobs', draft.payload);
    }

    return res.statusCode == 200
        ? SubmitOutcome.alreadyRecorded
        : SubmitOutcome.created;
  }

  Future<void> _saveQueue(List<PendingAction> items) async {
    if (items.isEmpty) {
      await store.remove(_kQueue);
      return;
    }
    await store.write(
      _kQueue,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<Fetched<T>> _cached<T>({
    required String key,
    required Future<ApiResponse> Function() fetch,
    required T Function(dynamic data) parse,
  }) async {
    try {
      final res = await fetch();
      final payload = res.body['data'];
      await store.write(
        key,
        jsonEncode({
          'saved_at': DateTime.now().toIso8601String(),
          'data': payload,
        }),
      );
      return Fetched(parse(payload));
    } on NetworkException {
      final raw = await store.read(key);
      if (raw == null) rethrow;
      final cached = jsonDecode(raw) as Map<String, dynamic>;
      return Fetched(
        parse(cached['data']),
        fromCache: true,
        savedAt: DateTime.tryParse((cached['saved_at'] as String?) ?? ''),
      );
    }
  }
}
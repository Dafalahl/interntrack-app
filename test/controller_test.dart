import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:interntrack_app/core/api_client.dart';
import 'package:interntrack_app/data/interntrack_repository.dart';
import 'package:interntrack_app/data/models.dart';
import 'package:interntrack_app/data/stores.dart';
import 'package:interntrack_app/state/applications_controller.dart';
import 'package:interntrack_app/state/auth_controller.dart';
import 'package:interntrack_app/state/jobs_controller.dart';
import 'package:interntrack_app/state/ui_state.dart';

void main() {
  (
    ApiClient api,
    MemoryTokenStore tokens,
    MemoryKeyValueStore store,
    InternTrackRepository repo,
  ) makeRepo(MockClientHandler handler) {
    final api = ApiClient(
      baseUrl: 'http://test.local/api/v1',
      client: MockClient(handler),
    );
    final tokens = MemoryTokenStore();
    final store = MemoryKeyValueStore();
    final repo = InternTrackRepository(api: api, tokens: tokens, store: store);
    return (api, tokens, store, repo);
  }

  test('1. AuthController login sukses menyimpan token dan memulihkan sesi', () async {
    final (_, tokens, _, repo) = makeRepo((req) async {
      return http.Response(
        jsonEncode({
          'data': {
            'token': 'tok-123',
            'user': {
              'id': 1,
              'name': 'Mahasiswa Uji',
              'email': 'mhs@untidar.ac.id',
              'role': 'mahasiswa',
            },
          },
        }),
        200,
      );
    });

    final auth = AuthController(repo);
    final ok = await auth.login('mhs@untidar.ac.id', 'password123');
    expect(ok, isTrue);
    expect(auth.loggedIn, isTrue);
    expect(await tokens.readToken(), 'tok-123');

    final restored = await repo.restoreSession();
    expect(restored?.email, 'mhs@untidar.ac.id');
  });

  test('2. AuthController login salah mengembalikan pesan 401 tanpa menyimpan token', () async {
    final (_, tokens, _, repo) = makeRepo((req) async {
      return http.Response(
        jsonEncode({'message': 'Email atau kata sandi salah'}),
        401,
      );
    });

    final auth = AuthController(repo);
    final ok = await auth.login('mhs@untidar.ac.id', 'salah');
    expect(ok, isFalse);
    expect(auth.error, 'Email atau kata sandi salah');
    expect(await tokens.readToken(), isNull);
  });

  test('3. JobsController transisi Idle -> Loading -> Success', () async {
    final (_, _, _, repo) = makeRepo((req) async {
      return http.Response(
        jsonEncode({
          'data': [
            {
              'id': 1,
              'provider_id': 2,
              'title': 'Backend Intern',
              'description': 'Laravel API',
              'quota': 3,
              'status': 'open',
              'provider': {'id': 2, 'name': 'PT Solusi'},
            },
          ],
        }),
        200,
      );
    });

    final ctrl = JobsController(repo);
    expect(ctrl.state, isA<Idle<List<JobPosting>>>());

    final states = <UiState<List<JobPosting>>>[];
    ctrl.addListener(() => states.add(ctrl.state));

    await ctrl.load();

    expect(states.first, isA<Loading<List<JobPosting>>>());
    expect(ctrl.state, isA<Success<List<JobPosting>>>());
    final success = ctrl.state as Success<List<JobPosting>>;
    expect(success.data.length, 1);
    expect(success.fromCache, isFalse);
  });

  test('4. JobsController membaca cache ketika jaringan offline (ClientException)', () async {
    var offline = false;
    final (_, _, _, repo) = makeRepo((req) async {
      if (offline) throw http.ClientException('Offline');
      return http.Response(
        jsonEncode({
          'data': [
            {
              'id': 1,
              'provider_id': 2,
              'title': 'Flutter Intern',
              'description': 'Mobile App',
              'quota': 2,
              'status': 'open',
            },
          ],
        }),
        200,
      );
    });

    final ctrl = JobsController(repo);
    await ctrl.load();
    offline = true;
    await ctrl.load();

    expect(ctrl.state, isA<Success<List<JobPosting>>>());
    final cached = ctrl.state as Success<List<JobPosting>>;
    expect(cached.fromCache, isTrue);
    expect(cached.data.first.title, 'Flutter Intern');
  });

  test('5. JobsController memetakan galat 422 ke fieldErrors per input', () async {
    final (_, _, _, repo) = makeRepo((req) async {
      return http.Response(
        jsonEncode({
          'message': 'Validasi gagal',
          'errors': {
            'title': ['Judul wajib diisi.'],
            'quota': ['Kuota minimal 1.'],
          },
        }),
        422,
      );
    });

    final ctrl = JobsController(repo);
    final (outcome, _) = await ctrl.createJob(
      title: '',
      description: 'Desc',
      quotaText: '0',
    );

    expect(outcome, isNull);
    expect(ctrl.fieldErrors['title'], 'Judul wajib diisi.');
    expect(ctrl.fieldErrors['quota'], 'Kuota minimal 1.');
  });

  test('6. ApplicationsController mengantrekan lamaran saat offline dan sinkron saat online', () async {
    var offline = true;
    String? sentRef;
    final (_, _, _, repo) = makeRepo((req) async {
      if (offline) throw http.ClientException('No signal');
      if (req.url.path.endsWith('/applications') && req.method == 'POST') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        sentRef = body['client_ref'] as String?;
        return http.Response(
          jsonEncode({
            'message': 'Lamaran magang berhasil diajukan.',
            'data': {
              'id': 10,
              'job_id': 1,
              'student_id': 1,
              'status': 'pending',
              'client_ref': sentRef,
            },
          }),
          201,
        );
      }
      return http.Response(jsonEncode({'data': []}), 200);
    });

    final ctrl = ApplicationsController(repo);
    const job = JobPosting(
      id: 1,
      providerId: 2,
      title: 'Backend Intern',
      description: 'API',
      quota: 2,
      status: 'open',
    );

    final (outcome, _) = await ctrl.applyJob(job);
    expect(outcome, SubmitOutcome.queued);
    expect(ctrl.queue.length, 1);
    final originalRef = ctrl.queue.first.clientRef;

    offline = false;
    final report = await ctrl.syncPending(isStudent: true);
    expect(report.sent, 1);
    expect(report.remaining, 0);
    expect(sentRef, originalRef);
  });

  test('7. Sinkronisasi menandai lastError merah ketika server menolak 409 Conflict', () async {
    var offline = true;
    final (_, _, _, repo) = makeRepo((req) async {
      if (offline) throw http.ClientException('Offline');
      return http.Response(
        jsonEncode({'message': 'Anda sudah mengajukan lamaran pada lowongan ini.'}),
        409,
      );
    });

    final ctrl = ApplicationsController(repo);
    const job = JobPosting(
      id: 1,
      providerId: 2,
      title: 'Backend Intern',
      description: 'API',
      quota: 2,
      status: 'open',
    );

    await ctrl.applyJob(job);
    offline = false;
    final report = await ctrl.syncPending(isStudent: true);

    expect(report.failed, 1);
    expect(report.remaining, 1);
    expect(ctrl.queue.first.lastError, contains('sudah mengajukan lamaran'));
  });

  test('8. ApiClient memanggil onUnauthorized ketika token ditolak (401)', () async {
    var wiped = false;
    final api = ApiClient(
      baseUrl: 'http://test.local/api/v1',
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({'message': 'Sesi tidak valid, silakan login kembali.'}),
          401,
        );
      }),
      onUnauthorized: () async {
        wiped = true;
      },
    )..token = 'expired-token';

    final repo = InternTrackRepository(
      api: api,
      tokens: MemoryTokenStore(),
      store: MemoryKeyValueStore(),
    );

    expect(repo.jobs(), throwsA(isA<Exception>()));
    await Future<void>.delayed(Duration.zero);
    expect(wiped, isTrue);
  });
}

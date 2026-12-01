import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:interntrack_app/core/api_client.dart';
import 'package:interntrack_app/core/api_exception.dart';
import 'package:interntrack_app/data/interntrack_repository.dart';
import 'package:interntrack_app/data/models.dart';
import 'package:interntrack_app/data/stores.dart';

class SwitchableHttpClient extends http.BaseClient {
  SwitchableHttpClient(this._inner);
  final http.Client _inner;
  bool offline = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (offline) {
      throw http.ClientException('Simulasi mode pesawat (offline)', request.url);
    }
    return _inner.send(request);
  }
}

void assertCheck(bool condition, String label) {
  if (!condition) {
    stderr.writeln('GAGAL: $label');
    exit(1);
  }
  stdout.writeln('[LULUS] $label');
}

Future<void> main(List<String> args) async {
  var baseUrl = 'http://127.0.0.1:8000/api/v1';
  for (final a in args) {
    if (a.startsWith('--url=')) {
      baseUrl = a.substring('--url='.length);
    }
  }

  final switchClient = SwitchableHttpClient(http.Client());
  var unauthorizedCalled = false;
  late final InternTrackRepository repo;

  final api = ApiClient(
    baseUrl: baseUrl,
    client: switchClient,
    onUnauthorized: () async {
      unauthorizedCalled = true;
      await repo.clearLocalSession();
    },
  );
  final tokens = MemoryTokenStore();
  final store = MemoryKeyValueStore();
  repo = InternTrackRepository(api: api, tokens: tokens, store: store);

  stdout.writeln('=== Uji Integrasi InternTrack ($baseUrl) ===');

  // 1. Login salah -> 401 UnauthorizedException
  try {
    await repo.login('mhs@untidar.ac.id', 'salah');
    assertCheck(false, '1. Login salah ditolak 401');
  } on UnauthorizedException {
    assertCheck(true, '1. Login salah -> 401 UnauthorizedException');
  }

  // 2. Login Mitra 1 -> 200 OK & token tersimpan
  final mitra = await repo.login('mitra1@company.com', 'password123');
  assertCheck(mitra.isProvider && (await tokens.readToken()) != null,
      '2. Login mitra1@company.com berhasil + token tersimpan');

  // 3. Buat lowongan kosong -> 422 ValidationException dengan errors per field
  try {
    await repo.submitAction(PendingAction.createJob(
      title: '',
      description: '',
      quota: 0,
    ));
    assertCheck(false, '3. Form lowongan kosong harus gagal 422');
  } on ValidationException catch (e) {
    assertCheck(
      e.errors.containsKey('title') &&
          e.errors.containsKey('description') &&
          e.errors.containsKey('quota'),
      '3. Form lowongan kosong -> 422 ValidationException {title, description, quota}',
    );
  }

  // 4. Buat lowongan valid -> 201 Created
  final jobDraft = PendingAction.createJob(
    title: 'Integration Test Intern ${DateTime.now().millisecondsSinceEpoch}',
    description: 'Lowongan otomatis dari skrip uji integrasi',
    quota: 2,
  );
  final createOutcome = await repo.submitAction(jobDraft);
  assertCheck(createOutcome == SubmitOutcome.created,
      '4. Buat lowongan valid -> SubmitOutcome.created (201)');

  // 5. Penyedia dilarang melamar -> 403 ForbiddenException
  final jobsAsMitra = await repo.jobs();
  final targetJob = jobsAsMitra.data.first;
  try {
    await repo.submitAction(
      PendingAction.apply(jobId: targetJob.id, jobTitle: targetJob.title),
    );
    assertCheck(false, '5. Penyedia melamar harus ditolak 403');
  } on ForbiddenException {
    assertCheck(true, '5. Penyedia melamar -> 403 ForbiddenException');
  }

  // 6. Logout mitra lalu login Mahasiswa
  await repo.logout();
  final mhs = await repo.login('mhs@untidar.ac.id', 'password123');
  assertCheck(mhs.isStudent, '6. Login mhs@untidar.ac.id berhasil');

  // 7. GET /jobs online
  final onlineJobs = await repo.jobs();
  assertCheck(!onlineJobs.fromCache && onlineJobs.data.isNotEmpty,
      '7. GET /jobs online -> ${onlineJobs.data.length} lowongan (fromCache=false)');

  // 8. [Offline] GET /jobs -> baca dari cache lokal
  switchClient.offline = true;
  final cachedJobs = await repo.jobs();
  assertCheck(cachedJobs.fromCache && cachedJobs.data.isNotEmpty,
      '8. [Offline] GET /jobs -> baca cache (fromCache=true)');

  // 9. [Offline] Ajukan lamaran -> masuk antrean
  final offlineDraft = PendingAction.apply(
    jobId: targetJob.id,
    jobTitle: targetJob.title,
    note: 'Saya siap magang full-time semester ini.',
  );
  final offlineOutcome = await repo.submitAction(offlineDraft);
  assertCheck(
    offlineOutcome == SubmitOutcome.queued && (await repo.pending()).length == 1,
    '9. [Offline] Ajukan lamaran -> SubmitOutcome.queued (antrean=1)',
  );

  // 10. [Offline] Sinkronkan saat masih offline -> tetap 1 tersisa
  final offlineSync = await repo.syncPending();
  assertCheck(offlineSync.offline && offlineSync.remaining == 1,
      '10. [Offline] syncPending -> offline=true, tersisa=1');

  // 11. [Online] Sinkronkan antrean -> terkirim=1, tersisa=0
  switchClient.offline = false;
  final onlineSync = await repo.syncPending();
  assertCheck(onlineSync.sent == 1 && onlineSync.remaining == 0,
      '11. [Online] syncPending -> terkirim=1, tersisa=0');

  // 12. Kirim ulang client_ref sama -> SubmitOutcome.alreadyRecorded (200 OK)
  final replayOutcome = await repo.submitAction(offlineDraft);
  assertCheck(replayOutcome == SubmitOutcome.alreadyRecorded,
      '12. Kirim ulang client_ref sama -> SubmitOutcome.alreadyRecorded (200)');

  // 13. Ajukan lamaran baru (client_ref berbeda) pada job sama -> 409 ConflictException
  try {
    await repo.submitAction(
      PendingAction.apply(jobId: targetJob.id, jobTitle: targetJob.title),
    );
    assertCheck(false, '13. Lamaran duplikat harus ditolak 409');
  } on ConflictException {
    assertCheck(true, '13. Lamaran duplikat (beda client_ref) -> 409 ConflictException');
  }

  // 14. GET /applications/me berisi lamaran yang baru disinkronkan
  final myApps = await repo.myApplications();
  assertCheck(
    myApps.data.any((a) => a.clientRef == offlineDraft.clientRef),
    '14. GET /applications/me memuat lamaran dengan client_ref sinkron',
  );

  // 15. Token tidak valid -> 401 & pemicu onUnauthorized
  api.token = 'token-tidak-valid';
  try {
    await repo.jobs();
    assertCheck(false, '15. Token invalid harus ditolak 401');
  } on UnauthorizedException {
    assertCheck(unauthorizedCalled && (await tokens.readToken()) == null,
        '15. Token invalid -> 401 & sesi lokal terhapus');
  }

  switchClient.close();
  stdout.writeln('=== SEMUA 15 SKENARIO INTEGRASI LULUS ===');
}

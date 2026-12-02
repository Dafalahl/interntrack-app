import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../data/interntrack_repository.dart';
import '../data/models.dart';
import 'ui_state.dart';

class ApplicationsController extends ChangeNotifier {
  ApplicationsController(this._repo);

  final InternTrackRepository _repo;

  UiState<List<JobApplication>> state = const Idle();
  List<PendingAction> queue = [];
  bool submitting = false;
  bool syncing = false;
  int? processingAppId;

  List<JobApplication>? get _current => switch (state) {
        Success(:final data) => data,
        Loading(:final previous) => previous,
        Failure(:final previous) => previous,
        Idle() => null,
      };

  Future<void> load({required bool isStudent}) async {
    queue = await _repo.pending();
    state = Loading(previous: _current);
    notifyListeners();

    try {
      final fetched = isStudent
          ? await _repo.myApplications()
          : await _repo.providerApplications();
      state = Success(
        fetched.data,
        fromCache: fetched.fromCache,
        savedAt: fetched.savedAt,
      );
    } on ApiException catch (e) {
      state = Failure(e.message, previous: _current);
    }
    queue = await _repo.pending();
    notifyListeners();
  }

  Future<void> refreshQueue() async {
    queue = await _repo.pending();
    notifyListeners();
  }

  Future<(SubmitOutcome?, String)> applyJob(JobPosting job, {String? note}) async {
    if (submitting) return (null, 'Sedang memproses...');
    submitting = true;
    notifyListeners();

    try {
      final draft = PendingAction.apply(
        jobId: job.id,
        jobTitle: job.title,
        note: note,
      );
      final outcome = await _repo.submitAction(draft);
      queue = await _repo.pending();
      final msg = switch (outcome) {
        SubmitOutcome.created => 'Lamaran berhasil dikirim.',
        SubmitOutcome.alreadyRecorded => 'Lamaran sudah tercatat.',
        SubmitOutcome.queued => 'Sedang offline: lamaran disimpan di antrean.',
      };
      if (outcome != SubmitOutcome.queued) {
        await load(isStudent: true);
      }
      return (outcome, msg);
    } on ValidationException catch (e) {
      final detail = e.errors.values.expand((x) => x).firstOrNull;
      return (null, detail ?? e.message);
    } on ApiException catch (e) {
      return (null, e.message);
    } finally {
      submitting = false;
      notifyListeners();
    }
  }

  Future<(bool, String)> decideApplication({
    required int applicationId,
    required String status,
  }) async {
    if (processingAppId != null) return (false, 'Sedang memproses...');
    processingAppId = applicationId;
    notifyListeners();

    try {
      await _repo.updateApplicationStatus(
        applicationId: applicationId,
        status: status,
      );
      await load(isStudent: false);
      final label = status == 'accepted' ? 'di-ACC (Diterima)' : 'Ditolak';
      return (true, 'Lamaran berhasil $label.');
    } on ApiException catch (e) {
      return (false, e.message);
    } finally {
      processingAppId = null;
      notifyListeners();
    }
  }

  Future<SyncReport> syncPending({required bool isStudent}) async {
    if (syncing) return SyncReport()..remaining = queue.length;
    syncing = true;
    notifyListeners();

    try {
      final report = await _repo.syncPending();
      queue = await _repo.pending();
      if (report.sent > 0 || report.alreadyRecorded > 0) {
        await load(isStudent: isStudent);
      }
      return report;
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<void> discardPending(String clientRef) async {
    await _repo.removePending(clientRef);
    queue = await _repo.pending();
    notifyListeners();
  }

  void reset() {
    state = const Idle();
    queue = [];
    submitting = false;
    syncing = false;
    processingAppId = null;
    notifyListeners();
  }
}
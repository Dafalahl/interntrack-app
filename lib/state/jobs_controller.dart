import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../data/interntrack_repository.dart';
import '../data/models.dart';
import 'ui_state.dart';

class JobsController extends ChangeNotifier {
  JobsController(this._repo);

  final InternTrackRepository _repo;

  UiState<List<JobPosting>> state = const Idle();
  bool submitting = false;
  List<JobPosting> recommended = [];
  Map<String, String> fieldErrors = {};

  List<JobPosting>? get _current => switch (state) {
        Success(:final data) => data,
        Loading(:final previous) => previous,
        Failure(:final previous) => previous,
        Idle() => null,
      };

  Future<void> load() async {
    state = Loading(previous: _current);
    notifyListeners();

    try {
      final fetched = await _repo.jobs();
      state = Success(
        fetched.data,
        fromCache: fetched.fromCache,
        savedAt: fetched.savedAt,
      );
    } on ApiException catch (e) {
      state = Failure(e.message, previous: _current);
    }
    try {
      recommended = await _repo.recommendedJobs();
    } on ApiException {
      recommended = [];
    }
    notifyListeners();
  }

  void clearFormErrors() {
    if (fieldErrors.isNotEmpty) {
      fieldErrors = {};
      notifyListeners();
    }
  }

  Future<(SubmitOutcome?, String)> createJob({
    required String title,
    required String description,
    required String quotaText,
    String? location,
    String? mapsUrl,
  }) async {
    if (submitting) return (null, 'Sedang mengirim...');
    submitting = true;
    fieldErrors = {};
    notifyListeners();

    final parsedQuota = int.tryParse(quotaText.trim()) ?? 0;

    try {
      final draft = PendingAction.createJob(
        title: title.trim(),
        description: description.trim(),
        quota: parsedQuota,
        location: location?.trim(),
        mapsUrl: mapsUrl?.trim(),
      );
      final outcome = await _repo.submitAction(draft);
      final msg = switch (outcome) {
        SubmitOutcome.created => 'Lowongan berhasil dibuat.',
        SubmitOutcome.alreadyRecorded => 'Lowongan sudah tercatat.',
        SubmitOutcome.queued => 'Sedang offline: lowongan masuk antrean.',
      };
      if (outcome != SubmitOutcome.queued) {
        await load();
      }
      return (outcome, msg);
    } on ValidationException catch (e) {
      fieldErrors = e.errors.map((k, v) => MapEntry(k, v.first));
      return (null, e.message);
    } on ApiException catch (e) {
      return (null, e.message);
    } finally {
      submitting = false;
      notifyListeners();
    }
  }

  Future<(bool, String)> deleteJob(int jobId) async {
    if (submitting) return (false, 'Sedang memproses...');
    submitting = true;
    notifyListeners();

    try {
      await _repo.deleteJob(jobId);
      final updatedList = (_current ?? []).where((j) => j.id != jobId).toList();
      state = Success(updatedList);
      return (true, 'Lowongan berhasil dihapus.');
    } on ApiException catch (e) {
      return (false, e.message);
    } finally {
      submitting = false;
      notifyListeners();
    }
  }

  Future<(bool, String)> updateJob(
    int jobId, {
    required String title,
    required String description,
    required String quotaText,
    String? location,
    String? mapsUrl,
  }) async {
    if (submitting) return (false, 'Sedang mengirim...');
    submitting = true;
    fieldErrors = {};
    notifyListeners();

    try {
      await _repo.updateJob(jobId, {
        'title': title.trim(),
        'description': description.trim(),
        'quota': int.tryParse(quotaText.trim()) ?? 0,
        'location': location?.trim(),
        'maps_url': mapsUrl?.trim(),
      });
      await load();
      return (true, 'Lowongan berhasil diperbarui.');
    } on ValidationException catch (e) {
      fieldErrors = e.errors.map((k, v) => MapEntry(k, v.first));
      return (false, e.message);
    } on ApiException catch (e) {
      return (false, e.message);
    } finally {
      submitting = false;
      notifyListeners();
    }
  }

  void reset() {
    state = const Idle();
    recommended = [];
    fieldErrors = {};
    submitting = false;
    notifyListeners();
  }
}
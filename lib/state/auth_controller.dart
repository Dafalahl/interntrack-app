import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../data/interntrack_repository.dart';
import '../data/models.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._repo);

  final InternTrackRepository _repo;

  AppUser? user;
  bool restoring = true;
  bool submitting = false;
  String? error;
  Map<String, String> fieldErrors = {};

  bool get loggedIn => user != null;

  Future<void> restore() async {
    restoring = true;
    notifyListeners();
    try {
      user = await _repo.restoreSession();
    } finally {
      restoring = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    if (submitting) return false;
    submitting = true;
    error = null;
    fieldErrors = {};
    notifyListeners();

    try {
      user = await _repo.login(email.trim(), password);
      return true;
    } on ValidationException catch (e) {
      fieldErrors = e.errors.map((k, v) => MapEntry(k, v.first));
      error = e.message;
      return false;
    } on ApiException catch (e) {
      error = e.message;
      return false;
    } finally {
      submitting = false;
      notifyListeners();
    }
  }

  Future<void> handleUnauthorized() async {
    await _repo.clearLocalSession();
    user = null;
    error = 'Sesi berakhir atau token tidak valid. Silakan login kembali.';
    notifyListeners();
  }

  Future<void> logout() async {
    await _repo.logout();
    user = null;
    error = null;
    fieldErrors = {};
    notifyListeners();
  }
}

sealed class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class NetworkException extends ApiException {
  const NetworkException([
    super.message = 'Tidak dapat terhubung ke server. Periksa koneksi jaringan.',
  ]);
}

class UnauthorizedException extends ApiException {
  const UnauthorizedException([
    super.message = 'Sesi tidak valid, silakan login kembali.',
  ]);
}

class ForbiddenException extends ApiException {
  const ForbiddenException([
    super.message = 'Anda tidak memiliki izin untuk aksi ini.',
  ]);
}

class NotFoundException extends ApiException {
  const NotFoundException([super.message = 'Data tidak ditemukan.']);
}

class ValidationException extends ApiException {
  const ValidationException(super.message, {this.errors = const {}});
  final Map<String, List<String>> errors;
}

class ConflictException extends ValidationException {
  const ConflictException(super.message, {super.errors = const {}});
}

class RateLimitException extends ApiException {
  const RateLimitException(super.message, {this.retryAfterSeconds});
  final int? retryAfterSeconds;
}

class ServerException extends ApiException {
  const ServerException([
    super.message = 'Terjadi kesalahan pada server. Coba beberapa saat lagi.',
  ]);
}

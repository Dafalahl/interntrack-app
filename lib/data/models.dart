import 'dart:math';

String uuidV4() {
  final rnd = Random.secure();
  final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int n) => n.toRadixString(16).padLeft(2, '0');
  final h = bytes.map(hex).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final int id;
  final String name;
  final String email;
  final String role;

  bool get isStudent => role == 'mahasiswa';
  bool get isProvider => role == 'penyedia';

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: (j['id'] as num).toInt(),
        name: j['name'] as String,
        email: j['email'] as String,
        role: j['role'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
      };
}

class JobPosting {
  const JobPosting({
    required this.id,
    required this.providerId,
    required this.title,
    required this.description,
    required this.quota,
    required this.status,
    this.location,
    this.mapsUrl,
    this.providerName,
    this.clientRef,
  });

  final int id;
  final int providerId;
  final String title;
  final String description;
  final int quota;
  final String status;
  final String? location;
  final String? mapsUrl;
  final String? providerName;
  final String? clientRef;

  factory JobPosting.fromJson(Map<String, dynamic> j) {
    final provider = j['provider'];
    return JobPosting(
      id: (j['id'] as num).toInt(),
      providerId: (j['provider_id'] as num).toInt(),
      title: j['title'] as String,
      description: j['description'] as String,
      quota: (j['quota'] as num).toInt(),
      status: (j['status'] as String?) ?? 'open',
      location: j['location'] as String?,
      mapsUrl: j['maps_url'] as String?,
      providerName: provider is Map<String, dynamic> ? provider['name'] as String? : null,
      clientRef: j['client_ref'] as String?,
    );
  }
}

class JobApplication {
  const JobApplication({
    required this.id,
    required this.jobId,
    required this.studentId,
    required this.status,
    this.studentName,
    this.studentEmail,
    this.clientRef,
    this.note,
    this.appliedAt,
    this.job,
  });

  final int id;
  final int jobId;
  final int studentId;
  final String status;
  final String? studentName;
  final String? studentEmail;
  final String? clientRef;
  final String? note;
  final DateTime? appliedAt;
  final JobPosting? job;

  factory JobApplication.fromJson(Map<String, dynamic> j) {
    final rawJob = j['job'];
    final rawStudent = j['student'];
    final rawApplied = j['applied_at'] as String?;
    return JobApplication(
      id: (j['id'] as num).toInt(),
      jobId: (j['job_id'] as num).toInt(),
      studentId: (j['student_id'] as num).toInt(),
      status: j['status'] as String,
      studentName: rawStudent is Map<String, dynamic>
          ? rawStudent['name'] as String?
          : (j['student_name'] as String?),
      studentEmail: rawStudent is Map<String, dynamic>
          ? rawStudent['email'] as String?
          : null,
      clientRef: j['client_ref'] as String?,
      note: j['note'] as String?,
      appliedAt: rawApplied != null ? DateTime.tryParse(rawApplied) : null,
      job: rawJob is Map<String, dynamic> ? JobPosting.fromJson(rawJob) : null,
    );
  }
}

enum PendingKind { applyJob, createJob }

class PendingAction {
  PendingAction({
    required this.kind,
    required this.title,
    required this.payload,
    String? clientRef,
    DateTime? createdAt,
    this.jobId,
    this.lastError,
  })  : clientRef = clientRef ?? uuidV4(),
        createdAt = createdAt ?? DateTime.now();

  factory PendingAction.apply({
    required int jobId,
    required String jobTitle,
    String? note,
    String? clientRef,
  }) {
    final ref = clientRef ?? uuidV4();
    return PendingAction(
      kind: PendingKind.applyJob,
      jobId: jobId,
      title: 'Lamar: $jobTitle',
      clientRef: ref,
      payload: {
        'client_ref': ref,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
  }

  factory PendingAction.createJob({
    required String title,
    required String description,
    required int quota,
    String? location,
    String? mapsUrl,
    String? clientRef,
  }) {
    final ref = clientRef ?? uuidV4();
    return PendingAction(
      kind: PendingKind.createJob,
      title: 'Lowongan: $title',
      clientRef: ref,
      payload: {
        'title': title,
        'description': description,
        if (location != null && location.isNotEmpty) 'location': location,
        if (mapsUrl != null && mapsUrl.isNotEmpty) 'maps_url': mapsUrl,
        'quota': quota,
        'client_ref': ref,
      },
    );
  }

  final PendingKind kind;
  final int? jobId;
  final String title;
  final Map<String, dynamic> payload;
  final String clientRef;
  final DateTime createdAt;
  String? lastError;

  factory PendingAction.fromJson(Map<String, dynamic> j) => PendingAction(
        kind: PendingKind.values.byName(j['kind'] as String),
        jobId: (j['job_id'] as num?)?.toInt(),
        title: j['title'] as String,
        payload: Map<String, dynamic>.from(j['payload'] as Map),
        clientRef: j['client_ref'] as String,
        createdAt: DateTime.parse(j['created_at'] as String),
        lastError: j['last_error'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'job_id': jobId,
        'title': title,
        'payload': payload,
        'client_ref': clientRef,
        'created_at': createdAt.toIso8601String(),
        'last_error': lastError,
      };
}

class Fetched<T> {
  const Fetched(this.data, {this.fromCache = false, this.savedAt});
  final T data;
  final bool fromCache;
  final DateTime? savedAt;
}

enum SubmitOutcome { created, alreadyRecorded, queued }

class SyncReport {
  int sent = 0;
  int alreadyRecorded = 0;
  int failed = 0;
  int remaining = 0;
  bool offline = false;
}


class ProviderProfile {
  const ProviderProfile({
    required this.userId,
    required this.companyName,
    this.photoUrl,
    this.tagline,
    this.email,
    this.industry,
    this.companySize,
    this.foundedYear,
    this.description,
    this.address,
    this.city,
    this.mapsUrl,
    this.website,
    this.contactPhone,
  });

  final int userId;
  final String companyName;
  final String? photoUrl;
  final String? tagline;
  final String? email;
  final String? industry;
  final String? companySize;
  final String? foundedYear;
  final String? description;
  final String? address;
  final String? city;
  final String? mapsUrl;
  final String? website;
  final String? contactPhone;

  factory ProviderProfile.fromJson(Map<String, dynamic> j) => ProviderProfile(
        userId: (j['user_id'] as num).toInt(),
        companyName: (j['company_name'] as String?) ?? (j['name'] as String?) ?? 'Mitra',
        photoUrl: j['photo_url'] as String?,
        tagline: j['tagline'] as String?,
        email: j['email'] as String?,
        industry: j['industry'] as String?,
        companySize: j['company_size'] as String?,
        foundedYear: j['founded_year'] as String?,
        description: j['description'] as String?,
        address: j['address'] as String?,
        city: j['city'] as String?,
        mapsUrl: j['maps_url'] as String?,
        website: j['website'] as String?,
        contactPhone: j['contact_phone'] as String?,
      );

  Map<String, dynamic> toUpdateJson() => {
        'company_name': companyName,
        'tagline': tagline,
        'industry': industry,
        'company_size': companySize,
        'founded_year': foundedYear,
        'description': description,
        'address': address,
        'city': city,
        'maps_url': mapsUrl,
        'website': website,
        'contact_phone': contactPhone,
      };
}

class StudentProfile {
  const StudentProfile({
    required this.userId,
    required this.fullName,
    this.photoUrl,
    this.email,
    this.headline,
    this.bio,
    this.university,
    this.major,
    this.skills,
    this.availability,
    this.portfolioUrl,
    this.phone,
    this.city,
  });

  final int userId;
  final String fullName;
  final String? photoUrl;
  final String? email;
  final String? headline;
  final String? bio;
  final String? university;
  final String? major;
  final String? skills;
  final String? availability;
  final String? portfolioUrl;
  final String? phone;
  final String? city;

  factory StudentProfile.fromJson(Map<String, dynamic> j) => StudentProfile(
        userId: (j['user_id'] as num).toInt(),
        fullName: (j['full_name'] as String?) ?? (j['name'] as String?) ?? 'Mahasiswa',
        photoUrl: j['photo_url'] as String?,
        email: j['email'] as String?,
        headline: j['headline'] as String?,
        bio: j['bio'] as String?,
        university: j['university'] as String?,
        major: j['major'] as String?,
        skills: j['skills'] as String?,
        availability: j['availability'] as String?,
        portfolioUrl: j['portfolio_url'] as String?,
        phone: j['phone'] as String?,
        city: j['city'] as String?,
      );

  Map<String, dynamic> toUpdateJson() => {
        'full_name': fullName,
        'headline': headline,
        'bio': bio,
        'university': university,
        'major': major,
        'skills': skills,
        'availability': availability,
        'portfolio_url': portfolioUrl,
        'phone': phone,
        'city': city,
      };
}

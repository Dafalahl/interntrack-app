import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../data/interntrack_repository.dart';
import '../data/models.dart';

class StudentProfilePage extends StatefulWidget {
  const StudentProfilePage({
    super.key,
    this.studentId,
    this.isEditable = false,
  });

  final int? studentId;
  final bool isEditable;

  @override
  State<StudentProfilePage> createState() => _StudentProfilePageState();
}

class _StudentProfilePageState extends State<StudentProfilePage> {
  bool _loading = true;
  bool _saving = false;
  bool _uploadingPhoto = false;
  String? _error;
  StudentProfile? _profile;
  String? _photoUrl;

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _headlineCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _univCtrl = TextEditingController();
  final _majorCtrl = TextEditingController();
  final _skillsCtrl = TextEditingController();
  final _availabilityCtrl = TextEditingController();
  final _portfolioCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _headlineCtrl.dispose();
    _bioCtrl.dispose();
    _univCtrl.dispose();
    _majorCtrl.dispose();
    _skillsCtrl.dispose();
    _availabilityCtrl.dispose();
    _portfolioCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = context.read<InternTrackRepository>();
      final profile = widget.isEditable
          ? await repo.fetchMyStudentProfile()
          : await repo.fetchStudentProfile(widget.studentId!);
      _profile = profile;
      _photoUrl = profile.photoUrl;
      _nameCtrl.text = profile.fullName;
      _headlineCtrl.text = profile.headline ?? '';
      _bioCtrl.text = profile.bio ?? '';
      _univCtrl.text = profile.university ?? '';
      _majorCtrl.text = profile.major ?? '';
      _skillsCtrl.text = profile.skills ?? '';
      _availabilityCtrl.text = profile.availability ?? '';
      _portfolioCtrl.text = profile.portfolioUrl ?? '';
      _phoneCtrl.text = profile.phone ?? '';
      _cityCtrl.text = profile.city ?? '';
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final repo = context.read<InternTrackRepository>();
      final updated = await repo.updateMyStudentProfile(
        StudentProfile(
          userId: _profile?.userId ?? 0,
          fullName: _nameCtrl.text.trim(),
          headline: _headlineCtrl.text.trim(),
          bio: _bioCtrl.text.trim(),
          university: _univCtrl.text.trim(),
          major: _majorCtrl.text.trim(),
          skills: _skillsCtrl.text.trim(),
          availability: _availabilityCtrl.text.trim(),
          portfolioUrl: _portfolioCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          city: _cityCtrl.text.trim(),
        ),
      );
      _profile = updated;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil mahasiswa berhasil disimpan.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    setState(() => _uploadingPhoto = true);
    try {
      final bytes = await picked.readAsBytes();
      final repo = context.read<InternTrackRepository>();
      final url = await repo.uploadProfilePhoto(
        '/student/profile/photo',
        bytes,
        picked.name,
      );
      if (!mounted) return;
      setState(() => _photoUrl = url);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal unggah foto: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditable ? 'Profil Saya' : 'Profil Mahasiswa'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: widget.isEditable ? _buildEditForm() : _buildReadOnly(),
                    ),
                  ),
                ),
    );
  }

  Widget _buildEditForm() {
    final isVerifiedCampus = (_profile?.email ?? '').toLowerCase().endsWith('.ac.id');
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: const Color(0xFFEFF6FF),
                  backgroundImage: (_photoUrl != null && _photoUrl!.isNotEmpty)
                      ? NetworkImage(_photoUrl!)
                      : null,
                  child: (_photoUrl == null || _photoUrl!.isEmpty)
                      ? const Icon(Icons.person, size: 44, color: Color(0xFF1E3A8A))
                      : null,
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _uploadingPhoto ? null : _pickAndUploadPhoto,
                  icon: _uploadingPhoto
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.camera_alt_outlined, size: 18),
                  label: Text(_uploadingPhoto ? 'Mengunggah...' : 'Ubah Foto Profil'),
                ),
                if (isVerifiedCampus)
                  const Chip(
                    avatar: Icon(Icons.verified, size: 16, color: Color(0xFF15803D)),
                    label: Text('Terverifikasi Kampus (.ac.id)'),
                    backgroundColor: Color(0xFFDCFCE7),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Nama Lengkap *'),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Nama lengkap wajib diisi' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _headlineCtrl,
            decoration: const InputDecoration(
              labelText: 'Headline / Ringkasan Singkat',
              hintText: 'Contoh: Mahasiswa Teknik Informatika | Flutter & Laravel Enthusiast',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _univCtrl,
            decoration: const InputDecoration(labelText: 'Universitas / Kampus'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _majorCtrl,
            decoration: const InputDecoration(labelText: 'Jurusan / Program Studi'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _bioCtrl,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Tentang Saya (Deskripsi Diri)',
              hintText: 'Ceritakan pengalaman, proyek, atau minat magang Anda...',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _skillsCtrl,
            decoration: const InputDecoration(
              labelText: 'Keahlian (Skills)',
              hintText: 'Contoh: Flutter, Dart, Laravel, MySQL, UI/UX',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _availabilityCtrl,
            decoration: const InputDecoration(
              labelText: 'Ketersediaan Jam Kosong',
              hintText: 'Contoh: Senin-Rabu 13.00-17.00, Kamis-Jumat Full',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _portfolioCtrl,
            decoration: const InputDecoration(
              labelText: 'Link Portofolio / GitHub / LinkedIn',
              hintText: 'https://github.com/username',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'No. HP / WhatsApp'),
            validator: (v) {
              if (v != null && v.trim().isNotEmpty && !RegExp(r'^[0-9]+$').hasMatch(v.trim())) {
                return 'No. HP / WhatsApp harus berupa angka';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _cityCtrl,
            decoration: const InputDecoration(labelText: 'Domisili / Kota'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Simpan Profil'),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnly() {
    final p = _profile!;
    final isVerifiedCampus = (p.email ?? '').toLowerCase().endsWith('.ac.id');
    final skillList = (p.skills ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: 105,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFBAE6FD), Color(0xFF0284C7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    bottom: -36,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: CircleAvatar(
                        radius: 36,
                        backgroundColor: const Color(0xFFEFF6FF),
                        backgroundImage: (p.photoUrl != null && p.photoUrl!.isNotEmpty)
                            ? NetworkImage(p.photoUrl!)
                            : null,
                        child: (p.photoUrl == null || p.photoUrl!.isEmpty)
                            ? const Icon(Icons.person, size: 36, color: Color(0xFF1E3A8A))
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 44),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            p.fullName,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        if (isVerifiedCampus) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.verified, size: 20, color: Color(0xFF0284C7)),
                        ],
                      ],
                    ),
                    if (p.headline != null && p.headline!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        p.headline!,
                        style: const TextStyle(color: Color(0xFF475569), fontSize: 14),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (p.city != null && p.city!.isNotEmpty)
                          _pill(Icons.location_on_outlined, p.city!),
                        if (p.university != null && p.university!.isNotEmpty)
                          _pill(Icons.school_outlined, p.university!),
                        if (p.major != null && p.major!.isNotEmpty)
                          _pill(Icons.book_outlined, p.major!),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Detail & Ketersediaan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (p.availability != null && p.availability!.isNotEmpty)
                  _infoRow(Icons.schedule_outlined, 'Jam Kosong', p.availability!),
                if (p.phone != null && p.phone!.isNotEmpty)
                  _infoRow(Icons.phone_outlined, 'Kontak', p.phone!),
                if (p.email != null && p.email!.isNotEmpty)
                  _infoRow(Icons.email_outlined, 'Email', p.email!),
                if (p.portfolioUrl != null && p.portfolioUrl!.isNotEmpty)
                  _infoRow(Icons.link, 'Portofolio', p.portfolioUrl!),
                if (skillList.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final skill in skillList)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            skill,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF6B21A8),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        if (p.bio != null && p.bio!.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tentang Mahasiswa',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    p.bio!,
                    style: const TextStyle(color: Color(0xFF334155), height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _pill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF1E3A8A)),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E3A8A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: const Color(0xFF64748B)),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(color: Color(0xFF0F172A), fontSize: 14),
                children: [
                  TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w600)),
                  TextSpan(text: value),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

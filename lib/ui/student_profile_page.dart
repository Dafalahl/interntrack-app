import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../data/interntrack_repository.dart';
import '../data/models.dart';
import 'glass.dart';
import 'responsive_layout.dart';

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

class _StudentProfilePageState extends State<StudentProfilePage>
    with SingleTickerProviderStateMixin {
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

  // Animasi beruntun (atur waktunya di DashboardMotion, glass.dart)
  late final AnimationController _revealCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: DashboardMotion.totalMs),
    reverseDuration: const Duration(milliseconds: DashboardMotion.exitMs),
  );
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _revealCtrl.dispose();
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
    _revealCtrl.value = 0;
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
      if (mounted) {
        setState(() => _loading = false);
        // Isi halaman naik satu per satu setelah data siap
        _revealCtrl.forward();
      }
    }
  }

  /// Tutup halaman: isi turun satu per satu dulu, baru kembali.
  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    await _revealCtrl.reverse();
    if (mounted) Navigator.of(context).pop();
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
        SnackBar(
          content: Text('Gagal menyimpan: $e'),
          backgroundColor: AppColors.danger,
        ),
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
      if (!mounted) return;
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
        SnackBar(
          content: Text('Gagal unggah foto: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  // Dekorasi kolom isian: kaca putih, bentuk pil, ikon di kiri
  InputDecoration _decoration({
    required String label,
    String? hint,
    IconData? icon,
    double radius = 28,
  }) {
    OutlineInputBorder border(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: true,
      filled: true,
      fillColor: AppColors.glassField,
      labelStyle: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 14,
      ),
      floatingLabelStyle: const TextStyle(color: AppColors.navy),
      hintStyle: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 13,
      ),
      errorStyle: const TextStyle(color: AppColors.danger),
      prefixIcon: icon == null
          ? null
          : Icon(icon, size: 20, color: AppColors.textSecondary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.navy, width: 1.2),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, width: 1.2),
    );
  }

  // Header kaca: tombol kembali + judul
  Widget _buildHeader(bool isWide) {
    return GlassPanel(
      radius: 0,
      shadow: false,
      border: const Border(
        bottom: BorderSide(color: AppColors.border),
      ),
      padding: EdgeInsets.symmetric(horizontal: isWide ? 20 : 8),
      child: SizedBox(
        height: isWide ? 68 : 56,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Kembali',
              onPressed: _close,
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.isEditable ? 'Profil Saya' : 'Profil Mahasiswa',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isWide ? 18 : 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(bool isWide) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.navy),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: GlassPanel(
              radius: 20,
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 36,
                    color: AppColors.danger,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textBody),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _load,
                    style: AppButtonStyles.navyGlass(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final sidePad = isWide ? 28.0 : 16.0;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(sidePad, isWide ? 28 : 16, sidePad, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: widget.isEditable
              ? _buildEditForm(isWide)
              : _buildReadOnly(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = Breakpoints.isDesktop(context);

    return GlassBackground(
      // Sediakan animasi beruntun untuk DashboardReveal di halaman ini
      child: DashboardTransition(
        open: (builder) =>
            Navigator.of(context).push<void>(FadeUpRoute<void>(builder: builder)),
        animation: _revealCtrl,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _buildHeader(isWide),
                Expanded(child: _buildBody(isWide)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===================== MODE EDIT =====================

  Widget _buildEditForm(bool isWide) {
    final isVerifiedCampus =
        (_profile?.email ?? '').toLowerCase().endsWith('.ac.id');
    const fieldStyle = TextStyle(color: AppColors.textPrimary, fontSize: 14);

    return Form(
      key: _formKey,
      child: DashboardReveal(
        order: 1,
        child: GlassPanel(
          radius: 24,
          padding: EdgeInsets.all(isWide ? 28 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Judul bagian
              DashboardReveal(
                order: 2,
                child: _SectionTitle(
                  icon: Icons.person_outline_rounded,
                  title: 'Data Diri',
                  subtitle: 'Lengkapi profil supaya mitra mengenal Anda.',
                ),
              ),
              const SizedBox(height: 24),
              // Foto profil
              DashboardReveal(
                order: 3,
                child: Column(
                  children: [
                    _AvatarRing(
                      photoUrl: _photoUrl,
                      fallbackIcon: Icons.person_rounded,
                      radius: 44,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _uploadingPhoto ? null : _pickAndUploadPhoto,
                      style: AppButtonStyles.navyGlass(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      icon: _uploadingPhoto
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.navy,
                              ),
                            )
                          : const Icon(Icons.camera_alt_outlined, size: 16),
                      label: Text(
                        _uploadingPhoto ? 'Mengunggah...' : 'Ubah Foto Profil',
                      ),
                    ),
                    if (isVerifiedCampus) ...[
                      const SizedBox(height: 10),
                      const _VerifiedChip(),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              DashboardReveal(
                order: 4,
                child: TextFormField(
                  controller: _nameCtrl,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Nama Lengkap *',
                    icon: Icons.badge_outlined,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama lengkap wajib diisi'
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 4,
                child: TextFormField(
                  controller: _headlineCtrl,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Headline / Ringkasan Singkat',
                    hint:
                        'Contoh: Mahasiswa Teknik Informatika | Flutter & Laravel Enthusiast',
                    icon: Icons.short_text_rounded,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 5,
                child: TextFormField(
                  controller: _univCtrl,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Universitas / Kampus',
                    icon: Icons.school_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 5,
                child: TextFormField(
                  controller: _majorCtrl,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Jurusan / Program Studi',
                    icon: Icons.menu_book_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 6,
                child: TextFormField(
                  controller: _bioCtrl,
                  maxLines: 4,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Tentang Saya (Deskripsi Diri)',
                    hint:
                        'Ceritakan pengalaman, proyek, atau minat magang Anda...',
                    radius: 24,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 6,
                child: TextFormField(
                  controller: _skillsCtrl,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Keahlian (Skills)',
                    hint: 'Contoh: Flutter, Dart, Laravel, MySQL, UI/UX',
                    icon: Icons.auto_awesome_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 7,
                child: TextFormField(
                  controller: _availabilityCtrl,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Ketersediaan Jam Kosong',
                    hint: 'Contoh: Senin-Rabu 13.00-17.00, Kamis-Jumat Full',
                    icon: Icons.schedule_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 7,
                child: TextFormField(
                  controller: _portfolioCtrl,
                  keyboardType: TextInputType.url,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Link Portofolio / GitHub / LinkedIn',
                    hint: 'https://github.com/username',
                    icon: Icons.link_rounded,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 8,
                child: TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'No. HP / WhatsApp',
                    icon: Icons.phone_outlined,
                  ),
                  validator: (v) {
                    if (v != null &&
                        v.trim().isNotEmpty &&
                        !RegExp(r'^[0-9]+$').hasMatch(v.trim())) {
                      return 'No. HP / WhatsApp harus berupa angka';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 8,
                child: TextFormField(
                  controller: _cityCtrl,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Domisili / Kota',
                    icon: Icons.location_city_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Tombol simpan: kaca biru muda
              DashboardReveal(
                order: 8,
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    style: AppButtonStyles.navyGlass(
                      minimumSize: const Size(0, 48),
                    ),
                    icon: _saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.navy,
                            ),
                          )
                        : const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Simpan Profil'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===================== MODE LIHAT =====================

  Widget _buildReadOnly() {
    final p = _profile!;
    final isVerifiedCampus = (p.email ?? '').toLowerCase().endsWith('.ac.id');
    final skillList = (p.skills ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final hasDetail = (p.availability?.isNotEmpty ?? false) ||
        (p.phone?.isNotEmpty ?? false) ||
        (p.email?.isNotEmpty ?? false) ||
        (p.portfolioUrl?.isNotEmpty ?? false) ||
        skillList.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Kartu utama: banner + foto + nama
        DashboardReveal(
          order: 1,
          child: GlassPanel(
            radius: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const _Banner(),
                    Positioned(
                      left: 20,
                      bottom: -36,
                      child: _AvatarRing(
                        photoUrl: p.photoUrl,
                        fallbackIcon: Icons.person_rounded,
                        radius: 36,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 46),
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
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (isVerifiedCampus) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.verified,
                              size: 20,
                              color: AppColors.link,
                            ),
                          ],
                        ],
                      ),
                      if (p.headline != null && p.headline!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          p.headline!,
                          style: const TextStyle(
                            color: AppColors.textBody,
                            fontSize: 14,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (p.city != null && p.city!.isNotEmpty)
                            _InfoChip(
                              icon: Icons.location_on_outlined,
                              text: p.city!,
                            ),
                          if (p.university != null && p.university!.isNotEmpty)
                            _InfoChip(
                              icon: Icons.school_outlined,
                              text: p.university!,
                            ),
                          if (p.major != null && p.major!.isNotEmpty)
                            _InfoChip(
                              icon: Icons.menu_book_outlined,
                              text: p.major!,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // 2. Detail & ketersediaan
        if (hasDetail) ...[
          const SizedBox(height: 14),
          DashboardReveal(
            order: 2,
            child: _SectionCard(
              icon: Icons.info_outline_rounded,
              title: 'Detail & Ketersediaan',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (p.availability != null && p.availability!.isNotEmpty)
                    _InfoRow(
                      icon: Icons.schedule_outlined,
                      label: 'Jam Kosong',
                      value: p.availability!,
                    ),
                  if (p.phone != null && p.phone!.isNotEmpty)
                    _InfoRow(
                      icon: Icons.phone_outlined,
                      label: 'Kontak',
                      value: p.phone!,
                    ),
                  if (p.email != null && p.email!.isNotEmpty)
                    _InfoRow(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: p.email!,
                    ),
                  if (p.portfolioUrl != null && p.portfolioUrl!.isNotEmpty)
                    _InfoRow(
                      icon: Icons.link_rounded,
                      label: 'Portofolio',
                      value: p.portfolioUrl!,
                    ),
                  if (skillList.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Keahlian',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final skill in skillList)
                          _InfoChip(text: skill),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        // 3. Tentang mahasiswa
        if (p.bio != null && p.bio!.isNotEmpty) ...[
          const SizedBox(height: 14),
          DashboardReveal(
            order: 3,
            child: _SectionCard(
              icon: Icons.person_outline_rounded,
              title: 'Tentang Mahasiswa',
              child: Text(
                p.bio!,
                style: const TextStyle(
                  color: AppColors.textBody,
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ===================== KOMPONEN KECIL =====================

/// Judul bagian dengan ikon kaca biru (seperti di form lowongan).
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: GlassDecorations.navy(14),
          child: Icon(icon, color: AppColors.onBlueGlass, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Kartu kaca dengan judul berikon (untuk mode lihat).
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 20,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: GlassDecorations.navy(12),
                child: Icon(icon, size: 18, color: AppColors.onBlueGlass),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// Banner biru muda lembut di atas kartu profil.
class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 105,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xCCDBEAFE), Color(0xCC93C5FD)],
        ),
      ),
    );
  }
}

/// Foto profil bulat dengan cincin putih + bayangan biru halus.
class _AvatarRing extends StatelessWidget {
  const _AvatarRing({
    required this.photoUrl,
    required this.fallbackIcon,
    required this.radius,
  });

  final String? photoUrl;
  final IconData fallbackIcon;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: const [
          BoxShadow(
            color: AppColors.glassLift,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.tint,
        backgroundImage: hasPhoto ? NetworkImage(photoUrl!) : null,
        onBackgroundImageError: hasPhoto ? (_, __) {} : null,
        child: hasPhoto
            ? null
            : Icon(fallbackIcon, size: radius, color: AppColors.navy),
      ),
    );
  }
}

/// Chip pil biru muda (kota, kampus, skill).
class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderBlueStrong),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: AppColors.navy),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip hijau "Terverifikasi Kampus".
class _VerifiedChip extends StatelessWidget {
  const _VerifiedChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.successBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified, size: 15, color: AppColors.successText),
          SizedBox(width: 6),
          Text(
            'Terverifikasi Kampus (.ac.id)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.successText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris info: ikon, label abu (lebar tetap), isi tebal.
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              icon,
              size: 16,
              color: AppColors.navy.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
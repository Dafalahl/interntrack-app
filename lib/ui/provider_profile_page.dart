import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../data/interntrack_repository.dart';
import '../data/models.dart';
import 'glass.dart';
import 'responsive_layout.dart';

class ProviderProfilePage extends StatefulWidget {
  const ProviderProfilePage({
    super.key,
    this.providerId,
    this.isEditable = false,
  });

  final int? providerId;
  final bool isEditable;

  @override
  State<ProviderProfilePage> createState() => _ProviderProfilePageState();
}

class _ProviderProfilePageState extends State<ProviderProfilePage>
    with SingleTickerProviderStateMixin {
  bool _loading = true;
  bool _saving = false;
  bool _uploadingPhoto = false;
  String? _error;
  ProviderProfile? _profile;
  String? _photoUrl;

  final _formKey = GlobalKey<FormState>();
  final _companyCtrl = TextEditingController();
  final _industryCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _mapsCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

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
    _companyCtrl.dispose();
    _industryCtrl.dispose();
    _descCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _mapsCtrl.dispose();
    _websiteCtrl.dispose();
    _phoneCtrl.dispose();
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
          ? await repo.fetchMyProviderProfile()
          : await repo.fetchProviderProfile(widget.providerId!);
      _profile = profile;
      _photoUrl = profile.photoUrl;
      _companyCtrl.text = profile.companyName;
      _industryCtrl.text = profile.industry ?? '';
      _descCtrl.text = profile.description ?? '';
      _addressCtrl.text = profile.address ?? '';
      _cityCtrl.text = profile.city ?? '';
      _mapsCtrl.text = profile.mapsUrl ?? '';
      _websiteCtrl.text = profile.website ?? '';
      _phoneCtrl.text = profile.contactPhone ?? '';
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
      final updated = await repo.updateMyProviderProfile(
        ProviderProfile(
          userId: _profile?.userId ?? 0,
          companyName: _companyCtrl.text.trim(),
          industry: _industryCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          address: _addressCtrl.text.trim(),
          city: _cityCtrl.text.trim(),
          mapsUrl: _mapsCtrl.text.trim(),
          website: _websiteCtrl.text.trim(),
          contactPhone: _phoneCtrl.text.trim(),
        ),
      );
      _profile = updated;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil perusahaan berhasil disimpan.')),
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
        '/provider/profile/photo',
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

  void _copy(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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
                widget.isEditable ? 'Profil Perusahaan' : 'Profil Mitra',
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
                  icon: Icons.business_outlined,
                  title: 'Data Perusahaan',
                  subtitle: 'Profil ini dilihat mahasiswa saat melamar.',
                ),
              ),
              const SizedBox(height: 24),
              // Logo perusahaan
              DashboardReveal(
                order: 3,
                child: Column(
                  children: [
                    _LogoBox(photoUrl: _photoUrl, size: 88),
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
                        _uploadingPhoto ? 'Mengunggah...' : 'Ubah Foto / Logo',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              DashboardReveal(
                order: 4,
                child: TextFormField(
                  controller: _companyCtrl,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Nama Perusahaan *',
                    icon: Icons.business_outlined,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama perusahaan wajib diisi'
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 4,
                child: TextFormField(
                  controller: _industryCtrl,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Bidang Industri',
                    hint: 'Contoh: Teknologi Informasi, Manufaktur, Keuangan',
                    icon: Icons.category_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 5,
                child: TextFormField(
                  controller: _descCtrl,
                  maxLines: 4,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Tentang Perusahaan',
                    hint: 'Jelaskan profil singkat perusahaan...',
                    radius: 24,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 6,
                child: TextFormField(
                  controller: _cityCtrl,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Kota / Daerah',
                    hint: 'Contoh: Magelang, Yogyakarta',
                    icon: Icons.location_city_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 6,
                child: TextFormField(
                  controller: _addressCtrl,
                  maxLines: 2,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Alamat Lengkap',
                    icon: Icons.home_work_outlined,
                    radius: 24,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 7,
                child: TextFormField(
                  controller: _mapsCtrl,
                  keyboardType: TextInputType.url,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Link Google Maps (Opsional)',
                    hint: 'https://maps.google.com/...',
                    icon: Icons.map_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DashboardReveal(
                order: 7,
                child: TextFormField(
                  controller: _websiteCtrl,
                  keyboardType: TextInputType.url,
                  style: fieldStyle,
                  cursorColor: AppColors.navy,
                  decoration: _decoration(
                    label: 'Website (Opsional)',
                    hint: 'https://perusahaan.com',
                    icon: Icons.language_outlined,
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
                    label: 'Kontak / Telepon (Opsional)',
                    icon: Icons.phone_outlined,
                  ),
                  validator: (v) {
                    if (v != null &&
                        v.trim().isNotEmpty &&
                        !RegExp(r'^[0-9]+$').hasMatch(v.trim())) {
                      return 'Nomor telepon harus berupa angka';
                    }
                    return null;
                  },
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
    final hasCity = p.city != null && p.city!.isNotEmpty;
    final hasIndustry = p.industry != null && p.industry!.isNotEmpty;
    final hasMaps = p.mapsUrl != null && p.mapsUrl!.isNotEmpty;
    final hasWebsite = p.website != null && p.website!.isNotEmpty;

    final hasDetail = (p.address?.isNotEmpty ?? false) ||
        (p.contactPhone?.isNotEmpty ?? false) ||
        hasWebsite ||
        (p.email?.isNotEmpty ?? false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Kartu utama: banner + logo + nama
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
                      child: _LogoBox(photoUrl: p.photoUrl, size: 72),
                    ),
                  ],
                ),
                const SizedBox(height: 46),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.companyName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (hasCity || hasIndustry) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (hasCity)
                              _InfoChip(
                                icon: Icons.location_on_outlined,
                                text: p.city!,
                              ),
                            if (hasIndustry)
                              _InfoChip(
                                icon: Icons.category_outlined,
                                text: p.industry!,
                              ),
                          ],
                        ),
                      ],
                      if (hasMaps || hasWebsite) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (hasMaps)
                              FilledButton.icon(
                                onPressed: () => _copy(
                                  p.mapsUrl!,
                                  'Link Google Maps disalin ke clipboard.',
                                ),
                                style: AppButtonStyles.navyGlass(
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                ),
                                icon: const Icon(Icons.map_outlined, size: 16),
                                label: const Text('Salin Link Maps'),
                              ),
                            if (hasWebsite)
                              OutlinedButton.icon(
                                onPressed: () => _copy(
                                  p.website!,
                                  'Website disalin ke clipboard.',
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  foregroundColor: AppColors.navy,
                                  backgroundColor: AppColors.glassField,
                                  side: const BorderSide(
                                    color: AppColors.borderBlueStrong,
                                  ),
                                  shape: const StadiumBorder(),
                                ),
                                icon: const Icon(
                                  Icons.language_outlined,
                                  size: 16,
                                ),
                                label: const Text('Salin Website'),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // 2. Tentang perusahaan
        if (p.description != null && p.description!.isNotEmpty) ...[
          const SizedBox(height: 14),
          DashboardReveal(
            order: 2,
            child: _SectionCard(
              icon: Icons.business_outlined,
              title: 'Tentang Perusahaan',
              child: Text(
                p.description!,
                style: const TextStyle(
                  color: AppColors.textBody,
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
            ),
          ),
        ],
        // 3. Detail & kontak
        if (hasDetail) ...[
          const SizedBox(height: 14),
          DashboardReveal(
            order: 3,
            child: _SectionCard(
              icon: Icons.contact_page_outlined,
              title: 'Detail & Kontak',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (p.address != null && p.address!.isNotEmpty)
                    _InfoRow(
                      icon: Icons.home_work_outlined,
                      label: 'Alamat',
                      value: p.address!,
                    ),
                  if (p.contactPhone != null && p.contactPhone!.isNotEmpty)
                    _InfoRow(
                      icon: Icons.phone_outlined,
                      label: 'Kontak',
                      value: p.contactPhone!,
                    ),
                  if (hasWebsite)
                    _InfoRow(
                      icon: Icons.language_outlined,
                      label: 'Website',
                      value: p.website!,
                    ),
                  if (p.email != null && p.email!.isNotEmpty)
                    _InfoRow(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: p.email!,
                    ),
                ],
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
      height: 110,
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

/// Logo perusahaan kotak sudut bulat, bingkai putih + bayangan biru halus.
class _LogoBox extends StatelessWidget {
  const _LogoBox({required this.photoUrl, required this.size});

  final String? photoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.isNotEmpty;
    final fallback = Icon(
      Icons.business_rounded,
      size: size * 0.5,
      color: AppColors.navy,
    );

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppColors.glassLift,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: size,
          height: size,
          color: AppColors.tint,
          child: hasPhoto
              ? Image.network(
                  photoUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => fallback,
                )
              : fallback,
        ),
      ),
    );
  }
}

/// Chip pil biru muda (kota, industri).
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
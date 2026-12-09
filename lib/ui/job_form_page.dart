import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/applications_controller.dart';
import '../state/jobs_controller.dart';
import 'glass.dart';
import 'responsive_layout.dart';

class JobFormPage extends StatefulWidget {
  const JobFormPage({super.key, this.job});

  /// Kalau diisi, form berjalan dalam mode edit.
  final JobPosting? job;

  @override
  State<JobFormPage> createState() => _JobFormPageState();
}

class _JobFormPageState extends State<JobFormPage>
    with SingleTickerProviderStateMixin {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _mapsUrlCtrl = TextEditingController();
  final _quotaCtrl = TextEditingController(text: '2');

  bool get _isEdit => widget.job != null;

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
    final job = widget.job;
    if (job != null) {
      _titleCtrl.text = job.title;
      _descCtrl.text = job.description;
      _locationCtrl.text = job.location ?? '';
      _mapsUrlCtrl.text = job.mapsUrl ?? '';
      _quotaCtrl.text = job.quota.toString();
    }
    _revealCtrl.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<JobsController>().clearFormErrors();
    });
  }

  @override
  void dispose() {
    _revealCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _mapsUrlCtrl.dispose();
    _quotaCtrl.dispose();
    super.dispose();
  }

  /// Tutup halaman: elemen turun satu per satu dulu, baru kembali.
  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    await _revealCtrl.reverse();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _submit() async {
    final jobs = context.read<JobsController>();

    if (_isEdit) {
      final (ok, msg) = await jobs.updateJob(
        widget.job!.id,
        title: _titleCtrl.text,
        description: _descCtrl.text,
        location: _locationCtrl.text,
        mapsUrl: _mapsUrlCtrl.text,
        quotaText: _quotaCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: ok ? null : AppColors.danger,
        ),
      );
      if (ok) await _close();
      return;
    }

    final apps = context.read<ApplicationsController>();

    final (outcome, msg) = await jobs.createJob(
      title: _titleCtrl.text,
      description: _descCtrl.text,
      location: _locationCtrl.text,
      mapsUrl: _mapsUrlCtrl.text,
      quotaText: _quotaCtrl.text,
    );

    if (!mounted) return;

    if (outcome != null) {
      await apps.refreshQueue();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      await _close();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
      );
    }
  }

  // Dekorasi kolom isian: kaca putih, bentuk pil, ikon di kiri
  InputDecoration _decoration({
    required String label,
    String? hint,
    IconData? icon,
    String? errorText,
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
      errorText: errorText,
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
    return DashboardReveal(
      order: 0,
      distance: 0,
      child: GlassPanel(
        radius: 0,
        shadow: false,
        border: const Border(
          bottom: BorderSide(color: AppColors.border),
        ),
        padding: EdgeInsets.symmetric(horizontal: isWide ? 20 : 8),
        child: SizedBox(
          height: isWide ? 68 : 56,
          child: DashboardReveal(
            order: 1,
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
                    _isEdit ? 'Edit Lowongan Magang' : 'Buat Lowongan Magang',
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jobs = context.watch<JobsController>();
    final isWide = Breakpoints.isDesktop(context);
    final sidePad = isWide ? 28.0 : 16.0;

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
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      sidePad,
                      isWide ? 28 : 16,
                      sidePad,
                      28,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        // Kartu kaca berisi form
                        child: DashboardReveal(
                          order: 2,
                          child: GlassPanel(
                            radius: 24,
                            padding: EdgeInsets.all(isWide ? 28 : 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Judul bagian
                                DashboardReveal(
                                  order: 3,
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: GlassDecorations.navy(14),
                                        child: Icon(
                                          _isEdit
                                              ? Icons.edit_note_rounded
                                              : Icons.work_outline_rounded,
                                          color: AppColors.onBlueGlass,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Detail Lowongan',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              _isEdit
                                                  ? 'Perbarui informasi posisi magang ini.'
                                                  : 'Isi informasi posisi magang yang ditawarkan.',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),
                                DashboardReveal(
                                  order: 4,
                                  child: TextField(
                                    controller: _titleCtrl,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                    ),
                                    cursorColor: AppColors.navy,
                                    decoration: _decoration(
                                      label: 'Judul Posisi',
                                      hint: 'Contoh: Backend Developer',
                                      icon: Icons.badge_outlined,
                                      errorText: jobs.fieldErrors['title'],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                DashboardReveal(
                                  order: 5,
                                  child: TextField(
                                    controller: _descCtrl,
                                    maxLines: 4,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                    ),
                                    cursorColor: AppColors.navy,
                                    decoration: _decoration(
                                      label: 'Deskripsi Singkat',
                                      hint:
                                          'Jelaskan tugas, syarat, dan benefit magang...',
                                      radius: 24,
                                      errorText:
                                          jobs.fieldErrors['description'],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                DashboardReveal(
                                  order: 6,
                                  child: TextField(
                                    controller: _locationCtrl,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                    ),
                                    cursorColor: AppColors.navy,
                                    decoration: _decoration(
                                      label: 'Lokasi / Daerah',
                                      hint:
                                          'Contoh: Magelang, Yogyakarta, Semarang',
                                      icon: Icons.location_on_outlined,
                                      errorText: jobs.fieldErrors['location'],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                DashboardReveal(
                                  order: 7,
                                  child: TextField(
                                    controller: _mapsUrlCtrl,
                                    keyboardType: TextInputType.url,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                    ),
                                    cursorColor: AppColors.navy,
                                    decoration: _decoration(
                                      label: 'Link Google Maps (Opsional)',
                                      hint: 'https://maps.google.com/...',
                                      icon: Icons.map_outlined,
                                      errorText: jobs.fieldErrors['maps_url'],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                DashboardReveal(
                                  order: 8,
                                  child: TextField(
                                    controller: _quotaCtrl,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                    ),
                                    cursorColor: AppColors.navy,
                                    decoration: _decoration(
                                      label: 'Kuota',
                                      hint: 'Jumlah peserta',
                                      icon: Icons.people_outline,
                                      errorText: jobs.fieldErrors['quota'],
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
                                      onPressed:
                                          jobs.submitting ? null : _submit,
                                      style: AppButtonStyles.navyGlass(
                                        minimumSize: const Size(0, 48),
                                      ),
                                      icon: jobs.submitting
                                          ? const SizedBox(
                                              height: 18,
                                              width: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppColors.navy,
                                              ),
                                            )
                                          : Icon(
                                              _isEdit
                                                  ? Icons.save_outlined
                                                  : Icons.add_rounded,
                                              size: 18,
                                            ),
                                      label: Text(
                                        _isEdit
                                            ? 'Simpan Perubahan'
                                            : 'Simpan Lowongan',
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
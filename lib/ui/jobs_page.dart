import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/applications_controller.dart';
import '../state/auth_controller.dart';
import '../state/jobs_controller.dart';
import 'glass.dart';
import 'provider_profile_page.dart';
import 'job_form_page.dart';
import 'responsive_layout.dart';
import 'state_view.dart';

// ===== PENGATURAN DIALOG =====
const double _kBarrierBlur = 6; // seberapa buram latar belakang dialog
// ============================

class JobsPage extends StatefulWidget {
  const JobsPage({super.key});

  @override
  State<JobsPage> createState() => _JobsPageState();
}

class _JobsPageState extends State<JobsPage> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // Dekorasi kolom isian di dialog: kaca putih, bentuk pil (sama seperti tombol)
  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
  }) {
    OutlineInputBorder border(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      labelText: label,
      hintText: hint,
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      border: border(AppColors.glassBorder),
      enabledBorder: border(AppColors.glassBorder),
      focusedBorder: border(AppColors.navy, width: 1.2),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, width: 1.2),
    );
  }

  Future<void> _showApplyDialog(BuildContext context, JobPosting job) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final majorCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final apps = context.read<ApplicationsController>();

    const fieldStyle = TextStyle(color: AppColors.textPrimary, fontSize: 14);

    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.navy.withValues(alpha: 0.10),
      // Latar belakang ikut diburamkan, muncul pelan bersama dialog
      builder: (ctx) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: _kBarrierBlur),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        builder: (context, sigma, child) => BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: child,
        ),
        child: Dialog(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            // Kotak dialog: kaca penuh
            child: GlassPanel(
              radius: 24,
              blur: 28,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lamar: ${job.title}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (job.providerName != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          job.providerName!,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.link,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: nameCtrl,
                        style: fieldStyle,
                        cursorColor: AppColors.navy,
                        decoration: _fieldDecoration(
                          label: 'Nama Lengkap *',
                          hint: 'Masukkan nama lengkap Anda',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nama lengkap wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: phoneCtrl,
                        style: fieldStyle,
                        cursorColor: AppColors.navy,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: _fieldDecoration(
                          label: 'No. HP / WhatsApp *',
                          hint: 'Contoh: 081234567890',
                        ),
                        validator: (v) {
                          final val = v?.trim() ?? '';
                          if (val.isEmpty) {
                            return 'No. HP / WhatsApp wajib diisi';
                          }
                          if (!RegExp(r'^[0-9]+$').hasMatch(val)) {
                            return 'No. HP / WhatsApp harus berupa angka';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: majorCtrl,
                        style: fieldStyle,
                        cursorColor: AppColors.navy,
                        decoration: _fieldDecoration(
                          label: 'Jurusan / Universitas *',
                          hint: 'Contoh: Teknik Informatika - UNTIDAR',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Jurusan / Universitas wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: noteCtrl,
                        style: fieldStyle,
                        cursorColor: AppColors.navy,
                        maxLines: 3,
                        decoration: _fieldDecoration(
                          label: 'Catatan / Portofolio Singkat (Opsional)',
                          hint:
                              'Tulis pengalaman singkat atau link CV/GitHub...',
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              minimumSize: const Size(0, 44),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              shape: const StadiumBorder(),
                            ),
                            child: const Text('Batal'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () {
                              if (formKey.currentState?.validate() ?? false) {
                                Navigator.pop(ctx, true);
                              }
                            },
                            style: AppButtonStyles.navyGlass(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 22),
                            ),
                            child: const Text('Kirim Lamaran'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final extraNote = noteCtrl.text.trim();
    final combinedNote = [
      'Nama: ${nameCtrl.text.trim()}',
      'No. HP: ${phoneCtrl.text.trim()}',
      'Jurusan/Kampus: ${majorCtrl.text.trim()}',
      if (extraNote.isNotEmpty) 'Catatan: $extraNote',
    ].join('\n');

    final (_, msg) = await apps.applyJob(job, note: combinedNote);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _confirmDeleteJob(BuildContext context, JobPosting job) async {
    final jobs = context.read<JobsController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.solid,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Hapus Lowongan?',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: Text(
          'Lowongan "${job.title}" beserta data pelamarnya akan dihapus permanen.',
          style: const TextStyle(color: AppColors.textBody),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
            ),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: AppButtonStyles.dangerGlass(
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final (ok, msg) = await jobs.deleteJob(job.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: ok ? null : AppColors.danger,
      ),
    );
  }

  // Kolom search: putih transparan, garis tipis, sudut pil
  InputDecoration _searchDecoration() {
    OutlineInputBorder border(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      filled: true,
      fillColor: AppColors.glassField,
      hintText: 'Cari lowongan, nama mitra, atau daerah...',
      hintStyle: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 14,
      ),
      prefixIcon: const Icon(
        Icons.search,
        color: AppColors.textSecondary,
      ),
      suffixIcon: _searchQuery.isNotEmpty
          ? IconButton(
              icon: const Icon(
                Icons.clear,
                color: AppColors.textSecondary,
              ),
              onPressed: () {
                _searchCtrl.clear();
                setState(() => _searchQuery = '');
              },
            )
          : null,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.navy, width: 1.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final jobs = context.watch<JobsController>();
    final apps = context.watch<ApplicationsController>();
    final isStudent = auth.user?.isStudent ?? false;
    final isProvider = auth.user?.isProvider ?? false;
    final isWide = Breakpoints.isDesktop(context);

    return ResponsiveContainer(
      padding: EdgeInsets.zero,
      child: StateView<List<JobPosting>>(
        state: jobs.state,
        onRefresh: jobs.load,
        isEmpty: (list) => list.isEmpty,
        emptyText: 'Belum ada lowongan magang tersedia.',
        builder: (context, items) {
          final padding = isWide
              ? const EdgeInsets.fromLTRB(28, 20, 28, 28)
              : const EdgeInsets.fromLTRB(16, 14, 16, 16);
          return LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 16.0;
              final availableWidth = constraints.maxWidth - padding.horizontal;
              final columns = availableWidth >= 900
                  ? 3
                  : (availableWidth >= 560 ? 2 : 1);
              final cardWidth =
                  (availableWidth - (spacing * (columns - 1))) / columns;

              final query = _searchQuery.trim().toLowerCase();
              final filtered = query.isEmpty
                  ? items
                  : items.where((job) {
                      final titleMatch =
                          job.title.toLowerCase().contains(query);
                      final providerMatch = (job.providerName ?? '')
                          .toLowerCase()
                          .contains(query);
                      final locationMatch =
                          (job.location ?? '').toLowerCase().contains(query);
                      return titleMatch || providerMatch || locationMatch;
                    }).toList();

              return RefreshIndicator(
                color: AppColors.navy,
                onRefresh: jobs.load,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: padding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 3. Kolom pencarian
                      if (isStudent) ...[
                        DashboardReveal(
                          order: 3,
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: (val) =>
                                setState(() => _searchQuery = val),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                            ),
                            cursorColor: AppColors.navy,
                            decoration: _searchDecoration(),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      if (isStudent &&
                          query.isEmpty &&
                          jobs.recommended.isNotEmpty) ...[
                        Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              size: 18,
                              color: AppColors.navy,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Rekomendasi untuk kamu',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Dicocokkan dari skill dan prodi di profilmu.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            for (final job in jobs.recommended)
                              SizedBox(
                                width: cardWidth,
                                child: _JobCard(
                                  job: job,
                                  isStudent: isStudent,
                                  isProvider: false,
                                  isSubmitting:
                                      apps.submitting || jobs.submitting,
                                  onApply: () =>
                                      _showApplyDialog(context, job),
                                  onDelete: () {},
                                  onEdit: () {},
                                  onViewProvider: () => openPage(
                                    context,
                                    (_) => ProviderProfilePage(
                                      providerId: job.providerId,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Semua Lowongan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (filtered.isEmpty)
                        const DashboardReveal(
                          order: 4,
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Center(
                              child: Text(
                                'Tidak ada lowongan yang sesuai dengan pencarian.',
                                style:
                                    TextStyle(color: AppColors.textSecondary),
                              ),
                            ),
                          ),
                        )
                      else
                        Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            // 4+. Kartu lowongan muncul satu per satu
                            for (final (i, job) in filtered.indexed)
                              SizedBox(
                                width: cardWidth,
                                child: DashboardReveal(
                                  order: 4 + i,
                                  child: _JobCard(
                                    job: job,
                                    isStudent: isStudent,
                                    isProvider: isProvider &&
                                      job.providerId == auth.user?.id,
                                    isSubmitting:
                                        apps.submitting || jobs.submitting,
                                    onApply: () =>
                                        _showApplyDialog(context, job),
                                    onDelete: () =>
                                        _confirmDeleteJob(context, job),
                                    // Pakai animasi fade up
                                    onEdit: () => openPage(
                                      context,
                                      (_) => JobFormPage(job: job),
                                    ),
                                    onViewProvider: () => openPage(
                                      context,
                                      (_) => ProviderProfilePage(
                                        providerId: job.providerId,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({
    required this.job,
    required this.isStudent,
    required this.isProvider,
    required this.isSubmitting,
    required this.onApply,
    required this.onDelete,
    required this.onEdit,
    required this.onViewProvider,
  });

  final JobPosting job;
  final bool isStudent;
  final bool isProvider;
  final bool isSubmitting;
  final VoidCallback onApply;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onViewProvider;

  @override
  Widget build(BuildContext context) {
    final isOpen = job.status.toLowerCase() == 'open';

    // Kartu kaca terang, sudut 16
    return GlassPanel(
      radius: 16,
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.tint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.business_rounded,
                  color: AppColors.navy,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    InkWell(
                      onTap: onViewProvider,
                      child: Text(
                        '${job.providerName ?? 'Mitra Industri'} • Lihat Profil',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.link,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (job.location != null && job.location!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              job.location!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: isOpen ? AppColors.successBg : AppColors.neutralBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isOpen ? 'Dibuka' : 'Ditutup',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isOpen
                        ? AppColors.successText
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.tint,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderBlueStrong),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.people_outline,
                  size: 15,
                  color: AppColors.navy,
                ),
                const SizedBox(width: 6),
                Text(
                  'Kuota: ${job.quota} peserta',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
          // Deskripsi di kotak kaca kecil
          if (job.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: AppColors.glassField,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Deskripsi',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    job.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (isStudent) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: (!isOpen || isSubmitting) ? null : onApply,
                icon: const Icon(Icons.send_rounded, size: 16),
                label: const Text('Lamar Sekarang'),
                style: AppButtonStyles.navyGlass(),
              ),
            ),
          ],
          if (isProvider) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                // Edit: kaca biru muda (sama dengan "Lamar Sekarang")
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isSubmitting ? null : onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                    style: AppButtonStyles.navyGlass(),
                  ),
                ),
                const SizedBox(width: 8),
                // Hapus: kaca merah muda lembut
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isSubmitting ? null : onDelete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Hapus'),
                    style: AppButtonStyles.dangerGlass(
                      minimumSize: const Size(0, 44),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
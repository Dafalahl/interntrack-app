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

  // Dekorasi kolom isian: putih kaca, garis putih tipis
  InputDecoration _glassFieldDecoration({
    required String label,
    required String hint,
  }) {
    OutlineInputBorder border(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.10),
      labelStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.75),
        fontSize: 14,
      ),
      floatingLabelStyle: const TextStyle(color: Colors.white),
      hintStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.45),
        fontSize: 13,
      ),
      errorStyle: const TextStyle(color: Color(0xFFFCA5A5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: border(Colors.white.withValues(alpha: 0.30)),
      enabledBorder: border(Colors.white.withValues(alpha: 0.30)),
      focusedBorder: border(Colors.white, width: 1.5),
      errorBorder: border(const Color(0xFFFCA5A5)),
      focusedErrorBorder: border(const Color(0xFFFCA5A5), width: 1.5),
    );
  }

  Future<void> _showApplyDialog(BuildContext context, JobPosting job) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final majorCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final apps = context.read<ApplicationsController>();

    const fieldStyle = TextStyle(color: Colors.white, fontSize: 14);

    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                decoration: BoxDecoration(
                  // warna hitam kebiruan seperti background aplikasi
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF1E3A8A).withValues(alpha: 0.55),
                      const Color(0xFF050B1F).withValues(alpha: 0.88),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                child: SingleChildScrollView(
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
                            color: Colors.white,
                          ),
                        ),
                        if (job.providerName != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            job.providerName!,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF7DD3FC),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: nameCtrl,
                          style: fieldStyle,
                          cursorColor: Colors.white,
                          decoration: _glassFieldDecoration(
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
                          cursorColor: Colors.white,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: _glassFieldDecoration(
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
                          cursorColor: Colors.white,
                          decoration: _glassFieldDecoration(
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
                          cursorColor: Colors.white,
                          maxLines: 3,
                          decoration: _glassFieldDecoration(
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
                                foregroundColor:
                                    Colors.white.withValues(alpha: 0.8),
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20),
                                shape: const StadiumBorder(),
                              ),
                              child: const Text('Batal'),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: () {
                                if (formKey.currentState?.validate() ??
                                    false) {
                                  Navigator.pop(ctx, true);
                                }
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.18),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 22),
                                shape: const StadiumBorder(),
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.35),
                                ),
                              ),
                              child: const Text(
                                'Kirim Lamaran',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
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
        title: const Text('Hapus Lowongan?'),
        content: Text(
          'Lowongan "${job.title}" beserta data pelamarnya akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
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
        backgroundColor: ok ? null : const Color(0xFFDC2626),
      ),
    );
  }

  // Kolom search: benar-benar transparan, garis putih tipis, sudut pil
  InputDecoration _searchDecoration() {
    OutlineInputBorder border(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      filled: false,
      hintText: 'Cari lowongan, nama mitra, atau daerah...',
      hintStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.6),
        fontSize: 14,
      ),
      prefixIcon: Icon(
        Icons.search,
        color: Colors.white.withValues(alpha: 0.75),
      ),
      suffixIcon: _searchQuery.isNotEmpty
          ? IconButton(
              icon: Icon(
                Icons.clear,
                color: Colors.white.withValues(alpha: 0.75),
              ),
              onPressed: () {
                _searchCtrl.clear();
                setState(() => _searchQuery = '');
              },
            )
          : null,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      border: border(Colors.white.withValues(alpha: 0.35)),
      enabledBorder: border(Colors.white.withValues(alpha: 0.35)),
      focusedBorder: border(Colors.white, width: 1.5),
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
          // Padding atas diperkecil supaya search tidak jauh dari header
          final padding = isWide
              ? const EdgeInsets.fromLTRB(28, 14, 28, 28)
              : const EdgeInsets.fromLTRB(16, 12, 16, 16);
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
                onRefresh: jobs.load,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: padding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isStudent) ...[
                        TextField(
                          controller: _searchCtrl,
                          onChanged: (val) =>
                              setState(() => _searchQuery = val),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                          cursorColor: Colors.white,
                          decoration: _searchDecoration(),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: Text(
                              'Tidak ada lowongan yang sesuai dengan pencarian.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                        )
                      else
                        Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            for (final job in filtered)
                              SizedBox(
                                width: cardWidth,
                                child: _JobCard(
                                  job: job,
                                  isStudent: isStudent,
                                  isProvider: isProvider,
                                  isSubmitting:
                                      apps.submitting || jobs.submitting,
                                  onApply: () => _showApplyDialog(context, job),
                                  onDelete: () =>
                                      _confirmDeleteJob(context, job),
                                  onEdit: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => JobFormPage(job: job),
                                    ),
                                  ),
                                  onViewProvider: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ProviderProfilePage(
                                          providerId: job.providerId,
                                        ),
                                      ),
                                    );
                                  },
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

    // Kotak lowongan: kaca, sudut tetap 16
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
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.business_rounded,
                  color: Colors.white,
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
                        color: Colors.white,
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
                          color: Color(0xFF7DD3FC),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (job.location != null && job.location!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              job.location!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.65),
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
                  color: isOpen
                      ? const Color(0xFF22C55E).withValues(alpha: 0.2)
                      : Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isOpen ? 'Dibuka' : 'Ditutup',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isOpen
                        ? const Color(0xFF86EFAC)
                        : Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.people_outline,
                  size: 15,
                  color: Colors.white.withValues(alpha: 0.75),
                ),
                const SizedBox(width: 6),
                Text(
                  'Kuota: ${job.quota} peserta',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          if (job.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              job.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: Colors.white.withValues(alpha: 0.75),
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
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.18),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.white.withValues(alpha: 0.06),
                  disabledForegroundColor:
                      Colors.white.withValues(alpha: 0.45),
                  minimumSize: const Size(0, 44),
                  shape: const StadiumBorder(),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                ),
              ),
            ),
          ],
          if (isProvider) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isSubmitting ? null : onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      foregroundColor: Colors.white,
                      side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.35)),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isSubmitting ? null : onDelete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Hapus'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      foregroundColor: const Color(0xFFFCA5A5),
                      side: BorderSide(
                        color: const Color(0xFFFCA5A5).withValues(alpha: 0.5),
                      ),
                      shape: const StadiumBorder(),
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
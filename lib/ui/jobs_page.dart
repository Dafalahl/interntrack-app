import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/applications_controller.dart';
import '../state/auth_controller.dart';
import '../state/jobs_controller.dart';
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

  Future<void> _showApplyDialog(BuildContext context, JobPosting job) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final majorCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final apps = context.read<ApplicationsController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Lamar: ${job.title}'),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (job.providerName != null) ...[
                    Text(
                      job.providerName!,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap *',
                      hintText: 'Masukkan nama lengkap Anda',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama lengkap wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'No. HP / WhatsApp *',
                      hintText: 'Contoh: 081234567890',
                    ),
                    validator: (v) {
                      final val = v?.trim() ?? '';
                      if (val.isEmpty) return 'No. HP / WhatsApp wajib diisi';
                      if (!RegExp(r'^[0-9]+$').hasMatch(val)) {
                        return 'No. HP / WhatsApp harus berupa angka';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: majorCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Jurusan / Universitas *',
                      hintText: 'Contoh: Teknik Informatika - UNTIDAR',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Jurusan / Universitas wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: noteCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Catatan / Portofolio Singkat (Opsional)',
                      hintText: 'Tulis pengalaman singkat atau link CV/GitHub...',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Kirim Lamaran'),
          ),
        ],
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
          final padding = EdgeInsets.all(isWide ? 28 : 16);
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
                      final titleMatch = job.title.toLowerCase().contains(query);
                      final providerMatch = (job.providerName ?? '').toLowerCase().contains(query);
                      final locationMatch = (job.location ?? '').toLowerCase().contains(query);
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
                          onChanged: (val) => setState(() => _searchQuery = val),
                          decoration: InputDecoration(
                            hintText: 'Cari lowongan, nama mitra, atau daerah...',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (filtered.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: Text('Tidak ada lowongan yang sesuai dengan pencarian.'),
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
                                  isSubmitting: apps.submitting || jobs.submitting,
                                  onApply: () => _showApplyDialog(context, job),
                                  onDelete: () => _confirmDeleteJob(context, job),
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

    return Card(
      child: Padding(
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
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.business_rounded,
                    color: Color(0xFF1E3A8A),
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
                          color: Color(0xFF0F172A),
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
                            color: Color(0xFF0284C7),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (job.location != null && job.location!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF64748B)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                job.location!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isOpen
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isOpen ? 'Dibuka' : 'Ditutup',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isOpen
                          ? const Color(0xFF15803D)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.people_outline,
                      size: 15, color: Color(0xFF475569)),
                  const SizedBox(width: 6),
                  Text(
                    'Kuota: ${job.quota} peserta',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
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
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: Color(0xFF475569),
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
                    minimumSize: const Size(0, 42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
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
                        minimumSize: const Size(0, 42),
                        foregroundColor: const Color(0xFF1E3A8A),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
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
                        minimumSize: const Size(0, 42),
                        foregroundColor: const Color(0xFFDC2626),
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
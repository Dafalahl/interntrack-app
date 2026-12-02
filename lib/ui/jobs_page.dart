import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/applications_controller.dart';
import '../state/auth_controller.dart';
import '../state/jobs_controller.dart';
import 'responsive_layout.dart';
import 'state_view.dart';

class JobsPage extends StatelessWidget {
  const JobsPage({super.key});

  Future<void> _showApplyDialog(BuildContext context, JobPosting job) async {
    final noteCtrl = TextEditingController();
    final apps = context.read<ApplicationsController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Lamar: ${job.title}'),
        content: SizedBox(
          width: 400,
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
              TextField(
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
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kirim Lamaran'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final (_, msg) = await apps.applyJob(job, note: noteCtrl.text.trim());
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

              return RefreshIndicator(
                onRefresh: jobs.load,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: padding,
                  child: Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      for (final job in items)
                        SizedBox(
                          width: cardWidth,
                          child: _JobCard(
                            job: job,
                            isStudent: isStudent,
                            isProvider: isProvider,
                            isSubmitting: apps.submitting || jobs.submitting,
                            onApply: () => _showApplyDialog(context, job),
                            onDelete: () => _confirmDeleteJob(context, job),
                          ),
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
  });

  final JobPosting job;
  final bool isStudent;
  final bool isProvider;
  final bool isSubmitting;
  final VoidCallback onApply;
  final VoidCallback onDelete;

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
                      Text(
                        job.providerName ?? 'Mitra Industri',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                      ),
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
            if (job.description != null && job.description!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                job.description!,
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
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isSubmitting ? null : onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Hapus Lowongan'),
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
          ],
        ),
      ),
    );
  }
}
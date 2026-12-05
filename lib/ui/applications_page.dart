import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/applications_controller.dart';
import '../state/auth_controller.dart';
import 'responsive_layout.dart';
import 'state_view.dart';
import 'student_profile_page.dart';

class ApplicationsPage extends StatelessWidget {
  const ApplicationsPage({super.key});

  Future<void> _syncNow(BuildContext context) async {
    final auth = context.read<AuthController>();
    final apps = context.read<ApplicationsController>();
    final report = await apps.syncPending(
      isStudent: auth.user?.isStudent ?? false,
    );

    if (!context.mounted) return;
    final text = report.offline
        ? 'Masih offline (${report.remaining} antrean tersisa).'
        : 'Sinkron selesai: terkirim=${report.sent}, tercatat=${report.alreadyRecorded}, ditolak=${report.failed}, tersisa=${report.remaining}.';

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _handleDecision(
    BuildContext context,
    JobApplication app,
    String status,
  ) async {
    final apps = context.read<ApplicationsController>();
    final (ok, msg) = await apps.decideApplication(
      applicationId: app.id,
      status: status,
    );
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
    final apps = context.watch<ApplicationsController>();
    final isStudent = auth.user?.isStudent ?? false;
    final isWide = Breakpoints.isDesktop(context);

    return ResponsiveContainer(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          if (apps.queue.isNotEmpty)
            Container(
              margin: EdgeInsets.fromLTRB(
                isWide ? 28 : 16,
                isWide ? 24 : 16,
                isWide ? 28 : 16,
                8,
              ),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.cloud_sync_outlined,
                          size: 20, color: Color(0xFFB45309)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Antrean Offline (${apps.queue.length})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                      FilledButton.tonal(
                        onPressed: apps.syncing ? null : () => _syncNow(context),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          backgroundColor: const Color(0xFFFEF3C7),
                          foregroundColor: const Color(0xFF92400E),
                        ),
                        child: apps.syncing
                            ? const SizedBox(
                                height: 14,
                                width: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Sinkronkan'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final item in apps.queue)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        item.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      subtitle: Text(
                        item.lastError ??
                            'Menunggu koneksi (ref: ${item.clientRef.substring(0, 8)})',
                        style: TextStyle(
                          color: item.lastError != null
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF64748B),
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Buang dari antrean',
                        onPressed: () => apps.discardPending(item.clientRef),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: StateView<List<JobApplication>>(
              state: apps.state,
              onRefresh: () => apps.load(isStudent: isStudent),
              isEmpty: (list) => list.isEmpty,
              emptyText: isStudent
                  ? 'Belum ada riwayat lamaran.'
                  : 'Belum ada mahasiswa yang melamar ke lowongan Anda.',
              // <-- DIUBAH: Menggunakan LayoutBuilder + Wrap agar tinggi kartu pas sesuai isinya
              builder: (context, items) {
                final padding = EdgeInsets.all(isWide ? 28 : 16);
                return LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 16.0;
                    final availableWidth =
                        constraints.maxWidth - padding.horizontal;
                    final columns = availableWidth >= 900
                        ? 3
                        : (availableWidth >= 560 ? 2 : 1);
                    final cardWidth =
                        (availableWidth - (spacing * (columns - 1))) / columns;

                    return RefreshIndicator(
                      onRefresh: () => apps.load(isStudent: isStudent),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: padding,
                        child: Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            for (final item in items)
                              SizedBox(
                                width: cardWidth,
                                child: _buildCard(
                                  context,
                                  item,
                                  isStudent,
                                  apps.processingAppId,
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
          ),
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    JobApplication app,
    bool isStudent,
    int? processingAppId,
  ) {
    if (isStudent) {
      return _StudentApplicationCard(app: app);
    }
    return _ProviderApplicationCard(
      app: app,
      isProcessing: processingAppId == app.id,
      onAccept: () => _handleDecision(context, app, 'accepted'),
      onReject: () => _handleDecision(context, app, 'rejected'),
    );
  }
}

class _StudentApplicationCard extends StatelessWidget {
  const _StudentApplicationCard({required this.app});
  final JobApplication app;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min, // <-- DIUBAH: Tinggi mengikuti konten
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
                  child: const Icon(Icons.business_center_outlined,
                      color: Color(0xFF1E3A8A)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.job?.title ?? 'Lowongan #${app.jobId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      if (app.job?.providerName != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          app.job!.providerName!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusBadge(status: app.status),
              ],
            ),
            if (app.note != null && app.note!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Catatan: ${app.note}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProviderApplicationCard extends StatelessWidget {
  const _ProviderApplicationCard({
    required this.app,
    required this.isProcessing,
    required this.onAccept,
    required this.onReject,
  });

  final JobApplication app;
  final bool isProcessing;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final isPending = app.status == 'pending' || app.status == 'submitted';
    final name = app.studentName ?? 'Mahasiswa #${app.studentId}';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'M';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min, // <-- DIUBAH: Tinggi mengikuti konten
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFFE0E7FF),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      if (app.studentEmail != null)
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                app.studentEmail!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                            if (app.studentEmail!.toLowerCase().endsWith('.ac.id')) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.verified,
                                size: 14,
                                color: Color(0xFF15803D),
                              ),
                            ],
                          ],
                        ),
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StudentProfilePage(studentId: app.studentId),
                            ),
                          );
                        },
                        child: const Text(
                          'Lihat Profil Mahasiswa',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF0284C7),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusBadge(status: app.status),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Posisi: ${app.job?.title ?? 'Lowongan #${app.jobId}'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
            ),
            if (app.note != null && app.note!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Catatan: ${app.note}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
            ],
            if (isPending) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isProcessing ? null : onReject,
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Tolak'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        foregroundColor: const Color(0xFFDC2626),
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: isProcessing ? null : onAccept,
                      icon: isProcessing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check, size: 18),
                      label: const Text('Terima'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        backgroundColor: const Color(0xFF16A34A),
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      'accepted' => ('Diterima', const Color(0xFFDCFCE7), const Color(0xFF15803D)),
      'rejected' => ('Ditolak', const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
      _ => ('Menunggu', const Color(0xFFFEF3C7), const Color(0xFFB45309)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
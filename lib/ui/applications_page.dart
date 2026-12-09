import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/applications_controller.dart';
import '../state/auth_controller.dart';
import 'glass.dart';
import 'responsive_layout.dart';
import 'state_view.dart';
import 'student_profile_page.dart';

// ===== WARNA KHUSUS HALAMAN INI =====
// Antrean offline (kuning muda)
const Color _amberGlass = Color(0xB3FFFBEB); // kuning sangat muda 70%
const Color _amberBorder = Color(0xFFFDE68A);
const Color _amberButton = Color(0xCCFEF3C7); // tombol sinkron 80%
const Color _amberText = Color(0xFF92400E);
const Color _amberIcon = Color(0xFFB45309);

// Tombol Terima (kaca hijau muda)
const Color _successGlassStart = Color(0xCCF0FDF4);
const Color _successGlassEnd = Color(0xCCBBF7D0);
const Color _successText = Color(0xFF166534);
const Color _successLift = Color(0x2616A34A);
// ====================================

/// Tombol kaca hijau muda (untuk "Terima"), gayanya sama dengan tombol kaca biru.
ButtonStyle _successGlassStyle() {
  return FilledButton.styleFrom(
    backgroundColor: Colors.transparent,
    disabledBackgroundColor: Colors.transparent,
    foregroundColor: _successText,
    disabledForegroundColor: AppColors.textMuted,
    textStyle: TextStyle(
      fontFamily: AppFonts.family,
      fontWeight: FontWeight.w700,
    ),
    minimumSize: const Size(0, 44),
    elevation: 0,
    shadowColor: Colors.transparent,
    shape: const StadiumBorder(
      side: BorderSide(color: AppColors.navyGlassBorder, width: 0.5),
    ),
    backgroundBuilder: (context, states, child) {
      final disabled = states.contains(WidgetState.disabled);
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: disabled
              ? null
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_successGlassStart, _successGlassEnd],
                ),
          color: disabled ? AppColors.disabledGlass : null,
          borderRadius: BorderRadius.circular(999),
          boxShadow: disabled
              ? null
              : const [
                  BoxShadow(
                    color: _successLift,
                    blurRadius: 14,
                    offset: Offset(0, 4),
                  ),
                ],
        ),
        child: child,
      );
    },
  );
}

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
        backgroundColor: ok ? null : AppColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final apps = context.watch<ApplicationsController>();
    final isStudent = auth.user?.isStudent ?? false;
    final isWide = Breakpoints.isDesktop(context);
    final sidePad = isWide ? 28.0 : 16.0;

    return ResponsiveContainer(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          // 3. Kotak antrean offline (kaca kuning muda)
          if (apps.queue.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(
                sidePad,
                isWide ? 20 : 14,
                sidePad,
                4,
              ),
              child: DashboardReveal(
                order: 3,
                child: _OfflineQueueCard(
                  apps: apps,
                  onSync: () => _syncNow(context),
                ),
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
              builder: (context, items) {
                final padding = EdgeInsets.fromLTRB(
                  sidePad,
                  isWide ? 20 : 14,
                  sidePad,
                  28,
                );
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
                      color: AppColors.navy,
                      onRefresh: () => apps.load(isStudent: isStudent),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: padding,
                        child: Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            // 4+. Kartu lamaran muncul satu per satu
                            for (final (i, item) in items.indexed)
                              SizedBox(
                                width: cardWidth,
                                child: DashboardReveal(
                                  order: 4 + i,
                                  child: _buildCard(
                                    context,
                                    item,
                                    isStudent,
                                    apps.processingAppId,
                                  ),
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

/// Kotak antrean offline: kaca kuning muda.
class _OfflineQueueCard extends StatelessWidget {
  const _OfflineQueueCard({required this.apps, required this.onSync});

  final ApplicationsController apps;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 16,
      color: _amberGlass,
      border: Border.all(color: _amberBorder),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.cloud_sync_outlined,
                size: 20,
                color: _amberIcon,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Antrean Offline (${apps.queue.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _amberText,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilledButton(
                  onPressed: apps.syncing ? null : onSync,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    backgroundColor: _amberButton,
                    foregroundColor: _amberText,
                    disabledBackgroundColor: AppColors.disabledGlass,
                    elevation: 0,
                    textStyle: TextStyle(
                      fontFamily: AppFonts.family,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: const StadiumBorder(
                      side: BorderSide(
                        color: AppColors.navyGlassBorder,
                        width: 0.5,
                      ),
                    ),
                  ),
                  child: apps.syncing
                      ? const SizedBox(
                          height: 14,
                          width: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _amberText,
                          ),
                        )
                      : const Text('Sinkronkan'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final item in apps.queue)
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.only(left: 28),
              title: Text(
                item.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              subtitle: Text(
                item.lastError ??
                    'Menunggu koneksi (ref: ${item.clientRef.substring(0, 8)})',
                style: TextStyle(
                  color: item.lastError != null
                      ? AppColors.danger
                      : AppColors.textSecondary,
                ),
              ),
              trailing: IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.textSecondary,
                ),
                tooltip: 'Buang dari antrean',
                onPressed: () => apps.discardPending(item.clientRef),
              ),
            ),
        ],
      ),
    );
  }
}

/// Kotak detail lamaran: catatan "Label: isi" per baris ditata jadi daftar rapi.
class _NoteDetails extends StatelessWidget {
  const _NoteDetails({required this.title, required this.note});

  final String title;
  final String note;

  // Ikon untuk tiap label (huruf kecil). Label lain pakai ikon default.
  static const Map<String, IconData> _icons = {
    'nama': Icons.person_outline_rounded,
    'no. hp': Icons.phone_outlined,
    'no hp': Icons.phone_outlined,
    'jurusan/kampus': Icons.school_outlined,
    'jurusan': Icons.school_outlined,
    'catatan': Icons.sticky_note_2_outlined,
  };

  /// Pecah catatan jadi pasangan (label, isi). Baris tanpa label -> (null, isi).
  List<(String?, String)> _parse() {
    final rows = <(String?, String)>[];
    for (final raw in note.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;

      final i = line.indexOf(':');
      final looksLikeLabel = i > 0 &&
          i <= 24 &&
          !line.substring(i + 1).startsWith('//'); // bukan link https://
      if (looksLikeLabel) {
        rows.add((line.substring(0, i).trim(), line.substring(i + 1).trim()));
      } else {
        rows.add((null, line));
      }
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final rows = _parse();

    return Container(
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
          Text(
            title,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          for (final (i, (label, value)) in rows.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    _icons[label?.toLowerCase()] ?? Icons.notes_rounded,
                    size: 16,
                    color: AppColors.navy.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(width: 8),
                if (label != null) ...[
                  SizedBox(
                    width: 104,
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    value.isEmpty ? '-' : value,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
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

/// Kartu lamaran versi mahasiswa (Status Lamaran Saya).
class _StudentApplicationCard extends StatelessWidget {
  const _StudentApplicationCard({required this.app});
  final JobApplication app;

  @override
  Widget build(BuildContext context) {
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
                  Icons.business_center_outlined,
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
                      app.job?.title ?? 'Lowongan #${app.jobId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (app.job?.providerName != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        app.job!.providerName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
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
            const SizedBox(height: 14),
            _NoteDetails(title: 'Data yang dikirim', note: app.note!),
          ],
        ],
      ),
    );
  }
}

/// Kartu pelamar versi mitra (Antrean Pelamar).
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
              // Inisial pelamar: lingkaran kaca biru
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: GlassDecorations.navy(22),
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: AppColors.onBlueGlass,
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
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (app.studentEmail != null) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              app.studentEmail!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          if (app.studentEmail!
                              .toLowerCase()
                              .endsWith('.ac.id')) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.verified,
                              size: 14,
                              color: AppColors.successText,
                            ),
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: 2),
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      // Pakai animasi fade up
                      onTap: () => openPage(
                        context,
                        (_) => StudentProfilePage(studentId: app.studentId),
                      ),
                      child: const Text(
                        'Lihat Profil Mahasiswa',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.link,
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
          // Posisi yang dilamar: chip biru muda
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
                  Icons.work_outline_rounded,
                  size: 15,
                  color: AppColors.navy,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Posisi: ${app.job?.title ?? 'Lowongan #${app.jobId}'}',
                    maxLines: 1,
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
          ),
          if (app.note != null && app.note!.isNotEmpty) ...[
            const SizedBox(height: 12),
            _NoteDetails(title: 'Data pelamar', note: app.note!),
          ],
          if (isPending) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                // Tolak: kaca merah muda lembut
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isProcessing ? null : onReject,
                    style: AppButtonStyles.dangerGlass(
                      minimumSize: const Size(0, 44),
                    ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 8),
                // Terima: kaca hijau muda
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isProcessing ? null : onAccept,
                    style: _successGlassStyle(),
                    icon: isProcessing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _successText,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Terima'),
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

/// Status lamaran berbentuk pil.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      'accepted' => (
          'Diterima',
          AppColors.successBg,
          AppColors.successText,
        ),
      'rejected' => (
          'Ditolak',
          const Color(0xFFFEE2E2),
          const Color(0xFFB91C1C),
        ),
      _ => (
          'Menunggu',
          const Color(0xFFFEF3C7),
          const Color(0xFFB45309),
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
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
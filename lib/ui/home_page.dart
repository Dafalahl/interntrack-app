import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/applications_controller.dart';
import '../state/auth_controller.dart';
import '../state/jobs_controller.dart';
import 'applications_page.dart';
import 'glass.dart';
import 'job_form_page.dart';
import 'jobs_page.dart';
import 'provider_profile_page.dart';
import 'student_profile_page.dart';
import 'responsive_layout.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tabIndex = 0;
  bool _sidebarExpanded = true;
  late final AppLifecycleListener _lifecycleListener;

  // ===== PENGATURAN TAMPILAN =====
  static const double _sidebarWide = 244; // lebar sidebar saat dibuka
  static const double _sidebarNarrow = 84; // lebar sidebar saat dikecilkan
  // false = blok menu aktif selebar ikon + tulisan, true = selebar sidebar
  static const bool _navBlockFullWidth = false;
  // ===============================

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(onResume: _syncOnResume);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialLoad());
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  Future<void> _initialLoad() async {
    final auth = context.read<AuthController>();
    final jobs = context.read<JobsController>();
    final apps = context.read<ApplicationsController>();
    final isStudent = auth.user?.isStudent ?? false;

    await Future.wait([
      jobs.load(),
      apps.load(isStudent: isStudent),
    ]);
    await _syncOnResume();
  }

  Future<void> _syncOnResume() async {
    if (!mounted) return;
    final auth = context.read<AuthController>();
    final apps = context.read<ApplicationsController>();
    if (apps.queue.isEmpty) return;
    await apps.syncPending(isStudent: auth.user?.isStudent ?? false);
  }

  Future<void> _confirmLogout() async {
    final apps = context.read<ApplicationsController>();
    final auth = context.read<AuthController>();
    final jobs = context.read<JobsController>();

    if (apps.queue.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Konfirmasi Keluar'),
          content: Text(
            'Masih ada ${apps.queue.length} antrean offline yang belum terkirim. Yakin ingin keluar?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Tetap Keluar'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }

    jobs.reset();
    apps.reset();
    await auth.logout();
  }

  void _openCreateJob() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const JobFormPage()),
    );
  }

  void _openProfile(bool isProvider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => isProvider
            ? const ProviderProfilePage(isEditable: true)
            : const StudentProfilePage(isEditable: true),
      ),
    );
  }

  Future<void> _triggerSync() async {
    final auth = context.read<AuthController>();
    final apps = context.read<ApplicationsController>();
    final report = await apps.syncPending(
      isStudent: auth.user?.isStudent ?? false,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          report.offline
              ? 'Offline: ${report.remaining} antrean tersisa.'
              : 'Sinkron: ${report.sent} terkirim, ${report.remaining} tersisa.',
        ),
      ),
    );
  }

  // Sidebar kaca (tampilan lebar) - menempel penuh, tanpa round
  Widget _buildSidebar({
    required bool isExtended,
    required bool isProvider,
    required int queueCount,
    required ApplicationsController apps,
    required double screenWidth,
  }) {
    final crossAlign =
        isExtended ? CrossAxisAlignment.stretch : CrossAxisAlignment.center;

    return GlassPanel(
      radius: 0,
      padding: EdgeInsets.symmetric(
        horizontal: isExtended ? 14 : 10,
        vertical: 18,
      ),
      child: Column(
        crossAxisAlignment: crossAlign,
        children: [
          // Logo + tombol kecilkan sidebar
          Row(
            mainAxisAlignment: isExtended
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.center,
            children: [
              if (isExtended)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.work_history_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'InternTrack',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              IconButton(
                tooltip: isExtended ? 'Kecilkan Sidebar' : 'Perbesar Sidebar',
                onPressed: () {
                  if (screenWidth < Breakpoints.desktop) return;
                  setState(() => _sidebarExpanded = !_sidebarExpanded);
                },
                icon: Icon(
                  isExtended ? Icons.menu_open_rounded : Icons.menu_rounded,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
          if (isProvider) ...[
            const SizedBox(height: 16),
            isExtended
                ? FilledButton.icon(
                    onPressed: _openCreateJob,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(42),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: const StadiumBorder(),
                      side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.35)),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Buat Lowongan'),
                  )
                : IconButton.filled(
                    onPressed: _openCreateJob,
                    tooltip: 'Buat Lowongan',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.add),
                  ),
          ],
          const SizedBox(height: 24),
          _NavItem(
            icon: Icons.work_outline_rounded,
            selectedIcon: Icons.work_rounded,
            label: 'Lowongan',
            selected: _tabIndex == 0,
            expanded: isExtended,
            fullWidth: _navBlockFullWidth,
            onTap: () => setState(() => _tabIndex = 0),
          ),
          const SizedBox(height: 8),
          _NavItem(
            icon: Icons.assignment_outlined,
            selectedIcon: Icons.assignment_rounded,
            label: isProvider ? 'Antrean Pelamar' : 'Lamaran Saya',
            selected: _tabIndex == 1,
            expanded: isExtended,
            fullWidth: _navBlockFullWidth,
            badge: queueCount,
            onTap: () => setState(() => _tabIndex = 1),
          ),
          const Spacer(),
          if (isExtended) ...[
            TextButton.icon(
              onPressed: apps.syncing ? null : _triggerSync,
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                foregroundColor: Colors.white.withValues(alpha: 0.85),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: const StadiumBorder(),
              ),
              icon: Badge.count(
                count: queueCount,
                isLabelVisible: queueCount > 0,
                child: const Icon(Icons.sync_rounded, size: 20),
              ),
              label: const Text('Sinkronkan'),
            ),
            TextButton.icon(
              onPressed: _confirmLogout,
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                foregroundColor: const Color(0xFFFCA5A5),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.logout_rounded, size: 20),
              label: const Text('Keluar'),
            ),
          ] else ...[
            IconButton(
              tooltip: 'Sinkronkan',
              onPressed: apps.syncing ? null : _triggerSync,
              icon: Badge.count(
                count: queueCount,
                isLabelVisible: queueCount > 0,
                child: Icon(
                  Icons.sync_rounded,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Keluar',
              onPressed: _confirmLogout,
              icon: const Icon(
                Icons.logout_rounded,
                color: Color(0xFFFCA5A5),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final apps = context.watch<ApplicationsController>();
    final isProvider = auth.user?.isProvider ?? false;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = Breakpoints.isDesktop(context);
    final isExtended = _sidebarExpanded && screenWidth >= Breakpoints.desktop;
    final queueCount = apps.queue.length;
    final roleLabel = isProvider ? 'Mitra Industri' : 'Mahasiswa';

    final bodyContent =
        _tabIndex == 0 ? const JobsPage() : const ApplicationsPage();

    if (isWide) {
      return GlassBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          // tanpa SafeArea & Padding -> menempel penuh ke tepi layar
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: isExtended ? _sidebarWide : _sidebarNarrow,
                child: _buildSidebar(
                  isExtended: isExtended,
                  isProvider: isProvider,
                  queueCount: queueCount,
                  apps: apps,
                  screenWidth: screenWidth,
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    // Header menempel penuh, tanpa round
                    GlassPanel(
                      radius: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: SizedBox(
                        height: 68,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _tabIndex == 0
                                    ? 'Daftar Lowongan Magang'
                                    : (isProvider
                                        ? 'Antrean Pelamar Masuk'
                                        : 'Status Lamaran Saya'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              flex: 0,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(28),
                                    onTap: () => _openProfile(isProvider),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.person_outline,
                                            size: 16,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              '${auth.user?.name ?? ''} • $roleLabel',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.white,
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
                          ],
                        ),
                      ),
                    ),
                    // tidak ada pemisah lagi antara header dan konten
                    Expanded(child: bodyContent),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Tampilan HP (Mobile) - susunan sama seperti tampilan awal
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return GlassBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header penuh, tanpa round
              GlassPanel(
                radius: 0,
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'InternTrack',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '${auth.user?.name ?? ''} ($roleLabel)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sinkronkan Antrean',
                      onPressed: apps.syncing ? null : _triggerSync,
                      icon: Badge.count(
                        count: queueCount,
                        isLabelVisible: queueCount > 0,
                        child: const Icon(Icons.sync_rounded,
                            color: Colors.white),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Profil',
                      onPressed: () => _openProfile(isProvider),
                      icon: const Icon(Icons.person_outline,
                          color: Colors.white),
                    ),
                    IconButton(
                      tooltip: 'Keluar',
                      onPressed: _confirmLogout,
                      icon: const Icon(Icons.logout_rounded,
                          color: Color(0xFFFCA5A5)),
                    ),
                  ],
                ),
              ),
              Expanded(child: bodyContent),
            ],
          ),
        ),
        floatingActionButton: (_tabIndex == 0 && isProvider)
            ? FloatingActionButton.extended(
                onPressed: _openCreateJob,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                foregroundColor: Colors.white,
                elevation: 0,
                focusElevation: 0,
                hoverElevation: 0,
                highlightElevation: 0,
                shape: StadiumBorder(
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Buat Lowongan'),
              )
            : null,
        // Bottom bar penuh, tinggi dikunci supaya tidak melar
        bottomNavigationBar: SizedBox(
          height: 72 + bottomInset,
          child: GlassPanel(
            radius: 0,
            padding: EdgeInsets.only(top: 8, bottom: 8 + bottomInset),
            child: Row(
              children: [
                Expanded(
                  child: _MobileNavItem(
                    icon: Icons.work_outline_rounded,
                    selectedIcon: Icons.work_rounded,
                    label: 'Lowongan',
                    selected: _tabIndex == 0,
                    onTap: () => setState(() => _tabIndex = 0),
                  ),
                ),
                Expanded(
                  child: _MobileNavItem(
                    icon: Icons.assignment_outlined,
                    selectedIcon: Icons.assignment_rounded,
                    label: isProvider ? 'Antrean' : 'Lamaran',
                    selected: _tabIndex == 1,
                    badge: queueCount,
                    onTap: () => setState(() => _tabIndex = 1),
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

/// Item menu desktop: yang aktif diblok transparan gelap, selebar ikon + tulisannya.
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.expanded,
    required this.onTap,
    this.badge = 0,
    this.fullWidth = false,
    this.alignment = Alignment.centerLeft,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;
  final int badge;
  final bool fullWidth;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : Colors.white.withValues(alpha: 0.72);

    Widget iconWidget =
        Icon(selected ? selectedIcon : icon, color: fg, size: 22);
    if (badge > 0) {
      iconWidget = Badge.count(count: badge, child: iconWidget);
    }

    final block = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: selected
            ? Colors.black.withValues(alpha: 0.30)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: selected
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.transparent,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Padding(
            padding: expanded
                ? const EdgeInsets.symmetric(horizontal: 18, vertical: 12)
                : const EdgeInsets.all(12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconWidget,
                if (expanded) ...[
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (fullWidth && expanded) return block;
    return Align(alignment: alignment, child: block);
  }
}

/// Menu bawah versi HP: ikon di atas, tulisan di bawah (seperti tampilan awal)
class _MobileNavItem extends StatelessWidget {
  const _MobileNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : Colors.white.withValues(alpha: 0.72);

    Widget iconWidget =
        Icon(selected ? selectedIcon : icon, color: fg, size: 24);
    if (badge > 0) {
      iconWidget = Badge.count(count: badge, child: iconWidget);
    }

    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 5),
            decoration: BoxDecoration(
              color: selected
                  ? Colors.black.withValues(alpha: 0.30)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: iconWidget,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
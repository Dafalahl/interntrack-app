import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/applications_controller.dart';
import '../state/auth_controller.dart';
import '../state/jobs_controller.dart';
import 'applications_page.dart';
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
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended: isExtended,
              minWidth: 72,
              minExtendedWidth: 215,
              backgroundColor: Colors.white,
              selectedIndex: _tabIndex,
              onDestinationSelected: (i) => setState(() => _tabIndex = i),
              leading: SizedBox(
                width: isExtended ? 190 : 56,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 18, 4, 20),
                  child: Column(
                    crossAxisAlignment: isExtended
                        ? CrossAxisAlignment.stretch
                        : CrossAxisAlignment.center,
                    children: [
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
                                    color: const Color(0xFF1E3A8A),
                                    borderRadius: BorderRadius.circular(10),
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
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          IconButton(
                            tooltip: isExtended
                                ? 'Kecilkan Sidebar'
                                : 'Perbesar Sidebar',
                            onPressed: () {
                              if (screenWidth < Breakpoints.desktop) return;
                              setState(
                                  () => _sidebarExpanded = !_sidebarExpanded);
                            },
                            icon: Icon(
                              isExtended
                                  ? Icons.menu_open_rounded
                                  : Icons.menu_rounded,
                              color: const Color(0xFF475569),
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
                                  minimumSize: const Size.fromHeight(42),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                ),
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Buat Lowongan'),
                              )
                            : IconButton.filled(
                                onPressed: _openCreateJob,
                                tooltip: 'Buat Lowongan',
                                style: IconButton.styleFrom(
                                  backgroundColor: const Color(0xFF1E3A8A),
                                  foregroundColor: Colors.white,
                                ),
                                icon: const Icon(Icons.add),
                              ),
                      ],
                    ],
                  ),
                ),
              ),
              destinations: [
                const NavigationRailDestination(
                  icon: Icon(Icons.work_outline_rounded),
                  selectedIcon: Icon(Icons.work_rounded),
                  label: Text('Lowongan'),
                ),
                NavigationRailDestination(
                  icon: Badge.count(
                    count: queueCount,
                    isLabelVisible: queueCount > 0,
                    child: const Icon(Icons.assignment_outlined),
                  ),
                  selectedIcon: Badge.count(
                    count: queueCount,
                    isLabelVisible: queueCount > 0,
                    child: const Icon(Icons.assignment_rounded),
                  ),
                  label: Text(isProvider ? 'Antrean Pelamar' : 'Lamaran Saya'),
                ),
              ],
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: SizedBox(
                    width: isExtended ? 190 : 56,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: isExtended
                            ? CrossAxisAlignment.stretch
                            : CrossAxisAlignment.center,
                        children: [
                          if (isExtended) ...[
                            TextButton.icon(
                              onPressed: apps.syncing ? null : _triggerSync,
                              style: TextButton.styleFrom(
                                alignment: Alignment.centerLeft,
                                foregroundColor: const Color(0xFF334155),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12),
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
                                foregroundColor: const Color(0xFFDC2626),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12),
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
                                child: const Icon(Icons.sync_rounded),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Keluar',
                              onPressed: _confirmLogout,
                              icon: const Icon(Icons.logout_rounded,
                                  color: Color(0xFFDC2626)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const VerticalDivider(width: 1, color: Color(0xFFE2E8F0)),
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 68,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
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
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          flex: 0,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => isProvider
                                      ? const ProviderProfilePage(isEditable: true)
                                      : const StudentProfilePage(isEditable: true),
                                ),
                              );
                            },
                            child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.person_outline,
                                    size: 16, color: Color(0xFF1E3A8A)),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '${auth.user?.name ?? ''} • $roleLabel',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1E3A8A),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: bodyContent),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Tampilan HP (Mobile)
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('InternTrack'),
            Text(
              '${auth.user?.name ?? ''} ($roleLabel)',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sinkronkan Antrean',
            onPressed: apps.syncing ? null : _triggerSync,
            icon: Badge.count(
              count: queueCount,
              isLabelVisible: queueCount > 0,
              child: const Icon(Icons.sync_rounded),
            ),
          ),
          IconButton(
            tooltip: 'Profil',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => isProvider
                      ? const ProviderProfilePage(isEditable: true)
                      : const StudentProfilePage(isEditable: true),
                ),
              );
            },
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: bodyContent,
      floatingActionButton: (_tabIndex == 0 && isProvider)
          ? FloatingActionButton.extended(
              onPressed: _openCreateJob,
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Buat Lowongan'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.work_outline_rounded),
            selectedIcon: Icon(Icons.work_rounded),
            label: 'Lowongan',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: queueCount,
              isLabelVisible: queueCount > 0,
              child: const Icon(Icons.assignment_outlined),
            ),
            selectedIcon: Badge.count(
              count: queueCount,
              isLabelVisible: queueCount > 0,
              child: const Icon(Icons.assignment_rounded),
            ),
            label: isProvider ? 'Antrean' : 'Lamaran',
          ),
        ],
      ),
    );
  }
}
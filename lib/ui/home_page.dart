import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/applications_controller.dart';
import '../state/auth_controller.dart';
import '../state/jobs_controller.dart';
import 'applications_page.dart';
import 'job_form_page.dart';
import 'jobs_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tabIndex = 0;
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: _syncOnResume,
    );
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
            ElevatedButton(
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

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final apps = context.watch<ApplicationsController>();
    final isProvider = auth.user?.isProvider ?? false;
    final queueCount = apps.queue.length;

    return Scaffold(
      appBar: AppBar(
        title: Text('InternTrack (${auth.user?.role ?? ''})'),
        actions: [
          IconButton(
            tooltip: 'Sinkronkan Antrean',
            onPressed: apps.syncing
                ? null
                : () async {
                    final report = await apps.syncPending(
                      isStudent: auth.user?.isStudent ?? false,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          report.offline
                              ? 'Offline: ${report.remaining} antrean tersisa.'
                              : 'Sinkron: ${report.sent} terkirim, ${report.remaining} tersisa.',
                        ),
                      ),
                    );
                  },
            icon: Badge.count(
              count: queueCount,
              isLabelVisible: queueCount > 0,
              child: const Icon(Icons.sync),
            ),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _tabIndex == 0 ? const JobsPage() : const ApplicationsPage(),
      floatingActionButton: (_tabIndex == 0 && isProvider)
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const JobFormPage()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Buat Lowongan'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.work_outline),
            label: 'Lowongan',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: queueCount,
              isLabelVisible: queueCount > 0,
              child: const Icon(Icons.assignment_outlined),
            ),
            label: 'Lamaran & Antrean',
          ),
        ],
      ),
    );
  }
}

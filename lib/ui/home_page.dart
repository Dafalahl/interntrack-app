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

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  int _tabIndex = 0;
  bool _sidebarExpanded = true;
  late final AppLifecycleListener _lifecycleListener;

  // ===== PENGATURAN TAMPILAN =====
  static const double _sidebarWide = 244; // lebar sidebar saat dibuka
  static const double _sidebarNarrow = 84; // lebar sidebar saat dikecilkan
  static const double _sidebarPadH = 12; // jarak isi sidebar ke tepi kiri/kanan
  // Lama & gaya animasi buka/tutup sidebar
  static const Duration _sidebarAnim = Duration(milliseconds: 320);
  static const Curve _sidebarCurve = Curves.easeInOutCubic;
  // false = blok menu aktif selebar ikon + tulisan, true = selebar sidebar
  static const bool _navBlockFullWidth = false;
  // ===============================

  // Animasi beruntun dashboard (atur waktunya di DashboardMotion, glass.dart)
  late final AnimationController _pageCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: DashboardMotion.totalMs),
    reverseDuration: const Duration(milliseconds: DashboardMotion.exitMs),
  );

  // Penanda posisi menu untuk pil yang meluncur
  final List<GlobalKey> _sideNavKeys = [GlobalKey(), GlobalKey()];
  final List<GlobalKey> _bottomNavKeys = [GlobalKey(), GlobalKey()];

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(onResume: _syncOnResume);
    _pageCtrl.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialLoad());
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _pageCtrl.dispose();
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

  /// Buka halaman lain: elemen dashboard turun satu per satu,
  /// halaman baru fade in up. Saat kembali: elemen naik lagi satu per satu.
  Future<void> _openPage(WidgetBuilder builder) async {
    _pageCtrl.reverse();
    await Navigator.of(context).push<void>(FadeUpRoute<void>(builder: builder));
    if (mounted) _pageCtrl.forward();
  }

  Future<void> _confirmLogout() async {
    final apps = context.read<ApplicationsController>();
    final auth = context.read<AuthController>();
    final jobs = context.read<JobsController>();

    if (apps.queue.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.solid,
          surfaceTintColor: Colors.transparent,
          title: const Text(
            'Konfirmasi Keluar',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: Text(
            'Masih ada ${apps.queue.length} antrean offline yang belum terkirim. Yakin ingin keluar?',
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
              onPressed: () => Navigator.pop(ctx, true),
              style: AppButtonStyles.dangerGlass(
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              child: const Text('Tetap Keluar'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }

    // Elemen dashboard turun satu per satu dulu, baru logout
    await _pageCtrl.reverse();
    if (!mounted) return;

    jobs.reset();
    apps.reset();
    await auth.logout();

    // Kalau ternyata masih di halaman ini (mis. logout gagal), tampilkan lagi
    if (mounted) _pageCtrl.forward();
  }

  void _openCreateJob() {
    _openPage((_) => const JobFormPage());
  }

  void _openProfile(bool isProvider) {
    _openPage(
      (_) => isProvider
          ? const ProviderProfilePage(isEditable: true)
          : const StudentProfilePage(isEditable: true),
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

  /// Sediakan animasi beruntun + fungsi buka halaman ke seluruh dashboard.
  Widget _animatedPage(Widget child) {
    return DashboardTransition(
      open: _openPage,
      animation: _pageCtrl,
      child: child,
    );
  }

  /// Isi halaman (Lowongan / Lamaran) berganti dengan fade halus.
  Widget _buildBody() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(
        key: ValueKey(_tabIndex),
        child: _tabIndex == 0 ? const JobsPage() : const ApplicationsPage(),
      ),
    );
  }

  // Sidebar kaca biru muda (tampilan lebar) - menempel penuh, tanpa round.
  // Lebarnya dianimasikan oleh AnimatedContainer di build().
  Widget _buildSidebar({
    required bool isExtended,
    required bool isProvider,
    required int queueCount,
    required ApplicationsController apps,
    required double screenWidth,
  }) {
    final content = _buildSidebarContent(
      isExtended: isExtended,
      isProvider: isProvider,
      queueCount: queueCount,
      apps: apps,
      screenWidth: screenWidth,
    );

    // Panel sidebar: hanya memudar (tidak bergeser)
    return DashboardReveal(
      order: 0,
      distance: 0,
      child: GlassPanel(
        radius: 0,
        color: AppColors.glassSidebar,
        shadow: false,
        border: const Border(
          right: BorderSide(color: AppColors.borderBlue),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: _sidebarPadH,
          vertical: 18,
        ),
        child: isExtended
            // Mode dibuka: isi selalu disusun selebar sidebar penuh,
            // lalu dipotong selama sidebar masih melebar -> efek tersingkap
            ? ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  minWidth: _sidebarWide - _sidebarPadH * 2,
                  maxWidth: _sidebarWide - _sidebarPadH * 2,
                  child: content,
                ),
              )
            // Mode dikecilkan: ikon di tengah, ikut lebar sidebar
            : content,
      ),
    );
  }

  Widget _buildSidebarContent({
    required bool isExtended,
    required bool isProvider,
    required int queueCount,
    required ApplicationsController apps,
    required double screenWidth,
  }) {
    final crossAlign =
        isExtended ? CrossAxisAlignment.stretch : CrossAxisAlignment.center;
    final itemAlign = isExtended ? Alignment.centerLeft : Alignment.center;

    return Column(
      crossAxisAlignment: crossAlign,
      children: [
        // 1. Logo + tombol kecilkan sidebar
        DashboardReveal(
          order: 1,
          child: Row(
            mainAxisAlignment: isExtended
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.center,
            children: [
              if (isExtended)
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: GlassDecorations.navy(12),
                        child: const Icon(
                          Icons.work_history_rounded,
                          color: AppColors.onBlueGlass,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: Text(
                          'InternTrack',
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              IconButton(
                tooltip: isExtended ? 'Kecilkan Sidebar' : 'Perbesar Sidebar',
                onPressed: () {
                  if (screenWidth < Breakpoints.desktop) return;
                  setState(() => _sidebarExpanded = !_sidebarExpanded);
                },
                icon: Icon(
                  isExtended ? Icons.menu_open_rounded : Icons.menu_rounded,
                  color: AppColors.navy.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
        // 2. Tombol buat lowongan (khusus mitra)
        if (isProvider) ...[
          const SizedBox(height: 16),
          DashboardReveal(
            order: 2,
            child: isExtended
                ? FilledButton.icon(
                    onPressed: _openCreateJob,
                    style: AppButtonStyles.navyGlass(
                      minimumSize: const Size.fromHeight(42),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Buat Lowongan'),
                  )
                : IconButton.filled(
                    onPressed: _openCreateJob,
                    tooltip: 'Buat Lowongan',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.navyGlass,
                      foregroundColor: AppColors.onBlueGlass,
                      shape: const CircleBorder(
                        side: BorderSide(
                          color: AppColors.navyGlassBorder,
                          width: 0.5,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.add),
                  ),
          ),
        ],
        const SizedBox(height: 24),
        // 3. Menu dengan pil kaca yang meluncur naik/turun
        DashboardReveal(
          order: 3,
          child: _SlidingIndicator(
            selected: _tabIndex,
            targetKeys: _sideNavKeys,
            radius: 28,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: crossAlign,
              children: [
                _NavItem(
                  blockKey: _sideNavKeys[0],
                  icon: Icons.work_outline_rounded,
                  selectedIcon: Icons.work_rounded,
                  label: 'Lowongan',
                  selected: _tabIndex == 0,
                  expanded: isExtended,
                  fullWidth: _navBlockFullWidth,
                  alignment: itemAlign,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
                const SizedBox(height: 8),
                _NavItem(
                  blockKey: _sideNavKeys[1],
                  icon: Icons.assignment_outlined,
                  selectedIcon: Icons.assignment_rounded,
                  label: isProvider ? 'Antrean Pelamar' : 'Lamaran Saya',
                  selected: _tabIndex == 1,
                  expanded: isExtended,
                  fullWidth: _navBlockFullWidth,
                  alignment: itemAlign,
                  badge: queueCount,
                  onTap: () => setState(() => _tabIndex = 1),
                ),
              ],
            ),
          ),
        ),
        const Spacer(),
        // 4-5. Sinkronkan & Keluar
        if (isExtended) ...[
          DashboardReveal(
            order: 4,
            child: TextButton.icon(
              onPressed: apps.syncing ? null : _triggerSync,
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                foregroundColor: AppColors.textOnSidebar,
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
          ),
          DashboardReveal(
            order: 5,
            child: TextButton.icon(
              onPressed: _confirmLogout,
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                foregroundColor: AppColors.danger,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.logout_rounded, size: 20),
              label: const Text('Keluar'),
            ),
          ),
        ] else ...[
          DashboardReveal(
            order: 4,
            child: IconButton(
              tooltip: 'Sinkronkan',
              onPressed: apps.syncing ? null : _triggerSync,
              icon: Badge.count(
                count: queueCount,
                isLabelVisible: queueCount > 0,
                child: const Icon(
                  Icons.sync_rounded,
                  color: AppColors.textOnSidebar,
                ),
              ),
            ),
          ),
          DashboardReveal(
            order: 5,
            child: IconButton(
              tooltip: 'Keluar',
              onPressed: _confirmLogout,
              icon: const Icon(
                Icons.logout_rounded,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ],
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

    final headerTitle = _tabIndex == 0
        ? 'Daftar Lowongan Magang'
        : (isProvider ? 'Antrean Pelamar Masuk' : 'Status Lamaran Saya');

    if (isWide) {
      return GlassBackground(
        child: _animatedPage(
          Scaffold(
            backgroundColor: Colors.transparent,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Sidebar: lebarnya bergeser halus saat dibuka/ditutup
                AnimatedContainer(
                  duration: _sidebarAnim,
                  curve: _sidebarCurve,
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
                      // Header kaca: panel memudar dulu
                      DashboardReveal(
                        order: 0,
                        distance: 0,
                        child: GlassPanel(
                          radius: 0,
                          shadow: false,
                          border: const Border(
                            bottom: BorderSide(color: AppColors.border),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: SizedBox(
                            height: 68,
                            child: Row(
                              children: [
                                // 1. Judul (berganti dengan fade halus)
                                Expanded(
                                  child: DashboardReveal(
                                    order: 1,
                                    child: AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 250),
                                      layoutBuilder: (current, previous) =>
                                          Stack(
                                        alignment: Alignment.centerLeft,
                                        children: [
                                          ...previous,
                                          if (current != null) current,
                                        ],
                                      ),
                                      child: Text(
                                        headerTitle,
                                        key: ValueKey(headerTitle),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // 2. Chip akun: kaca biru
                                Flexible(
                                  flex: 0,
                                  child: DashboardReveal(
                                    order: 2,
                                    child: Container(
                                      decoration: GlassDecorations.navy(28),
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(28),
                                          onTap: () =>
                                              _openProfile(isProvider),
                                          child: Padding(
                                            padding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 8,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.person_outline,
                                                  size: 16,
                                                  color: AppColors.onBlueGlass,
                                                ),
                                                const SizedBox(width: 6),
                                                Flexible(
                                                  child: Text(
                                                    '${auth.user?.name ?? ''} • $roleLabel',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          AppColors.onBlueGlass,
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
                      Expanded(child: _buildBody()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Tampilan HP (Mobile)
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return GlassBackground(
      child: _animatedPage(
        Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Header kaca: panel memudar dulu
                DashboardReveal(
                  order: 0,
                  distance: 0,
                  child: GlassPanel(
                    radius: 0,
                    shadow: false,
                    border: const Border(
                      bottom: BorderSide(color: AppColors.border),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                    child: Row(
                      children: [
                        // 1. Nama aplikasi + nama pengguna
                        Expanded(
                          child: DashboardReveal(
                            order: 1,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'InternTrack',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                  ),
                                ),
                                Text(
                                  '${auth.user?.name ?? ''} ($roleLabel)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // 2. Tombol-tombol header
                        DashboardReveal(
                          order: 2,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Sinkronkan Antrean',
                                onPressed:
                                    apps.syncing ? null : _triggerSync,
                                icon: Badge.count(
                                  count: queueCount,
                                  isLabelVisible: queueCount > 0,
                                  child: const Icon(Icons.sync_rounded,
                                      color: AppColors.navy),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Profil',
                                onPressed: () => _openProfile(isProvider),
                                icon: const Icon(Icons.person_outline,
                                    color: AppColors.navy),
                              ),
                              IconButton(
                                tooltip: 'Keluar',
                                onPressed: _confirmLogout,
                                icon: const Icon(Icons.logout_rounded,
                                    color: AppColors.danger),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(child: _buildBody()),
              ],
            ),
          ),
          floatingActionButton: (_tabIndex == 0 && isProvider)
              ? DashboardReveal(
                  order: 5,
                  child: FloatingActionButton.extended(
                    onPressed: _openCreateJob,
                    backgroundColor: AppColors.navyGlass,
                    foregroundColor: AppColors.onBlueGlass,
                    elevation: 0,
                    focusElevation: 0,
                    hoverElevation: 0,
                    highlightElevation: 0,
                    shape: const StadiumBorder(
                      side: BorderSide(
                        color: AppColors.navyGlassBorder,
                        width: 0.5,
                      ),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text(
                      'Buat Lowongan',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                )
              : null,
          // Bottom bar kaca biru muda, tinggi dikunci supaya tidak melar
          bottomNavigationBar: SizedBox(
            height: 72 + bottomInset,
            child: DashboardReveal(
              order: 0,
              distance: 0,
              child: GlassPanel(
                radius: 0,
                color: AppColors.glassSidebar,
                shadow: false,
                border: const Border(
                  top: BorderSide(color: AppColors.borderBlue),
                ),
                padding: EdgeInsets.only(top: 8, bottom: 8 + bottomInset),
                // Pil kaca yang meluncur kiri/kanan
                child: DashboardReveal(
                  order: 2,
                  distance: 12,
                  child: _SlidingIndicator(
                    selected: _tabIndex,
                    targetKeys: _bottomNavKeys,
                    radius: 20,
                    child: Row(
                      children: [
                        Expanded(
                          child: _MobileNavItem(
                            pillKey: _bottomNavKeys[0],
                            icon: Icons.work_outline_rounded,
                            selectedIcon: Icons.work_rounded,
                            label: 'Lowongan',
                            selected: _tabIndex == 0,
                            onTap: () => setState(() => _tabIndex = 0),
                          ),
                        ),
                        Expanded(
                          child: _MobileNavItem(
                            pillKey: _bottomNavKeys[1],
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
            ),
          ),
        ),
      ),
    );
  }
}

/// Pil kaca yang meluncur ke posisi menu yang dipilih,
/// dan menyesuaikan lebar/tinggi menu tersebut.
class _SlidingIndicator extends StatefulWidget {
  const _SlidingIndicator({
    required this.selected,
    required this.targetKeys,
    required this.radius,
    required this.child,
  });

  final int selected;
  final List<GlobalKey> targetKeys;
  final double radius;
  final Widget child;

  @override
  State<_SlidingIndicator> createState() => _SlidingIndicatorState();
}

class _SlidingIndicatorState extends State<_SlidingIndicator> {
  final GlobalKey _hostKey = GlobalKey();
  Rect? _rect;

  void _measure() {
    if (!mounted) return;
    final host = _hostKey.currentContext?.findRenderObject();
    final target =
        widget.targetKeys[widget.selected].currentContext?.findRenderObject();
    if (host is! RenderBox || target is! RenderBox) return;
    if (!host.hasSize || !target.hasSize) return;

    final offset = target.localToGlobal(Offset.zero, ancestor: host);
    final rect = offset & target.size;
    if (rect != _rect) setState(() => _rect = rect);
  }

  @override
  Widget build(BuildContext context) {
    // Ukur ulang posisi menu setiap kali tampilan berubah
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final rect = _rect;

    return Stack(
      key: _hostKey,
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        if (rect != null)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            left: rect.left,
            top: rect.top,
            width: rect.width,
            height: rect.height,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: GlassDecorations.navy(widget.radius),
              ),
            ),
          ),
        widget.child,
      ],
    );
  }
}

/// Item menu desktop (tanpa latar sendiri; latarnya dari _SlidingIndicator).
/// Hover: tanpa warna abu-abu, tulisan + ikon sedikit membesar
/// (hanya untuk menu yang belum dipilih).
class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.blockKey,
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

  final GlobalKey blockKey;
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
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  // ===== PENGATURAN HOVER MENU =====
  static const double _hoverScale = 1.08; // seberapa besar zoom saat hover
  static const Duration _hoverAnim = Duration(milliseconds: 180);
  // =================================

  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final target =
        widget.selected ? AppColors.onBlueGlass : AppColors.textOnSidebar;
    // Zoom hanya saat kursor di atas menu yang BELUM dipilih
    final zoom = _hovering && !widget.selected;

    final block = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: Material(
        key: widget.blockKey,
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: widget.onTap,
          // Hilangkan efek abu-abu (hover, tekan, riak)
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          splashFactory: NoSplash.splashFactory,
          child: Padding(
            padding: widget.expanded
                ? const EdgeInsets.symmetric(horizontal: 18, vertical: 12)
                : const EdgeInsets.all(12),
            child: AnimatedScale(
              scale: zoom ? _hoverScale : 1.0,
              duration: _hoverAnim,
              curve: Curves.easeOutCubic,
              alignment: widget.expanded
                  ? Alignment.centerLeft
                  : Alignment.center,
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: target),
                duration: const Duration(milliseconds: 250),
                builder: (context, color, _) {
                  Widget iconWidget = Icon(
                    widget.selected ? widget.selectedIcon : widget.icon,
                    color: color,
                    size: 22,
                  );
                  if (widget.badge > 0) {
                    iconWidget =
                        Badge.count(count: widget.badge, child: iconWidget);
                  }
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      iconWidget,
                      if (widget.expanded) ...[
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: widget.selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.fullWidth && widget.expanded) return block;
    return Align(alignment: widget.alignment, child: block);
  }
}

/// Menu bawah versi HP: ikon di atas, tulisan di bawah.
/// Saat disentuh (atau di-hover kursor), ikon + tulisan menu yang
/// BELUM dipilih sedikit membesar; setelah terpilih kembali normal.
class _MobileNavItem extends StatefulWidget {
  const _MobileNavItem({
    required this.pillKey,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final GlobalKey pillKey;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  State<_MobileNavItem> createState() => _MobileNavItemState();
}

class _MobileNavItemState extends State<_MobileNavItem> {
  // ===== PENGATURAN ZOOM MENU HP =====
  static const double _iconScale = 1.15; // zoom ikon saat disentuh
  static const double _labelScale = 1.08; // zoom tulisan saat disentuh
  static const Duration _zoomAnim = Duration(milliseconds: 160);
  // ===================================

  bool _pressed = false;
  bool _hovering = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final iconTarget =
        widget.selected ? AppColors.onBlueGlass : AppColors.textOnSidebar;
    final labelTarget =
        widget.selected ? AppColors.navy : AppColors.textSecondary;
    // Zoom hanya untuk menu yang BELUM dipilih
    final zoom = (_pressed || _hovering) && !widget.selected;

    return InkWell(
      onTap: () {
        _setPressed(false);
        widget.onTap();
      },
      onTapDown: (_) => _setPressed(true),
      onTapCancel: () => _setPressed(false),
      onHover: (value) => setState(() => _hovering = value),
      // Hilangkan efek abu-abu saat ditekan
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Kotak ini yang diukur pil kaca, jadi zoom-nya di dalam
          // supaya ukuran pil tidak ikut berubah
          Container(
            key: widget.pillKey,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 5),
            child: AnimatedScale(
              scale: zoom ? _iconScale : 1.0,
              duration: _zoomAnim,
              curve: Curves.easeOutCubic,
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: iconTarget),
                duration: const Duration(milliseconds: 250),
                builder: (context, color, _) {
                  Widget iconWidget = Icon(
                    widget.selected ? widget.selectedIcon : widget.icon,
                    color: color,
                    size: 24,
                  );
                  if (widget.badge > 0) {
                    iconWidget =
                        Badge.count(count: widget.badge, child: iconWidget);
                  }
                  return iconWidget;
                },
              ),
            ),
          ),
          const SizedBox(height: 2),
          AnimatedScale(
            scale: zoom ? _labelScale : 1.0,
            duration: _zoomAnim,
            curve: Curves.easeOutCubic,
            child: TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: labelTarget),
              duration: const Duration(milliseconds: 250),
              builder: (context, color, _) => Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                      widget.selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
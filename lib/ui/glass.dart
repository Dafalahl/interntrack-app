import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ===== FONT SELURUH APLIKASI =====
/// Kalau mau ganti font, ganti plusJakartaSans di baris `family` bawah ini
/// (dan di fungsi _font pada login_page.dart supaya ikut sama).
class AppFonts {
  AppFonts._();

  static String? get family => GoogleFonts.plusJakartaSans().fontFamily;

  /// Text theme bawaan Flutter yang font-nya diganti ke [family].
  static TextTheme textTheme() =>
      Typography.material2021().black.apply(fontFamily: family);
}

/// ===== PALET WARNA (kaca terang + aksen biru) =====
class AppColors {
  AppColors._();

  // Dasar
  static const Color background = Color(0xFFF8FAFC);
  static const Color solid = Color(0xFFFFFFFF); // dialog
  static const Color tint = Color(0xFFEFF6FF); // biru sangat muda (ikon, chip)

  // Kaca putih
  static const Color glass = Color(0x94FFFFFF); // putih 58%
  static const Color glassSidebar = Color(0x99EFF6FF); // biru muda 60%
  static const Color glassBorder = Color(0xD9FFFFFF); // putih 85%
  static const Color glassField = Color(0xB3FFFFFF); // putih 70%

  // ===== KACA BIRU MUDA (tombol, chip akun, menu aktif) =====
  // Dua digit setelah 0x = alpha: FF=100%, E6=90%, CC=80%, B3=70%, 99=60%
  static const Color navyGlassStart = Color(0xCCEFF6FF); // kiri-atas
  static const Color navyGlassEnd = Color(0xCCBFDBFE); // kanan-bawah
  static const Color navyGlass = Color(0xE6DBEAFE); // versi rata (FAB, ikon)
  static const Color navyGlassBorder = Color(0xF2FFFFFF); // garis putih
  static const Color glassLift = Color(0x2E3B82F6); // bayangan biru

  /// Warna teks/ikon di atas kaca biru muda.
  static const Color onBlueGlass = Color(0xFF1E3A8A);

  static const Color dangerGlassStart = Color(0xCCFFF1F2);
  static const Color dangerGlassEnd = Color(0xCCFECACA);
  static const Color onDangerGlass = Color(0xFFB91C1C);
  static const Color dangerLift = Color(0x26DC2626);
  static const Color disabledGlass = Color(0xB3E2E8F0);
  // ==========================================================

  // Aksen
  static const Color navy = Color(0xFF1E3A8A);
  static const Color link = Color(0xFF2563EB);

  // Teks
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textBody = Color(0xFF475569);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textOnSidebar = Color(0xFF334155);

  // Garis
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderBlue = Color(0xFFDBEAFE);
  static const Color borderBlueStrong = Color(0xFFBFDBFE);

  // Status
  static const Color successBg = Color(0xFFDCFCE7);
  static const Color successText = Color(0xFF166534);
  static const Color neutralBg = Color(0xFFF1F5F9);
  static const Color danger = Color(0xFFDC2626);
}

/// Gradasi kaca yang dipakai bersama.
class _GlassGradients {
  _GlassGradients._();

  static const LinearGradient navy = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.navyGlassStart, AppColors.navyGlassEnd],
  );

  static const LinearGradient danger = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.dangerGlassStart, AppColors.dangerGlassEnd],
  );

  static const LinearGradient none = LinearGradient(
    colors: [Colors.transparent, Colors.transparent],
  );
}

/// Dekorasi kaca biru muda untuk kotak non-tombol (chip akun, menu aktif, logo).
class GlassDecorations {
  GlassDecorations._();

  static BoxDecoration navy(double radius) {
    return BoxDecoration(
      gradient: _GlassGradients.navy,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.navyGlassBorder, width: 0.5),
      boxShadow: const [
        BoxShadow(
          color: AppColors.glassLift,
          blurRadius: 14,
          offset: Offset(0, 4),
        ),
      ],
    );
  }

  static BoxDecoration none(double radius) {
    return BoxDecoration(
      gradient: _GlassGradients.none,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.transparent, width: 0.5),
      boxShadow: const [
        BoxShadow(
          color: Colors.transparent,
          blurRadius: 14,
          offset: Offset(0, 4),
        ),
      ],
    );
  }
}

/// Gaya tombol kaca biru muda (gradasi + garis putih + bayangan halus).
class AppButtonStyles {
  AppButtonStyles._();

  static ButtonStyle navyGlass({
    Size minimumSize = const Size(0, 44),
    EdgeInsetsGeometry? padding,
  }) {
    return _glass(
      gradient: _GlassGradients.navy,
      foreground: AppColors.onBlueGlass,
      lift: AppColors.glassLift,
      minimumSize: minimumSize,
      padding: padding,
    );
  }

  static ButtonStyle dangerGlass({
    Size minimumSize = const Size(0, 40),
    EdgeInsetsGeometry? padding,
  }) {
    return _glass(
      gradient: _GlassGradients.danger,
      foreground: AppColors.onDangerGlass,
      lift: AppColors.dangerLift,
      minimumSize: minimumSize,
      padding: padding,
    );
  }

  static ButtonStyle _glass({
    required Gradient gradient,
    required Color foreground,
    required Color lift,
    required Size minimumSize,
    EdgeInsetsGeometry? padding,
  }) {
    return FilledButton.styleFrom(
      backgroundColor: Colors.transparent,
      disabledBackgroundColor: Colors.transparent,
      foregroundColor: foreground,
      disabledForegroundColor: AppColors.textMuted,
      // Tombol dengan textStyle sendiri tidak ikut font theme,
      // jadi font-nya ditulis di sini juga
      textStyle: TextStyle(
        fontFamily: AppFonts.family,
        fontWeight: FontWeight.w700,
      ),
      minimumSize: minimumSize,
      padding: padding,
      elevation: 0,
      shadowColor: Colors.transparent,
      shape: const StadiumBorder(
        side: BorderSide(color: AppColors.navyGlassBorder, width: 0.5),
      ),
      backgroundBuilder: (context, states, child) {
        final disabled = states.contains(WidgetState.disabled);
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: disabled ? null : gradient,
            color: disabled ? AppColors.disabledGlass : null,
            borderRadius: BorderRadius.circular(999),
            boxShadow: disabled
                ? null
                : [
                    BoxShadow(
                      color: lift,
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: child,
        );
      },
    );
  }
}

/// Background terang + bulatan warna yang sangat samar
/// (supaya efek kaca tetap terasa).
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.background),
        // ===== ATUR KESAMARAN BULATAN DI SINI (angka ke-3 = alpha) =====
        Positioned(
          top: -200,
          left: -180,
          child: IgnorePointer(
            child: _blob(560, const Color(0xFF60A5FA), 0.18),
          ),
        ),
        Positioned(
          bottom: -240,
          right: -200,
          child: IgnorePointer(
            child: _blob(620, const Color(0xFF818CF8), 0.15),
          ),
        ),
        Align(
          alignment: const Alignment(0.25, 0.1),
          child: IgnorePointer(
            child: _blob(420, const Color(0xFF38BDF8), 0.10),
          ),
        ),
        // ===============================================================
        child,
      ],
    );
  }

  Widget _blob(double size, Color color, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: alpha), Colors.transparent],
        ),
      ),
    );
  }
}

/// Panel kaca terang: blur + putih transparan + garis putih + bayangan halus.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.radius = 16,
    this.padding,
    this.blur = 20,
    this.color = AppColors.glass,
    this.border,
    this.shadow = true,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final double blur;
  final Color color;

  /// Kalau null: garis putih tipis di semua sisi.
  /// Untuk garis satu sisi (mis. Border(bottom: ...)) pakai radius 0.
  final BoxBorder? border;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final hasRadius = radius > 0;
    final borderRadius = hasRadius ? BorderRadius.circular(radius) : null;

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.07),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: borderRadius ?? BorderRadius.zero,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: color,
              borderRadius: borderRadius,
              border: border ?? Border.all(color: AppColors.glassBorder),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// ===== ANIMASI PERPINDAHAN HALAMAN =====
// =====================================================================

/// ===== PENGATURAN ANIMASI DASHBOARD (beruntun) =====
class DashboardMotion {
  DashboardMotion._();

  static const int stepMs = 70; // jeda antar elemen
  static const int itemMs = 550; // lama animasi tiap elemen
  static const int maxOrder = 8; // urutan terbanyak (kartu ke-6 dst ikut 8)
  static const int totalMs = maxOrder * stepMs + itemMs; // masuk
  static const int exitMs = 600; // keluar (fade out down beruntun)
}

/// Route dengan animasi: masuk = fade in + naik, keluar = fade out + turun.
class FadeUpRoute<T> extends PageRouteBuilder<T> {
  FadeUpRoute({required WidgetBuilder builder, super.settings})
      : super(
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 320),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.06),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}

/// Disediakan oleh dashboard:
/// - [open]: buka halaman lain sambil dashboard fade out down / fade in up
/// - [animation]: dipakai DashboardReveal untuk animasi beruntun
class DashboardTransition extends InheritedWidget {
  const DashboardTransition({
    super.key,
    required this.open,
    required this.animation,
    required super.child,
  });

  final Future<void> Function(WidgetBuilder builder) open;
  final Animation<double> animation;

  @override
  bool updateShouldNotify(DashboardTransition oldWidget) => false;
}

/// Buka halaman baru dengan animasi fade up.
/// Kalau dipanggil dari dalam dashboard, dashboard ikut beranimasi.
Future<void> openPage(BuildContext context, WidgetBuilder builder) {
  final scope = context.getInheritedWidgetOfExactType<DashboardTransition>();
  if (scope != null) return scope.open(builder);
  return Navigator.of(context).push<void>(FadeUpRoute<void>(builder: builder));
}

/// Elemen dashboard yang muncul satu per satu (fade in up)
/// dan pergi satu per satu (fade out down).
/// [order] = urutan muncul (0 = paling awal).
/// [distance] = jarak geser vertikal (0 = hanya memudar).
class DashboardReveal extends StatelessWidget {
  const DashboardReveal({
    super.key,
    required this.order,
    required this.child,
    this.distance = 20,
  });

  final int order;
  final double distance;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<DashboardTransition>();
    if (scope == null) return child;

    final o = order.clamp(0, DashboardMotion.maxOrder);
    const total = DashboardMotion.totalMs;
    final interval = Interval(
      (o * DashboardMotion.stepMs) / total,
      (o * DashboardMotion.stepMs + DashboardMotion.itemMs) / total,
      curve: Curves.easeOutCubic,
    );

    return AnimatedBuilder(
      animation: scope.animation,
      child: child,
      builder: (context, child) {
        final t = interval.transform(scope.animation.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * distance),
            child: child,
          ),
        );
      },
    );
  }
}
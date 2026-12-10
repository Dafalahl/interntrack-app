import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../state/auth_controller.dart';
import 'glass.dart';
import 'register_page.dart';
import 'responsive_layout.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;

  // ===== PENGATURAN ANIMASI =====
  static const int _stepMs = 90; // jeda antar item (beruntun)
  static const int _itemMs = 650; // lama animasi tiap item
  static const int _maxOrder = 8; // jumlah urutan item terbanyak
  static const int _totalMs = _maxOrder * _stepMs + _itemMs;
  static const int _exitMs = 600; // lama animasi keluar (fade out down)
  // ==============================

  late final AnimationController _enterCtrl;
  late final AnimationController _exitCtrl;

  // ===== GANTI FONT DI SINI SAJA =====
  // Pilihan lain: GoogleFonts.outfit, GoogleFonts.sora,
  // GoogleFonts.spaceGrotesk, GoogleFonts.urbanist, GoogleFonts.lexend
  TextStyle _font({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }
  // ===================================

  // ===== UKURAN KOLOM EMAIL / KATA SANDI =====
  static const double _fieldHeight = 44; // tinggi kolom (px)
  static const double _fieldFontSize = 15; // ukuran tulisan di kolom
  static const double _fieldIconSize = 22; // ukuran ikon di kolom
  // ===========================================

  // Selisih lebar tombol "Masuk ke Akun" dari kolom (px per sisi kiri/kanan)
  static const double _buttonInset = 0;

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    );
    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _exitMs),
    );
    // Animasi masuk diputar setiap halaman login baru dibuka
    _enterCtrl.forward();
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    _exitCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _fillDemo(String email) {
    _emailCtrl.text = email;
    _passwordCtrl.text = 'password123';
  }

  Future<void> _submit() async {
    final auth = context.read<AuthController>();
    await auth.login(
      _emailCtrl.text,
      _passwordCtrl.text,
      // Dipanggil hanya kalau login berhasil, sebelum pindah ke dashboard
      beforeEnter: () async {
        if (!mounted) return;
        await _exitCtrl.forward();
      },
    );
  }

  // Bungkus widget dengan animasi fade in up (beruntun sesuai urutan)
  // dan fade out down saat login berhasil.
  Widget _reveal(int order, Widget child, {double distance = 20}) {
    return _Reveal(
      enter: _enterCtrl,
      exit: _exitCtrl,
      begin: (order * _stepMs) / _totalMs,
      end: (order * _stepMs + _itemMs) / _totalMs,
      distance: distance,
      child: child,
    );
  }

  // Dekorasi kolom input: bentuk pil, kaca putih, tulisan navy
  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
    String? errorText,
  }) {
    const radius = 28.0;

    OutlineInputBorder border(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      isDense: true,
      labelText: label,
      labelStyle: _font(
        color: AppColors.textSecondary,
        fontSize: _fieldFontSize,
      ),
      floatingLabelStyle: _font(
        color: AppColors.navy,
        fontSize: _fieldFontSize,
      ),
      prefixIcon: Icon(
        icon,
        size: _fieldIconSize,
        color: AppColors.textSecondary,
      ),
      // Batasi tinggi ikon supaya tinggi kolom bisa dikecilkan
      prefixIconConstraints: const BoxConstraints(
        minWidth: 48,
        minHeight: _fieldHeight,
      ),
      suffixIcon: suffixIcon,
      suffixIconConstraints: const BoxConstraints(
        minWidth: 48,
        minHeight: _fieldHeight,
      ),
      errorText: errorText,
      errorStyle: _font(
        color: AppColors.danger,
        fontSize: 12,
      ),
      filled: true,
      fillColor: AppColors.glassField,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.navy, width: 1.2),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, width: 1.2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final isWide = Breakpoints.isDesktop(context);

    const anim = Duration(milliseconds: 400);
    const formMaxWidth = 440.0;
    const gap = 96.0; // jarak antara tulisan kiri dan form kanan

    // Ukuran container: mobile vs lebar
    const mobileMaxWidth = 440.0;
    const wideMaxWidth = 1100.0;
    const wideMaxHeight = 700.0;
    const mobileOuterPad = 20.0; // jarak container ke tepi layar (mobile)
    const wideOuterPad = 64.0; // jarak container ke tepi layar (lebar)
    const mobileInnerPad = 24.0; // ruang dalam container (mobile)
    const wideInnerPad = 56.0; // ruang dalam container (lebar)

    // Di mobile ada logo kecil di atas form, jadi urutan item form bergeser 1
    final base = isWide ? 0 : 1;

    // Gaya tombol pilihan akun demo: kaca putih, tulisan navy
    final demoButtonStyle = OutlinedButton.styleFrom(
      foregroundColor: AppColors.navy,
      backgroundColor: AppColors.glassField,
      side: const BorderSide(color: AppColors.borderBlueStrong),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      textStyle: _font(fontSize: 13, fontWeight: FontWeight.w600),
    );

    // Form (tanpa card sendiri, karena sudah di dalam container besar)
    final form = Container(
      constraints: const BoxConstraints(maxWidth: formMaxWidth),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedSize(
            duration: anim,
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: anim,
              child: isWide
                  ? const SizedBox(
                      key: ValueKey('no-logo'),
                      width: double.infinity,
                    )
                  : Column(
                      key: const ValueKey('logo'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _reveal(
                          1,
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: GlassDecorations.navy(12),
                                child: const Icon(
                                  Icons.work_history_rounded,
                                  color: AppColors.onBlueGlass,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'InternTrack',
                                style: _font(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
            ),
          ),
          _reveal(
            1 + base,
            Text(
              'Selamat Datang',
              style: _font(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          _reveal(
            2 + base,
            Text(
              'Masuk untuk mengelola lowongan dan pendaftaran magang.',
              style: _font(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 24),
          _reveal(
            3 + base,
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: _font(
                color: AppColors.textPrimary,
                fontSize: _fieldFontSize,
              ),
              cursorColor: AppColors.navy,
              decoration: _fieldDecoration(
                label: 'Email',
                icon: Icons.email_outlined,
                errorText: auth.fieldErrors['email'],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _reveal(
            4 + base,
            TextField(
              controller: _passwordCtrl,
              obscureText: _obscurePassword,
              style: _font(
                color: AppColors.textPrimary,
                fontSize: _fieldFontSize,
              ),
              cursorColor: AppColors.navy,
              decoration: _fieldDecoration(
                label: 'Kata Sandi',
                icon: Icons.lock_outline,
                errorText: auth.fieldErrors['password'],
                suffixIcon: IconButton(
                  iconSize: _fieldIconSize,
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: _fieldHeight,
                  ),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),
          ),
          if (auth.error != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xCCFEF2F2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Text(
                auth.error!,
                style: _font(color: AppColors.onDangerGlass, fontSize: 13),
              ),
            ),
          ],
          const SizedBox(height: 20),
          // Tombol selebar kolom (dikurangi _buttonInset di kiri-kanan)
          _reveal(
            5 + base,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _buttonInset),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: auth.submitting ? null : _submit,
                  style: AppButtonStyles.navyGlass(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                  ).copyWith(
                    textStyle: WidgetStatePropertyAll(
                      _font(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                  child: auth.submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.navy,
                          ),
                        )
                      : const Text('Masuk ke Akun'),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RegisterPage()),
              ),
              child: Text(
                'Belum punya akun? Daftar',
                style: _font(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
            ),
          ),
          _reveal(
            6 + base,
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Divider(color: AppColors.border),
                ),
                Text(
                  'Akun Demo Cepat:',
                  style: _font(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _reveal(
            7 + base,
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _fillDemo('mhs@untidar.ac.id'),
                  icon: const Icon(Icons.school_outlined, size: 18),
                  label: const Text('Mahasiswa'),
                  style: demoButtonStyle,
                ),
                OutlinedButton.icon(
                  onPressed: () => _fillDemo('mitra1@company.com'),
                  icon: const Icon(Icons.business_outlined, size: 18),
                  label: const Text('Mitra'),
                  style: demoButtonStyle,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    // Isi container kaca: tulisan kiri (hanya mode lebar) + form kanan
    Widget glassContent({
      required double containerWidth,
      required double innerPad,
      required double minHeight,
    }) {
      final avail = containerWidth - innerPad * 2;
      final leftW = (avail - formMaxWidth - gap).clamp(200.0, 400.0);

      final leftText = SizedBox(
        width: leftW,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _reveal(
              1,
              Container(
                padding: const EdgeInsets.all(14),
                decoration: GlassDecorations.navy(16),
                child: const Icon(
                  Icons.work_history_rounded,
                  color: AppColors.onBlueGlass,
                  size: 36,
                ),
              ),
            ),
            const SizedBox(height: 28),
            _reveal(
              2,
              Text(
                'InternTrack',
                style: _font(
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _reveal(
              3,
              Text(
                'Platform terpadu untuk menghubungkan mahasiswa dengan mitra industri dalam proses magang secara cepat, transparan, dan tetap berjalan meski koneksi tidak stabil.',
                style: _font(
                  fontSize: 15,
                  height: 1.7,
                  color: AppColors.textBody,
                ),
              ),
            ),
          ],
        ),
      );

      // Container besar: muncul paling awal, dan pergi paling akhir
      return _Reveal(
        enter: _enterCtrl,
        exit: _exitCtrl,
        begin: 0,
        end: _itemMs / _totalMs,
        distance: 28,
        exitBegin: 0.3,
        exitEnd: 1.0,
        child: DecoratedBox(
          // Bayangan halus di luar kaca
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: AppColors.navy.withValues(alpha: 0.08),
                blurRadius: 40,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                constraints: BoxConstraints(minHeight: minHeight),
                padding: EdgeInsets.all(innerPad),
                decoration: BoxDecoration(
                  // Kaca putih terang
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xA6FFFFFF), // putih 65%
                      Color(0x80FFFFFF), // putih 50%
                    ],
                  ),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Panel tulisan kiri: melebar/menyusut + memudar saat transisi
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: isWide ? 1.0 : 0.0),
                        duration: anim,
                        curve: Curves.easeInOut,
                        builder: (context, t, child) {
                          if (t == 0) return const SizedBox.shrink();
                          return ClipRect(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              widthFactor: t,
                              child: Opacity(opacity: t, child: child),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(right: gap),
                          child: leftText,
                        ),
                      ),
                      Flexible(child: form),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      // Background sama dengan dashboard: terang + bulatan warna samar
      body: GlassBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(end: isWide ? 1.0 : 0.0),
                duration: anim,
                curve: Curves.easeInOut,
                builder: (context, t, _) {
                  final outerPad =
                      lerpDouble(mobileOuterPad, wideOuterPad, t)!;
                  final innerPad =
                      lerpDouble(mobileInnerPad, wideInnerPad, t)!;

                  final availW = (box.maxWidth - outerPad * 2)
                      .clamp(0.0, double.infinity);
                  final availH = (box.maxHeight - outerPad * 2)
                      .clamp(0.0, double.infinity);

                  final containerW =
                      lerpDouble(mobileMaxWidth, wideMaxWidth, t)!
                          .clamp(0.0, availW);
                  final minH =
                      lerpDouble(0.0, wideMaxHeight.clamp(0.0, availH), t)!;

                  return SingleChildScrollView(
                    padding: EdgeInsets.all(outerPad),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: availH),
                      child: Center(
                        child: SizedBox(
                          width: containerW,
                          child: glassContent(
                            containerWidth: containerW,
                            innerPad: innerPad,
                            minHeight: minH,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Animasi satu item: fade in up saat halaman dibuka (mulai dari [begin]
/// sampai [end] pada [enter]), dan fade out down saat [exit] berjalan.
class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.enter,
    required this.exit,
    required this.begin,
    required this.end,
    required this.child,
    this.distance = 20,
    this.exitBegin = 0.0,
    this.exitEnd = 0.7,
  });

  final Animation<double> enter;
  final Animation<double> exit;
  final double begin;
  final double end;
  final double distance;
  final double exitBegin;
  final double exitEnd;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([enter, exit]),
      child: child,
      builder: (context, child) {
        final tIn = Interval(begin, end, curve: Curves.easeOutCubic)
            .transform(enter.value);
        final tOut = Interval(exitBegin, exitEnd, curve: Curves.easeInCubic)
            .transform(exit.value);

        final opacity = (tIn * (1 - tOut)).clamp(0.0, 1.0);
        // Masuk: dari bawah naik ke posisi asal. Keluar: turun ke bawah.
        final dy = (1 - tIn) * distance + tOut * distance;

        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, dy),
            child: child,
          ),
        );
      },
    );
  }
}
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../state/auth_controller.dart';
import 'glass.dart';
import 'responsive_layout.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage>
    with SingleTickerProviderStateMixin {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nimCtrl = TextEditingController();
  final _prodiCtrl = TextEditingController();

  String _role = 'mahasiswa';
  bool _obscure = true;

  // ===== PENGATURAN ANIMASI =====
  static const int _stepMs = 70; // jeda antar item
  static const int _itemMs = 550; // lama animasi tiap item
  static const int _maxOrder = 10; // urutan item terbanyak
  static const int _totalMs = _maxOrder * _stepMs + _itemMs;
  // ==============================

  // ===== UKURAN KOLOM =====
  static const double _fieldHeight = 44;
  static const double _fieldFontSize = 15;
  static const double _fieldIconSize = 22;
  // ========================

  late final AnimationController _enterCtrl;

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

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthController>();
      auth.error = null;
      auth.fieldErrors = {};
    });
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nimCtrl.dispose();
    _prodiCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthController>();
    final ok = await auth.register(
      name: _nameCtrl.text,
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
      role: _role,
      nim: _nimCtrl.text,
      prodi: _prodiCtrl.text,
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Akun berhasil dibuat. Selamat datang!')),
      );
      // Halaman utama sudah otomatis tampil di belakang, tutup halaman daftar.
      Navigator.pop(context);
    }
  }

  Widget _reveal(int order, Widget child) {
    return _Reveal(
      animation: _enterCtrl,
      begin: (order * _stepMs) / _totalMs,
      end: (order * _stepMs + _itemMs) / _totalMs,
      child: child,
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
    String? errorText,
    String? hint,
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
      hintText: hint,
      hintStyle: _font(color: AppColors.textMuted, fontSize: 13),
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
      errorStyle: _font(color: AppColors.danger, fontSize: 12),
      filled: true,
      fillColor: AppColors.glassField,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.navy, width: 1.2),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, width: 1.2),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? errorText,
    String? hint,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? suffix,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure,
      style: _font(color: AppColors.textPrimary, fontSize: _fieldFontSize),
      cursorColor: AppColors.navy,
      decoration: _fieldDecoration(
        label: label,
        icon: icon,
        errorText: errorText,
        hint: hint,
        suffixIcon: suffix,
      ),
    );
  }

  Widget _roleChip({
    required String value,
    required String label,
    required IconData icon,
  }) {
    final selected = _role == value;
    final fg = selected ? AppColors.onBlueGlass : AppColors.textSecondary;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _role = value),
        child: Container(
          height: 46,
          decoration: selected
              ? GlassDecorations.navy(28)
              : BoxDecoration(
                  color: AppColors.glassField,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.border),
                ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 8),
              Text(
                label,
                style: _font(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final isWide = Breakpoints.isDesktop(context);
    final isStudent = _role == 'mahasiswa';

    final form = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isWide) ...[
            _reveal(
              0,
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
          _reveal(
            1,
            Text(
              'Buat Akun Baru',
              style: _font(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          _reveal(
            2,
            Text(
              'Pilih peran, lalu lengkapi data di bawah.',
              style: _font(fontSize: 14, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 22),
          _reveal(
            3,
            Row(
              children: [
                _roleChip(
                  value: 'mahasiswa',
                  label: 'Mahasiswa',
                  icon: Icons.school_outlined,
                ),
                const SizedBox(width: 10),
                _roleChip(
                  value: 'penyedia',
                  label: 'Perusahaan',
                  icon: Icons.business_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _reveal(
            4,
            _field(
              controller: _nameCtrl,
              label: isStudent ? 'Nama Lengkap' : 'Nama Perusahaan',
              icon: isStudent
                  ? Icons.person_outline
                  : Icons.business_outlined,
              errorText: auth.fieldErrors['name'],
            ),
          ),
          const SizedBox(height: 14),
          _reveal(
            5,
            _field(
              controller: _emailCtrl,
              label: 'Email',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              errorText: auth.fieldErrors['email'],
            ),
          ),
          const SizedBox(height: 14),
          _reveal(
            6,
            _field(
              controller: _passwordCtrl,
              label: 'Kata Sandi (min. 8 karakter)',
              icon: Icons.lock_outline,
              obscure: _obscure,
              errorText: auth.fieldErrors['password'],
              suffix: IconButton(
                iconSize: _fieldIconSize,
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: _fieldHeight,
                ),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.textSecondary,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isStudent) ...[
                  const SizedBox(height: 14),
                  _reveal(
                    7,
                    _field(
                      controller: _nimCtrl,
                      label: 'NIM',
                      icon: Icons.badge_outlined,
                      errorText: auth.fieldErrors['nim'],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _reveal(
                    8,
                    _field(
                      controller: _prodiCtrl,
                      label: 'Program Studi',
                      icon: Icons.menu_book_outlined,
                      hint: 'Contoh: Teknologi Informasi',
                      errorText: auth.fieldErrors['prodi'],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (auth.error != null && auth.fieldErrors.isEmpty) ...[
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
          _reveal(
            9,
            SizedBox(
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
                    : const Text('Daftar'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _reveal(
            10,
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Sudah punya akun? Masuk',
                  style: _font(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    final leftText = SizedBox(
      width: 340,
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
              'Bergabung dan temukan peluang magang yang sesuai, atau buka lowongan untuk menjaring mahasiswa terbaik.',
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

    final innerPad = isWide ? 48.0 : 24.0;
    final outerPad = isWide ? 48.0 : 20.0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final availH =
                  (box.maxHeight - outerPad * 2).clamp(0.0, double.infinity);

              return SingleChildScrollView(
                padding: EdgeInsets.all(outerPad),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: availH),
                  child: Center(
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(maxWidth: isWide ? 1000 : 440),
                      child: GlassPanel(
                        radius: 32,
                        blur: 24,
                        padding: EdgeInsets.all(innerPad),
                        child: isWide
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  leftText,
                                  const SizedBox(width: 72),
                                  Flexible(child: form),
                                ],
                              )
                            : form,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Animasi satu item: fade in dan naik pelan, beruntun sesuai urutan.
class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.animation,
    required this.begin,
    required this.end,
    required this.child,
  });

  final Animation<double> animation;
  final double begin;
  final double end;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = Interval(begin, end, curve: Curves.easeOutCubic)
            .transform(animation.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 20),
            child: child,
          ),
        );
      },
    );
  }
}
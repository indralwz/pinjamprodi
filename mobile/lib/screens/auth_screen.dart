import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

const enableDemoLogin = bool.fromEnvironment(
  'ENABLE_DEMO_LOGIN',
  defaultValue: true,
);

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthState();
}

class _AuthState extends State<AuthScreen> {
  final email = TextEditingController(), password = TextEditingController();
  final form = GlobalKey<FormState>();
  bool register = false, busy = false, hidden = true;
  String? error;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit({bool? demoAdmin}) async {
    if (busy || (demoAdmin == null && !form.currentState!.validate())) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final inputs = demoAdmin == null
          ? {'email': email.text.trim(), 'password': password.text}
          : demoAdmin
          ? {'email': 'admin@pinjamprodi.app', 'password': 'Admin123!'}
          : {
              'email': 'mahasiswa@pinjamprodi.app',
              'password': 'PinjamProdi123!',
            };
      await AppScope.of(
        context,
      ).authenticate(inputs, register: register && demoAdmin == null);
      if (demoAdmin == null) TextInput.finishAutofillContext();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget credentials() => Form(
    key: form,
    child: AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            register ? 'Buat akun' : 'Selamat datang',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 27,
              letterSpacing: -.65,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            register
                ? 'Mulai dengan email dan kata sandi. Setelah itu, lengkapi biodata mahasiswa.'
                : 'Masuk untuk meminjam perlengkapan prodi.',
            style: const TextStyle(
              color: BColor.muted,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const FieldLabel('Email'),
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'nama@kampus.ac.id',
              prefixIcon: Icon(Icons.alternate_email_rounded, size: 20),
            ),
            validator: (v) =>
                !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v!.trim()) ||
                    v.trim().length > 150
                ? 'Masukkan alamat email yang valid.'
                : null,
          ),
          const FieldLabel('Kata sandi'),
          TextFormField(
            controller: password,
            obscureText: hidden,
            enableSuggestions: false,
            autocorrect: false,
            autofillHints: [
              register ? AutofillHints.newPassword : AutofillHints.password,
            ],
            onFieldSubmitted: (_) => submit(),
            decoration: InputDecoration(
              hintText: register ? 'Minimal 8 karakter' : 'Masukkan kata sandi',
              errorMaxLines: 2,
              helperText: register
                  ? 'Gunakan kombinasi huruf dan angka.'
                  : null,
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 21),
              suffixIcon: IconButton(
                onPressed: () => setState(() => hidden = !hidden),
                tooltip: hidden
                    ? 'Tampilkan kata sandi'
                    : 'Sembunyikan kata sandi',
                icon: Icon(
                  hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 21,
                ),
              ),
            ),
            validator: (v) {
              if (v!.isEmpty || v.length > 128) {
                return 'Isi kata sandi, maksimal 128 karakter.';
              }
              if (register &&
                  (v.trim().length < 8 ||
                      !RegExp('[a-zA-Z]').hasMatch(v) ||
                      !RegExp('[0-9]').hasMatch(v))) {
                return 'Minimal 8 karakter dengan huruf dan angka.';
              }
              return null;
            },
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(error!, style: const TextStyle(color: BColor.red)),
            ),
          const SizedBox(height: 24),
          PrimaryButton(
            register ? 'Buat akun' : 'Masuk',
            onPressed: submit,
            busy: busy,
            icon: Icons.arrow_forward_rounded,
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                register ? 'Sudah punya akun?' : 'Belum punya akun?',
                style: const TextStyle(color: BColor.muted, fontSize: 13),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () {
                        form.currentState!.reset();
                        password.clear();
                        setState(() {
                          register = !register;
                          error = null;
                          hidden = true;
                        });
                      },
                child: Text(
                  register ? 'Masuk' : 'Daftar',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          if (enableDemoLogin && !register) ...[
            const SizedBox(height: 10),
            const Row(
              children: [
                Expanded(child: Divider()),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Coba akun demo',
                    style: TextStyle(
                      fontSize: 12,
                      color: BColor.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final admin in [false, true]) ...[
                  if (admin) const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.all(8),
                        minimumSize: const Size(0, 46),
                      ),
                      onPressed: busy ? null : () => submit(demoAdmin: admin),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            admin
                                ? Icons.badge_outlined
                                : Icons.school_outlined,
                            size: 18,
                            color: BColor.blue,
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              admin ? 'Petugas TU' : 'Mahasiswa',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    ),
  );

  Widget banner(bool wide) {
    final art = GearArt(
      icon: 'projector',
      color: 'blue',
      height: wide ? 255 : 124,
      hero: true,
    );
    final label = Text(
      'Pinjam alat\nkuliah jadi\nlebih mudah.',
      style: TextStyle(
        color: Colors.white,
        fontSize: wide ? 39 : 20,
        fontWeight: FontWeight.w800,
        letterSpacing: wide ? -1.5 : -.5,
        height: 1.24,
      ),
    );
    return Container(
      padding: EdgeInsets.fromLTRB(
        wide ? 36 : 20,
        wide ? 36 : 8,
        wide ? 36 : 4,
        wide ? 22 : 8,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff1d47d6), Color(0xff3775f9)],
        ),
      ),
      child: wide
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label,
                const SizedBox(height: 24),
                art,
                const SizedBox(height: 20),
                const Text(
                  'Inventaris Prodi Informatika & Sistem Informasi',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                  ),
                ),
              ],
            )
          : Row(
              children: [
                Expanded(flex: 10, child: label),
                Expanded(flex: 11, child: art),
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 890;
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Center(
                child: Container(
                  constraints: BoxConstraints(maxWidth: wide ? 1050 : 485),
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 40 : 24,
                    vertical: 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Brand(size: 25),
                      SizedBox(height: wide ? 34 : 23),
                      if (wide)
                        Row(
                          children: [
                            Expanded(child: banner(true)),
                            const SizedBox(width: 72),
                            Expanded(child: credentials()),
                          ],
                        )
                      else ...[
                        if (!register) ...[
                          banner(false),
                          const SizedBox(height: 26),
                        ],
                        credentials(),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

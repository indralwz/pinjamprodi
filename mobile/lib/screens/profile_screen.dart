import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final u = state.user!;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            const SectionTitle('Profil saya'),
            const SizedBox(height: 18),
            Surface(
              child: Column(
                children: [
                  CircleAvatar(
                    backgroundColor: BColor.raised,
                    radius: 34,
                    child: Text(
                      u.name.characters.first.toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: BColor.blue,
                        fontSize: 25,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    u.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 21,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(u.email, style: const TextStyle(color: BColor.muted)),
                  const SizedBox(height: 18),
                  const Divider(),
                  const SizedBox(height: 8),
                  for (final entry in {
                    if (!state.isAdmin) 'NIM': u.nim,
                    if (!state.isAdmin) 'Angkatan': '${u.angkatan}',
                    state.isAdmin ? 'Unit' : 'Prodi': u.department,
                  }.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Text(
                            entry.key,
                            style: const TextStyle(color: BColor.muted),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Text(
                              entry.value,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (!state.isAdmin) ...[
                    const SizedBox(height: 16),
                    PrimaryButton(
                      'Edit biodata',
                      onPressed: () =>
                          Navigator.pushNamed(context, '/edit-profile'),
                      icon: Icons.edit_outlined,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Surface(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final (icon, text, path) in [
                    (
                      Icons.notifications_none_rounded,
                      'Notifikasi',
                      '/notifications',
                    ),
                    (Icons.help_outline_rounded, 'Cara meminjam', '/help'),
                  ])
                    ListTile(
                      leading: Icon(icon, color: BColor.blue),
                      title: Text(text),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.pushNamed(context, path),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout_rounded, color: BColor.red),
              label: const Text('Keluar', style: TextStyle(color: BColor.red)),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _logout(BuildContext context) async {
  final state = AppScope.of(context);
  if (!await confirm(
    context,
    'Keluar dari akun?',
    'Anda bisa masuk lagi dengan email dan kata sandi.',
  )) {
    return;
  }
  try {
    await state.logout();
  } catch (e) {
    if (context.mounted) toast(context, e.toString());
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          TextButton(
            onPressed: _busy || state.unread == 0
                ? null
                : () async {
                    setState(() => _busy = true);
                    try {
                      await state.markRead();
                    } catch (e) {
                      if (context.mounted) toast(context, e.toString());
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
            child: const Text('Baca semua', style: TextStyle(fontSize: 11)),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          try {
            await state.refresh();
          } catch (e) {
            if (context.mounted) toast(context, e.toString());
          }
        },
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            if (state.notices.isEmpty)
              const EmptyState(
                title: 'Belum ada kabar baru.',
                message: 'Pembaruan status peminjaman akan muncul di sini.',
                icon: Icons.notifications_none_rounded,
              )
            else
              for (final notice in state.notices)
                Padding(
                  padding: const EdgeInsets.only(bottom: 13),
                  child: InkWell(
                    onTap: notice.loanId == null
                        ? null
                        : () => Navigator.pushNamed(
                            context,
                            '/loan',
                            arguments: notice.loanId,
                          ),
                    borderRadius: BorderRadius.circular(23),
                    child: Surface(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            notice.isRead
                                ? Icons.notifications_none_rounded
                                : Icons.notifications_active_outlined,
                            size: 23,
                            color: notice.isRead ? BColor.muted : BColor.orange,
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  notice.title,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  notice.body,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    height: 1.7,
                                    color: BColor.muted,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  dateText(notice.createdAt, year: true),
                                  style: const TextStyle(
                                    fontSize: 9,
                                    color: BColor.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!notice.isRead)
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: BColor.blue,
                                shape: BoxShape.circle,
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
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, this.firstLogin = false});
  final bool firstLogin;
  @override
  State<EditProfileScreen> createState() => _EditState();
}

class _EditState extends State<EditProfileScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      nim = TextEditingController(),
      year = TextEditingController(),
      prodi = TextEditingController();
  bool loaded = false, busy = false;
  String? error;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final u = AppScope.of(context).user;
    if (!loaded && u != null) {
      name.text = u.name;
      nim.text = u.nim;
      year.text = u.angkatan?.toString() ?? '';
      prodi.text = u.department;
      loaded = true;
    }
  }

  @override
  void dispose() {
    for (final field in [name, nim, year, prodi]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await AppScope.of(context).saveProfile({
        'name': name.text.trim(),
        'nim': nim.text,
        'angkatan': int.parse(year.text),
        'department': prodi.text.trim(),
      });
      if (mounted && !widget.firstLogin) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final first = widget.firstLogin;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !first,
        title: first ? const Brand(size: 22) : const Text('Edit biodata'),
        actions: [
          if (first)
            TextButton(
              onPressed: busy ? null : () => _logout(context),
              child: const Text('Keluar'),
            ),
          const SizedBox(width: 10),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Surface(
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (first) ...[
                      const CircleAvatar(
                        radius: 27,
                        backgroundColor: BColor.raised,
                        child: Icon(
                          Icons.badge_outlined,
                          color: BColor.blue,
                          size: 29,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Lengkapi biodata',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.75,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      first
                          ? 'Cukup sekali. Petugas TU akan mencocokkan data ini dengan KTM saat pengambilan.'
                          : 'Pastikan data sesuai dengan KTM Anda.',
                      style: const TextStyle(height: 1.55, color: BColor.muted),
                    ),
                    const FieldLabel('Nama Lengkap'),
                    TextFormField(
                      controller: name,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(
                        hintText: 'Nama sesuai KTM',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) =>
                          v!.trim().length < 2 || v.trim().length > 80
                          ? 'Isi nama lengkap, 2–80 karakter.'
                          : null,
                    ),
                    const FieldLabel('NIM'),
                    TextFormField(
                      controller: nim,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(20),
                      ],
                      decoration: const InputDecoration(
                        hintText: 'Nomor Induk Mahasiswa',
                        prefixIcon: Icon(Icons.tag_rounded),
                      ),
                      validator: (v) => !RegExp(r'^[0-9]{8,20}$').hasMatch(v!)
                          ? 'Isi 8–20 digit NIM.'
                          : null,
                    ),
                    const FieldLabel('Angkatan'),
                    TextFormField(
                      controller: year,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      decoration: const InputDecoration(
                        hintText: 'Contoh: 2024',
                        prefixIcon: Icon(Icons.calendar_month_outlined),
                      ),
                      validator: (v) {
                        final y = int.tryParse(v!);
                        return y == null || y < 1900 || y > jakartaToday.year
                            ? 'Isi tahun masuk yang valid.'
                            : null;
                      },
                    ),
                    const FieldLabel('Prodi'),
                    TextFormField(
                      controller: prodi,
                      textCapitalization: TextCapitalization.words,
                      onFieldSubmitted: (_) => save(),
                      decoration: InputDecoration(
                        hintText: 'Pilih atau tulis prodi',
                        prefixIcon: const Icon(Icons.school_outlined),
                        suffixIcon: PopupMenuButton<String>(
                          tooltip: 'Pilih prodi',
                          icon: const Icon(Icons.expand_more_rounded),
                          onSelected: (v) => prodi.text = v,
                          itemBuilder: (_) => [
                            for (final p in [
                              'S1 Sistem Informasi',
                              'S1 Informatika',
                              'S1 Teknik Informatika',
                              'S1 Pendidikan Teknologi Informasi',
                              'D4 Manajemen Informatika',
                            ])
                              PopupMenuItem(value: p, child: Text(p)),
                          ],
                        ),
                      ),
                      validator: (v) =>
                          v!.trim().length < 2 || v.trim().length > 100
                          ? 'Isi program studi.'
                          : null,
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Text(
                          error!,
                          style: const TextStyle(color: BColor.red),
                        ),
                      ),
                    const SizedBox(height: 24),
                    PrimaryButton(
                      first ? 'Simpan & lanjutkan' : 'Simpan perubahan',
                      busy: busy,
                      onPressed: save,
                      icon: first
                          ? Icons.arrow_forward_rounded
                          : Icons.check_rounded,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cara meminjam')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final (i, title, body) in [
          (
            1,
            'Pilih barang',
            'Buka katalog dan periksa jumlah unit yang tersedia di prodi.',
          ),
          (
            2,
            'Tekan Pinjam',
            'Secara bawaan, satu unit dipesan untuk hari ini. Jika perlu, sesuaikan jumlah atau tanggal terlebih dahulu.',
          ),
          (
            3,
            'Datang ke TU',
            'Tunjukkan kode di menu Pinjaman dan KTM asli. Stok ditahan sampai batas pengambilan. Batalkan jika tidak jadi mengambil.',
          ),
          (
            4,
            'Ambil barang',
            'Setelah identitas cocok dan barang diserahkan, petugas mengonfirmasi pengambilan. Status berubah menjadi Dipinjam.',
          ),
          (
            5,
            'Kembalikan ke TU',
            'Bawa barang beserta kelengkapannya paling lambat pada tanggal kembali. Petugas memeriksa kondisi dan mencatat pengembalian.',
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Surface(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: BColor.raised,
                    child: Text(
                      '$i',
                      style: const TextStyle(
                        color: BColor.blue,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          body,
                          style: const TextStyle(
                            color: BColor.muted,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

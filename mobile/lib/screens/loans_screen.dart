import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class LoansScreen extends StatefulWidget {
  const LoansScreen({super.key});
  @override
  State<LoansScreen> createState() => _LoansState();
}

class _LoansState extends State<LoansScreen> {
  int tab = 0;
  String query = '';
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final admin = state.isAdmin;
    final loans = state.loans.where((loan) {
      if (query.isNotEmpty &&
          ![
            loan.reference,
            loan.borrowerName,
            loan.borrowerNim,
            loan.itemName,
          ].any((s) => s.toLowerCase().contains(query))) {
        return false;
      }
      final pickup = loan.status == 'approved' || loan.status == 'pending';
      return switch (tab) {
        0 => pickup || loan.status == 'borrowed',
        1 => pickup,
        2 => loan.status == 'borrowed',
        _ => !pickup && loan.status != 'borrowed',
      };
    }).toList();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: RefreshIndicator(
          onRefresh: () async {
            try {
              await state.refresh();
            } catch (e) {
              if (context.mounted) toast(context, e.toString());
            }
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(19, 10, 19, 30),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      admin ? 'Loket Tata Usaha' : 'Pinjaman saya',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.75,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Perbarui daftar',
                    onPressed: () async {
                      try {
                        await state.refresh();
                      } catch (e) {
                        if (context.mounted) toast(context, e.toString());
                      }
                    },
                    icon: const Icon(Icons.refresh_rounded, color: BColor.blue),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                admin
                    ? 'Cocokkan kode dan NIM dengan KTM sebelum menyerahkan barang.'
                    : 'Buka bukti peminjaman untuk menunjukkan kode di TU.',
                style: const TextStyle(
                  fontSize: 13,
                  color: BColor.muted,
                  height: 1.65,
                ),
              ),
              const SizedBox(height: 16),
              if (admin) ...[
                TextField(
                  onChanged: (v) =>
                      setState(() => query = v.toLowerCase().trim()),
                  decoration: const InputDecoration(
                    hintText: 'Cari kode, NIM, nama, atau barang',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (index, label) in [
                      'Aktif',
                      'Ambil di TU',
                      'Dipinjam',
                      'Riwayat',
                    ].indexed)
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: ChoiceChip(
                          label: Text(
                            label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: index == tab ? Colors.white : BColor.muted,
                            ),
                          ),
                          backgroundColor: Colors.white,
                          selectedColor: BColor.blue,
                          side: BorderSide(
                            color: index == tab ? BColor.blue : BColor.border,
                          ),
                          shape: const StadiumBorder(),
                          selected: tab == index,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => tab = index),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (loans.isEmpty)
                EmptyState(
                  title: query.isEmpty
                      ? 'Belum ada pinjaman'
                      : 'Tidak ada hasil',
                  message: admin
                      ? 'Periksa kode atau pilih filter lain.'
                      : 'Peminjaman Anda akan muncul di sini.',
                  icon: Icons.receipt_long_outlined,
                ),
              for (final l in loans)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Surface(
                    padding: EdgeInsets.zero,
                    child: InkWell(
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/loan',
                        arguments: l.id,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    l.reference,
                                    style: const TextStyle(
                                      color: BColor.blue,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 22,
                                  color: BColor.muted,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                SizedBox(
                                  width: 84,
                                  child: GearArt(
                                    icon: l.itemIcon,
                                    color: l.itemColor,
                                    height: 77,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l.itemName,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${l.quantity} unit  ·  ${dateText(l.start)} – ${dateText(l.end, year: true)}',
                                        style: const TextStyle(
                                          color: BColor.muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                      if (admin)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 5,
                                          ),
                                          child: Text(
                                            '${l.borrowerName} · ${l.borrowerNim}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 13),
                            StatusPill(
                              l.status,
                              expired: l.pickupExpired,
                              overdue: l.overdue,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoanDetailScreen extends StatefulWidget {
  const LoanDetailScreen({super.key, required this.loanId});
  final int loanId;
  @override
  State<LoanDetailScreen> createState() => _LoanDetailScreenState();
}

class _LoanDetailScreenState extends State<LoanDetailScreen> {
  Future<Loan>? _future;
  String? _lastStatus;
  bool _busy = false;
  void _load() {
    _future = AppScope.of(context).loanDetail(widget.loanId);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    final status = state.loans
        .where((l) => l.id == widget.loanId)
        .firstOrNull
        ?.status;
    if (state.user != null && (_future == null || status != _lastStatus)) {
      _lastStatus = status;
      _load();
    }
  }

  Future<void> _action(String action, Loan loan) async {
    final labels = {
      'approve': 'Setujui pengajuan',
      'reject': 'Tolak pengajuan',
      'collect': 'Konfirmasi pengambilan',
      'return': 'Catat pengembalian',
      'cancel': 'Batalkan peminjaman',
    };
    String note = '';
    String condition = 'Baik';
    final form = GlobalKey<FormState>();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(labels[action]!),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    switch (action) {
                      'approve' =>
                        'Stok akan dipesan untuk jadwal peminjam. Pastikan data sudah sesuai.',
                      'collect' =>
                        'Cocokkan ${loan.reference} dengan bukti mahasiswa dan NIM ${loan.borrowerNim} pada KTM asli. Tekan Konfirmasi saat menyerahkan ${loan.quantity} unit ${loan.itemName} kepada ${loan.borrowerName}.',
                      'return' =>
                        'Pastikan barang dan kelengkapannya sudah diterima kembali.',
                      'reject' =>
                        'Berikan alasan agar mahasiswa mengetahui perbaikan yang diperlukan.',
                      _ =>
                        'Pengajuan ini akan dibatalkan dan stok yang dipesan akan dilepas.',
                    },
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.7,
                      color: BColor.muted,
                    ),
                  ),
                  if (action == 'return') ...[
                    const FieldLabel('Kondisi barang'),
                    DropdownButtonFormField<String>(
                      initialValue: condition,
                      items: ['Baik', 'Perlu pemeriksaan']
                          .map(
                            (s) => DropdownMenuItem(value: s, child: Text(s)),
                          )
                          .toList(),
                      onChanged: (s) => update(() => condition = s ?? 'Baik'),
                    ),
                  ],
                  if (action != 'cancel' && action != 'collect') ...[
                    FieldLabel(
                      action == 'reject'
                          ? 'Alasan penolakan'
                          : 'Catatan (opsional)',
                    ),
                    TextFormField(
                      onChanged: (v) => note = v,
                      maxLines: 3,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        hintText: 'Tulis catatan di sini...',
                      ),
                      validator: (s) =>
                          action == 'reject' && (s?.trim().length ?? 0) < 5
                          ? 'Isi alasan minimal 5 karakter.'
                          : null,
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Kembali'),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) Navigator.pop(ctx, true);
              },
              child: const Text('Konfirmasi'),
            ),
          ],
        ),
      ),
    );
    final text = note.trim();
    if (accepted != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await AppScope.of(context).loanAction(
        widget.loanId,
        action,
        note: text,
        condition: action == 'return' ? condition : '',
      );
      if (mounted) {
        setState(_load);
        toast(context, 'Status peminjaman diperbarui.');
      }
    } catch (e) {
      if (mounted) {
        setState(_load);
        toast(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sync() async {
    final state = AppScope.of(context);
    try {
      await state.refresh();
      if (mounted) setState(_load);
    } catch (e) {
      if (mounted) toast(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final admin = state.isAdmin;
    return Scaffold(
      appBar: AppBar(
        title: Text(admin ? 'Detail peminjaman' : 'Bukti peminjaman'),
        actions: [
          IconButton(
            tooltip: 'Perbarui status',
            onPressed: _busy ? null : _sync,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<Loan>(
        future: _future,
        builder: (context, snap) {
          final current = state.loans
              .where((l) => l.id == widget.loanId)
              .firstOrNull;
          final l =
              snap.hasData &&
                  (current == null || snap.data!.status == current.status)
              ? snap.data
              : current;
          if (l == null) {
            if (snap.hasError) {
              return EmptyState(
                title: 'Bukti belum bisa dibuka',
                message: snap.error.toString(),
                action: TextButton(
                  onPressed: _sync,
                  child: const Text('Coba lagi'),
                ),
              );
            }
            return const Center(child: CircularProgressIndicator());
          }
          final pickup = l.status == 'approved';
          final active = l.status == 'borrowed';
          final pending = l.status == 'pending';
          final today = jakartaToday;
          final canCollect = !today.isBefore(l.start) && !today.isAfter(l.end);
          final info = switch (l.status) {
            'approved' =>
              admin
                  ? 'Periksa kode dan KTM mahasiswa di loket. Konfirmasi saat barang diserahkan.'
                  : 'Stok sudah dipesan. Datang ke ${l.location} dan tunjukkan kode ini beserta KTM untuk mengambil barang.',
            'borrowed' =>
              admin
                  ? 'Catat pengembalian setelah memeriksa kondisi barang.'
                  : 'Pengambilan sudah dikonfirmasi TU. Kembalikan barang ke ${l.location} paling lambat ${dateText(l.end, year: true)}.',
            'returned' => 'Barang sudah diterima kembali oleh petugas TU.',
            'rejected' => l.adminNote,
            'cancelled' =>
              l.pickupExpired
                  ? 'Waktu pengambilan sudah lewat. Silakan pesan kembali.'
                  : 'Reservasi dibatalkan dan stok telah dilepas.',
            _ => 'Pengajuan lama ini menunggu persetujuan petugas.',
          };
          return RefreshIndicator(
            onRefresh: _sync,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(19, 12, 19, 32),
              children: [
                Surface(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                        color: BColor.blue,
                        child: Column(
                          children: [
                            Text(
                              pickup ? 'KODE PENGAMBILAN' : 'KODE PEMINJAMAN',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: l.reference),
                                );
                                if (context.mounted) {
                                  toast(context, 'Kode disalin.');
                                }
                              },
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      l.reference,
                                      style: const TextStyle(
                                        fontSize: 29,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Icon(
                                    Icons.copy_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: StatusPill(
                                l.status,
                                overdue: l.overdue,
                                expired: l.pickupExpired,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              info,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.6,
                                color: BColor.muted,
                              ),
                            ),
                            const SizedBox(height: 15),
                            LayoutBuilder(
                              builder: (context, box) => Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  for (var i = 0; i < box.maxWidth ~/ 10; i++)
                                    Container(
                                      width: 6,
                                      height: 1.5,
                                      color: BColor.border,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                SizedBox(
                                  width: 90,
                                  child: GearArt(
                                    icon: l.itemIcon,
                                    color: l.itemColor,
                                    height: 74,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l.itemName,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${l.quantity} unit',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: BColor.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            for (final (label, value) in [
                              ('Peminjam', l.borrowerName),
                              ('NIM', l.borrowerNim),
                              if (admin) ('Prodi', l.borrowerDepartment),
                              if (admin && l.borrowerYear != null)
                                ('Angkatan', '${l.borrowerYear}'),
                              ('Lokasi', l.location),
                              ('Tanggal ambil', dateText(l.start, year: true)),
                              ('Batas kembali', dateText(l.end, year: true)),
                              if (l.returnCondition.isNotEmpty)
                                ('Kondisi', l.returnCondition),
                            ])
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 4,
                                      child: Text(
                                        label,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: BColor.muted,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      flex: 6,
                                      child: Text(
                                        value,
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (snap.hasError)
                  Text(
                    'Pembaruan belum berhasil. Tarik untuk mencoba lagi.',
                    style: const TextStyle(color: BColor.red),
                  ),
                if (admin && pickup)
                  PrimaryButton(
                    canCollect
                        ? 'Konfirmasi pengambilan'
                        : 'Belum masuk tanggal ambil',
                    busy: _busy,
                    onPressed: canCollect ? () => _action('collect', l) : null,
                    icon: Icons.check_circle_outline_rounded,
                  ),
                if (admin && pending)
                  PrimaryButton(
                    'Setujui pengajuan lama',
                    busy: _busy,
                    onPressed: () => _action('approve', l),
                  ),
                if (admin && active)
                  PrimaryButton(
                    'Catat pengembalian',
                    busy: _busy,
                    onPressed: () => _action('return', l),
                  ),
                if (pickup || pending)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _action(admin ? 'reject' : 'cancel', l),
                    child: Text(
                      admin ? 'Tolak peminjaman' : 'Batalkan reservasi',
                      style: const TextStyle(
                        color: BColor.red,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (l.events.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Riwayat status',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                  ),
                  const SizedBox(height: 12),
                  Surface(
                    child: Column(
                      children: [
                        for (final entry in l.events.reversed)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: statusColor(entry['status'] as String),
                                  size: 19,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        statusText(entry['status'] as String),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        entry['note'] as String,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: BColor.muted,
                                          height: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${entry['actor_name']} · ${dateText(DateTime.parse(entry['created_at'] as String).toUtc().add(const Duration(hours: 7)), year: true)}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: BColor.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

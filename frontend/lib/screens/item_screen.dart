import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class ItemScreen extends StatefulWidget {
  const ItemScreen({super.key, required this.itemId});
  final int itemId;
  @override
  State<ItemScreen> createState() => _ItemState();
}

class _ItemState extends State<ItemScreen> {
  late DateTime start = jakartaToday, end = start;
  int quantity = 1;
  int? scheduledAvailable;
  bool busy = false, checking = false;
  String? error;
  String? key;
  bool get custom => start != jakartaToday || end != start;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) checkStock();
    });
  }

  Future<void> checkStock() async {
    final state = AppScope.of(context);
    setState(() {
      checking = true;
      error = null;
    });
    try {
      await state.refresh();
      if (!mounted) return;
      if (custom) {
        final data =
            await state.api.request(
                  'GET',
                  '/items/${widget.itemId}/availability',
                  query: {
                    'start_date': dateKey(start),
                    'end_date': dateKey(end),
                  },
                )
                as Json;
        scheduledAvailable = data['available'] as int;
      }
    } catch (e) {
      if (mounted) error = e.toString();
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  Future<void> pickDates(Inventory item) async {
    final day = jakartaToday;
    final dates = await showDateRangePicker(
      context: context,
      firstDate: day,
      lastDate: day.add(Duration(days: 89 + item.maxDays)),
      helpText: 'Pilih tanggal ambil dan kembali',
      saveText: 'Gunakan',
      initialDateRange: start.isBefore(day)
          ? null
          : DateTimeRange(start: start, end: end),
    );
    if (!mounted || dates == null) return;
    if (dates.duration.inDays >= item.maxDays ||
        dates.start.difference(day).inDays > 90) {
      toast(
        context,
        'Pilih maksimal ${item.maxDays} hari, mulai paling lambat 90 hari dari sekarang.',
      );
      return;
    }
    setState(() {
      start = dates.start;
      end = dates.end;
      scheduledAvailable = null;
      quantity = 1;
      key = null;
    });
    await checkStock();
  }

  Future<void> reserve() async {
    if (busy || checking) return;
    final state = AppScope.of(context);
    setState(() => busy = true);
    // Repeat the same intent safely after an interrupted response.
    final random = Random.secure();
    key ??= List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    try {
      final loan = await state.submitLoan({
        'item_id': widget.itemId,
        'quantity': quantity,
        'start_date': dateKey(start),
        'end_date': dateKey(end),
        'request_key': key,
      });
      if (mounted && state.user != null) {
        Navigator.pushReplacementNamed(context, '/loan', arguments: loan.id);
      }
    } catch (e) {
      if (!mounted) return;
      toast(context, e.toString());
      await checkStock();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final item = state.items.where((e) => e.id == widget.itemId).firstOrNull;
    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail barang')),
        body: const Center(child: Text('Barang tidak lagi tersedia.')),
      );
    }
    final available = custom ? (scheduledAvailable ?? 0) : item.available;
    final enabled =
        available >= quantity && !checking && !busy && error == null;
    final period = start == end
        ? '${dateText(start, year: true)}${custom ? '' : ' · Hari ini'}'
        : '${dateText(start)} – ${dateText(end, year: true)}';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail barang'),
        actions: [
          if (!state.isAdmin)
            IconButton(
              tooltip: item.isFavorite
                  ? 'Hapus dari favorit'
                  : 'Tambah ke favorit',
              onPressed: () async {
                try {
                  await state.favorite(item);
                } catch (e) {
                  if (context.mounted) toast(context, e.toString());
                }
              },
              icon: Icon(
                item.isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: item.isFavorite ? BColor.red : BColor.text,
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: checkStock,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          children: [
            GearArt(
              icon: item.icon,
              color: item.color,
              height: MediaQuery.sizeOf(context).width > 600 ? 232 : 185,
            ),
            const SizedBox(height: 20),
            Text(
              '${item.category}   /   ${item.code}',
              style: const TextStyle(
                color: BColor.blue,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.name,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 26,
                letterSpacing: -.7,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              item.description,
              style: const TextStyle(
                color: BColor.muted,
                height: 1.62,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            Surface(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Row(
                children: [
                  Expanded(
                    child: _count(
                      'Total milik prodi',
                      '${item.total} unit',
                      BColor.text,
                    ),
                  ),
                  Container(width: 1, height: 44, color: BColor.border),
                  Expanded(
                    child: _count(
                      'Sisa tersedia',
                      checking || error != null ? '–' : '$available unit',
                      available > 0 ? BColor.mint : BColor.red,
                    ),
                  ),
                ],
              ),
            ),
            if (item.maintenance > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${item.maintenance} unit sedang diperiksa petugas.',
                  style: const TextStyle(color: BColor.muted, fontSize: 12),
                ),
              ),
            const SizedBox(height: 14),
            if (!state.isAdmin) ...[
              Surface(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.date_range_rounded,
                        color: BColor.blue,
                      ),
                      title: Text(
                        period,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Ambil & kembali · maks. ${item.maxDays} hari',
                        style: const TextStyle(
                          fontSize: 12,
                          color: BColor.muted,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.edit_calendar_outlined,
                        size: 20,
                      ),
                      onTap: busy || checking ? null : () => pickDates(item),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(17, 5, 10, 5),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Jumlah unit',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Kurangi jumlah',
                            onPressed: busy || quantity <= 1
                                ? null
                                : () => setState(() {
                                    quantity--;
                                    key = null;
                                  }),
                            icon: const Icon(
                              Icons.remove_circle_outline_rounded,
                            ),
                          ),
                          Text(
                            '$quantity',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          IconButton(
                            tooltip: 'Tambah jumlah',
                            onPressed: busy || checking || quantity >= available
                                ? null
                                : () => setState(() {
                                    quantity++;
                                    key = null;
                                  }),
                            icon: const Icon(Icons.add_circle_rounded),
                            color: BColor.blue,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            Surface(
              color: BColor.raised,
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on_outlined, color: BColor.blue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.location,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          state.isAdmin
                              ? item.organization
                              : 'Tunjukkan kode peminjaman dan KTM kepada petugas saat mengambil barang.',
                          style: const TextStyle(
                            height: 1.55,
                            fontSize: 12,
                            color: BColor.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: BColor.red)),
            if (quantity > available && available > 0)
              const Text(
                'Kurangi jumlah unit sesuai sisa stok.',
                style: TextStyle(color: BColor.red),
              ),
          ],
        ),
      ),
      bottomNavigationBar: Material(
        color: BColor.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 15),
            child: state.isAdmin
                ? PrimaryButton(
                    'Edit inventaris',
                    icon: Icons.edit_outlined,
                    onPressed: () => Navigator.pushNamed(
                      context,
                      '/edit-item',
                      arguments: item,
                    ),
                  )
                : error != null
                ? PrimaryButton('Periksa stok lagi', onPressed: checkStock)
                : PrimaryButton(
                    available == 0 && !checking ? 'Stok habis' : 'Pinjam',
                    busy: busy || checking,
                    onPressed: enabled ? reserve : null,
                    icon: enabled ? Icons.arrow_forward_rounded : null,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _count(String label, String amount, Color color) => Column(
    children: [
      Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(color: BColor.muted, fontSize: 12),
      ),
      const SizedBox(height: 4),
      Text(
        amount,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 20,
          color: color,
        ),
      ),
    ],
  );
}

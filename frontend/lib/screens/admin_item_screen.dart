import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class AdminItemScreen extends StatefulWidget {
  const AdminItemScreen({super.key, this.item});
  final Inventory? item;
  @override
  State<AdminItemScreen> createState() => _AdminItemScreenState();
}

class _AdminItemScreenState extends State<AdminItemScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?.name),
      _code = TextEditingController(text: widget.item?.code);
  late final _organization = TextEditingController(
        text:
            widget.item?.organization ?? 'Prodi Informatika & Sistem Informasi',
      ),
      _location = TextEditingController(
        text: widget.item?.location ?? 'Loket TU Prodi',
      );
  late final _description = TextEditingController(
        text: widget.item?.description,
      ),
      _total = TextEditingController(text: '${widget.item?.total ?? 1}');
  late final _days = TextEditingController(
    text: '${widget.item?.maxDays ?? 3}',
  );
  late final _maintenance = TextEditingController(
    text: '${widget.item?.maintenance ?? 0}',
  );
  late String _category =
          const [
            'Presentasi',
            'Audio',
            'Kabel',
            'Komputasi',
            'Dokumentasi',
          ].contains(widget.item?.category)
          ? widget.item!.category
          : 'Presentasi',
      _icon = const ['chair', 'tent'].contains(widget.item?.icon)
          ? 'projector'
          : widget.item?.icon ?? 'projector',
      _color = widget.item?.color ?? 'blue';
  bool _busy = false;
  @override
  void dispose() {
    for (final c in [
      _name,
      _code,
      _organization,
      _location,
      _description,
      _total,
      _days,
      _maintenance,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _busy) return;
    setState(() => _busy = true);
    try {
      await AppScope.of(context).saveItem({
        'name': _name.text.trim(),
        'code': _code.text.trim().toUpperCase(),
        'category': _category,
        'organization': _organization.text.trim(),
        'location': _location.text.trim(),
        'description': _description.text.trim(),
        'total': int.parse(_total.text),
        'maintenance': int.parse(_maintenance.text),
        'max_days': int.parse(_days.text),
        'icon': _icon,
        'color': _color,
      }, id: widget.item?.id);
      if (mounted) {
        Navigator.pop(context);
        toast(context, 'Inventaris disimpan.');
      }
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _archive() async {
    if (!await confirm(
          context,
          'Arsipkan barang?',
          'Barang akan disembunyikan dari katalog. Riwayat peminjaman tetap tersedia.',
        ) ||
        !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      await AppScope.of(context).archiveItem(widget.item!.id);
      if (mounted) {
        Navigator.popUntil(context, (r) => r.isFirst);
        toast(context, 'Barang diarsipkan.');
      }
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.item == null ? 'Tambah inventaris' : 'Edit inventaris',
      ),
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GearArt(icon: _icon, color: _color, height: 180),
            const SizedBox(height: 15),
            const FieldLabel('Nama barang'),
            TextFormField(
              controller: _name,
              maxLength: 80,
              decoration: const InputDecoration(
                hintText: 'Contoh: Proyektor Epson',
              ),
              validator: (s) =>
                  (s?.trim().length ?? 0) < 3 ? 'Minimal 3 karakter.' : null,
            ),
            const FieldLabel('Kode inventaris'),
            TextFormField(
              controller: _code,
              maxLength: 24,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(hintText: 'Contoh: PRJ-003'),
              validator: (s) =>
                  !RegExp(
                    r'^[A-Z0-9-]{3,24}$',
                  ).hasMatch(s?.trim().toUpperCase() ?? '')
                  ? 'Gunakan 3–24 huruf, angka, atau tanda hubung.'
                  : null,
            ),
            const FieldLabel('Kategori'),
            DropdownButtonFormField<String>(
              initialValue: _category,
              items: [
                'Presentasi',
                'Audio',
                'Dokumentasi',
                'Kabel',
                'Komputasi',
              ].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (s) => setState(() => _category = s ?? 'Presentasi'),
            ),
            const FieldLabel('Prodi pemilik'),
            TextFormField(
              controller: _organization,
              maxLength: 100,
              decoration: const InputDecoration(
                hintText: 'Contoh: Prodi Sistem Informasi',
              ),
              validator: (s) =>
                  (s?.trim().length ?? 0) < 3 ? 'Isi pemilik barang.' : null,
            ),
            const FieldLabel('Lokasi pengambilan'),
            TextFormField(
              controller: _location,
              maxLength: 150,
              decoration: const InputDecoration(
                hintText: 'Contoh: Loket TU Prodi',
              ),
              validator: (s) => (s?.trim().length ?? 0) < 3
                  ? 'Isi lokasi pengambilan.'
                  : null,
            ),
            const FieldLabel('Deskripsi dan kelengkapan'),
            TextFormField(
              controller: _description,
              maxLines: 4,
              maxLength: 1500,
              validator: (s) => (s?.trim().length ?? 0) < 10
                  ? 'Deskripsi minimal 10 karakter.'
                  : null,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FieldLabel('Jumlah unit'),
                      TextFormField(
                        controller: _total,
                        keyboardType: TextInputType.number,
                        validator: (s) {
                          final n = int.tryParse(s ?? '');
                          return n == null || n < 1 || n > 500
                              ? 'Isi 1–500 unit.'
                              : null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FieldLabel('Maksimal hari'),
                      TextFormField(
                        controller: _days,
                        keyboardType: TextInputType.number,
                        validator: (s) {
                          final n = int.tryParse(s ?? '');
                          return n == null || n < 1 || n > 30
                              ? 'Isi 1–30 hari.'
                              : null;
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const FieldLabel('Unit dalam pemeriksaan'),
            TextFormField(
              controller: _maintenance,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                helperText:
                    'Kurangi setelah barang selesai diperiksa atau diperbaiki.',
                helperMaxLines: 2,
              ),
              validator: (s) {
                final n = int.tryParse(s ?? '');
                return n == null ||
                        n < 0 ||
                        n > (int.tryParse(_total.text) ?? 0)
                    ? 'Isi 0 sampai jumlah total unit.'
                    : null;
              },
            ),
            const FieldLabel('Ilustrasi barang'),
            DropdownButtonFormField<String>(
              initialValue: _icon,
              items:
                  const {
                        'projector': 'Proyektor',
                        'speaker': 'Speaker',
                        'camera': 'Kamera',
                        'mic': 'Mikrofon',
                        'tripod': 'Tripod',
                        'cable': 'Kabel',
                        'hdmi': 'Kabel HDMI',
                        'adapter': 'Adaptor',
                        'router': 'Router',
                        'pointer': 'Remote',
                        'laptop': 'Laptop',
                        'screen': 'Layar',
                      }.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Row(
                            children: [
                              Icon(gearIcon(e.key), size: 20),
                              const SizedBox(width: 12),
                              Text(e.value),
                            ],
                          ),
                        ),
                      )
                      .toList(),
              onChanged: (s) => setState(() => _icon = s ?? 'projector'),
            ),
            const FieldLabel('Warna kartu'),
            Wrap(
              spacing: 14,
              children: [
                for (final color in ['blue', 'orange', 'mint', 'purple'])
                  Semantics(
                    label: 'Warna $color',
                    selected: _color == color,
                    button: true,
                    child: InkWell(
                      onTap: () => setState(() => _color = color),
                      borderRadius: BorderRadius.circular(15),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: gearColor(color),
                          borderRadius: BorderRadius.circular(15),
                          border: _color == color
                              ? Border.all(color: BColor.blue, width: 2)
                              : null,
                        ),
                        child: _color == color
                            ? const Icon(
                                Icons.check_rounded,
                                color: BColor.blue,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              'Simpan inventaris',
              onPressed: _save,
              busy: _busy,
              icon: Icons.check_rounded,
            ),
            if (widget.item != null) ...[
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _archive,
                  child: const Text(
                    'Arsipkan barang',
                    style: TextStyle(color: BColor.red),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 28),
          ],
        ),
      ),
    ),
  );
}

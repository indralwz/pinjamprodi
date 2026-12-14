import 'dart:async';

import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'loans_screen.dart';
import 'profile_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});
  @override
  State<ShellScreen> createState() => _ShellState();
}

class _ShellState extends State<ShellScreen> with WidgetsBindingObserver {
  int tab = 0;
  Timer? timer;
  bool refreshing = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(seconds: 20), (_) => sync());
  }

  Future<void> sync() async {
    if (!mounted || refreshing) return;
    refreshing = true;
    try {
      await AppScope.of(context).refresh();
    } catch (_) {
      // Keep existing content if a background refresh is interrupted.
    } finally {
      refreshing = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) sync();
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (state.user == null) return const SizedBox();
    final admin = state.isAdmin;
    final wide = MediaQuery.sizeOf(context).width >= 940;
    final paths = [
      (
        admin ? 'Loket TU' : 'Katalog',
        admin ? Icons.confirmation_number_outlined : Icons.grid_view_rounded,
      ),
      (
        admin ? 'Inventaris' : 'Pinjaman',
        admin ? Icons.inventory_2_outlined : Icons.receipt_long_outlined,
      ),
      if (!admin) ('Favorit', Icons.favorite_border_rounded),
      ('Profil', Icons.person_outline_rounded),
    ];
    final views = [
      if (admin) const LoansScreen() else const CatalogScreen(),
      if (admin) const CatalogScreen() else const LoansScreen(),
      if (!admin) const CatalogScreen(favoritesOnly: true),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1170),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    wide ? 30 : 20,
                    wide ? 20 : 12,
                    wide ? 30 : 17,
                    wide ? 20 : 12,
                  ),
                  child: Row(
                    children: [
                      if (wide)
                        const Brand(size: 24)
                      else
                        const Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Brand(size: 24),
                          ),
                        ),
                      if (wide) ...[
                        const Spacer(),
                        for (var i = 0; i < paths.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: TextButton.icon(
                              onPressed: () => setState(() => tab = i),
                              icon: Icon(paths[i].$2, size: 19),
                              label: Text(paths[i].$1),
                              style: TextButton.styleFrom(
                                backgroundColor: i == tab
                                    ? BColor.raised
                                    : null,
                                foregroundColor: i == tab
                                    ? BColor.blue
                                    : BColor.muted,
                                textStyle: const TextStyle(
                                  fontFamily: 'PlusJakartaSans',
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 16,
                                ),
                              ),
                            ),
                          ),
                      ],
                      if (wide) const Spacer(),
                      IconButton(
                        tooltip: 'Notifikasi',
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: BColor.border),
                        ),
                        onPressed: () =>
                            Navigator.pushNamed(context, '/notifications'),
                        icon: Badge(
                          isLabelVisible: state.unread > 0,
                          backgroundColor: BColor.orange,
                          child: const Icon(
                            Icons.notifications_none_rounded,
                            color: BColor.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (!wide && admin)
                        const Text(
                          'TU',
                          style: TextStyle(
                            color: BColor.blue,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      else
                        InkWell(
                          borderRadius: BorderRadius.circular(28),
                          onTap: () => setState(() => tab = views.length - 1),
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: const Color(0xffffe9d7),
                            child: Text(
                              state.user!.name.characters.first.toUpperCase(),
                              style: const TextStyle(
                                color: Color(0xff994210),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: IndexedStack(index: tab, children: views),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: BColor.border)),
              ),
              child: NavigationBar(
                height: 72,
                elevation: 0,
                selectedIndex: tab,
                onDestinationSelected: (v) => setState(() => tab = v),
                destinations: [
                  for (final (name, icon) in paths)
                    NavigationDestination(icon: Icon(icon), label: name),
                ],
              ),
            ),
    );
  }
}

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, this.favoritesOnly = false});
  final bool favoritesOnly;
  @override
  State<CatalogScreen> createState() => _CatalogState();
}

class _CatalogState extends State<CatalogScreen> {
  final search = TextEditingController();
  String category = 'Semua';
  bool inStock = false;
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (state.user == null) return const SizedBox();
    final favorites = widget.favoritesOnly;
    final admin = state.isAdmin;
    final showHero = !favorites && !admin;
    final query = search.text.toLowerCase().trim();
    final entries = state.items.where((item) {
      if (favorites && !item.isFavorite) return false;
      if (category != 'Semua' && category != item.category) return false;
      if (inStock && item.available < 1) return false;
      return [
        item.name,
        item.category,
        item.code,
        item.description,
      ].any((v) => v.toLowerCase().contains(query));
    }).toList();
    final categories = {'Semua', ...state.items.map((i) => i.category)};
    return LayoutBuilder(
      builder: (context, bounds) {
        final wide = bounds.maxWidth >= 740;
        final gap = wide ? 20.0 : 12.0;
        final margin = wide ? 30.0 : 18.0;
        final available = bounds.maxWidth - margin * 2;
        final columns = available >= 980
            ? 5
            : available >= 770
            ? 4
            : available >= 535
            ? 3
            : available >= 260
            ? 2
            : 1;
        final width = (available - gap * (columns - 1)) / columns;
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final artHeight = (width * .69).clamp(96.0, 165.0);
        return RefreshIndicator(
          onRefresh: () async {
            try {
              await state.refresh();
            } catch (e) {
              if (context.mounted) toast(context, e.toString());
            }
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: margin),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showHero)
                        _HeroBanner(
                          name: state.user!.name.split(' ').first,
                          wide: wide,
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                favorites ? 'Favorit saya' : 'Inventaris prodi',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 24,
                                  letterSpacing: -.7,
                                ),
                              ),
                            ),
                            if (admin)
                              IconButton.filled(
                                tooltip: 'Tambah inventaris',
                                onPressed: () =>
                                    Navigator.pushNamed(context, '/edit-item'),
                                icon: const Icon(Icons.add_rounded),
                              ),
                          ],
                        ),
                      SizedBox(height: wide ? 22 : 16),
                      TextField(
                        controller: search,
                        onChanged: (_) => setState(() {}),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: BColor.muted,
                            size: 24,
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 50,
                          ),
                          hintText: 'Cari proyektor, mic, kabel olor...',
                          suffixIcon: search.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  tooltip: 'Hapus pencarian',
                                  onPressed: () => setState(search.clear),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final cat in categories)
                              Padding(
                                padding: const EdgeInsets.only(right: 9),
                                child: ChoiceChip(
                                  label: Text(cat),
                                  showCheckmark: false,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 9,
                                    horizontal: 6,
                                  ),
                                  selected: category == cat,
                                  onSelected: (_) =>
                                      setState(() => category = cat),
                                  selectedColor: BColor.blue,
                                  backgroundColor: Colors.white,
                                  shape: const StadiumBorder(),
                                  side: BorderSide(
                                    color: cat == category
                                        ? BColor.blue
                                        : BColor.border,
                                  ),
                                  labelStyle: TextStyle(
                                    color: cat == category
                                        ? Colors.white
                                        : BColor.muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              showHero
                                  ? 'Inventaris prodi'
                                  : '${entries.length} barang',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 19,
                                letterSpacing: -.55,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => setState(() => inStock = !inStock),
                            icon: Icon(
                              inStock
                                  ? Icons.check_circle_rounded
                                  : Icons.tune_rounded,
                              size: 16,
                            ),
                            label: const Text(
                              'Tersedia',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              backgroundColor: inStock ? BColor.raised : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              if (entries.isEmpty)
                SliverToBoxAdapter(
                  child: EmptyState(
                    title:
                        favorites &&
                            query.isEmpty &&
                            category == 'Semua' &&
                            !inStock
                        ? 'Belum ada favorit'
                        : 'Barang tidak ditemukan',
                    message: favorites
                        ? 'Tekan ikon hati di katalog untuk menyimpan barang.'
                        : 'Coba kata kunci lain atau ubah filter.',
                    icon: favorites
                        ? Icons.favorite_border_rounded
                        : Icons.search_off_rounded,
                    action: query.isNotEmpty || category != 'Semua' || inStock
                        ? TextButton(
                            onPressed: () => setState(() {
                              inStock = false;
                              category = 'Semua';
                              search.clear();
                            }),
                            child: const Text('Hapus filter'),
                          )
                        : null,
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(margin, 0, margin, 28),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: gap,
                      crossAxisSpacing: gap,
                      mainAxisExtent:
                          artHeight +
                          34 +
                          ((width < 168 ? 64 : 51) * scale.clamp(1, 2.8)),
                    ),
                    itemCount: entries.length,
                    itemBuilder: (_, i) => _ItemCard(entries[i], artHeight),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.name, required this.wide});
  final String name;
  final bool wide;
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(wide ? 28 : 23),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff1d47d5), Color(0xff3274fa)],
      ),
    ),
    child: Stack(
      alignment: Alignment.centerRight,
      children: [
        Positioned(
          right: wide ? -48 : -125,
          top: wide ? -108 : -59,
          child: Container(
            width: 345,
            height: 345,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(width: 32, color: const Color(0x0affffff)),
            ),
          ),
        ),
        Positioned(
          right: wide ? 58 : 0,
          top: 4,
          bottom: 4,
          child: SizedBox(
            width: wide ? 320 : 160,
            child: const GearArt(
              icon: 'projector',
              color: 'blue',
              hero: true,
              height: 210,
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            wide ? 35 : 20,
            wide ? 29 : 20,
            wide ? 340 : 135,
            wide ? 29 : 19,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xffffac56),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Halo, $name!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: wide ? 16 : 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                wide ? 'Mau pinjam apa hari ini?' : 'Mau pinjam\napa hari ini?',
                style: TextStyle(
                  fontSize: wide ? 32 : 22,
                  fontWeight: FontWeight.w800,
                  height: 1.22,
                  letterSpacing: -.6,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => Navigator.pushNamed(context, '/help'),
                borderRadius: BorderRadius.circular(24),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          'Cara meminjam',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      SizedBox(width: 5),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: Color(0xffffc375),
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ItemCard extends StatelessWidget {
  const _ItemCard(this.item, this.artHeight);
  final Inventory item;
  final double artHeight;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final available = item.available > 0;
    return Surface(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, '/item', arguments: item.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  child: GearArt(
                    icon: item.icon,
                    color: item.color,
                    height: artHeight,
                  ),
                ),
                if (!state.isAdmin)
                  Positioned(
                    right: 5,
                    top: 5,
                    child: IconButton(
                      tooltip: item.isFavorite
                          ? 'Hapus dari favorit'
                          : 'Tambah ke favorit',
                      icon: Container(
                        width: 30,
                        height: 30,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xfaffffff),
                        ),
                        child: Icon(
                          item.isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_outline_rounded,
                          size: 17,
                          color: item.isFavorite
                              ? const Color(0xffe75555)
                              : BColor.muted,
                        ),
                      ),
                      onPressed: () async {
                        try {
                          await state.favorite(item);
                        } catch (e) {
                          if (context.mounted) toast(context, e.toString());
                        }
                      },
                    ),
                  ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(13, 10, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        item.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          height: 1.35,
                          letterSpacing: -.34,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: available
                              ? const Color(0xff13aa7e)
                              : BColor.red,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            available
                                ? '${item.available} dari ${item.total} tersedia'
                                : 'Stok habis',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: available ? BColor.mint : BColor.red,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

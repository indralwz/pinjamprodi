import 'package:flutter/material.dart';

abstract final class BColor {
  static const bg = Color(0xFFF6F8FD);
  static const surface = Color(0xFFFFFFFF);
  static const raised = Color(0xFFEAF0FF);
  static const border = Color(0xFFE1E7F2);
  static const blue = Color(0xFF2456E6);
  static const royal = Color(0xFF2456E6);
  static const orange = Color(0xFFFF8837);
  static const text = Color(0xFF14213E);
  static const muted = Color(0xFF576986);
  static const mint = Color(0xFF087957);
  static const red = Color(0xFFC63946);
}

ThemeData pinjamProdiTheme() => ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  scaffoldBackgroundColor: BColor.bg,
  fontFamily: 'PlusJakartaSans',
  colorScheme: const ColorScheme.light(
    primary: BColor.blue,
    onSurfaceVariant: BColor.muted,
    outline: BColor.muted,
    secondary: BColor.orange,
    surface: BColor.surface,
    onSurface: BColor.text,
    error: BColor.red,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: BColor.bg,
    foregroundColor: BColor.text,
    elevation: 0,
    surfaceTintColor: Colors.transparent,
    centerTitle: false,
    titleTextStyle: TextStyle(
      fontFamily: 'PlusJakartaSans',
      color: BColor.text,
      fontSize: 18,
      fontWeight: FontWeight.w800,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: BColor.surface,
    hintStyle: const TextStyle(color: BColor.muted, fontSize: 13),
    labelStyle: const TextStyle(color: BColor.muted),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: BColor.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: BColor.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: BColor.blue, width: 1.5),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: BColor.royal,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontWeight: FontWeight.w800,
        fontSize: 14,
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: BColor.text,
      minimumSize: const Size(0, 50),
      side: const BorderSide(color: BColor.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: BColor.surface,
    indicatorColor: BColor.raised,
    labelTextStyle: WidgetStateProperty.resolveWith(
      (s) => TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontWeight: FontWeight.w700,
        fontSize: 11,
        color: s.contains(WidgetState.selected) ? BColor.blue : BColor.muted,
      ),
    ),
    iconTheme: WidgetStateProperty.resolveWith(
      (s) => IconThemeData(
        color: s.contains(WidgetState.selected) ? BColor.blue : BColor.muted,
      ),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    backgroundColor: BColor.text,
    contentTextStyle: const TextStyle(
      color: Colors.white,
      fontFamily: 'PlusJakartaSans',
    ),
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
  dividerTheme: const DividerThemeData(color: BColor.border, thickness: 1),
);

String dateText(DateTime value, {bool year = false}) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${value.day} ${months[value.month - 1]}${year ? ' ${value.year}' : ''}';
}

String dateKey(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

DateTime get jakartaToday {
  final now = DateTime.now().toUtc().add(const Duration(hours: 7));
  return DateTime(now.year, now.month, now.day);
}

String statusText(String status) => switch (status) {
  'pending' => 'Menunggu',
  'approved' => 'Menunggu konfirmasi TU',
  'borrowed' => 'Dipinjam',
  'returned' => 'Selesai',
  'rejected' => 'Ditolak',
  'cancelled' => 'Dibatalkan',
  _ => status,
};

Color statusColor(String status) => switch (status) {
  'pending' => const Color(0xFFA54E08),
  'approved' => const Color(0xFFA54E08),
  'borrowed' => BColor.blue,
  'returned' => BColor.mint,
  'rejected' => BColor.red,
  _ => BColor.muted,
};

IconData gearIcon(String key) => switch (key) {
  'speaker' => Icons.speaker_rounded,
  'camera' => Icons.photo_camera_rounded,
  'mic' => Icons.mic_rounded,
  'tripod' => Icons.camera_alt_outlined,
  'cable' => Icons.cable_rounded,
  'hdmi' => Icons.cable_rounded,
  'adapter' => Icons.usb_rounded,
  'pointer' => Icons.settings_remote_rounded,
  'router' => Icons.router_rounded,
  'laptop' => Icons.laptop_mac_rounded,
  'screen' => Icons.screenshot_monitor_rounded,
  _ => Icons.video_camera_back_rounded,
};

Color gearColor(String key) => switch (key) {
  'orange' => const Color(0xFFFFF0DE),
  'mint' => const Color(0xFFE0F6F1),
  'purple' => const Color(0xFFF0ECFF),
  _ => const Color(0xFFE3EEFF),
};

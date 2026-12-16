import 'package:flutter/material.dart';
import '../core/theme.dart';

const gearPhotos = {
  'projector', 'cable', 'camera', 'mic', 'laptop', 'speaker',
  'adapter', 'tripod', 'hdmi', 'router', 'pointer', 'screen',
};

class GearArt extends StatelessWidget {
  const GearArt({
    super.key,
    required this.icon,
    required this.color,
    this.height = 160,
    this.hero = false,
  });

  final String icon, color;
  final double height;
  final bool hero;

  Widget _fallback() =>
      Center(child: Icon(gearIcon(icon), size: 32, color: BColor.muted));

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    height: height,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: hero ? Colors.white : gearColor(color),
      borderRadius: BorderRadius.circular(18),
    ),
    padding: const EdgeInsets.all(8),
    child: gearPhotos.contains(icon)
        ? Image.asset(
            'assets/inventory/$icon.webp',
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => _fallback(),
          )
        : _fallback(),
  );
}

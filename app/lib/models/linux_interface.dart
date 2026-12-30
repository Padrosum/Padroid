import 'package:flutter/material.dart';

/// Kurulabilecek Linux arayüzleri. [id] Kotlin tarafıyla ortaktır.
enum LinuxInterface {
  xfce(
    id: 'xfce4',
    title: 'Masaüstü',
    subtitle: 'Xfce · bilgisayar gibi, klavye ve monitöre uygun',
    icon: Icons.desktop_windows_rounded,
    minFreeGB: 2,
  ),
  lomiri(
    id: 'lomiri',
    title: 'Ubuntu Phone',
    subtitle: 'Lomiri · dokunmatik telefon arayüzü, deneysel',
    icon: Icons.smartphone_rounded,
    minFreeGB: 4,
  );

  const LinuxInterface({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.minFreeGB,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final int minFreeGB;

  static LinuxInterface fromId(String? id) =>
      values.firstWhere((i) => i.id == id, orElse: () => xfce);
}

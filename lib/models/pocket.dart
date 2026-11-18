import 'package:flutter/material.dart';

/// Kantong/tabungan tempat menyimpan sebagian Sisa Saldo.
///
/// Saldo pocket disimpan terpisah dari saldo bulanan. Memindahkan dana ke
/// pocket tidak mengubah catatan pemasukan/pengeluaran; pada lapisan shell
/// selisihnya dicatat sebagai koreksi agar Sisa Saldo langsung berkurang.
class Pocket {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final double balance;

  const Pocket({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.balance = 0,
  });

  Pocket copyWith({String? name, double? balance}) => Pocket(
    id: id,
    name: name ?? this.name,
    icon: icon,
    color: color,
    balance: balance ?? this.balance,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'iconCode': icon.codePoint,
    'color': color.toARGB32(),
    'balance': balance,
  };

  factory Pocket.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['name'] ?? 'pocket').toString();
    final rawColor = json['color'];
    IconData icon = Icons.savings_rounded;
    for (final preset in defaultPockets) {
      if (preset.id == id) {
        icon = preset.icon;
        break;
      }
    }
    return Pocket(
      id: id,
      name: (json['name'] ?? 'Tabungan').toString(),
      icon: icon,
      color: rawColor is int ? Color(rawColor) : AppPocketColors.teal,
      balance: (json['balance'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Warna aksen default untuk kartu tabungan.
class AppPocketColors {
  static const teal = Color(0xFF00A8E8);
  static const blue = Color(0xFF0060AF);
  static const violet = Color(0xFF7A5AF8);
  static const green = Color(0xFF12A594);
  static const amber = Color(0xFFE9A23B);
  static const pink = Color(0xFFD9568A);

  static const List<Color> palette = [
    teal,
    blue,
    violet,
    green,
    amber,
    pink,
  ];
}

/// Dua pocket bawaan. Bisa diubah/ditambah pengguna lewat sheet.
const List<Pocket> defaultPockets = [
  Pocket(
    id: 'dana_darurat',
    name: 'Dana Darurat',
    icon: Icons.shield_rounded,
    color: AppPocketColors.teal,
  ),
  Pocket(
    id: 'tabungan_utama',
    name: 'Tabungan Utama',
    icon: Icons.savings_rounded,
    color: AppPocketColors.blue,
  ),
];

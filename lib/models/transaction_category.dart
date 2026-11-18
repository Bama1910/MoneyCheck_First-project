import 'package:flutter/material.dart';

class TransactionCategory {
  final String name;
  final IconData icon;
  final Color color;

  const TransactionCategory(this.name, this.icon, this.color);
}

const List<TransactionCategory> incomeCategories = [
  TransactionCategory('Gaji', Icons.account_balance_wallet_rounded, Color(0xFF2D9C6B)),
  TransactionCategory('Bonus', Icons.card_giftcard_rounded, Color(0xFF3B82C4)),
  TransactionCategory('Investasi', Icons.trending_up_rounded, Color(0xFF7A5AF8)),
  TransactionCategory('Lainnya', Icons.category_rounded, Color(0xFF6B7A72)),
];

/// Kelompok pengeluaran utama yang dipakai di form & statistik.
const List<TransactionCategory> expenseCategories = [
  TransactionCategory('Makan', Icons.restaurant_rounded, Color(0xFFE07A3F)),
  TransactionCategory('Gaya Hidup', Icons.shopping_bag_rounded, Color(0xFFD9568A)),
  TransactionCategory('Hiburan', Icons.movie_rounded, Color(0xFF7A5AF8)),
  TransactionCategory('Transportasi', Icons.directions_bus_rounded, Color(0xFF3B82C4)),
  TransactionCategory('Kebutuhan', Icons.home_rounded, Color(0xFF2D9C6B)),
  TransactionCategory('Lainnya', Icons.category_rounded, Color(0xFF6B7A72)),
];

/// Kategori lama tetap dikenali agar transaksi yang sudah tersimpan tidak
/// kehilangan ikon/warna saat dipetakan ke kelompok baru.
const List<TransactionCategory> _legacyExpenseCategories = [
  TransactionCategory('Makan & Minum', Icons.restaurant_rounded, Color(0xFFE07A3F)),
  TransactionCategory('Belanja', Icons.shopping_bag_rounded, Color(0xFFD9568A)),
  TransactionCategory('Tagihan', Icons.receipt_long_rounded, Color(0xFF2D9C6B)),
  TransactionCategory('Kesehatan', Icons.favorite_rounded, Color(0xFF2D9C6B)),
  TransactionCategory('Pendidikan', Icons.school_rounded, Color(0xFF2D9C6B)),
];

TransactionCategory categoryByName(String name) {
  return [...incomeCategories, ...expenseCategories, ..._legacyExpenseCategories]
      .firstWhere(
    (category) => category.name == name,
    orElse: () => expenseCategories.last,
  );
}

/// Mengubah kategori (termasuk nama lama) menjadi salah satu kelompok
/// pengeluaran utama: Makan, Gaya Hidup, Hiburan, Transportasi, Kebutuhan,
/// atau Lainnya.
String expenseGroupOf(String category) {
  switch (category) {
    case 'Makan':
    case 'Makan & Minum':
      return 'Makan';
    case 'Gaya Hidup':
    case 'Belanja':
      return 'Gaya Hidup';
    case 'Hiburan':
      return 'Hiburan';
    case 'Transportasi':
      return 'Transportasi';
    case 'Kebutuhan':
    case 'Tagihan':
    case 'Kesehatan':
    case 'Pendidikan':
      return 'Kebutuhan';
    default:
      return 'Lainnya';
  }
}

bool isExpenseGroup(String name) =>
    expenseCategories.any((category) => category.name == name);

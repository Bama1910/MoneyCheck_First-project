import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../l10n/translated_text.dart';
import '../models/transaction_receipt.dart';
import '../theme/app_theme.dart';
import 'receipt_sheet.dart';

/// Menampilkan toast ringkas di bagian bawah layar setelah transaksi berhasil.
///
/// Isinya menyesuaikan kategori atau tabungan yang terlibat, misalnya
/// "Pengeluaran Dicatat • Rp 150.000 untuk kategori Makan" atau
/// "Pindah ke Tabungan • Rp 250.000 ke Dana Darurat". Toast hilang sendiri
/// setelah 4 detik; tombol "Lihat Detail" membuka struk lengkap.
void showTransactionToast(BuildContext context, TransactionReceipt receipt) {
  final messenger = ScaffoldMessenger.of(context);
  final accent = receipt.accentColor ?? AppColors.primary;
  final icon = receipt.icon ?? Icons.receipt_long_rounded;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      key: const Key('transaction_toast'),
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.white,
      elevation: 10,
      duration: const Duration(seconds: 4),
      // SnackBar dengan action otomatis "persist" di Flutter, jadi matikan
      // agar notifikasi tetap hilang sendiri setelah 4 detik.
      persist: false,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      content: Row(
        children: [
          _ToastIcon(icon: icon, accent: accent),
          const SizedBox(width: 10),
          Expanded(child: _ToastText(receipt: receipt, accent: accent)),
        ],
      ),
      action: SnackBarAction(
        key: const Key('transaction_toast_detail'),
        label: t('Lihat Detail'),
        textColor: AppColors.primary,
        onPressed: () {
          messenger.hideCurrentSnackBar();
          showReceiptSheet(context, receipt);
        },
      ),
    ),
  );
}

/// Ikon kategori/tabungan dengan lencana centang kecil sebagai tanda berhasil.
class _ToastIcon extends StatelessWidget {
  final IconData icon;
  final Color accent;

  const _ToastIcon({required this.icon, required this.accent});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: AppColors.income,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToastText extends StatelessWidget {
  final TransactionReceipt receipt;
  final Color accent;

  const _ToastText({required this.receipt, required this.accent});

  String? get _relation {
    switch (receipt.targetKind) {
      case ReceiptTargetKind.expenseCategory:
        return 'untuk kategori';
      case ReceiptTargetKind.incomeCategory:
        return 'dari kategori';
      case ReceiptTargetKind.toPocket:
        return 'ke';
      case ReceiptTargetKind.fromPocket:
        return 'dari';
      case null:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = receipt.target;
    final relation = _relation;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TText(
          receipt.type,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: receipt.formattedAmount,
                style: TextStyle(fontWeight: FontWeight.w700, color: accent),
              ),
              if (target != null && relation != null) ...[
                TextSpan(
                  text: ' ${t(relation)} ',
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                TextSpan(
                  text: t(target),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ],
          ),
          key: const Key('transaction_toast_message'),
          style: const TextStyle(fontSize: 13.5),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

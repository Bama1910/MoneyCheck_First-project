import 'package:flutter/material.dart';
import '../l10n/translated_text.dart';

import '../models/transaction_receipt.dart';
import '../theme/app_theme.dart';
import 'receipt_sheet.dart';

/// Menampilkan toast ringkas setelah transaksi berhasil.
///
/// Toast dibiarkan selama 8 detik sebelum hilang sendiri, sehingga pengguna
/// masih sempat membaca ringkasan atau menekan "Lihat Detail" yang membuka
/// struk lengkap dengan referensi, waktu, dan sumber dana.
void showTransactionToast(BuildContext context, TransactionReceipt receipt) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      key: const Key('transaction_toast'),
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.white,
      elevation: 10,
      duration: const Duration(seconds: 8),
      // SnackBar dengan action otomatis "persist" di Flutter, jadi matikan
      // agar notifikasi tetap hilang sendiri setelah 8 detik.
      persist: false,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      content: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.income.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: AppColors.income,
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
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
                TText(
                  receipt.formattedAmount,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.income,
                  ),
                ),
                const SizedBox(height: 1),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: TText(
                        receipt.reference,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    TText(
                      ' • ',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    TText(
                      'Berhasil',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.income,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      action: SnackBarAction(
        label: 'Lihat Detail',
        textColor: AppColors.primary,
        onPressed: () {
          messenger.hideCurrentSnackBar();
          showReceiptSheet(context, receipt);
        },
      ),
    ),
  );
}

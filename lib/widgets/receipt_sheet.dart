import 'package:flutter/material.dart';
import '../l10n/translated_text.dart';

import '../models/transaction_receipt.dart';
import '../theme/app_theme.dart';

Future<void> showReceiptSheet(
  BuildContext context,
  TransactionReceipt receipt,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ReceiptSheet(receipt: receipt),
  );
}

class ReceiptSheet extends StatelessWidget {
  final TransactionReceipt receipt;

  const ReceiptSheet({super.key, required this.receipt});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            key: const Key('receipt_sheet'),
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        color: AppColors.textSecondary,
                        tooltip: 'Tutup',
                      ),
                    ),
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.income.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: AppColors.income,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TText(
                      'Berhasil Dicatat',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TText(
                      receipt.type,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: TText(
                        receipt.formattedAmount,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.bg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          _ReceiptRow(
                            label: 'Jenis',
                            value: receipt.type,
                          ),
                          const _ReceiptDivider(),
                          _ReceiptRow(
                            label: 'Tanggal & Waktu',
                            value: receipt.formattedDateTime,
                          ),
                          const _ReceiptDivider(),
                          _ReceiptRow(
                            label: 'ID Referensi',
                            value: receipt.reference,
                          ),
                          const _ReceiptDivider(),
                          _ReceiptRow(
                            label: 'Dari',
                            value: receipt.source,
                          ),
                          const _ReceiptDivider(),
                          _ReceiptRow(
                            label: 'Untuk',
                            value: receipt.destination,
                          ),
                          if (receipt.note != null &&
                              receipt.note!.trim().isNotEmpty) ...[
                            const _ReceiptDivider(),
                            _ReceiptRow(
                              label: 'Catatan',
                              value: receipt.note!,
                            ),
                          ],
                          const _ReceiptDivider(),
                          const _ReceiptRow(
                            label: 'Status',
                            value: 'Berhasil',
                            valueColor: AppColors.income,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('receipt_close_button'),
                        onPressed: () => Navigator.of(context).pop(),
                        child: TText('Selesai'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: TText(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TText(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptDivider extends StatelessWidget {
  const _ReceiptDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, color: AppColors.border);
  }
}

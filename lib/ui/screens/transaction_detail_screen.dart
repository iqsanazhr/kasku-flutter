import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_config.dart';
import '../../data/repository/kasku_repository.dart';
import '../../domain/models/transaction_models.dart';
import '../components/top_notif.dart';

class TransactionDetailScreen extends StatelessWidget {
  final int transactionId;

  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
  });

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<KasKuRepository>();
    context.watch<CurrencyConfig>();
    final tx = repo.transactions.where((t) => t.id == transactionId).firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.ceramicBackground,
      appBar: AppBar(
        title: const Text(
          'Detail Transaksi',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.monzoTextPrimary,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.monzoTextPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: tx == null
          ? const Center(
              child: Text(
                'Transaksi tidak ditemukan',
                style: TextStyle(color: AppColors.monzoTextSecondary),
              ),
            )
          : _DetailBody(tx: tx, repo: repo),
    );
  }
}

class _DetailBody extends StatelessWidget {
  final TransactionModel tx;
  final KasKuRepository repo;

  const _DetailBody({required this.tx, required this.repo});

  @override
  Widget build(BuildContext context) {
    final isExpense = tx.type == TransactionType.expense;
    final amountColor = isExpense ? AppColors.monzoCoral : AppColors.monzoIncomeGreen;
    final prefix = isExpense ? '- ' : '+ ';
    final dateStr = DateFormat('EEEE, dd MMMM yyyy - HH:mm', 'id_ID')
        .format(DateTime.fromMillisecondsSinceEpoch(tx.date));

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.monzoSurface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.monzoBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  tx.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: AppColors.monzoTextPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$prefix${formatRupiah(tx.amount)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 30,
                    color: amountColor,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: isExpense
                        ? AppColors.monzoCoralPillLight
                        : AppColors.monzoIncomeContainer,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    isExpense ? 'Pengeluaran' : 'Pemasukan',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: amountColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.monzoSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.monzoBorder),
            ),
            child: Column(
              children: [
                _DetailRow(
                  icon: Icons.category_rounded,
                  label: 'Kategori',
                  value: tx.categoryName,
                ),
                const Divider(height: 24, color: AppColors.monzoBorder),
                _DetailRow(
                  icon: Icons.wallet_rounded,
                  label: 'Dompet / Rekening',
                  value: tx.accountName,
                ),
                const Divider(height: 24, color: AppColors.monzoBorder),
                _DetailRow(
                  icon: Icons.calendar_today_rounded,
                  label: 'Tanggal & Waktu',
                  value: dateStr,
                ),
                if (tx.note.isNotEmpty) ...[
                  const Divider(height: 24, color: AppColors.monzoBorder),
                  _DetailRow(
                    icon: Icons.notes_rounded,
                    label: 'Catatan',
                    value: tx.note,
                  ),
                ],
              ],
            ),
          ),
          if (tx.rawReceiptItems.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.monzoSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.monzoBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Rincian Item Struk',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.monzoTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...tx.rawReceiptItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${item.quantity}x ${item.name}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.monzoTextPrimary,
                              ),
                            ),
                          ),
                          Text(
                            formatRupiah(item.price),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: AppColors.monzoTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Hapus Transaksi?'),
                    content: Text(
                      'Transaksi "${tx.title}" akan dihapus dan saldo dompet dikembalikan.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Batal'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text(
                          'Hapus',
                          style: TextStyle(color: AppColors.monzoCoral, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await repo.deleteTransaction(tx);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    TopNotif.showSuccess('Transaksi Dihapus', '"${tx.title}" berhasil dihapus.');
                  }
                }
              },
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.monzoCoral),
              label: const Text(
                'Hapus Transaksi',
                style: TextStyle(color: AppColors.monzoCoral, fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.monzoCoral),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.monzoTealLight,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: AppColors.monzoTeal, size: 19),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.monzoTextSecondary,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.monzoTextPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

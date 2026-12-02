import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_config.dart';
import '../../data/repository/kasku_repository.dart';
import '../../domain/models/transaction_models.dart';
import '../components/apple_components.dart';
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.ceramicBackground,
        body: Stack(
          children: [
            const CopilotAtmosphericBackdrop(height: 220),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        PressableScale(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Detail Transaksi',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: tx == null
                        ? const Center(
                            child: Text(
                              'Transaksi tidak ditemukan',
                              style: TextStyle(color: AppColors.monzoTextSecondary),
                            ),
                          )
                        : _DetailBody(tx: tx, repo: repo),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
    final amountColor = isExpense ? AppColors.monzoExpenseRed : AppColors.monzoIncomeGreen;
    final prefix = isExpense ? '- ' : '+ ';
    final dateStr = DateFormat('EEEE, dd MMMM yyyy • HH:mm', 'id_ID')
        .format(DateTime.fromMillisecondsSinceEpoch(tx.date));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
      child: Column(
        children: [
          AppleCard(
            cornerRadius: 26,
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  tx.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 19,
                    color: AppColors.monzoTextPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$prefix${formatRupiah(tx.amount)}',
                  style: AppTheme.monoAmount(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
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
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: amountColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppleCard(
            cornerRadius: 24,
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
            AppleCard(
              cornerRadius: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Rincian Item Struk',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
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
                            style: AppTheme.monoAmount(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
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
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: CopilotSoftButton(
              label: 'HAPUS TRANSAKSI',
              icon: Icons.delete_outline_rounded,
              customColor: AppColors.monzoExpenseRed,
              onTap: () async {
                final confirmed = await showModalBottomSheet<bool>(
                  context: context,
                  backgroundColor: AppColors.monzoSurface,
                  shape: const ContinuousRectangleBorder(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(64)),
                  ),
                  builder: (ctx) => Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 38,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: AppColors.monzoBorder,
                            borderRadius: BorderRadius.circular(100),
                          ),
                        ),
                        const Text(
                          'Hapus Transaksi?',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.monzoTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Transaksi "${tx.title}" akan dihapus dan saldo dompet dikembalikan.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.monzoTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: CopilotSoftButton(
                                label: 'BATAL',
                                isPrimary: false,
                                onTap: () => Navigator.of(ctx).pop(false),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: CopilotSoftButton(
                                label: 'HAPUS',
                                customColor: AppColors.monzoExpenseRed,
                                onTap: () => Navigator.of(ctx).pop(true),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
                if (confirmed == true) {
                  await repo.deleteTransaction(tx);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    TopNotif.showSuccess(
                      'Transaksi Dihapus',
                      '"${tx.title}" berhasil dihapus.',
                    );
                  }
                }
              },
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
          decoration: ShapeDecoration(
            color: AppColors.copilotBlueSoft,
            shape: AppColors.squircle(12),
          ),
          child: Icon(icon, color: AppColors.copilotBlue, size: 18),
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
                  color: AppColors.monzoTextTertiary,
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

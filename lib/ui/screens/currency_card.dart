import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_config.dart';
import '../../providers/currency_provider.dart';

class CurrencyExchangeCard extends StatelessWidget {
  const CurrencyExchangeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CurrencyProvider>();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.monzoSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.monzoBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.monzoTeal.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.currency_exchange_rounded,
                      color: AppColors.monzoTeal,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kurs Mata Uang (Live)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.monzoTextPrimary,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'REST API: open.er-api.com (USD Base)',
                        style: TextStyle(
                          color: AppColors.monzoTextSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              IconButton(
                onPressed: () => provider.fetchRates('USD'),
                icon: const Icon(Icons.refresh_rounded, color: AppColors.monzoTeal, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (provider.status == UiStatus.loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.monzoTeal,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Memuat kurs mata uang...',
                    style: TextStyle(color: AppColors.monzoTextSecondary, fontSize: 12.5),
                  ),
                ],
              ),
            )
          else if (provider.status == UiStatus.error)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.monzoCoralPillLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_rounded, color: AppColors.monzoCoral, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      provider.errorMessage ?? 'Gagal memuat kurs',
                      style: const TextStyle(color: AppColors.monzoCoral, fontSize: 12),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Builder(
              builder: (_) {
                final rates = provider.response?.rates ?? CurrencyConfig.instance.exchangeRatesFromUsd;
                final idr = rates['IDR'] ?? 16250.0;
                final sgd = rates['SGD'] ?? 1.34;
                final eur = rates['EUR'] ?? 0.92;
                final myr = rates['MYR'] ?? 4.45;
                final jpy = rates['JPY'] ?? 152.0;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _RateChip(label: '1 USD → IDR', value: 'Rp ${formatRupiah(idr, withPrefix: false, currencyCode: 'IDR', alreadyConverted: true)}'),
                    _RateChip(label: '1 USD → SGD', value: 'S\$ ${sgd.toStringAsFixed(2)}'),
                    _RateChip(label: '1 USD → EUR', value: '€ ${eur.toStringAsFixed(2)}'),
                    _RateChip(label: '1 USD → MYR', value: 'RM ${myr.toStringAsFixed(2)}'),
                    _RateChip(label: '1 USD → JPY', value: '¥ ${jpy.toStringAsFixed(0)}'),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _RateChip extends StatelessWidget {
  final String label;
  final String value;

  const _RateChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.monzoBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.monzoBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.monzoTextSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.monzoTextPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

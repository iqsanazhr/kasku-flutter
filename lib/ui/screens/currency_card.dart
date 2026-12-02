import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_config.dart';
import '../../providers/currency_provider.dart';
import '../components/apple_components.dart';

class CurrencyExchangeCard extends StatelessWidget {
  const CurrencyExchangeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CurrencyProvider>();

    return AppleCard(
      cornerRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: ShapeDecoration(
                      color: AppColors.copilotBlueSoft,
                      shape: AppColors.squircle(12),
                    ),
                    child: const Icon(
                      Icons.currency_exchange_rounded,
                      color: AppColors.copilotBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kurs Mata Uang Live',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.monzoTextPrimary,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'open.er-api.com • Basis USD',
                        style: TextStyle(
                          color: AppColors.monzoTextTertiary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              PressableScale(
                onTap: () => provider.fetchRates('USD'),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: AppColors.monzoElevated,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.refresh_rounded,
                    color: AppColors.copilotBlue,
                    size: 18,
                  ),
                ),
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
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.copilotBlue,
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
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_rounded,
                      color: AppColors.monzoExpenseRed, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      provider.errorMessage ?? 'Gagal memuat kurs',
                      style: const TextStyle(
                          color: AppColors.monzoExpenseRed, fontSize: 12),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Builder(
              builder: (_) {
                final rates = provider.response?.rates ??
                    CurrencyConfig.instance.exchangeRatesFromUsd;
                final idr = rates['IDR'] ?? 16250.0;
                final sgd = rates['SGD'] ?? 1.34;
                final eur = rates['EUR'] ?? 0.92;
                final myr = rates['MYR'] ?? 4.45;
                final jpy = rates['JPY'] ?? 152.0;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _RateChip(
                      label: '1 USD → IDR',
                      value:
                          'Rp ${formatRupiah(idr, withPrefix: false, currencyCode: 'IDR', alreadyConverted: true)}',
                    ),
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
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.monzoElevated,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.monzoTextTertiary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTheme.monoAmount(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.monzoTextPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

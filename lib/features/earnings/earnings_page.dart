import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/currency/currency_controller.dart';
import '../../core/currency/currency_service.dart';
import '../../core/theme/app_theme.dart';
import '../session/session_controller.dart';
import 'earnings_controller.dart';

class EarningsPage extends StatelessWidget {
  const EarningsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pendapatan')),
      body: const _EarningsBody(),
    );
  }
}

class _EarningsBody extends StatelessWidget {
  const _EarningsBody();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final earningsCtrl = Get.find<EarningsController>();
    final currencyCtrl = Get.find<CurrencyController>();

    return Obx(() {
      final rows = earningsCtrl.rows;
      final table = currencyCtrl.rates.value;
      final ratesLoading = currencyCtrl.isLoading.value && table == null;

      if (rows.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.payments_outlined,
                  size: 56,
                  color: AppColors.navInactive,
                ),
                const SizedBox(height: AppSpacing.s12),
                Text(
                  'Belum ada sesi kerja yang selesai.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        );
      }

      Widget totalCard() {
        Widget content;
        if (ratesLoading) {
          content = Text(
            'Menghitung total\u2026',
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
          );
        } else if (table == null) {
          content = Text(
            'Total IDR tidak tersedia (kurs gagal dimuat).',
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
          );
        } else {
          var total = 0.0;
          for (final r in rows) {
            total += table.convert(r.net, r.currency, Currencies.idr);
          }
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total pendapatan bersih',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(
                formatMoney(total, Currencies.idr),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (table.isFallback)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s4),
                  child: Text(
                    'Kurs perkiraan (offline).',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ),
            ],
          );
        }
        return Container(
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.navy, AppColors.blue],
            ),
            borderRadius: BorderRadius.circular(AppRadius.r24),
            boxShadow: AppShadows.medium,
          ),
          child: content,
        );
      }

      Widget line(
        String label,
        String value, {
        Color? color,
        bool bold = false,
      }) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
            Text(
              value,
              style:
                  (bold
                          ? theme.textTheme.titleSmall
                          : theme.textTheme.bodyMedium)
                      ?.copyWith(color: color),
            ),
          ],
        ),
      );

      return ListView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: [
          totalCard(),
          const SizedBox(height: AppSpacing.s16),
          for (final r in rows)
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.s12),
              padding: const EdgeInsets.all(AppSpacing.s16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.r24),
                boxShadow: AppShadows.soft,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.blue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppRadius.r12),
                        ),
                        child: const Icon(
                          Icons.business_center_outlined,
                          color: AppColors.blue,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.clientName,
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              '${r.sessionCount} sesi \u00B7 ${formatHms(Duration(seconds: r.totalSeconds))}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: AppSpacing.s24),
                  line(
                    'Terlambat total',
                    '${r.lateMinutes} menit',
                    color: r.lateMinutes > 0 ? AppColors.error : null,
                  ),
                  line('Kotor', formatMoney(r.gross, r.currency)),
                  line(
                    'Denda',
                    '- ${formatMoney(r.penalty, r.currency)}',
                    color: r.penalty > 0 ? AppColors.error : null,
                  ),
                  line('Bersih', formatMoney(r.net, r.currency), bold: true),
                  if (table != null && r.currency != Currencies.idr)
                    line(
                      'Setara IDR',
                      '\u2248 ${formatMoney(table.convert(r.net, r.currency, Currencies.idr), Currencies.idr)}',
                    ),
                ],
              ),
            ),
        ],
      );
    });
  }
}

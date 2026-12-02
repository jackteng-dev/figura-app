import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/locale_settings.dart';
import '../core/reference_currency.dart';
import '../l10n/ui.dart';
import 'common.dart';

class DisplaySettings extends ConsumerWidget {
  const DisplaySettings({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(localeSettingsProvider);
    final rates = ref.watch(referenceRatesProvider).asData?.value;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            key: ValueKey('language-${settings.language}'),
            initialValue: settings.language,
            decoration: InputDecoration(labelText: ui(context, '語言')),
            items: [
              DropdownMenuItem(value: 'system', child: UiText('系統預設')),
              const DropdownMenuItem(value: 'zh-Hant', child: Text('繁體中文')),
              const DropdownMenuItem(value: 'en', child: Text('English')),
              const DropdownMenuItem(value: 'ja', child: Text('日本語')),
            ],
            onChanged: (value) async {
              if (value == null) return;
              try {
                await settings.setLanguage(value);
              } catch (e) {
                if (context.mounted) message(context, e);
              }
            },
          ),
          if (rates != null && rates.rates.isNotEmpty)
            DropdownButtonFormField<String>(
              key: ValueKey('currency-${settings.currency}'),
              initialValue: rates.rates.containsKey(settings.currency)
                  ? settings.currency
                  : 'TWD',
              decoration: InputDecoration(labelText: ui(context, '參考幣別')),
              items: [
                for (final value in ['TWD', 'USD', 'JPY'])
                  if (value == 'TWD' || rates.rates.containsKey(value))
                    DropdownMenuItem(value: value, child: Text(value)),
              ],
              onChanged: (value) async {
                if (value == null) return;
                try {
                  await settings.setCurrency(value);
                } catch (e) {
                  if (context.mounted) message(context, e);
                }
              },
            ),
        ],
      ),
    );
  }
}

class ReferenceAmount extends ConsumerWidget {
  final num? twdAmount;
  const ReferenceAmount(this.twdAmount, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(localeSettingsProvider).currency;
    if (currency == 'TWD') return const SizedBox.shrink();
    final rate = ref
        .watch(referenceRatesProvider)
        .asData
        ?.value
        .rates[currency];
    if (rate == null ||
        twdAmount == null ||
        twdAmount != twdAmount!.truncate()) {
      return const SizedBox.shrink();
    }
    final amount = referencePrice(twdAmount!.toInt(), rate.rate, currency);
    final language = Localizations.localeOf(context).languageCode;
    return Text(
      language == 'en'
          ? amount.replaceFirst('約 ', 'Approx. ')
          : language == 'ja'
          ? amount.replaceFirst('約 ', '約')
          : amount,
    );
  }
}

class ReferenceNotice extends ConsumerWidget {
  const ReferenceNotice({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(localeSettingsProvider).currency;
    if (currency == 'TWD') return const SizedBox.shrink();
    final rates = ref.watch(referenceRatesProvider).asData?.value;
    final rate = rates?.rates[currency];
    if (rate == null) return const SizedBox.shrink();
    // API notice remains verbatim; only the contractual time token is filled.
    return Text(rates!.notice.replaceAll('{生效時間}', rate.effectiveAt));
  }
}

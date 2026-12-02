import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Exact decimal division; no binary floating point participates in conversion.
/// Returns a display value only. Never use this value in a transaction payload.
String referencePrice(int twdInt, String rateString, String currency) {
  final decimals = switch (currency) {
    'USD' => 2,
    'JPY' => 0,
    _ => throw ArgumentError.value(currency),
  };
  final match = RegExp(r'^(\d{1,10})(?:\.(\d{1,8}))?(?:[eE]([+-]?\d{1,2}))?$')
      .firstMatch(rateString);
  if (match == null) throw ArgumentError.value(rateString);
  final fraction = match.group(2) ?? '';
  var divisor = BigInt.parse('${match.group(1)}$fraction');
  if (divisor <= BigInt.zero) throw ArgumentError.value(rateString);
  final scale = fraction.length - int.parse(match.group(3) ?? '0');
  if (scale < -10 || scale > 8) throw ArgumentError.value(rateString);
  final power = scale + decimals;
  final numerator =
      BigInt.from(twdInt).abs() * BigInt.from(10).pow(power < 0 ? 0 : power);
  if (power < 0) divisor *= BigInt.from(10).pow(-power);
  var rounded = numerator ~/ divisor;
  if ((numerator % divisor) * BigInt.two >= divisor) rounded += BigInt.one;
  final digits = rounded.toString().padLeft(decimals + 1, '0');
  final whole = decimals == 0
      ? digits
      : digits.substring(0, digits.length - decimals);
  final grouped = whole.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  final sign = twdInt < 0 && rounded != BigInt.zero ? '-' : '';
  final amount =
      '$sign$grouped${decimals == 0 ? '' : '.${digits.substring(digits.length - decimals)}'}';
  return '約 ${currency == 'USD' ? 'US\$' : '¥'}$amount';
}

class ReferenceRate {
  final String currency, rate, effectiveAt;
  const ReferenceRate(this.currency, this.rate, this.effectiveAt);
}

class ReferenceRates {
  final Map<String, ReferenceRate> rates;
  final String notice;
  const ReferenceRates(this.rates, this.notice);
  const ReferenceRates.empty() : rates = const {}, notice = '';
  factory ReferenceRates.parse(dynamic data) {
    if (data is! Map ||
        data['base'] != 'TWD' ||
        data['rates'] is! List ||
        data['notice'] is! String ||
        (data['notice'] as String).trim().isEmpty) {
      return const ReferenceRates.empty();
    }
    final rates = <String, ReferenceRate>{};
    for (final row in data['rates'] as List) {
      if (row is! Map ||
          !['USD', 'JPY'].contains(row['currency']) ||
          row['effectiveAt'] is! String) {
        continue;
      }
      final currency = row['currency'] as String;
      final rawRate = row['twdPerUnit'];
      // The HTTP reader preserves JSON decimal tokens as strings. Never accept
      // a double from a different decoder and mistake it for an exact rate.
      if (rawRate is! String && rawRate is! int) continue;
      final rate = rawRate.toString();
      final effectiveAt = row['effectiveAt'] as String;
      if (DateTime.tryParse(effectiveAt) == null) continue;
      try {
        referencePrice(1, rate, currency);
        rates[currency] = ReferenceRate(currency, rate, effectiveAt);
      } on ArgumentError {
        /* Invalid projections are unavailable, never guessed. */
      }
    }
    return ReferenceRates(Map.unmodifiable(rates), data['notice'] as String);
  }
}

// Kept alive for this ProviderScope/app session, including errors and login changes.
final referenceRatesProvider = FutureProvider<ReferenceRates>((ref) async {
  try {
    return ReferenceRates.parse(await ref.read(apiProvider).exchangeRates());
  } catch (_) {
    return const ReferenceRates.empty();
  }
});

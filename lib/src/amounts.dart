/// A token amount for people: [raw] base units (a u64 in decimal) shown with [decimals].
/// "illimité" / "unlimited" when [unlimited]; base units when the decimals are unknown.
String formatAmount(String raw, int? decimals, {required bool unlimited, required String lang}) {
  final fr = lang == 'fr';
  if (unlimited) return fr ? 'illimité' : 'unlimited';
  final value = BigInt.parse(raw);
  if (decimals == null) return fr ? '$value unités de base' : '$value base units';
  if (decimals == 0) return value.toString();
  final scale = BigInt.from(10).pow(decimals);
  final whole = value ~/ scale;
  final fraction = (value % scale).toString().padLeft(decimals, '0').replaceFirst(RegExp(r'0+$'), '');
  if (fraction.isEmpty) return whole.toString();
  return '$whole${fr ? ',' : '.'}$fraction';
}

/// The first and last four characters of a Solana address.
String shortAddress(String address) =>
    address.length <= 10 ? address : '${address.substring(0, 4)}…${address.substring(address.length - 4)}';

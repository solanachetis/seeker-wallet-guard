import 'dart:convert';
import 'dart:typed_data';

/// The bytes of a pasted transaction: base64 (standard or URL-safe, padding optional), spaces and line breaks
/// ignored. Null when it is empty or not base64.
Uint8List? decodePastedTransaction(String text) {
  var s = text.replaceAll(RegExp(r'\s'), '').replaceAll('-', '+').replaceAll('_', '/');
  if (s.isEmpty) return null;
  if (s.length % 4 == 1) return null;
  if (s.length % 4 != 0) s = s.padRight(s.length + (4 - s.length % 4), '=');
  try {
    return base64.decode(s);
  } on FormatException {
    return null;
  }
}

/// Looks like a Solana address (base58, 32 to 44 characters).
bool looksLikeAddress(String text) => RegExp(r'^[1-9A-HJ-NP-Za-km-z]{32,44}$').hasMatch(text);

import 'package:material_ui/material_ui.dart';

// Sahaba green identity (sampled from the logo). Change the brand color here only.

const kBrand = Color(0xFF0F6944);
const kBrandSoft = Color(0x1A0F6944);
const kBrandTint = Color(0xFFEFF6F1); // card/section fill on the brand side
const kInk = Color(0xFF1A2B22); // near-black with a green cast
const kMuted = Color(0xFF6B7A71);
const kLine = Color(0xFFE4EAE6); // hairline borders
const kBg = Color(0xFFF4F7F5); // app background

const kAmberSoft = Color(0xFFFFF3E0); // warning banner fill
const kAmberInk = Color(0xFF8A5A00); // warning banner text
const kDangerSoft = Color(0xFFFDECEC); // error banner fill
const kDangerInk = Color(0xFF9B1C1C); // error banner text
const kDanger = Color(0xFFDC2626); // destructive action / expired
const kWarn = Color(0xFFD97706); // near-expiry
const kDangerTint = Color(0xFFFEF2F2); // blocked-phone row fill

// Order status colors (used by the orders tab and the order sheet pill).
Color statusColor(String s) => switch (s) {
      'new' => const Color(0xFFD97706),
      'confirmed' => const Color(0xFF2563EB),
      'preparing' => const Color(0xFF7C3AED),
      'ready' => kBrand,
      'out_for_delivery' => const Color(0xFF0E7490),
      'delivered' => const Color(0xFF4B5563),
      'cancelled' => const Color(0xFFDC2626),
      _ => kMuted,
    };

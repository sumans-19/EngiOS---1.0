import 'package:flutter/material.dart';
 
import '../theme/app_theme.dart';
 
/// -----------------------------------------------------------------------
/// DesktopColors
/// -----------------------------------------------------------------------
/// Colour tokens for the Calm desktop, one set per EngiOS theme.
/// The UI colours (accent, text) follow the existing EngiOSPalette so the
/// desktop stays consistent with the rest of the app. The wallpaper colours
/// (mBase, m1, m2, m3) are separate, hand-picked palettes so the Aurora
/// mesh always blends cleanly.
/// -----------------------------------------------------------------------
class DesktopColors {
  final bool isLight;
 
  // Wallpaper
  final Color mBase;
  final Color m1;
  final Color m2;
  final Color m3;
  final double glowAmount; // strength of the coloured glows
  final double shadeAmount; // strength of dark shadow pockets (0 on light)
  final double highlightAmount; // white frosted highlights (light theme only)
  final Color dot; // Stardust dot colour
 
  // Surfaces
  final Color glass; // translucent panel fill
  final Color line; // hairline borders
  final Color panel2; // subtle fill for chips / inactive tiles
 
  // Text
  final Color text;
  final Color muted;
 
  // Accent
  final Color accent;
  final Color accent2;
  final Color accentText;
  final Color accentSoft;
  final Color onAccent;
  final Color glow;
 
  // Status
  final Color ok;
  final Color warn;
  final Color err;
 
  const DesktopColors({
    required this.isLight,
    required this.mBase,
    required this.m1,
    required this.m2,
    required this.m3,
    required this.glowAmount,
    required this.shadeAmount,
    required this.highlightAmount,
    required this.dot,
    required this.glass,
    required this.line,
    required this.panel2,
    required this.text,
    required this.muted,
    required this.accent,
    required this.accent2,
    required this.accentText,
    required this.accentSoft,
    required this.onAccent,
    required this.glow,
    required this.ok,
    required this.warn,
    required this.err,
  });
 
  static DesktopColors of(EngiOSTheme theme) => _themes[theme]!;
 
  static const Map<EngiOSTheme, DesktopColors> _themes = {
    // Azure Noir: royal blue + indigo, touch of violet.
    EngiOSTheme.midnightCyan: DesktopColors(
      isLight: false,
      mBase: Color(0xFF050B1C),
      m1: Color(0xFF1F44B8),
      m2: Color(0xFF3B2FA6),
      m3: Color(0xFF7444D0),
      glowAmount: 0.55,
      shadeAmount: 0.30,
      highlightAmount: 0,
      dot: Color(0xFF2B5CFF),
      glass: Color(0x9E101C3C),
      line: Color(0x2996AFFF),
      panel2: Color(0x0AFFFFFF),
      text: Color(0xFFEAF0FF),
      muted: Color(0xFF9EADD2),
      accent: Color(0xFF5B86FF),
      accent2: Color(0xFF22D3EE),
      accentText: Color(0xFF9DB9FF),
      accentSoft: Color(0x295B86FF),
      onAccent: Color(0xFFFFFFFF),
      glow: Color(0x805B86FF),
      ok: Color(0xFF34D399),
      warn: Color(0xFFFBBF24),
      err: Color(0xFFF87171),
    ),
 
    // Verdant: emerald + deep teal, no bright cyan.
    EngiOSTheme.forestEmerald: DesktopColors(
      isLight: false,
      mBase: Color(0xFF030F0A),
      m1: Color(0xFF0F7A52),
      m2: Color(0xFF0B5560),
      m3: Color(0xFF16A06A),
      glowAmount: 0.55,
      shadeAmount: 0.30,
      highlightAmount: 0,
      dot: Color(0xFF22C58B),
      glass: Color(0x9E0A2219),
      line: Color(0x2978E6B4),
      panel2: Color(0x0AFFFFFF),
      text: Color(0xFFE6F7EF),
      muted: Color(0xFF9CC3B1),
      accent: Color(0xFF22C58B),
      accent2: Color(0xFF67E8F9),
      accentText: Color(0xFF5FE6B2),
      accentSoft: Color(0x2922C58B),
      onAccent: Color(0xFF03140D),
      glow: Color(0x7322C58B),
      ok: Color(0xFF4ADE80),
      warn: Color(0xFFFBBF24),
      err: Color(0xFFF87171),
    ),
 
    // Solstice: gold + bronze on a dark warm base.
    EngiOSTheme.solarEmber: DesktopColors(
      isLight: false,
      mBase: Color(0xFF0F0A05),
      m1: Color(0xFFA87822),
      m2: Color(0xFF6E4C16),
      m3: Color(0xFFC99A3E),
      glowAmount: 0.55,
      shadeAmount: 0.30,
      highlightAmount: 0,
      dot: Color(0xFFE0954A),
      glass: Color(0xA324180E),
      line: Color(0x2EF0B478),
      panel2: Color(0x0AFFFFFF),
      text: Color(0xFFF9EEE2),
      muted: Color(0xFFC9AE92),
      accent: Color(0xFFE6994D),
      accent2: Color(0xFFF4D29C),
      accentText: Color(0xFFF5B874),
      accentSoft: Color(0x29E6994D),
      onAccent: Color(0xFF1A0F06),
      glow: Color(0x73E6994D),
      ok: Color(0xFF4ADE80),
      warn: Color(0xFFFACC15),
      err: Color(0xFFF87171),
    ),
 
    // Phantom Graphite: frosted glass, cool blue + warm pearl, no shadows.
    EngiOSTheme.pearlGraphite: DesktopColors(
      isLight: true,
      mBase: Color(0xFFE9ECF1),
      m1: Color(0xFFBCCBE8),
      m2: Color(0xFFECDCCB),
      m3: Color(0xFFD3D9EE),
      glowAmount: 1,
      shadeAmount: 0,
      highlightAmount: 0.75,
      dot: Color(0xFF8A94A6),
      glass: Color(0xB8FAFBFC),
      line: Color(0x21141821),
      panel2: Color(0x0A141821),
      text: Color(0xFF141821),
      muted: Color(0xFF4F5764),
      accent: Color(0xFF2F3745),
      accent2: Color(0xFF0E7490),
      accentText: Color(0xFF262D39),
      accentSoft: Color(0x172F3745),
      onAccent: Color(0xFFFFFFFF),
      glow: Color(0x402F3745),
      ok: Color(0xFF0F7A52),
      warn: Color(0xFFA85B06),
      err: Color(0xFFC0262D),
    ),
  };
}
 
/// Text style helper for the desktop. Uses the bundled Victor Mono font.
TextStyle vm(
  Color color, {
  double size = 13,
  FontWeight weight = FontWeight.w400,
  double letterSpacing = 0,
  double? height,
}) {
  return TextStyle(
    fontFamily: 'VictorMono',
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}
 
/// Small uppercase label style ("CPU", "SERVICES", "GET STARTED").
TextStyle vmLabel(Color color) =>
    vm(color, size: 10, weight: FontWeight.w600, letterSpacing: 1.2);
 
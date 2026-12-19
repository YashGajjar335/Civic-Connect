import 'package:flutter/material.dart';

/// Centralized color tokens extracted from the Civic Connect prototype.
abstract final class ResColors {
  // Brand & Primary
  static const Color primary = Color(0xFF1064DF);
  static const Color primaryDark = Color(0xFF0856C8);
  static const Color navActive = Color(0xFF085ED1);
  static const Color brandPinBlue = Color(0xFF1769ED);
  static const Color brandTeal = Color(0xFF11B9A5);
  static const Color focusRing = Color(0xFF5087F1);

  // Soft & Tinted Surfaces
  static const Color primarySoft = Color(0xFFEDF4FF);
  static const Color primarySoftHover = Color(0xFFE7F0FF);
  static const Color navActivePill = Color(0xFFE1EEFF);
  static const Color avatarBg = Color(0xFFDCEAFF);
  static const Color avatarText = Color(0xFF145BB8);
  static const Color noteBg = Color(0xFFF0F6FF);
  static const Color noteText = Color(0xFF284C7D);

  // Neutral Text
  static const Color ink = Color(0xFF17243B);
  static const Color brandText = Color(0xFF18263C);
  static const Color slate = Color(0xFF5E6E84);
  static const Color mutedText = Color(0xFF42516A);
  static const Color navInactive = Color(0xFF58687F);
  static const Color placeholder = Color(0xFF6A7788);

  // Backgrounds & Borders
  static const Color white = Color(0xFFFFFFFF);
  static const Color canvasBg = Color(0xFFECF0F3);
  static const Color fieldBg = Color(0xFFF7F9FB);
  static const Color infoCardBg = Color(0xFFF3F6FB);
  static const Color checkCardBg = Color(0xFFF4F7FA);
  static const Color line = Color(0xFFE6EBF0);
  static const Color inputBorder = Color(0xFFD8E0E9);
  static const Color searchBorder = Color(0xFFDCE3EB);
  static const Color chipBorder = Color(0xFFDBE2EC);
  static const Color toastBg = Color(0xFF19273C);

  // Issue Status Colors
  static const Color statusReportedAccent = Color(0xFFED5347);
  static const Color statusReportedText = Color(0xFFBF382E);
  static const Color statusReportedBg = Color(0xFFFFEDEA);

  static const Color statusInProgressAccent = Color(0xFFEB990E);
  static const Color statusInProgressText = Color(0xFF935909);
  static const Color statusInProgressBg = Color(0xFFFFF3D9);

  static const Color statusRepairAccent = Color(0xFF2375E9);
  static const Color statusRepairText = Color(0xFF1758B1);
  static const Color statusRepairBg = Color(0xFFE9F2FF);

  static const Color statusResolvedAccent = Color(0xFF0B9E62);
  static const Color statusResolvedText = Color(0xFF10794F);
  static const Color statusResolvedBg = Color(0xFFE0F7ED);

  // Issue Category Pin Colors
  static const Color categoryPothole = Color(0xFFEC493D);
  static const Color categoryGarbage = Color(0xFF089966);
  static const Color categoryWaterLeak = Color(0xFF1674ED);
  static const Color categoryStreetlight = Color(0xFFF69A09);
  static const Color categoryDrainage = Color(0xFF8456D6);
  static const Color categoryNotice = Color(0xFFD64F95);

  /// Issue severity tokens (accent dot/ring, badge text, soft badge fill).
  static const Color severityLowAccent = Color(0xFF22C55E);
  static const Color severityLowText = Color(0xFF15803D);
  static const Color severityLowBg = Color(0xFFE8F8EE);
  static const Color severityModerateAccent = Color(0xFFEAB308);
  static const Color severityModerateText = Color(0xFF8A6A04);
  static const Color severityModerateBg = Color(0xFFFDF6DC);
  static const Color severityHighAccent = Color(0xFFF97316);
  static const Color severityHighText = Color(0xFFB4500D);
  static const Color severityHighBg = Color(0xFFFFEEDF);
  static const Color severityCriticalAccent = Color(0xFFDC2626);
  static const Color severityCriticalText = Color(0xFFB01E1E);
  static const Color severityCriticalBg = Color(0xFFFDE8E8);
}

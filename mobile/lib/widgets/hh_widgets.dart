import 'dart:io';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/hh_theme.dart';
import 'hh_icons.dart';

void showHhToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  final p = HhTheme.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: p.ink,
      behavior: SnackBarBehavior.floating,
      elevation: 10,
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      duration: const Duration(milliseconds: 2600),
    ),
  );
}

enum HhButtonStyle { teal, navy, ghost, reject }

class HhButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final HhButtonStyle style;
  final Widget? icon;
  final bool fullWidth;
  final double minHeight;
  final double fontSize;
  final bool noBorder;

  const HhButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = HhButtonStyle.teal,
    this.icon,
    this.fullWidth = true,
    this.minHeight = 50,
    this.fontSize = 15,
    this.noBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    final isPrimary = style == HhButtonStyle.teal;
    final bg = switch (style) {
      HhButtonStyle.teal => null,
      HhButtonStyle.navy => p.ink,
      HhButtonStyle.ghost => p.surface,
      HhButtonStyle.reject => p.surface,
    };
    final fg = switch (style) {
      HhButtonStyle.teal => p.btnInk,
      HhButtonStyle.navy => Colors.white,
      HhButtonStyle.ghost => p.ink,
      HhButtonStyle.reject => HhColors.redText,
    };
    final border = switch (style) {
      HhButtonStyle.ghost => noBorder ? null : Border.all(color: p.line, width: 1.4),
      HhButtonStyle.reject => Border.all(color: HhColors.redBorder, width: 1.4),
      _ => null,
    };
    final shadow = isPrimary && onPressed != null
        ? [
            BoxShadow(
              color: Color.lerp(p.hl, Colors.black, 0.34)!,
              blurRadius: 0,
              offset: const Offset(0, 3),
            ),
            BoxShadow(
              color: p.hl.withValues(alpha: 0.28),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ]
        : null;

    return Opacity(
      opacity: onPressed == null ? 0.68 : 1.0,
      child: Container(
        width: fullWidth ? double.infinity : null,
        constraints: BoxConstraints(minHeight: minHeight),
        decoration: BoxDecoration(
          color: bg,
          gradient: isPrimary ? p.actionGradient : null,
          borderRadius: BorderRadius.circular(999),
          border: border,
          boxShadow: shadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[icon!, const SizedBox(width: 8)],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontSize: fontSize,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HhHostelImage extends StatelessWidget {
  final String src;
  final BoxFit fit;
  final double? width;
  final double? height;

  const HhHostelImage({
    super.key,
    required this.src,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (src.startsWith('http://') || src.startsWith('https://')) {
      return Image.network(
        src,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => Image.asset(
          'assets/images/hostel_01.jpg',
          width: width,
          height: height,
          fit: fit,
        ),
      );
    }
    return Image.asset(
      src.startsWith('assets/') ? src : 'assets/images/hostel_01.jpg',
      width: width,
      height: height,
      fit: fit,
    );
  }
}

class HhStatusChip extends StatelessWidget {
  final String label;

  const HhStatusChip(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    final low = label.toLowerCase();
    Color bg = p.subtle;
    Color fg = p.muted;
    if (low.contains('approv') || low.contains('accept') || low.contains('verified') || low.contains('placed')) {
      bg = p.isDark ? const Color(0xFF143A2F) : HhColors.okBg;
      fg = p.isDark ? const Color(0xFF6EE7B7) : HhColors.ok;
    } else if (low.contains('pend')) {
      bg = p.isDark ? const Color(0xFF3E2D12) : HhColors.amberBg;
      fg = p.isDark ? const Color(0xFFFCD34D) : HhColors.amberText;
    } else if (low.contains('reject')) {
      bg = p.isDark ? const Color(0xFF3F1D20) : HhColors.redBg;
      fg = p.isDark ? const Color(0xFFFCA5A5) : HhColors.redText;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: fg,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.35,
        ),
      ),
    );
  }
}

class HhEmptyState extends StatelessWidget {
  final String title;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  const HhEmptyState({
    super.key,
    required this.title,
    required this.text,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: compact ? 18 : 24, vertical: compact ? 20 : 36),
      decoration: BoxDecoration(
        color: p.subtle,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.line, width: 1.4),
      ),
      child: Column(
        children: [
          Container(
            width: compact ? 48 : 62,
            height: compact ? 48 : 62,
            decoration: BoxDecoration(
              color: p.tint,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(Icons.search_rounded, color: p.hlText, size: compact ? 22 : 28),
          ),
          SizedBox(height: compact ? 10 : 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: p.muted,
              height: 1.5,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: compact ? 12 : 18),
            HhButton(
              label: actionLabel!,
              onPressed: onAction,
              fullWidth: false,
            ),
          ],
        ],
      ),
    );
  }
}

class HhSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const HhSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 54,
        height: 32,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: value ? p.hl : (p.isDark ? p.line : const Color(0xFFD6DBDE)),
          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HhHostelCard extends StatelessWidget {
  final HostelModel hostel;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;

  const HhHostelCard({
    super.key,
    required this.hostel,
    required this.isSaved,
    required this.onTap,
    required this.onToggleSave,
  });

  @override
  Widget build(BuildContext context) {
    final h = hostel;
    final p = HhTheme.of(context);
    final nearLabel = h.distanceKm != null
        ? '${h.distanceKm! < 1 ? h.distanceKm!.toStringAsFixed(2) : h.distanceKm!.toStringAsFixed(1)} km away'
        : null;

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line, width: 1.15),
        boxShadow: HhShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Compact top photo keeping Verified, Boys/Girls, and Save heart neatly grouped
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 108,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        HhHostelImage(src: h.coverPhoto),
                        const Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 40,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.transparent, Color(0x8E0A121C)],
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (h.isVerified)
                          Positioned(
                            top: 6,
                            left: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  HhIcons.verifiedTick(size: 10.5),
                                  const SizedBox(width: 2.5),
                                  const Text(
                                    'Verified',
                                    style: TextStyle(
                                      color: HhColors.navy,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        Positioned(
                          top: 5,
                          right: 5,
                          child: GestureDetector(
                            onTap: onToggleSave,
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              width: 27,
                              height: 27,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                shape: BoxShape.circle,
                                boxShadow: const [
                                  BoxShadow(color: Color(0x280A121C), blurRadius: 6, offset: Offset(0, 2)),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: HhIcons.heart(saved: isSaved, size: 14),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 6,
                          bottom: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: HhColors.navy.withValues(alpha: 0.84),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              h.type,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Concise identity below photo: hostel name (+ verified badge), then city
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        h.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: HhTheme.displayStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          height: 1.2,
                          color: p.ink,
                        ),
                      ),
                    ),
                    if (h.isVerified) ...[
                      const SizedBox(width: 4),
                      HhIcons.verifiedTick(size: 13.5),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    HhIcons.pin(
                      color: p.isDark ? '#FFB454' : '#3D9B91',
                      size: 12.5,
                    ),
                    const SizedBox(width: 3.5),
                    Expanded(
                      child: Text(
                        h.city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: p.muted,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
                if (nearLabel != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: p.tint,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.hl.withValues(alpha: 0.28)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.near_me_rounded, size: 10.5, color: p.hlText),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            nearLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.2,
                              fontWeight: FontWeight.w700,
                              color: p.hlText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GuestAuthSelection {
  final String role; // 'seeker' | 'owner'
  final String pane; // 'login' | 'signup'

  const GuestAuthSelection({required this.role, required this.pane});
}

Future<GuestAuthSelection?> showSignInGateSheet(
  BuildContext context, {
  required String action,
  String? hostelName,
  String? directPane, // 'login' | 'signup' to jump straight to Seeker / Owner choice
}) {
  return showModalBottomSheet<GuestAuthSelection>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      String? chosenPane = directPane;
      return StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: EdgeInsets.fromLTRB(
            22,
            14,
            22,
            24 + MediaQuery.of(ctx).viewPadding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: HhColors.dashed,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 18),
              HhIcons.stayPin(size: 64, radius: 18),
              const SizedBox(height: 14),
              if (chosenPane == null) ...[
                Text(
                  'Sign in to $action',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: HhColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hostelName != null
                      ? 'Create a free account or sign in to view $hostelName — photos, facilities, reviews and owner contact.'
                      : 'Create a free account or sign in to $action.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: HhColors.muted,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 20),
                HhButton(
                  label: 'Sign in',
                  style: HhButtonStyle.teal,
                  onPressed: () => setSheetState(() => chosenPane = 'login'),
                ),
                const SizedBox(height: 10),
                HhButton(
                  label: 'Create account',
                  style: HhButtonStyle.navy,
                  onPressed: () => setSheetState(() => chosenPane = 'signup'),
                ),
                const SizedBox(height: 6),
                HhButton(
                  label: 'Continue browsing as guest',
                  style: HhButtonStyle.ghost,
                  noBorder: true,
                  onPressed: () => Navigator.pop(ctx, null),
                ),
              ] else ...[
                Text(
                  chosenPane == 'signup' ? 'Create account as' : 'Sign in as',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: HhColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choose how you want to continue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: HhColors.muted,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 18),
                _GuestRoleChoiceCard(
                  iconBg: HhColors.tealSoft,
                  icon: HhIcons.profile(color: '#2C7D74', size: 24),
                  title: 'I am a Hostel Seeker',
                  subtitle: 'Student, working person or other seeker',
                  onTap: () => Navigator.pop(
                    ctx,
                    GuestAuthSelection(role: 'seeker', pane: chosenPane!),
                  ),
                ),
                const SizedBox(height: 10),
                _GuestRoleChoiceCard(
                  iconBg: HhColors.ownerIconBg,
                  icon: HhIcons.building(color: '#2C7D74', size: 24),
                  title: 'I am a Hostel Owner',
                  subtitle: 'List your hostel and manage applications',
                  onTap: () => Navigator.pop(
                    ctx,
                    GuestAuthSelection(role: 'owner', pane: chosenPane!),
                  ),
                ),
                const SizedBox(height: 6),
                HhButton(
                  label: directPane == null ? 'Back' : 'Continue browsing as guest',
                  style: HhButtonStyle.ghost,
                  noBorder: true,
                  onPressed: () {
                    if (directPane == null) {
                      setSheetState(() => chosenPane = null);
                    } else {
                      Navigator.pop(ctx, null);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _GuestRoleChoiceCard extends StatelessWidget {
  final Color iconBg;
  final Widget icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _GuestRoleChoiceCard({
    required this.iconBg,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: HhColors.line, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: icon,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: HhColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: HhColors.muted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '›',
                style: TextStyle(
                  color: HhColors.chevron,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> launchExternalPhoneCall(BuildContext context, String phone, {String? contactName}) async {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) {
    showHhToast(context, 'No mobile number saved for ${contactName ?? 'this account'}');
    return;
  }
  final uri = Uri(scheme: 'tel', path: digits);
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      await Clipboard.setData(ClipboardData(text: phone));
      if (context.mounted) showHhToast(context, 'Phone copied: $phone');
    }
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: phone));
    if (context.mounted) showHhToast(context, 'Phone copied: $phone');
  }
}

Future<void> launchExternalSms(BuildContext context, String phone, {String? body}) async {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) {
    showHhToast(context, 'No mobile number available for SMS');
    return;
  }
  final uri = Uri(
    scheme: 'sms',
    path: digits,
    queryParameters: body != null && body.isNotEmpty ? {'body': body} : null,
  );
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      await Clipboard.setData(ClipboardData(text: phone));
      if (context.mounted) showHhToast(context, 'SMS app unavailable — number copied: $phone');
    }
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: phone));
    if (context.mounted) showHhToast(context, 'SMS app unavailable — number copied: $phone');
  }
}

Future<void> showContactOwnerSheet(
  BuildContext context, {
  required String ownerName,
  required String hostelName,
  required String phone,
  ValueChanged<String>? onTrackContact,
}) {
  final cleaned = ownerName.replaceFirst(RegExp(r'^(Ch\.|Mrs\.|Mr\.|Haji|Malik|Rana|Syed)\s+'), '');
  final initial = cleaned.isNotEmpty ? cleaned[0].toUpperCase() : 'O';
  final realPhone = phone.trim();

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final p = HhTheme.of(ctx);
      return Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          22,
          12,
          22,
          24 + MediaQuery.of(ctx).viewPadding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4.5,
              decoration: BoxDecoration(
                color: p.line,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                color: p.isDark ? p.hl : p.ink,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: TextStyle(
                  color: p.isDark ? p.btnInk : Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              ownerName,
              style: HhTheme.displayStyle(
                fontSize: 19.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.35,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Owner, $hostelName',
              style: TextStyle(fontSize: 13.5, color: p.muted),
            ),
            const SizedBox(height: 20),
            if (realPhone.isNotEmpty) ...[
              HhButton(
                label: 'Call $realPhone',
                icon: Icon(Icons.call_rounded, size: 19, color: p.btnInk),
                style: HhButtonStyle.teal,
                onPressed: () async {
                  onTrackContact?.call('call');
                  Navigator.pop(ctx);
                  await launchExternalPhoneCall(context, realPhone, contactName: ownerName);
                },
              ),
              const SizedBox(height: 10),
              HhButton(
                label: 'Send SMS',
                icon: Icon(Icons.sms_outlined, size: 19, color: p.ink),
                style: HhButtonStyle.ghost,
                onPressed: () async {
                  onTrackContact?.call('sms');
                  Navigator.pop(ctx);
                  await launchExternalSms(
                    context,
                    realPhone,
                    body: 'Assalam-o-Alaikum, I found $hostelName on Hostel Finder and would like to inquire about room availability.',
                  );
                },
              ),
            ] else ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'No phone number saved for this hostel owner yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: p.muted),
                ),
              ),
            ],
            const SizedBox(height: 6),
            HhButton(
              label: 'Cancel',
              style: HhButtonStyle.ghost,
              noBorder: true,
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> showNotificationsSheet(BuildContext context, AppState appState) async {
  await appState.refreshNotifications();
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, scrollCtrl) => AnimatedBuilder(
        animation: appState,
        builder: (_, _) {
          final items = appState.notifications;
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: HhColors.dashed,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 16, 16, 12),
                  child: Row(
                    children: [
                      const Text(
                        'Notifications',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                      ),
                      const Spacer(),
                      if (appState.unreadNotifications > 0)
                        TextButton(
                          onPressed: () => appState.markNotificationsRead(),
                          child: const Text(
                            'Mark all read',
                            style: TextStyle(color: HhColors.tealDark, fontWeight: FontWeight.w700),
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: HhColors.line),
                Expanded(
                  child: items.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(28),
                            child: Text(
                              'All caught up. Updates about applications and listings will appear here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: HhColors.muted, fontSize: 14, height: 1.55),
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.all(18),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final n = items[i];
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: n.isRead ? Colors.white : HhColors.tealSoft.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: n.isRead ? HhColors.line : HhColors.teal.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    margin: const EdgeInsets.only(top: 5),
                                    decoration: BoxDecoration(
                                      color: n.isRead ? HhColors.line : HhColors.teal,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                n.title,
                                                style: const TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: HhColors.ink,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              n.createdAt,
                                              style: const TextStyle(fontSize: 11.5, color: HhColors.muted),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          n.body,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: HhColors.body,
                                            height: 1.45,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
  if (appState.unreadNotifications > 0) {
    appState.markNotificationsRead();
  }
}

/// Reusable Camera / Gallery / PDF File picker sheet for CNIC & hostel verification documents.
/// Supports JPG, PNG, WebP, and PDF up to 8 MB, and handles PlatformExceptions & Android content:// URIs safely.
Future<File?> pickHhDocumentImage(
  BuildContext context, {
  required String title,
}) async {
  const maxBytes = 8 * 1024 * 1024;
  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 280),
      reverseDuration: Duration(milliseconds: 200),
    ),
    builder: (ctx) {
      final p = HhTheme.of(ctx);
      return Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: p.line, width: 1.2)),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(ctx).viewPadding.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4.5,
              decoration: BoxDecoration(color: p.line, borderRadius: BorderRadius.circular(999)),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: HhTheme.displayStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Upload a clear photo or PDF file (JPG, PNG, WebP, or PDF — max 8 MB).',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: p.muted),
            ),
            const SizedBox(height: 16),
            HhButton(
              label: 'Take Photo with Camera',
              icon: Icon(Icons.photo_camera_outlined, size: 19, color: p.btnInk),
              style: HhButtonStyle.teal,
              onPressed: () => Navigator.pop(ctx, 'camera'),
            ),
            const SizedBox(height: 10),
            HhButton(
              label: 'Choose Photo from Gallery',
              icon: Icon(Icons.photo_library_outlined, size: 19, color: p.ink),
              style: HhButtonStyle.ghost,
              onPressed: () => Navigator.pop(ctx, 'gallery'),
            ),
            const SizedBox(height: 10),
            HhButton(
              label: 'Choose PDF or Image File',
              icon: Icon(Icons.picture_as_pdf_outlined, size: 19, color: p.ink),
              style: HhButtonStyle.ghost,
              onPressed: () => Navigator.pop(ctx, 'file'),
            ),
            const SizedBox(height: 6),
            HhButton(
              label: 'Cancel',
              style: HhButtonStyle.ghost,
              noBorder: true,
              onPressed: () => Navigator.pop(ctx, null),
            ),
          ],
        ),
      );
    },
  );
  if (choice == null) return null;

  try {
    File? selected;
    if (choice == 'camera' || choice == 'gallery') {
      final picked = await ImagePicker().pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1800,
        imageQuality: 88,
      );
      if (picked != null) selected = File(picked.path);
    } else {
      final pf = await FilePicker.pickFile(
        dialogTitle: title,
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
      );
      if (pf == null) return null;
      final size = pf.lengthSync() ?? await pf.length();
      if (size != null && size > maxBytes) {
        if (context.mounted) showHhToast(context, 'File exceeds maximum size of 8 MB.');
        return null;
      }
      if (pf.path != null && pf.path!.isNotEmpty) {
        selected = File(pf.path!);
      } else {
        final bytes = await pf.readAsBytes();
        if (bytes.length > maxBytes) {
          if (context.mounted) showHhToast(context, 'File exceeds maximum size of 8 MB.');
          return null;
        }
        final tmpDir = await getTemporaryDirectory();
        final safeName = pf.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
        final outFile = File('${tmpDir.path}/hf_doc_${DateTime.now().millisecondsSinceEpoch}_$safeName');
        await outFile.writeAsBytes(bytes, flush: true);
        selected = outFile;
      }
    }

    if (selected != null) {
      final bytes = await selected.length();
      if (bytes > maxBytes) {
        if (context.mounted) showHhToast(context, 'File exceeds maximum size of 8 MB.');
        return null;
      }
    }
    return selected;
  } on PlatformException catch (e) {
    if (context.mounted) {
      showHhToast(context, e.message ?? 'Could not open picker on this device. Please allow access or pick another option.');
    }
    return null;
  } catch (_) {
    if (context.mounted) {
      showHhToast(context, 'Could not select file. Please try again.');
    }
    return null;
  }
}

class HhDocUploadTile extends StatelessWidget {
  final String label;
  final String hint;
  final File? file;
  final bool hasExisting;
  final String? error;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  const HhDocUploadTile({
    super.key,
    required this.label,
    required this.hint,
    required this.onPick,
    this.file,
    this.hasExisting = false,
    this.error,
    this.onClear,
  });

  bool get _isPdf => file != null && file!.path.toLowerCase().endsWith('.pdf');

  String get _fileName {
    if (file == null) return '';
    final parts = file!.path.split(RegExp(r'[/\\]'));
    return parts.isNotEmpty ? parts.last : '';
  }

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    final selected = file != null;
    final hasFileOrSaved = selected || hasExisting;
    final borderColor = error != null ? HhColors.red : (hasFileOrSaved ? p.hl : p.line);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected ? p.tint : p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor, width: selected || error != null ? 1.5 : 1.25),
            ),
            child: Row(
              children: [
                if (selected && !_isPdf)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      file!,
                      width: 54,
                      height: 44,
                      fit: BoxFit.cover,
                    ),
                  )
                else if (selected && _isPdf)
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: p.isDark ? const Color(0xFF3F1D20) : HhColors.redBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.picture_as_pdf_rounded,
                      color: p.isDark ? const Color(0xFFFCA5A5) : HhColors.redText,
                      size: 24,
                    ),
                  )
                else
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: hasExisting
                          ? (p.isDark ? const Color(0xFF143A2F) : HhColors.okBg)
                          : p.subtle,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      hasExisting ? Icons.verified_outlined : Icons.upload_file_rounded,
                      color: hasExisting
                          ? (p.isDark ? const Color(0xFF6EE7B7) : HhColors.ok)
                          : p.hlText,
                      size: 22,
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        selected
                            ? (_isPdf ? 'PDF: $_fileName' : 'Photo attached — tap to replace')
                            : (hasExisting ? 'Uploaded on file — tap to replace' : hint),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.8, color: p.muted),
                      ),
                    ],
                  ),
                ),
                if (selected && onClear != null)
                  IconButton(
                    tooltip: 'Remove',
                    visualDensity: VisualDensity.compact,
                    onPressed: onClear,
                    icon: Icon(Icons.close_rounded, size: 19, color: p.muted),
                  )
                else
                  Icon(Icons.upload_file_outlined, size: 19, color: p.hlText),
              ],
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 5),
          Text(
            error!,
            style: const TextStyle(color: HhColors.redErr, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }
}

InputDecoration _hhSheetInputDec(
  HhPaletteTokens p, {
  required String label,
  String? hint,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    labelStyle: TextStyle(color: p.muted, fontSize: 13.5, fontWeight: FontWeight.w600),
    floatingLabelStyle: TextStyle(color: p.hlText, fontSize: 13, fontWeight: FontWeight.w700),
    hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.7), fontSize: 13.5),
    filled: true,
    fillColor: p.subtle,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: p.line, width: 1.2),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: p.line, width: 1.2),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: p.hl, width: 1.6),
    ),
  );
}

Future<void> showEditProfileSheet(BuildContext context, AppState appState) {
  final u = appState.user;
  final nameCtrl = TextEditingController(text: u?.name ?? '');
  final emailCtrl = TextEditingController(text: u?.email ?? '');
  final phoneCtrl = TextEditingController(text: u?.phone ?? '');
  final curPassCtrl = TextEditingController();
  final newPassCtrl = TextEditingController();

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 320),
      reverseDuration: Duration(milliseconds: 220),
    ),
    builder: (ctx) {
      bool busy = false;
      bool showCurPass = false;
      bool showNewPass = false;
      String? err;
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final p = HhTheme.of(ctx);
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.9),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: p.line, width: 1.2)),
              ),
              padding: EdgeInsets.fromLTRB(20, 12, 20, 22 + MediaQuery.of(ctx).viewPadding.bottom),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4.5,
                        decoration: BoxDecoration(color: p.line, borderRadius: BorderRadius.circular(999)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: p.tint,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          alignment: Alignment.center,
                          child: Icon(Icons.manage_accounts_rounded, color: p.hlText, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Edit profile & password',
                                style: HhTheme.displayStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.35,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                'Account details and password security',
                                style: TextStyle(fontSize: 12.5, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.pop(ctx),
                          icon: Icon(Icons.close_rounded, color: p.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (err != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: p.isDark ? const Color(0xFF3F1D20) : HhColors.redBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: p.isDark ? const Color(0xFF7F1D1D) : HhColors.redBorder,
                          ),
                        ),
                        child: Text(
                          err!,
                          style: TextStyle(
                            color: p.isDark ? const Color(0xFFFCA5A5) : HhColors.redText,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    Text(
                      'ACCOUNT INFO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: p.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nameCtrl,
                      style: TextStyle(color: p.ink, fontSize: 14.5, fontWeight: FontWeight.w600),
                      decoration: _hhSheetInputDec(
                        p,
                        label: 'Full name',
                        prefixIcon: Icon(Icons.person_outline_rounded, size: 19, color: p.muted),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: TextStyle(color: p.ink, fontSize: 14.5, fontWeight: FontWeight.w600),
                      decoration: _hhSheetInputDec(
                        p,
                        label: 'Email address',
                        hint: 'Used for password reset links',
                        prefixIcon: Icon(Icons.mail_outline_rounded, size: 19, color: p.muted),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      style: TextStyle(color: p.ink, fontSize: 14.5, fontWeight: FontWeight.w600),
                      decoration: _hhSheetInputDec(
                        p,
                        label: 'Mobile number',
                        hint: '03XX XXXXXXX',
                        prefixIcon: Icon(Icons.phone_outlined, size: 19, color: p.muted),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Divider(height: 1, color: p.line),
                    const SizedBox(height: 16),
                    Text(
                      'CHANGE PASSWORD (OPTIONAL)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: p.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: curPassCtrl,
                      obscureText: !showCurPass,
                      style: TextStyle(color: p.ink, fontSize: 14.5, fontWeight: FontWeight.w600),
                      decoration: _hhSheetInputDec(
                        p,
                        label: 'Current password',
                        prefixIcon: Icon(Icons.lock_outline_rounded, size: 19, color: p.muted),
                        suffixIcon: IconButton(
                          icon: Icon(
                            showCurPass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            size: 19,
                            color: p.muted,
                          ),
                          onPressed: () => setSheetState(() => showCurPass = !showCurPass),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPassCtrl,
                      obscureText: !showNewPass,
                      style: TextStyle(color: p.ink, fontSize: 14.5, fontWeight: FontWeight.w600),
                      decoration: _hhSheetInputDec(
                        p,
                        label: 'New password',
                        hint: 'At least 6 characters',
                        prefixIcon: Icon(Icons.key_outlined, size: 19, color: p.muted),
                        suffixIcon: IconButton(
                          icon: Icon(
                            showNewPass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            size: 19,
                            color: p.muted,
                          ),
                          onPressed: () => setSheetState(() => showNewPass = !showNewPass),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    HhButton(
                      label: busy ? 'Saving…' : 'Save changes',
                      minHeight: 50,
                      onPressed: busy
                          ? null
                          : () async {
                              setSheetState(() {
                                busy = true;
                                err = null;
                              });
                              try {
                                await appState.updateProfile(
                                  name: nameCtrl.text.trim(),
                                  email: emailCtrl.text.trim(),
                                  phone: phoneCtrl.text.trim(),
                                );
                                if (newPassCtrl.text.isNotEmpty) {
                                  await appState.changePassword(
                                    currentPassword: curPassCtrl.text,
                                    newPassword: newPassCtrl.text,
                                  );
                                }
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (context.mounted) showHhToast(context, 'Profile saved');
                              } on ApiException catch (e) {
                                setSheetState(() => err = e.message);
                              } catch (e) {
                                setSheetState(() => err = e.toString());
                              } finally {
                                setSheetState(() => busy = false);
                              }
                            },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showSupportSheet(BuildContext context, AppState appState) {
  final subjectCtrl = TextEditingController();
  final msgCtrl = TextEditingController();

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 320),
      reverseDuration: Duration(milliseconds: 220),
    ),
    builder: (ctx) {
      bool busy = false;
      String? err;
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final p = HhTheme.of(ctx);
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: p.line, width: 1.2)),
              ),
              padding: EdgeInsets.fromLTRB(20, 12, 20, 22 + MediaQuery.of(ctx).viewPadding.bottom),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4.5,
                        decoration: BoxDecoration(color: p.line, borderRadius: BorderRadius.circular(999)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: p.tint,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          alignment: Alignment.center,
                          child: Icon(Icons.support_agent_rounded, color: p.hlText, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Help & support',
                                style: HhTheme.displayStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.35,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                'Reach the Hostel Finder team directly',
                                style: TextStyle(fontSize: 12.5, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.pop(ctx),
                          icon: Icon(Icons.close_rounded, color: p.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (err != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: p.isDark ? const Color(0xFF3F1D20) : HhColors.redBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: p.isDark ? const Color(0xFF7F1D1D) : HhColors.redBorder,
                          ),
                        ),
                        child: Text(
                          err!,
                          style: TextStyle(
                            color: p.isDark ? const Color(0xFFFCA5A5) : HhColors.redText,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    TextField(
                      controller: subjectCtrl,
                      style: TextStyle(color: p.ink, fontSize: 14.5, fontWeight: FontWeight.w600),
                      decoration: _hhSheetInputDec(
                        p,
                        label: 'Subject',
                        hint: 'e.g. Question about my application',
                        prefixIcon: Icon(Icons.subject_rounded, size: 19, color: p.muted),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: msgCtrl,
                      minLines: 4,
                      maxLines: 6,
                      style: TextStyle(color: p.ink, fontSize: 14.5, height: 1.45),
                      decoration: _hhSheetInputDec(
                        p,
                        label: 'How can we help?',
                        hint: 'Describe the issue or listing details…',
                      ).copyWith(alignLabelWithHint: true),
                    ),
                    const SizedBox(height: 18),
                    HhButton(
                      label: busy ? 'Sending…' : 'Send request',
                      minHeight: 50,
                      onPressed: busy
                          ? null
                          : () async {
                              setSheetState(() {
                                busy = true;
                                err = null;
                              });
                              try {
                                final msg = await appState.submitSupport(
                                  subject: subjectCtrl.text.trim(),
                                  message: msgCtrl.text.trim(),
                                );
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (context.mounted) showHhToast(context, msg);
                              } on ApiException catch (e) {
                                setSheetState(() => err = e.message);
                              } catch (e) {
                                setSheetState(() => err = e.toString());
                              } finally {
                                setSheetState(() => busy = false);
                              }
                            },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

// =============================================================================
// DocuSafe UI/UX Components:
// 1. Floating Segmented Pill Bottom Navigation (gliding dark indicator + hl bottom edge)
// 2. 5-Palette Theme Picker Bottom Sheet (Default, Forest, Ocean, Mint, Amber)
// 3. 2-Second Monotonic Hold-to-Confirm Destructive Dialog (with accessible fallback)
// 4. Animated Checkmark Trace (550ms circle + tick)
// =============================================================================

class HhPillNavItem {
  final String label;
  final IconData icon;
  final int badge;

  const HhPillNavItem({
    required this.label,
    required this.icon,
    this.badge = 0,
  });
}

class HhFloatingPillNav extends StatelessWidget {
  final List<HhPillNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const HhFloatingPillNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    final botPad = MediaQuery.of(context).viewPadding.bottom;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final count = items.length;
    final safeIdx = selectedIndex.clamp(0, count - 1);

    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.fromLTRB(14, 6, 14, 10 + botPad),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            height: 62,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: p.surface.withValues(alpha: 0.80),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.line.withValues(alpha: 0.9), width: 1.2),
              boxShadow: HhShadows.pill,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final segW = constraints.maxWidth / count;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: reduced ? Duration.zero : const Duration(milliseconds: 280),
                      curve: Curves.easeInOut,
                      left: segW * safeIdx,
                      top: 0,
                      bottom: 0,
                      width: segW,
                      child: Container(
                        decoration: BoxDecoration(
                          color: p.hl.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: p.hl.withValues(alpha: 0.34),
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(count, (i) {
                        final item = items[i];
                        final active = i == safeIdx;
                        return Expanded(
                          child: Semantics(
                            selected: active,
                            button: true,
                            label: item.badge > 0 ? '${item.label}, ${item.badge} pending' : item.label,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => onSelected(i),
                              child: SizedBox(
                                height: double.infinity,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  alignment: Alignment.center,
                                  children: [
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          item.icon,
                                          size: 20,
                                          color: active ? p.hlText : p.muted,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          item.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                                            color: active ? p.hlText : p.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (item.badge > 0)
                                      Positioned(
                                        top: 3,
                                        right: 12,
                                        child: Container(
                                          constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                                          padding: const EdgeInsets.symmetric(horizontal: 4.5),
                                          decoration: BoxDecoration(
                                            color: HhColors.red,
                                            borderRadius: BorderRadius.circular(999),
                                            border: Border.all(color: p.surface, width: 1.5),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            '${item.badge}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showThemePickerSheet(BuildContext context, AppState appState) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => AnimatedBuilder(
      animation: appState,
      builder: (ctx, _) {
        final cur = appState.themePalette;
        final activeTokens = HhPaletteTokens.forPalette(cur);
        return Container(
          decoration: BoxDecoration(
            color: activeTokens.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            24 + MediaQuery.of(ctx).viewPadding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: activeTokens.line,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Appearance',
                style: HhTheme.displayStyle(fontSize: 20, color: activeTokens.ink),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose a colour palette for Hostel Finder.',
                style: TextStyle(fontSize: 13.5, color: activeTokens.muted),
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.56,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: HhPaletteId.values.map((id) {
                final t = HhPaletteTokens.forPalette(id);
                final selected = id == cur;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: selected
                        ? (activeTokens.isDark
                            ? activeTokens.hl.withValues(alpha: 0.16)
                            : t.tint)
                        : activeTokens.subtle,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => appState.setThemePalette(id),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 52),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? activeTokens.hl : activeTokens.line,
                            width: selected ? 1.8 : 1.1,
                          ),
                        ),
                        child: Row(
                          children: [
                            _SwatchDot(color: t.ink),
                            const SizedBox(width: 4),
                            _SwatchDot(color: t.hl),
                            const SizedBox(width: 4),
                            _SwatchDot(color: t.page),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                id.label,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: activeTokens.ink,
                                ),
                              ),
                            ),
                            if (selected)
                              Icon(Icons.check_circle_rounded, color: activeTokens.hlText, size: 22),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _SwatchDot extends StatelessWidget {
  final Color color;
  const _SwatchDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.black.withValues(alpha: 0.16)),
      ),
    );
  }
}

/// 2-Second Monotonic Hold-to-Confirm Destructive Dialog (DocuSafe Section 11).
Future<bool> showHoldToConfirmDialog(
  BuildContext context, {
  required String title,
  required String itemName,
  required String consequence,
  String holdLabel = 'Hold to delete · 2s',
  String altConfirmLabel = 'Confirm permanently',
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _HoldToConfirmDialog(
      title: title,
      itemName: itemName,
      consequence: consequence,
      holdLabel: holdLabel,
      altConfirmLabel: altConfirmLabel,
    ),
  );
  return result == true;
}

class _HoldToConfirmDialog extends StatefulWidget {
  final String title;
  final String itemName;
  final String consequence;
  final String holdLabel;
  final String altConfirmLabel;

  const _HoldToConfirmDialog({
    required this.title,
    required this.itemName,
    required this.consequence,
    required this.holdLabel,
    required this.altConfirmLabel,
  });

  @override
  State<_HoldToConfirmDialog> createState() => _HoldToConfirmDialogState();
}

class _HoldToConfirmDialogState extends State<_HoldToConfirmDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _committed = false;
  bool _altChecked = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_committed) {
          _committed = true;
          HapticFeedback.mediumImpact();
          if (mounted) Navigator.of(context).pop(true);
        }
      });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _startHold() {
    if (_committed) return;
    _ctrl.forward(from: 0);
  }

  void _cancelHold() {
    if (_committed) return;
    _ctrl.stop();
    _ctrl.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: HhColors.redBg,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: HhColors.redBorder),
            ),
            child: const Icon(Icons.warning_amber_rounded, color: HhColors.red, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.title,
              style: HhTheme.displayStyle(fontSize: 18, color: p.ink),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.itemName,
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.ink),
              ),
              const SizedBox(height: 6),
              Text(
                widget.consequence,
                style: const TextStyle(fontSize: 13.5, color: HhColors.muted, height: 1.5),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTapDown: (_) => _startHold(),
                onTapUp: (_) => _cancelHold(),
                onTapCancel: _cancelHold,
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (context, _) {
                    final v = _ctrl.value;
                    final remaining = ((1.0 - v) * 2.0).clamp(0.0, 2.0);
                    final isHolding = _ctrl.isAnimating || v > 0;
                    return Container(
                      height: 48,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: HhColors.redBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: HhColors.red, width: 1.5),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: v,
                                heightFactor: 1,
                                child: Container(color: HhColors.red),
                              ),
                            ),
                          ),
                          Text(
                            isHolding
                                ? 'Hold… ${remaining.toStringAsFixed(1)}s'
                                : widget.holdLabel,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: v > 0.45 ? Colors.white : HhColors.redText,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () => setState(() => _altChecked = !_altChecked),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Checkbox(
                          value: _altChecked,
                          activeColor: HhColors.red,
                          onChanged: (v) => setState(() => _altChecked = v == true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Unable to hold? Confirm explicitly instead',
                          style: TextStyle(fontSize: 12, color: HhColors.muted),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_altChecked) ...[
                const SizedBox(height: 8),
                HhButton(
                  label: widget.altConfirmLabel,
                  style: HhButtonStyle.reject,
                  minHeight: 40,
                  fontSize: 13,
                  onPressed: () {
                    if (_committed) return;
                    _committed = true;
                    Navigator.of(context).pop(true);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('Cancel', style: TextStyle(color: p.ink, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

/// Animated Green Circle + Checkmark Trace (DocuSafe Section 09).
class HhAnimatedCheckmark extends StatefulWidget {
  final double size;
  const HhAnimatedCheckmark({super.key, this.size = 56});

  @override
  State<HhAnimatedCheckmark> createState() => _HhAnimatedCheckmarkState();
}

class _HhAnimatedCheckmarkState extends State<HhAnimatedCheckmark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) => CustomPaint(
        size: Size.square(widget.size),
        painter: _CheckPainter(reduced ? 1.0 : _ctrl.value),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double t;
  _CheckPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = HhColors.ok
      ..strokeWidth = size.width * 0.065
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.42;
    final circleT = (t / 0.62).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -1.5708,
      6.2832 * circleT,
      false,
      paint,
    );

    if (t > 0.55) {
      final tickT = ((t - 0.55) / 0.45).clamp(0.0, 1.0);
      final p1 = Offset(size.width * 0.30, size.height * 0.52);
      final p2 = Offset(size.width * 0.44, size.height * 0.66);
      final p3 = Offset(size.width * 0.72, size.height * 0.36);
      final path = Path()..moveTo(p1.dx, p1.dy);
      if (tickT <= 0.45) {
        final f = tickT / 0.45;
        path.lineTo(p1.dx + (p2.dx - p1.dx) * f, p1.dy + (p2.dy - p1.dy) * f);
      } else {
        final f = (tickT - 0.45) / 0.55;
        path.lineTo(p2.dx, p2.dy);
        path.lineTo(p2.dx + (p3.dx - p2.dx) * f, p2.dy + (p3.dy - p2.dy) * f);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CheckPainter oldDelegate) => oldDelegate.t != t;
}

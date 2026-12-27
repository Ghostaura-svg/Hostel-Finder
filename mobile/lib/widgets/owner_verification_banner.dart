import 'package:flutter/material.dart';

import '../theme/hh_theme.dart';

class OwnerVerificationBanner extends StatelessWidget {
  final String status; // 'not_verified' | 'pending' | 'verified' | 'rejected'
  final String note;
  final VoidCallback onVerifyTap;

  const OwnerVerificationBanner({
    super.key,
    required this.status,
    this.note = '',
    required this.onVerifyTap,
  });

  @override
  Widget build(BuildContext context) {
    if (status == 'verified') return const SizedBox.shrink();

    final isPending = status == 'pending';
    final isRejected = status == 'rejected';

    final bgColor = isRejected
        ? HhColors.redBg
        : (isPending ? HhColors.ownerIconBg : HhColors.inspectBg);
    final borderColor = isRejected
        ? HhColors.redBorder
        : (isPending ? const Color(0xFFD0DEEC) : HhColors.inspectBorder);
    final accentColor = isRejected
        ? HhColors.redText
        : (isPending ? HhColors.navy : HhColors.inspectText);
    final iconData = isRejected
        ? Icons.error_outline_rounded
        : (isPending ? Icons.hourglass_top_rounded : Icons.warning_amber_rounded);

    final title = isRejected
        ? 'Verification Rejected'
        : (isPending ? 'Verification Under Review' : 'Account Not Verified');

    final body = isRejected
        ? (note.isNotEmpty
            ? note
            : 'Please review your details and resubmit your verification request.')
        : (isPending
            ? 'Your verification request is being reviewed.'
            : 'Complete your verification to start managing and listing your hostels.');

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(iconData, color: accentColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 12,
                    color: accentColor.withValues(alpha: 0.9),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (!isPending) ...[
            const SizedBox(width: 10),
            TextButton(
              onPressed: onVerifyTap,
              style: TextButton.styleFrom(
                backgroundColor: isRejected ? HhColors.red : HhColors.navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: const Size(0, 34),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                isRejected ? 'Resubmit' : 'Verify Now',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class OwnerVerificationChip extends StatelessWidget {
  final String status;

  const OwnerVerificationChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (status) {
      'verified' => (HhColors.tealSoft, HhColors.tealDark, 'Verified'),
      'pending' => (HhColors.ownerIconBg, HhColors.navy, 'Verification Pending'),
      'rejected' => (HhColors.redBg, HhColors.redText, 'Verification Rejected'),
      _ => (HhColors.amberBg, HhColors.amberText, 'Not Verified'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/hh_theme.dart';
import '../widgets/hh_icons.dart';
import '../widgets/hh_widgets.dart';
import '../widgets/owner_verification_banner.dart';
import 'hostel_detail_screen.dart';
import 'owner_hostel_form_screen.dart';
import 'owner_verify_screen.dart';

class OwnerShell extends StatelessWidget {
  final AppState appState;

  const OwnerShell({super.key, required this.appState});

  void _openVerify(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OwnerVerifyScreen(appState: appState),
      ),
    );
  }

  void _showVerificationRequiredDialog(BuildContext context, String actionLabel) {
    final status = appState.ownerVerificationStatus;
    final isPending = status == 'pending';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isPending ? 'Verification Under Review' : 'Verification Required',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        content: Text(
          isPending
              ? 'Your owner verification request is being reviewed. You can $actionLabel once approved.'
              : 'Complete your hostel owner verification before you can $actionLabel.',
          style: const TextStyle(fontSize: 13.5, color: HhColors.body, height: 1.5),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          if (!isPending)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _openVerify(context);
              },
              child: const Text(
                'Verify Now',
                style: TextStyle(color: HhColors.tealDark, fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }

  void _openForm(BuildContext context, [OwnerListingModel? listing]) {
    if (!appState.isOwnerVerified) {
      _showVerificationRequiredDialog(
        context,
        listing == null ? 'add a hostel' : 'edit hostel details',
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OwnerHostelFormScreen(appState: appState, editing: listing),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = appState;
    final p = HhTheme.of(context);
    final tab = s.ownerTabIndex;
    final pendingAppsCount = s.ownerApplications.where((a) => a.status == 'pending').length;

    return Scaffold(
      backgroundColor: p.page,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: p.hl,
                onRefresh: () => s.refreshOwnerData(),
                child: IndexedStack(
                  index: tab,
                  children: [
                    _buildDashboard(context, s),
                    _buildHostels(context, s),
                    _buildApplications(context, s),
                    _buildProfile(context, s),
                  ],
                ),
              ),
            ),
            // DocuSafe Floating Segmented Pill Bottom Navigation
            HhFloatingPillNav(
              selectedIndex: tab,
              onSelected: s.setOwnerTab,
              items: [
                const HhPillNavItem(label: 'Dashboard', icon: Icons.grid_view_rounded),
                const HhPillNavItem(label: 'My Hostels', icon: Icons.apartment_rounded),
                HhPillNavItem(label: 'Bookings', icon: Icons.inbox_outlined, badge: pendingAppsCount),
                const HhPillNavItem(label: 'Profile', icon: Icons.person_outline_rounded),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---- OWNER DASHBOARD ----
  Widget _buildDashboard(BuildContext context, AppState s) {
    final d = s.ownerDashboard;
    final u = s.user;
    final verifStatus = s.ownerVerificationStatus;
    final pend = s.ownerApplications.where((a) => a.status == 'pending').toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        // Concise Dashboard Header
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, ${u?.firstName ?? 'Owner'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: HhTheme.of(context).ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  OwnerVerificationChip(status: verifStatus),
                ],
              ),
            ),
            _CircleActionBtn(
              icon: HhIcons.bell(size: 18),
              hasDot: s.unreadNotifications > 0,
              dotColor: HhColors.red,
              onTap: () => showNotificationsSheet(context, s),
            ),
          ],
        ),

        const SizedBox(height: 14),
        OwnerVerificationBanner(
          status: verifStatus,
          note: s.ownerVerificationNote,
          onVerifyTap: () => _openVerify(context),
        ),

        // Compact 2-Column Statistics Grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.72,
          children: [
            _CompactStatCard(
              icon: Icons.apartment_rounded,
              value: '${d.totalListings}',
              label: 'Total Hostels',
            ),
            _CompactStatCard(
              icon: Icons.meeting_room_outlined,
              value: '${d.totalRooms}',
              label: 'Total Rooms',
            ),
            _CompactStatCard(
              icon: Icons.door_front_door_outlined,
              value: '${d.availableSingleRooms}',
              label: 'Available Rooms',
            ),
            _CompactStatCard(
              icon: Icons.bed_outlined,
              value: '${d.availableSharedBeds}',
              label: 'Available Beds',
            ),
            _CompactStatCard(
              icon: Icons.assignment_outlined,
              value: '${d.totalApps}',
              label: 'Total Bookings',
            ),
            _CompactStatCard(
              icon: Icons.pending_actions_outlined,
              value: '${d.pendingApps}',
              label: 'Pending Bookings',
              highlight: d.pendingApps > 0,
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Empty State or Hostels Summary
        if (s.ownerListings.isEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            decoration: BoxDecoration(
              color: HhTheme.of(context).subtle,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HhTheme.of(context).line),
            ),
            child: Column(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: HhColors.line),
                  ),
                  alignment: Alignment.center,
                  child: HhIcons.building(color: '#2C7D74', size: 22),
                ),
                const SizedBox(height: 12),
                const Text(
                  'No Hostels Added Yet',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: HhColors.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  s.isOwnerVerified
                      ? 'Your hostels will appear here once you add them.'
                      : (verifStatus == 'pending'
                          ? 'Your verification is under review. You can add hostels once approved.'
                          : 'Complete your account verification to add and manage your hostels.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: HhColors.muted, height: 1.45),
                ),
                const SizedBox(height: 16),
                if (s.isOwnerVerified)
                  HhButton(
                    label: 'Add Hostel',
                    icon: HhIcons.plus(color: '#fff', size: 17),
                    minHeight: 46,
                    onPressed: () => _openForm(context),
                  )
                else if (verifStatus != 'pending')
                  HhButton(
                    label: verifStatus == 'rejected' ? 'Resubmit Verification' : 'Verify Account',
                    style: HhButtonStyle.navy,
                    minHeight: 46,
                    onPressed: () => _openVerify(context),
                  ),
              ],
            ),
          ),
        ] else ...[
          // Compact Quick Actions Bar
          Row(
            children: [
              Expanded(
                child: HhButton(
                  label: 'Add Hostel',
                  icon: HhIcons.plus(color: '#fff', size: 17),
                  minHeight: 46,
                  fontSize: 14,
                  onPressed: () => _openForm(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: HhButton(
                  label: 'My Hostels',
                  style: HhButtonStyle.ghost,
                  minHeight: 46,
                  fontSize: 14,
                  onPressed: () => s.setOwnerTab(1),
                ),
              ),
            ],
          ),

          if (d.views > 0 || d.contactClicks > 0) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: HhColors.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _MiniMetric(label: 'Listing Views', value: '${d.views}'),
                  ),
                  Container(width: 1, height: 28, color: HhColors.line),
                  Expanded(
                    child: _MiniMetric(label: 'Contact Clicks', value: '${d.contactClicks}'),
                  ),
                  Container(width: 1, height: 28, color: HhColors.line),
                  Expanded(
                    child: _MiniMetric(label: 'Direct Calls', value: '${d.callClicks}'),
                  ),
                ],
              ),
            ),
          ],

          // Pending Bookings preview
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pending Bookings',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: HhColors.ink),
                ),
              ),
              if (pend.isNotEmpty)
                GestureDetector(
                  onTap: () => s.setOwnerTab(2),
                  child: const Text(
                    'View all',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: HhColors.tealDark),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (pend.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                color: HhColors.soft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: HhColors.line),
              ),
              child: const Text(
                'No pending booking requests right now.',
                style: TextStyle(fontSize: 13, color: HhColors.muted),
              ),
            )
          else
            ...pend.take(2).map((a) => _OwnerAppCard(app: a, compact: true)),
        ],
      ],
    );
  }

  // ---- MY HOSTELS TAB ----
  Widget _buildHostels(BuildContext context, AppState s) {
    final verifStatus = s.ownerVerificationStatus;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'My Hostels',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.5),
              ),
            ),
            if (s.ownerListings.isNotEmpty)
              TextButton.icon(
                onPressed: () => _openForm(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Hostel', style: TextStyle(fontWeight: FontWeight.w700)),
                style: TextButton.styleFrom(
                  foregroundColor: s.isOwnerVerified ? HhColors.tealDark : HhColors.muted,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        OwnerVerificationBanner(
          status: verifStatus,
          note: s.ownerVerificationNote,
          onVerifyTap: () => _openVerify(context),
        ),
        if (s.ownerListings.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            decoration: BoxDecoration(
              color: HhColors.soft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HhColors.line),
            ),
            child: Column(
              children: [
                HhIcons.building(color: '#2C7D74', size: 28),
                const SizedBox(height: 10),
                const Text(
                  'No Hostels Added Yet',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: HhColors.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  s.isOwnerVerified
                      ? 'Your hostels will appear here once you add them.'
                      : 'Verify your owner account to start listing your hostels.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: HhColors.muted),
                ),
                const SizedBox(height: 16),
                HhButton(
                  label: s.isOwnerVerified ? 'Add Hostel' : 'Verify Now',
                  style: s.isOwnerVerified ? HhButtonStyle.teal : HhButtonStyle.navy,
                  minHeight: 46,
                  onPressed: () => s.isOwnerVerified ? _openForm(context) : _openVerify(context),
                ),
              ],
            ),
          )
        else ...[
          ...s.ownerListings.map((l) => _OwnerListingCard(
                listing: l,
                onPreview: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => HostelDetailScreen(appState: s, hostelId: l.id),
                  ),
                ),
                onEdit: () => _openForm(context, l),
                onTogglePause: () async {
                  if (!s.isOwnerVerified) {
                    _showVerificationRequiredDialog(context, 'update hostel visibility');
                    return;
                  }
                  try {
                    final msg = await s.toggleOwnerPause(l);
                    if (context.mounted) showHhToast(context, msg);
                  } catch (e) {
                    if (context.mounted) showHhToast(context, e.toString());
                  }
                },
                onDelete: () async {
                  if (!s.isOwnerVerified) {
                    _showVerificationRequiredDialog(context, 'delete a listing');
                    return;
                  }
                  final ok = await showHoldToConfirmDialog(
                    context,
                    title: 'Delete hostel?',
                    itemName: l.name,
                    consequence:
                        'Removing "${l.name}" hides it permanently from Hostel Finder and students will no longer be able to view or apply to it.',
                    holdLabel: 'Hold to delete · 2s',
                    altConfirmLabel: 'Confirm permanent deletion',
                  );
                  if (!ok || !context.mounted) return;
                  try {
                    final msg = await s.deleteOwnerHostel(l.id);
                    if (context.mounted) showHhToast(context, msg);
                  } catch (e) {
                    if (context.mounted) showHhToast(context, e.toString());
                  }
                },
              )),
          const SizedBox(height: 4),
          InkWell(
            onTap: () => _openVerify(context),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: HhColors.navy,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Verification & Promotion',
                          style: TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Request Verified hostel badges or featured placement',
                          style: TextStyle(color: HhColors.cardMutedLight, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: Colors.white, size: 22),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ---- BOOKINGS / APPLICATIONS TAB ----
  Widget _buildApplications(BuildContext context, AppState s) {
    final filters = ['All', 'Pending', 'Accepted', 'Rejected'];
    int countFor(String f) {
      if (f == 'All') return s.ownerApplications.length;
      return s.ownerApplications.where((a) => a.displayStatus == f).length;
    }

    final list = s.ownerApplications.where((a) {
      return s.ownerAppFilter == 'All' || a.displayStatus == s.ownerAppFilter;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        const Text(
          'Bookings & Applications',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.5),
        ),
        const SizedBox(height: 10),
        OwnerVerificationBanner(
          status: s.ownerVerificationStatus,
          note: s.ownerVerificationNote,
          onVerifyTap: () => _openVerify(context),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: filters.map((f) {
            final on = s.ownerAppFilter == f;
            return GestureDetector(
              onTap: () => s.setOwnerAppFilter(f),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: on ? HhColors.navy : Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: on ? HhColors.navy : HhColors.line, width: 1.3),
                ),
                child: Text(
                  '$f (${countFor(f)})',
                  style: TextStyle(
                    color: on ? Colors.white : HhColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        if (list.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            decoration: BoxDecoration(
              color: HhColors.soft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HhColors.line),
            ),
            child: Column(
              children: [
                const Icon(Icons.inbox_outlined, color: HhColors.tealDark, size: 28),
                const SizedBox(height: 10),
                Text(
                  s.ownerAppFilter == 'All'
                      ? 'No Bookings Yet'
                      : 'No ${s.ownerAppFilter} Bookings',
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: HhColors.ink),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Student booking requests will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: HhColors.muted),
                ),
              ],
            ),
          )
        else
          ...list.map(
            (a) => _OwnerAppCard(
              app: a,
              compact: false,
              onCall: a.phone.trim().isNotEmpty
                  ? () => launchExternalPhoneCall(context, a.phone, contactName: a.name)
                  : null,
              onSms: a.phone.trim().isNotEmpty
                  ? () => launchExternalSms(
                        context,
                        a.phone,
                        body: 'Assalam-o-Alaikum ${a.name}, regarding your Hostel Finder booking (${a.reference}) for ${a.hostelName}.',
                      )
                  : null,
              onAccept: () async {
                if (!s.isOwnerVerified) {
                  _showVerificationRequiredDialog(context, 'accept bookings');
                  return;
                }
                try {
                  final msg = await s.decideOwnerApplication(a.id, true);
                  if (context.mounted) showHhToast(context, msg);
                } catch (e) {
                  if (context.mounted) showHhToast(context, e.toString());
                }
              },
              onReject: () async {
                if (!s.isOwnerVerified) {
                  _showVerificationRequiredDialog(context, 'manage bookings');
                  return;
                }
                try {
                  final msg = await s.decideOwnerApplication(a.id, false);
                  if (context.mounted) showHhToast(context, msg);
                } catch (e) {
                  if (context.mounted) showHhToast(context, e.toString());
                }
              },
            ),
          ),
      ],
    );
  }

  // ---- PROFILE TAB ----
  Widget _buildProfile(BuildContext context, AppState s) {
    final u = s.user;
    final verifStatus = s.ownerVerificationStatus;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        const Text(
          'Profile',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.5),
        ),
        const SizedBox(height: 10),
        OwnerVerificationBanner(
          status: verifStatus,
          note: s.ownerVerificationNote,
          onVerifyTap: () => _openVerify(context),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: HhTheme.of(context).cardGradient,
            borderRadius: BorderRadius.circular(18),
            boxShadow: HhShadows.profileCard,
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: HhTheme.of(context).hl,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  u?.avatarLetter ?? 'O',
                  style: TextStyle(color: HhTheme.of(context).btnInk, fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      u?.name ?? 'Hostel Owner',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      (u?.email.isNotEmpty == true ? u!.email : u?.phone) ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: HhColors.cardMutedLight, fontSize: 12.5),
                    ),
                    if (u != null && u.cnicMasked.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'CNIC ${u.cnicMasked}',
                        style: const TextStyle(color: HhColors.cardMutedLight, fontSize: 11.5),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OwnerVerificationChip(status: verifStatus),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: HhTheme.of(context).surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: HhTheme.of(context).line),
          ),
          child: Column(
            children: [
              _OMenuRow(
                icon: HhIcons.shieldCheck(size: 18),
                title: 'Owner Verification & Plans',
                subtitle: verifStatus == 'verified'
                    ? 'Account verified · manage badges & promotions'
                    : (verifStatus == 'pending'
                        ? 'Verification under review'
                        : 'Verify your owner account'),
                onTap: () => _openVerify(context),
              ),
              const Divider(height: 1, color: HhColors.line),
              _OMenuRow(
                icon: HhIcons.profile(color: '#2C7D74', size: 18),
                title: 'Account Settings',
                subtitle: 'Update name, email, phone or password',
                onTap: () => showEditProfileSheet(context, s),
              ),
              const Divider(height: 1, color: HhColors.line),
              _OMenuRow(
                icon: Icon(Icons.palette_outlined, size: 18, color: HhTheme.of(context).hlText),
                title: 'Appearance',
                subtitle: 'Theme: ${s.themePalette.label}',
                onTap: () => showThemePickerSheet(context, s),
              ),
              const Divider(height: 1, color: HhColors.line),
              _OMenuRow(
                icon: HhIcons.help(size: 18),
                title: 'Help & Support',
                subtitle: 'Contact the Hostel Finder team',
                onTap: () => showSupportSheet(context, s),
              ),
              const Divider(height: 1, color: HhColors.line),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: HhColors.tealSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: HhIcons.bell(color: '#2C7D74', size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Notifications',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: HhTheme.of(context).ink),
                      ),
                    ),
                    HhSwitch(
                      value: s.notificationsOn,
                      onChanged: (v) {
                        s.toggleNotifications(v);
                        showHhToast(context, v ? 'Notifications on' : 'Notifications off');
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        HhButton(
          label: 'Log out',
          style: HhButtonStyle.reject,
          icon: HhIcons.logout(),
          minHeight: 48,
          onPressed: () async {
            await s.signOut();
            if (context.mounted) showHhToast(context, 'Logged out');
          },
        ),
      ],
    );
  }
}

class _CircleActionBtn extends StatelessWidget {
  final Widget icon;
  final bool hasDot;
  final Color dotColor;
  final VoidCallback onTap;

  const _CircleActionBtn({
    required this.icon,
    required this.hasDot,
    required this.dotColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: HhColors.line),
            ),
            alignment: Alignment.center,
            child: icon,
          ),
          if (hasDot)
            Positioned(
              top: 5,
              right: 5,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CompactStatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final bool highlight;

  const _CompactStatCard({
    required this.icon,
    required this.value,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: highlight ? p.hl : p.line),
        boxShadow: HhShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: p.tint,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 16, color: p.hlText),
              ),
              const Spacer(),
              Text(
                value,
                style: HhTheme.displayStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: p.ink,
                  tabular: true,
                ),
              ),
            ],
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;

  const _MiniMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: HhColors.ink),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: HhColors.muted, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _OwnerListingCard extends StatelessWidget {
  final OwnerListingModel listing;
  final VoidCallback onPreview;
  final VoidCallback onEdit;
  final VoidCallback onTogglePause;
  final VoidCallback? onDelete;

  const _OwnerListingCard({
    required this.listing,
    required this.onPreview,
    required this.onEdit,
    required this.onTogglePause,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final p = HhTheme.of(context);
    final single = l.singleRoom;
    final doubleR = l.doubleRoom;
    final shared = l.sharedRoom;
    final dorm = l.dormRoom;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: HhHostelImage(src: l.coverPhoto, width: 74, height: 74),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            l.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.ink),
                          ),
                        ),
                        const SizedBox(width: 6),
                        HhStatusChip(l.displayStatus),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${l.area}, ${l.city} · ${l.type}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.muted),
                    ),
                    const SizedBox(height: 6),
                    if (single != null)
                      Text(
                        'Single: ${single.availableRooms}/${single.totalRooms} rooms avail · ${formatPkr(single.monthlyRent)}/room',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.ink),
                      ),
                    if (doubleR != null)
                      Text(
                        'Double: ${doubleR.availableRooms}/${doubleR.totalRooms} rooms avail · ${formatPkr(doubleR.monthlyRent)}/room',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.ink),
                      ),
                    if (shared != null)
                      Text(
                        'Shared: ${shared.availableBeds}/${shared.totalBeds} beds avail · ${formatPkr(shared.monthlyRent)}/bed',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.ink),
                      ),
                    if (dorm != null)
                      Text(
                        'Dorm: ${dorm.availableBeds}/${dorm.totalBeds} beds avail · ${formatPkr(dorm.monthlyRent)}/bed',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.ink),
                      ),
                    if (single == null && doubleR == null && shared == null && dorm == null)
                      Text(
                        '${formatPkr(l.pricePerMonth)}/mo · ${l.availableBeds} beds available',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.ink),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (l.documentStatus != 'none')
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Row(
                children: [
                  HhStatusChip(
                    switch (l.documentStatus) {
                      'approved' => 'Doc approved',
                      'pending' => 'Doc pending review',
                      'rejected' => 'Doc rejected',
                      _ => 'Document',
                    },
                  ),
                ],
              ),
            ),
          if (l.documentStatus == 'rejected' && l.documentNote.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: HhColors.amberBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: HhColors.amberText.withValues(alpha: 0.3)),
              ),
              child: Text(
                'Document review: ${l.documentNote} — tap Edit to upload a clearer photo.',
                style: const TextStyle(color: HhColors.amberText, fontSize: 11.8, fontWeight: FontWeight.w600),
              ),
            ),
          if (l.status == 'rejected' && l.rejectionReason != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: HhColors.redBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: HhColors.redBorder),
              ),
              child: Text(
                'Rejected: ${l.rejectionReason}',
                style: const TextStyle(color: HhColors.redText, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          const SizedBox(height: 11),
          Row(
            children: [
              if (l.status == 'approved') ...[
                Expanded(
                  child: HhButton(
                    label: 'Preview',
                    style: HhButtonStyle.ghost,
                    minHeight: 38,
                    fontSize: 13,
                    onPressed: onPreview,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: HhButton(
                  label: 'Edit Hostel',
                  style: HhButtonStyle.ghost,
                  minHeight: 38,
                  fontSize: 13,
                  onPressed: onEdit,
                ),
              ),
              if (l.status == 'approved' || l.status == 'paused') ...[
                const SizedBox(width: 8),
                Expanded(
                  child: HhButton(
                    label: l.status == 'paused' ? 'Resume' : 'Pause',
                    style: l.status == 'paused' ? HhButtonStyle.navy : HhButtonStyle.ghost,
                    minHeight: 38,
                    fontSize: 13,
                    onPressed: onTogglePause,
                  ),
                ),
              ],
              if (onDelete != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Delete listing',
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, color: HhColors.redText, size: 20),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _OwnerAppCard extends StatelessWidget {
  final OwnerApplicationModel app;
  final bool compact;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final VoidCallback? onCall;
  final VoidCallback? onSms;

  const _OwnerAppCard({
    required this.app,
    required this.compact,
    this.onAccept,
    this.onReject,
    this.onCall,
    this.onSms,
  });

  @override
  Widget build(BuildContext context) {
    final a = app;
    final rows = <(String, String)>[
      ('Hostel', a.hostelName),
      ('Room', a.roomType),
      ('Move-in', a.moveInMonth),
      (a.detailLabel, a.detail),
      if (a.extra.isNotEmpty) (a.extraLabel.isNotEmpty ? a.extraLabel : 'Detail', a.extra),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HhTheme.of(context).surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HhTheme.of(context).line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: HhTheme.of(context).tint, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(
                  a.name.isNotEmpty ? a.name[0].toUpperCase() : 'S',
                  style: TextStyle(color: HhTheme.of(context).hlText, fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.name, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: HhTheme.of(context).ink)),
                    Text(
                      '${a.seekerTypeLabel} · ${a.applied}',
                      style: TextStyle(fontSize: 12, color: HhTheme.of(context).muted),
                    ),
                  ],
                ),
              ),
              HhStatusChip(a.displayStatus),
            ],
          ),
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: HhTheme.of(context).subtle, borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: rows.asMap().entries.map((e) {
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: e.key == 0
                      ? null
                      : BoxDecoration(border: Border(top: BorderSide(color: HhTheme.of(context).line))),
                  child: Row(
                    children: [
                      Text(e.value.$1, style: TextStyle(color: HhTheme.of(context).muted, fontSize: 12)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          e.value.$2,
                          textAlign: TextAlign.right,
                          style: TextStyle(color: HhTheme.of(context).ink, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          if (!compact && (onCall != null || onSms != null)) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (onCall != null)
                  Expanded(
                    child: HhButton(
                      label: 'Call',
                      style: HhButtonStyle.navy,
                      minHeight: 38,
                      fontSize: 12.5,
                      onPressed: onCall,
                    ),
                  ),
                if (onCall != null && onSms != null) const SizedBox(width: 7),
                if (onSms != null)
                  Expanded(
                    child: HhButton(
                      label: 'SMS',
                      style: HhButtonStyle.ghost,
                      minHeight: 38,
                      fontSize: 12.5,
                      onPressed: onSms,
                    ),
                  ),
              ],
            ),
          ],
          if (!compact && a.status == 'pending') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: HhButton(
                    label: 'Reject',
                    style: HhButtonStyle.reject,
                    minHeight: 42,
                    fontSize: 13.5,
                    onPressed: onReject,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: HhButton(
                    label: 'Accept',
                    minHeight: 42,
                    fontSize: 13.5,
                    onPressed: onAccept,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _OMenuRow extends StatelessWidget {
  final Widget icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OMenuRow({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: p.tint, borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: icon,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.ink)),
                  Text(subtitle, style: TextStyle(fontSize: 11.5, color: p.muted)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.muted, size: 20),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/place_search_service.dart';
import '../state/app_state.dart';
import '../theme/hh_theme.dart';
import '../widgets/hh_icons.dart';
import '../widgets/hh_widgets.dart';
import 'auth_screen.dart';
import 'hostel_detail_screen.dart';
import 'location_picker_screen.dart';
import 'owner_register_screen.dart';

class SeekerShell extends StatefulWidget {
  final AppState appState;

  const SeekerShell({super.key, required this.appState});

  @override
  State<SeekerShell> createState() => _SeekerShellState();
}

class _SeekerShellState extends State<SeekerShell> {
  final _homeSearchCtrl = TextEditingController();
  bool _locatingNearby = false;

  static const _cats = ['All', 'Boys', 'Girls', 'Verified'];
  static const _rooms = ['All rooms', 'Single', 'Double', 'Shared', 'Dormitory'];

  @override
  void dispose() {
    _homeSearchCtrl.dispose();
    super.dispose();
  }

  void _syncQuery(String q) {
    widget.appState.setQuery(q);
  }

  Future<void> _openGuestGate({
    required String action,
    String? hostelName,
    PendingGuestIntent? intent,
    String? directPane,
  }) async {
    widget.appState.pendingIntent = intent;
    final choice = await showSignInGateSheet(
      context,
      action: action,
      hostelName: hostelName,
      directPane: directPane,
    );
    if (!mounted || choice == null) {
      widget.appState.pendingIntent = null;
      return;
    }
    if (choice.role == 'owner' && choice.pane == 'signup') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OwnerRegisterScreen(appState: widget.appState),
        ),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AuthScreen(
          appState: widget.appState,
          role: choice.role,
          initialPane: choice.pane,
          onSuccess: choice.role == 'seeker' ? () => _fulfillPendingIntent() : null,
        ),
      ),
    );
  }

  void _fulfillPendingIntent() {
    final intent = widget.appState.pendingIntent;
    widget.appState.pendingIntent = null;
    if (intent == null || !mounted) return;
    if (intent.type == 'view' && intent.hostelId != null) {
      final h = widget.appState.hostels.where((x) => x.id == intent.hostelId).firstOrNull;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => HostelDetailScreen(
            appState: widget.appState,
            hostelId: intent.hostelId!,
            initialHostel: h,
          ),
        ),
      );
    } else if (intent.type == 'save' && intent.hostelId != null) {
      final h = widget.appState.hostels.where((x) => x.id == intent.hostelId).firstOrNull;
      if (h != null) _toggleSave(h);
    }
  }

  void _openHostel(HostelModel h) {
    if (widget.appState.isGuest) {
      _openGuestGate(
        action: 'view this hostel',
        hostelName: h.name,
        intent: PendingGuestIntent(type: 'view', hostelId: h.id),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HostelDetailScreen(
          appState: widget.appState,
          hostelId: h.id,
          initialHostel: h,
        ),
      ),
    );
  }

  Future<void> _toggleSave(HostelModel h) async {
    if (widget.appState.isGuest) {
      _openGuestGate(
        action: 'save this hostel',
        intent: PendingGuestIntent(type: 'save', hostelId: h.id),
      );
      return;
    }
    try {
      final nowSaved = await widget.appState.toggleSave(h);
      if (mounted) {
        showHhToast(context, nowSaved ? 'Saved ${h.name}' : 'Removed ${h.name} from saved');
      }
    } catch (e) {
      if (mounted) showHhToast(context, e.toString());
    }
  }

  Future<void> _triggerSearchNearby(BuildContext sheetCtx, StateSetter setSheetState) async {
    if (_locatingNearby) return;
    setSheetState(() => _locatingNearby = true);
    try {
      final pos = await PlaceSearchService.captureRealLocation(
        context: context,
        forceFresh: true,
      );
      if (pos == null) {
        if (mounted) {
          showHhToast(context, 'Location unavailable — turn on GPS or pick a place on the map.');
        }
        return;
      }
      await widget.appState.setNearbyLocation(pos.latitude, pos.longitude, label: 'My GPS');
      widget.appState.setSeekerTab(0);
      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
      if (mounted) {
        showHhToast(context, 'Showing nearest hostels first');
      }
    } catch (_) {
      if (mounted) {
        showHhToast(context, 'Could not fetch your GPS location. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _locatingNearby = false);
      } else {
        _locatingNearby = false;
      }
      if (sheetCtx.mounted) {
        try {
          setSheetState(() {});
        } catch (_) {}
      }
    }
  }

  Future<void> _openSearchByPlace(BuildContext sheetCtx) async {
    Navigator.pop(sheetCtx);
    final picked = await Navigator.of(context).push<PickedHostelLocation>(
      MaterialPageRoute(
        builder: (_) => const LocationPickerScreen(
          title: 'Search Around Place',
          confirmLabel: 'Show Nearest Hostels',
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final label = picked.area.isNotEmpty ? picked.area : picked.city;
    await widget.appState.setNearbyLocation(
      picked.latitude,
      picked.longitude,
      label: label,
    );
    widget.appState.setSeekerTab(0);
    if (mounted) {
      showHhToast(context, 'Sorted nearest to $label');
    }
  }

  Future<void> _openFilterSheet(AppState s) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) => AnimatedBuilder(
        animation: s,
        builder: (sheetCtx, _) {
          final p = HhTheme.of(sheetCtx);
          final cityChoices = ['All', ...s.cities];
          return StatefulBuilder(
            builder: (sheetCtx, setSheetState) {
              return Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetCtx).size.height * 0.88,
                ),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 42,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: p.line,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
                      child: Row(
                        children: [
                          Text(
                            'Filter Hostels',
                            style: HhTheme.displayStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: p.ink,
                            ),
                          ),
                          const Spacer(),
                          if (s.activeFilterCount > 0)
                            TextButton(
                              onPressed: () {
                                _homeSearchCtrl.clear();
                                s.resetFilters();
                                s.refreshHostels();
                              },
                              child: Text(
                                'Reset',
                                style: TextStyle(
                                  color: p.hlText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetCtx),
                            icon: Icon(Icons.close_rounded, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: p.line),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Search Nearby (Real GPS)
                            InkWell(
                              onTap: _locatingNearby
                                  ? null
                                  : () => _triggerSearchNearby(sheetCtx, setSheetState),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                                decoration: BoxDecoration(
                                  color: s.nearbyActive ? p.tint : p.subtle,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: s.nearbyActive ? p.hl : p.line,
                                    width: s.nearbyActive ? 1.6 : 1.2,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: s.nearbyActive ? p.hl : p.surface,
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      alignment: Alignment.center,
                                      child: _locatingNearby
                                          ? SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: s.nearbyActive ? p.btnInk : p.hlText,
                                              ),
                                            )
                                          : Icon(
                                              Icons.my_location_rounded,
                                              size: 19,
                                              color: s.nearbyActive ? p.btnInk : p.hlText,
                                            ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            s.nearbyActive
                                                ? (s.nearbyLabel != null && s.nearbyLabel != 'My GPS'
                                                    ? 'Near ${s.nearbyLabel}'
                                                    : 'Nearby GPS active')
                                                : 'Search Nearby',
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              color: p.ink,
                                            ),
                                          ),
                                          Text(
                                            s.nearbyActive
                                                ? 'Sorted nearest to farthest'
                                                : 'Use your GPS to sort nearest to farthest',
                                            style: TextStyle(fontSize: 12, color: p.muted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (s.nearbyActive)
                                      TextButton(
                                        onPressed: () {
                                          s.clearNearby();
                                          setSheetState(() {});
                                        },
                                        child: Text(
                                          'Clear',
                                          style: TextStyle(
                                            color: p.hlText,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      )
                                    else
                                      Icon(Icons.chevron_right_rounded, color: p.muted),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            // Google-style Search Any City / University / Campus on Map
                            InkWell(
                              onTap: () => _openSearchByPlace(sheetCtx),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: p.subtle,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: p.line, width: 1.2),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: p.surface,
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(Icons.map_outlined, size: 19, color: p.hlText),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Search Any Place on Map',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: p.ink,
                                            ),
                                          ),
                                          Text(
                                            'Any city, campus, sector or road in Pakistan',
                                            style: TextStyle(fontSize: 11.8, color: p.muted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(Icons.chevron_right_rounded, color: p.muted),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Category
                            _FilterLabel('CATEGORY', p),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: _cats
                                  .map((c) => _ChipPill(
                                        label: c,
                                        selected: !s.savedOnlyFilter && s.selectedCat == c,
                                        activeColor: p.hl,
                                        activeTextColor: p.btnInk,
                                        onTap: () => s.setCategory(c),
                                      ))
                                  .toList(),
                            ),
                            const SizedBox(height: 18),

                            // City
                            _FilterLabel('CITY', p),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: cityChoices
                                  .map((c) => _ChipPill(
                                        label: c,
                                        selected: s.selectedCity == c,
                                        activeColor: p.isDark ? p.hl : p.ink,
                                        activeTextColor: p.isDark ? p.btnInk : Colors.white,
                                        onTap: () => s.setCity(c),
                                      ))
                                  .toList(),
                            ),
                            const SizedBox(height: 18),

                            // Room Type
                            _FilterLabel('ROOM TYPE', p),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: _rooms
                                  .map((r) => _ChipPill(
                                        label: r,
                                        selected: s.selectedRoom == r,
                                        activeColor: p.isDark ? p.hl : p.ink,
                                        activeTextColor: p.isDark ? p.btnInk : Colors.white,
                                        onTap: () => s.setRoom(r),
                                      ))
                                  .toList(),
                            ),
                            const SizedBox(height: 18),

                            // Sort
                            _FilterLabel('SORT BY', p),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: s.sort,
                              dropdownColor: p.surface,
                              style: TextStyle(color: p.ink, fontSize: 14, fontWeight: FontWeight.w600),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: p.subtle,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(color: p.line, width: 1.3),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(color: p.line, width: 1.3),
                                ),
                              ),
                              items: [
                                const DropdownMenuItem(value: 'recommended', child: Text('Recommended')),
                                if (s.nearbyActive)
                                  const DropdownMenuItem(value: 'nearest', child: Text('Nearest to me')),
                                const DropdownMenuItem(value: 'price-low', child: Text('Price: Low to High')),
                                const DropdownMenuItem(value: 'price-high', child: Text('Price: High to Low')),
                                const DropdownMenuItem(value: 'rating', child: Text('Highest Rated')),
                              ],
                              onChanged: (v) {
                                if (v != null) s.setSort(v);
                              },
                            ),
                            const SizedBox(height: 18),

                            // Max Price
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Maximum monthly rent',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.ink),
                                ),
                                Text(
                                  s.maxPrice >= 50000 ? 'Any price' : formatPkr(s.maxPrice),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: p.hlText,
                                  ),
                                ),
                              ],
                            ),
                            SliderTheme(
                              data: SliderTheme.of(sheetCtx).copyWith(
                                activeTrackColor: p.hl,
                                inactiveTrackColor: p.line,
                                thumbColor: p.hl,
                                overlayColor: p.hl.withValues(alpha: 0.16),
                              ),
                              child: Slider(
                                min: 8000,
                                max: 50000,
                                divisions: 42,
                                value: s.maxPrice.clamp(8000, 50000).toDouble(),
                                onChanged: (v) => s.setMaxPrice(v.round()),
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Rs 8,000', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.muted)),
                                Text('Rs 50,000+', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.muted)),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Verified only switch
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Verified hostels only',
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.ink),
                                      ),
                                      Text(
                                        'Listings checked by Hostel Finder',
                                        style: TextStyle(fontSize: 12, color: p.muted),
                                      ),
                                    ],
                                  ),
                                ),
                                HhSwitch(
                                  value: s.verifiedOnly,
                                  onChanged: s.setVerifiedOnly,
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Saved quick-filter option (closes sheet and filters directly on Home)
                            InkWell(
                              onTap: () {
                                if (s.isGuest) {
                                  Navigator.pop(sheetCtx);
                                  _openGuestGate(action: 'filter saved hostels');
                                  return;
                                }
                                s.setSavedOnlyFilter(!s.savedOnlyFilter);
                                s.setSeekerTab(0);
                                Navigator.pop(sheetCtx);
                                if (mounted && s.savedOnlyFilter) {
                                  showHhToast(context, 'Showing saved hostels on Home');
                                }
                              },
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                                decoration: BoxDecoration(
                                  color: s.savedOnlyFilter ? p.tint : p.subtle,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: s.savedOnlyFilter ? p.hl : p.line,
                                    width: s.savedOnlyFilter ? 1.6 : 1.2,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      s.savedOnlyFilter
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      size: 20,
                                      color: s.savedOnlyFilter ? p.hlText : p.ink,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Saved',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: p.ink,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      s.isGuest
                                          ? 'Sign in'
                                          : (s.savedOnlyFilter ? 'Active on Home' : '${s.savedIds.length} saved'),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: s.savedOnlyFilter ? p.hlText : p.muted,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(Icons.chevron_right_rounded, size: 18, color: p.muted),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        10,
                        20,
                        16 + MediaQuery.of(sheetCtx).viewPadding.bottom,
                      ),
                      child: HhButton(
                        label: 'Show Results',
                        onPressed: () {
                          s.setSeekerTab(0);
                          Navigator.pop(sheetCtx);
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.appState;
    final p = HhTheme.of(context);
    final tab = s.seekerTabIndex;
    final savedCount = s.isGuest ? 0 : s.savedIds.length;
    final pendingApps = s.isGuest
        ? 0
        : s.seekerApplications.where((a) => a.status.toLowerCase() == 'pending').length;

    return Scaffold(
      backgroundColor: p.page,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: p.hl,
                onRefresh: () async {
                  await Future.wait([
                    s.refreshHostels(),
                    if (s.isSeeker) s.refreshSeekerData(),
                  ]);
                },
                child: IndexedStack(
                  index: tab,
                  children: [
                    _buildHomeTab(s, p),
                    _buildAppliedTab(s, p),
                    _buildSavedTab(s, p),
                    _buildProfileTab(s, p),
                  ],
                ),
              ),
            ),

            // Floating Frosted Pill Navigation: Home · Applied · Saved · Profile
            HhFloatingPillNav(
              selectedIndex: tab,
              onSelected: s.setSeekerTab,
              items: [
                const HhPillNavItem(label: 'Home', icon: Icons.home_outlined),
                HhPillNavItem(
                  label: 'Applied',
                  icon: Icons.assignment_turned_in_outlined,
                  badge: pendingApps,
                ),
                HhPillNavItem(
                  label: 'Saved',
                  icon: Icons.favorite_border_rounded,
                  badge: savedCount,
                ),
                const HhPillNavItem(label: 'Profile', icon: Icons.person_outline_rounded),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---- HOME TAB ----
  Widget _buildHomeTab(AppState s, HhPaletteTokens p) {
    final list = s.filteredHostels(forSearch: false);
    final heading = s.savedOnlyFilter
        ? 'Saved hostels'
        : s.nearbyActive
            ? (s.nearbyLabel != null && s.nearbyLabel != 'My GPS'
                ? 'Near ${s.nearbyLabel}'
                : 'Nearest hostels')
            : s.selectedCity == 'All'
                ? 'Popular hostels'
                : 'Hostels in ${s.selectedCity}';

    final activeTags = <(String, VoidCallback)>[
      if (s.savedOnlyFilter) ('Saved only', () => s.setSavedOnlyFilter(false)),
      if (s.nearbyActive)
        (
          s.nearbyLabel != null && s.nearbyLabel != 'My GPS'
              ? 'Near ${s.nearbyLabel}'
              : 'Nearest GPS',
          () => s.clearNearby(),
        ),
      if (s.selectedCity != 'All') (s.selectedCity, () => s.setCity('All')),
      if (s.selectedRoom != 'All rooms') (s.selectedRoom, () => s.setRoom('All rooms')),
      if (s.maxPrice < 50000) ('Up to ${formatPkr(s.maxPrice)}', () => s.setMaxPrice(50000)),
      if (s.verifiedOnly) ('Verified only', () => s.setVerifiedOnly(false)),
      if (s.sort != 'recommended' && s.sort != 'nearest')
        (
          switch (s.sort) {
            'price-low' => 'Price: Low–High',
            'price-high' => 'Price: High–Low',
            'rating' => 'Highest Rated',
            _ => s.sort,
          },
          () => s.setSort('recommended'),
        ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        // Top Header: Hostel Finder Brand Logo (left) + Bell + Avatar (right)
        Row(
          children: [
            HhIcons.brandMark(size: 38, primary: p.ink, accent: p.hl),
            const SizedBox(width: 9),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Hostel',
                  style: HhTheme.displayStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    height: 0.96,
                    letterSpacing: -0.35,
                    color: p.ink,
                  ),
                ),
                Text(
                  'Finder',
                  style: HhTheme.displayStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    height: 0.98,
                    letterSpacing: -0.35,
                    color: p.hlText,
                  ),
                ),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: () {
                if (s.isGuest) {
                  _openGuestGate(action: 'get application updates');
                  return;
                }
                showNotificationsSheet(context, s);
              },
              child: Stack(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: p.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.line),
                    ),
                    alignment: Alignment.center,
                    child: Icon(Icons.notifications_none_rounded, size: 20, color: p.ink),
                  ),
                  if (!s.isGuest && s.unreadNotifications > 0)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: HhColors.red,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.surface, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => s.setSeekerTab(3),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.isDark ? p.hl : p.ink,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(color: Color(0x33101C2C), blurRadius: 14, offset: Offset(0, 5)),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  s.isGuest ? 'G' : (s.user?.avatarLetter ?? 'S'),
                  style: TextStyle(
                    color: p.isDark ? p.btnInk : Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Admin announcement banner
        if (s.settings.bannerMessage.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: p.tint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              s.settings.bannerMessage,
              style: TextStyle(
                color: p.ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],

        // Guest banner OR greeting
        if (s.isGuest)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: p.isDark ? p.subtle : HhColors.inspectBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.isDark ? p.line : HhColors.inspectBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Guest — sign in to view a hostel.',
                    style: TextStyle(
                      color: p.isDark ? p.ink : HhColors.inspectText,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _openGuestGate(
                    action: 'view and apply for hostels',
                    directPane: 'login',
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: p.isDark ? p.hl : p.ink,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Sign in',
                      style: TextStyle(
                        color: p.isDark ? p.btnInk : Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
            child: Text(
              'Assalam-o-Alaikum, ${s.user?.firstName ?? 'Seeker'}',
              style: TextStyle(
                color: p.ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

        // Pill Search Box + Filter Sheet Button
        _SearchPill(
          controller: _homeSearchCtrl,
          placeholder: 'Search hostel, area or city',
          filterCount: s.activeFilterCount,
          onChanged: _syncQuery,
          onClear: () => _syncQuery(''),
          onFilterTap: () => _openFilterSheet(s),
        ),
        const SizedBox(height: 11),

        // Quick Category Chips (Under 15k removed — max rent is inside Filter sheet)
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _cats.map((c) {
            final on = !s.savedOnlyFilter && s.selectedCat == c;
            return _ChipPill(
              label: c,
              selected: on,
              activeColor: p.hl,
              activeTextColor: p.btnInk,
              onTap: () => s.setCategory(c),
            );
          }).toList(),
        ),

        if (activeTags.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: activeTags
                .map(
                  (t) => GestureDetector(
                    onTap: t.$2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: p.tint,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.hl.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            t.$1,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: p.hlText,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.close_rounded, size: 13.5, color: p.hlText),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
        const SizedBox(height: 14),

        // Section Heading + Count
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              heading,
              style: HhTheme.displayStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.35,
                color: p.ink,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${list.length} ${list.length == 1 ? 'hostel' : 'hostels'}',
              style: TextStyle(
                fontSize: 13,
                color: p.muted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),

        if (s.settings.maintenanceMode)
          const HhEmptyState(
            title: 'Under maintenance',
            text: 'Hostel Finder is undergoing scheduled maintenance. Please check back shortly.',
          )
        else if (s.loadingHostels && list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator(color: p.hl)),
          )
        else if (s.lastError != null && list.isEmpty)
          HhEmptyState(
            title: 'Unable to load hostels',
            text: s.lastError!,
            actionLabel: 'Try again',
            onAction: () => s.refreshHostels(),
          )
        else if (list.isEmpty)
          HhEmptyState(
            title: s.savedOnlyFilter ? 'No saved hostels match' : 'No hostels found',
            text: s.savedOnlyFilter
                ? 'Save a hostel or clear the Saved filter to browse all hostels.'
                : 'Try a different search, or adjust your filters.',
            actionLabel: 'Clear search & filters',
            onAction: () {
              _homeSearchCtrl.clear();
              s.resetFilters();
              s.refreshHostels();
              showHhToast(context, 'Filters cleared');
            },
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              mainAxisExtent: (s.nearbyActive || list.any((h) => h.distanceKm != null)) ? 216 : 188,
            ),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final h = list[i];
              return HhHostelCard(
                hostel: h,
                isSaved: !s.isGuest && s.savedIds.contains(h.id),
                onTap: () => _openHostel(h),
                onToggleSave: () => _toggleSave(h),
              );
            },
          ),
      ],
    );
  }

  // ---- APPLIED TAB (replaces Search tab) ----
  Widget _buildAppliedTab(AppState s, HhPaletteTokens p) {
    final apps = s.seekerApplications;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        Text(
          'Applied hostels',
          style: HhTheme.displayStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          s.isGuest
              ? 'Sign in to track your hostel applications'
              : '${apps.length} ${apps.length == 1 ? 'application' : 'applications'} submitted',
          style: TextStyle(fontSize: 13.5, color: p.muted),
        ),
        const SizedBox(height: 14),
        if (s.isGuest)
          HhEmptyState(
            title: 'Sign in to track applications',
            text: 'Create a free seeker account to apply for hostels and follow owner updates.',
            actionLabel: 'Sign in',
            onAction: () => _openGuestGate(action: 'view your applications'),
          )
        else if (apps.isEmpty)
          HhEmptyState(
            title: 'No applications yet',
            text: 'When you apply for a hostel, it will appear here with its status.',
            actionLabel: 'Browse hostels',
            onAction: () => s.setSeekerTab(0),
          )
        else
          ...apps.map(
            (a) => Container(
              margin: const EdgeInsets.only(bottom: 11),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.line, width: 1.15),
                boxShadow: HhShadows.card,
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HostelDetailScreen(appState: s, hostelId: a.hostelId),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: HhHostelImage(src: a.coverPhoto, width: 68, height: 64),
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
                                      a.hostelName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: p.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  HhStatusChip(a.status),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${a.area}, ${a.city} · ${a.roomType}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12.5, color: p.muted),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Move-in: ${a.moveInMonth} · Ref ${a.reference}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.muted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${a.seekerTypeLabel} · ${a.detail}${a.extra.isNotEmpty ? ' (${a.extra})' : ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.8,
                                  color: p.hlText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ---- SAVED TAB ----
  Widget _buildSavedTab(AppState s, HhPaletteTokens p) {
    final saved = s.savedHostels;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        Text(
          'Saved hostels',
          style: HhTheme.displayStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 4),
        if (!s.isGuest)
          Text(
            '${saved.length} ${saved.length == 1 ? 'hostel' : 'hostels'} shortlisted',
            style: TextStyle(fontSize: 13.5, color: p.muted),
          ),
        const SizedBox(height: 14),
        if (s.isGuest)
          HhEmptyState(
            title: 'Sign in to save hostels',
            text: 'Create a free account to save hostels and apply.',
            actionLabel: 'Sign in',
            onAction: () => _openGuestGate(action: 'view and apply for hostels'),
          )
        else if (saved.isEmpty)
          HhEmptyState(
            title: 'Nothing saved yet',
            text: 'Tap the heart on any hostel to shortlist it here and compare later.',
            actionLabel: 'Explore hostels',
            onAction: () => s.setSeekerTab(0),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              mainAxisExtent: saved.any((h) => h.distanceKm != null) ? 216 : 188,
            ),
            itemCount: saved.length,
            itemBuilder: (_, i) {
              final h = saved[i];
              return HhHostelCard(
                hostel: h,
                isSaved: true,
                onTap: () => _openHostel(h),
                onToggleSave: () => _toggleSave(h),
              );
            },
          ),
      ],
    );
  }

  // ---- PROFILE TAB ----
  Widget _buildProfileTab(AppState s, HhPaletteTokens p) {
    if (s.isGuest) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          Text(
            'Profile',
            style: HhTheme.displayStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 3),
          Text('Browsing as guest', style: TextStyle(fontSize: 13.5, color: p.muted)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            decoration: BoxDecoration(
              gradient: p.cardGradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: HhShadows.profileCard,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sign in to view a hostel',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Guests can see the hostel list. Sign in to view full room prices, save hostels, and apply to owners.',
                  style: TextStyle(
                    color: Color(0xFFC9DCE2),
                    fontSize: 13.5,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 18),
                HhButton(
                  label: 'Sign in',
                  onPressed: () => _openGuestGate(
                    action: 'view and apply for hostels',
                    directPane: 'login',
                  ),
                ),
                const SizedBox(height: 10),
                HhButton(
                  label: 'Create account',
                  style: HhButtonStyle.ghost,
                  onPressed: () => _openGuestGate(
                    action: 'view and apply for hostels',
                    directPane: 'signup',
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final u = s.user;
    final subParts = <String>[
      'Seeker account',
      if (u?.seekerTypeLabel != null) u!.seekerTypeLabel!,
      if (u != null && u.detail.isNotEmpty) u.detail,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        Text(
          'Profile',
          style: HhTheme.displayStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 3),
        Text(subParts.join(' · '), style: TextStyle(fontSize: 13.5, color: p.muted)),
        const SizedBox(height: 14),

        // Active-Palette Profile Card
        Container(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
          decoration: BoxDecoration(
            gradient: p.cardGradient,
            borderRadius: BorderRadius.circular(22),
            boxShadow: HhShadows.profileCard,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: p.hl,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.45), width: 2.2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      u?.avatarLetter ?? 'S',
                      style: TextStyle(
                        color: p.btnInk,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          u?.name ?? 'Seeker',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          (u?.email.isNotEmpty == true ? u!.email : u?.phone) ?? '',
                          style: const TextStyle(color: HhColors.cardMutedLight, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                    ),
                    child: const Text(
                      'SEEKER',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _ProfileStat(value: '${s.savedIds.length}', label: 'Saved'),
                  const SizedBox(width: 10),
                  _ProfileStat(value: '${s.seekerApplications.length}', label: 'Applied'),
                  const SizedBox(width: 10),
                  _ProfileStat(value: '${s.cities.length}', label: 'Cities'),
                ],
              ),
            ],
          ),
        ),

        // Menu card
        Container(
          margin: const EdgeInsets.only(top: 16),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.line),
            boxShadow: HhShadows.card,
          ),
          child: Column(
            children: [
              _MenuRow(
                icon: Icon(Icons.assignment_turned_in_outlined, size: 19, color: p.hlText),
                title: 'Applied hostels',
                subtitle: s.seekerApplications.isEmpty
                    ? 'Track your submitted applications'
                    : '${s.seekerApplications.length} submitted',
                onTap: () => s.setSeekerTab(1),
              ),
              Divider(height: 1, color: p.line),
              _MenuRow(
                icon: Icon(Icons.person_outline_rounded, size: 19, color: p.hlText),
                title: 'Edit profile & password',
                subtitle: 'Update email, phone number or password',
                onTap: () => showEditProfileSheet(context, s),
              ),
              Divider(height: 1, color: p.line),
              _MenuRow(
                icon: Icon(Icons.favorite_border_rounded, size: 19, color: p.hlText),
                title: 'Saved hostels',
                subtitle: 'Hostels you shortlisted',
                onTap: () => s.setSeekerTab(2),
              ),
              Divider(height: 1, color: p.line),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.tint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Icon(Icons.notifications_none_rounded, size: 19, color: p.hlText),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notifications',
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.ink),
                          ),
                          Text(
                            'Application updates from owners',
                            style: TextStyle(fontSize: 12, color: p.muted),
                          ),
                        ],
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
              Divider(height: 1, color: p.line),
              _MenuRow(
                icon: Icon(Icons.palette_outlined, size: 19, color: p.hlText),
                title: 'Appearance',
                subtitle: 'Theme: ${s.themePalette.label}',
                onTap: () => showThemePickerSheet(context, s),
              ),
              Divider(height: 1, color: p.line),
              _MenuRow(
                icon: Icon(Icons.help_outline_rounded, size: 19, color: p.hlText),
                title: 'Help & support',
                subtitle: 'Send a request to the Hostel Finder team',
                onTap: () => showSupportSheet(context, s),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        HhButton(
          label: 'Log out',
          style: HhButtonStyle.reject,
          icon: HhIcons.logout(),
          minHeight: 50,
          onPressed: () async {
            await s.signOut();
            if (mounted) showHhToast(context, 'Logged out');
          },
        ),
      ],
    );
  }
}

class _FilterLabel extends StatelessWidget {
  final String text;
  final HhPaletteTokens p;

  const _FilterLabel(this.text, this.p);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: p.muted,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _SearchPill extends StatelessWidget {
  final TextEditingController controller;
  final String placeholder;
  final int filterCount;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onFilterTap;

  const _SearchPill({
    required this.controller,
    required this.placeholder,
    required this.filterCount,
    required this.onChanged,
    required this.onClear,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 5, 5, 5),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.line, width: 1.2),
        boxShadow: HhShadows.pill,
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: p.muted, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: TextStyle(fontSize: 14.5, color: p.ink),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: placeholder,
                hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.72), fontSize: 14.5),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                controller.clear();
                onClear();
              },
              child: Container(
                width: 30,
                height: 30,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(color: p.subtle, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Icon(Icons.close_rounded, size: 16, color: p.muted),
              ),
            ),
          GestureDetector(
            onTap: onFilterTap,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: p.actionGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: p.hl.withValues(alpha: 0.34),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Icon(Icons.tune_rounded, size: 20, color: p.btnInk),
                ),
                if (filterCount > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: p.ink,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.surface, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$filterCount',
                        style: TextStyle(
                          color: p.page,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final Color activeTextColor;
  final VoidCallback onTap;

  const _ChipPill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.activeTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor : p.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? activeColor : p.line,
            width: 1.35,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? activeTextColor : p.ink,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String value;
  final String label;

  const _ProfileStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: HhColors.cardMutedLight, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final Widget icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: p.tint,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: icon,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.ink),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: p.muted),
                  ),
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

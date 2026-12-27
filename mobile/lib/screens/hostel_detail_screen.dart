import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/place_search_service.dart';
import '../state/app_state.dart';
import '../theme/hh_theme.dart';
import '../widgets/hh_icons.dart';
import '../widgets/hh_widgets.dart';
import '../widgets/hostel_map_widget.dart';
import 'apply_screen.dart';

class HostelDetailScreen extends StatefulWidget {
  final AppState appState;
  final int hostelId;
  final HostelModel? initialHostel;

  const HostelDetailScreen({
    super.key,
    required this.appState,
    required this.hostelId,
    this.initialHostel,
  });

  @override
  State<HostelDetailScreen> createState() => _HostelDetailScreenState();
}

class _HostelDetailScreenState extends State<HostelDetailScreen> {
  HostelModel? _hostel;
  bool _loading = true;
  String? _error;
  int _photoIdx = 0;
  bool _mapTouching = false;

  @override
  void initState() {
    super.initState();
    _hostel = widget.initialHostel;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    try {
      final h = await widget.appState.api.fetchHostelDetail(widget.hostelId);
      if (mounted) {
        setState(() {
          _hostel = h;
          _loading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = _hostel == null ? e.toString() : null;
        });
      }
    }
  }

  Future<void> _openWriteReviewSheet(HostelModel h) async {
    int rating = 5;
    final commentCtrl = TextEditingController();
    bool busy = false;
    String? err;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            padding: EdgeInsets.fromLTRB(22, 14, 22, 24 + MediaQuery.of(ctx).viewPadding.bottom),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(color: HhColors.dashed, borderRadius: BorderRadius.circular(99)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Review ${h.name}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (i) {
                      final star = i + 1;
                      return IconButton(
                        onPressed: () => setSheetState(() => rating = star),
                        icon: Icon(
                          star <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: HhColors.amber,
                          size: 36,
                        ),
                      );
                    }),
                  ),
                  if (err != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: HhColors.redBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: HhColors.redBorder),
                      ),
                      child: Text(err!, style: const TextStyle(color: HhColors.redText, fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ],
                  TextField(
                    controller: commentCtrl,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Your experience',
                      hintText: 'Rooms, cleanliness, meals, management…',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  HhButton(
                    label: busy ? 'Submitting…' : 'Submit review',
                    onPressed: busy
                        ? null
                        : () async {
                            setSheetState(() {
                              busy = true;
                              err = null;
                            });
                            try {
                              final msg = await widget.appState.api.addReview(
                                h.id,
                                rating: rating,
                                comment: commentCtrl.text.trim(),
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                showHhToast(context, msg);
                                _loadDetail();
                              }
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
        ),
      ),
    );
  }

  Future<void> _openReportSheet(HostelModel h) async {
    String reason = 'wrong_information';
    final detailCtrl = TextEditingController();
    bool busy = false;
    String? err;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            padding: EdgeInsets.fromLTRB(22, 14, 22, 24 + MediaQuery.of(ctx).viewPadding.bottom),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(color: HhColors.dashed, borderRadius: BorderRadius.circular(99)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Report ${h.name}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text(
                    'Reports go straight to the Hostel Finder moderation team.',
                    style: TextStyle(fontSize: 13, color: HhColors.muted),
                  ),
                  const SizedBox(height: 14),
                  if (err != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: HhColors.redBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: HhColors.redBorder),
                      ),
                      child: Text(err!, style: const TextStyle(color: HhColors.redText, fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ],
                  DropdownButtonFormField<String>(
                    initialValue: reason,
                    decoration: const InputDecoration(labelText: 'Reason', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'wrong_information', child: Text('Wrong information / price')),
                      DropdownMenuItem(value: 'fake_listing', child: Text('Fake or duplicate listing')),
                      DropdownMenuItem(value: 'other', child: Text('Other issue')),
                    ],
                    onChanged: (v) {
                      if (v != null) setSheetState(() => reason = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: detailCtrl,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Details',
                      hintText: 'Tell us what is wrong with this listing…',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  HhButton(
                    label: busy ? 'Submitting…' : 'Submit report',
                    style: HhButtonStyle.reject,
                    onPressed: busy
                        ? null
                        : () async {
                            setSheetState(() {
                              busy = true;
                              err = null;
                            });
                            try {
                              final msg = await widget.appState.api.reportHostel(
                                h.id,
                                reason,
                                detailCtrl.text.trim(),
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) showHhToast(context, msg);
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    final topPad = MediaQuery.of(context).viewPadding.top;
    final botPad = MediaQuery.of(context).viewPadding.bottom;

    if (_loading && _hostel == null) {
      return Scaffold(
        backgroundColor: p.page,
        body: Center(child: CircularProgressIndicator(color: p.hl)),
      );
    }

    if (_error != null || _hostel == null) {
      return Scaffold(
        backgroundColor: p.page,
        appBar: AppBar(backgroundColor: p.page, elevation: 0, iconTheme: IconThemeData(color: p.ink)),
        body: Padding(
          padding: const EdgeInsets.all(22),
          child: HhEmptyState(
            title: 'Could not load hostel',
            text: _error ?? 'Please try again.',
            actionLabel: 'Retry',
            onAction: () {
              setState(() {
                _loading = true;
                _error = null;
              });
              _loadDetail();
            },
          ),
        ),
      );
    }

    final h = _hostel!;
    final saved = widget.appState.savedIds.contains(h.id);
    final total = h.photos.length;
    final safeIdx = total > 0 ? _photoIdx % total : 0;
    final ownerInitial = h.ownerName
        .replaceFirst(RegExp(r'^(Ch\.|Mrs\.|Mr\.|Haji|Malik|Rana|Syed)\s+'), '')
        .trim();

    return Scaffold(
      backgroundColor: p.surface,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: _mapTouching ? const NeverScrollableScrollPhysics() : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 340px Hero Photo Gallery
                  SizedBox(
                    height: 340,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GestureDetector(
                          onHorizontalDragEnd: (details) {
                            if (total <= 1) return;
                            final v = details.primaryVelocity ?? 0;
                            if (v < -100) {
                              setState(() => _photoIdx = (_photoIdx + 1) % total);
                            } else if (v > 100) {
                              setState(() => _photoIdx = (_photoIdx - 1 + total) % total);
                            }
                          },
                          child: HhHostelImage(src: h.photos[safeIdx]),
                        ),
                        // Top gradient
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: 110,
                          child: IgnorePointer(
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0x610A121C), Colors.transparent],
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Left/right tap zones
                        if (total > 1) ...[
                          Positioned(
                            left: 0,
                            top: 100,
                            bottom: 40,
                            width: 110,
                            child: GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onTap: () => setState(() => _photoIdx = (_photoIdx - 1 + total) % total),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 100,
                            bottom: 40,
                            width: 110,
                            child: GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onTap: () => setState(() => _photoIdx = (_photoIdx + 1) % total),
                            ),
                          ),
                        ],
                        // Back circular button
                        Positioned(
                          top: topPad + 12,
                          left: 18,
                          child: _RoundHeroButton(
                            onTap: () => Navigator.of(context).pop(),
                            child: const Icon(Icons.chevron_left, color: HhColors.ink, size: 24),
                          ),
                        ),
                        // Share circular button
                        Positioned(
                          top: topPad + 12,
                          right: 70,
                          child: _RoundHeroButton(
                            onTap: () {
                              final txt =
                                  '${h.name} — ${h.area}, ${h.city} · ${formatPkr(h.pricePerMonth)}/month (Hostel Finder)';
                              Clipboard.setData(ClipboardData(text: txt));
                              showHhToast(context, 'Listing details copied');
                            },
                            child: HhIcons.share(size: 19),
                          ),
                        ),
                        // Save circular button
                        Positioned(
                          top: topPad + 12,
                          right: 18,
                          child: _RoundHeroButton(
                            onTap: () async {
                              if (widget.appState.isOwner) {
                                showHhToast(context, 'Owners cannot save hostels — log out and log in as a hostel seeker');
                                return;
                              }
                              try {
                                final nowSaved = await widget.appState.toggleSave(h);
                                if (context.mounted) {
                                  setState(() {});
                                  showHhToast(context, nowSaved ? 'Saved ${h.name}' : 'Removed ${h.name} from saved');
                                }
                              } catch (e) {
                                if (context.mounted) showHhToast(context, e.toString());
                              }
                            },
                            child: HhIcons.heart(saved: saved),
                          ),
                        ),
                        // Dots
                        if (total > 1)
                          Positioned(
                            bottom: 44,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(total, (i) {
                                final on = i == safeIdx;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                                  width: on ? 20 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: on ? Colors.white : Colors.white.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                );
                              }),
                            ),
                          ),
                        // Photo counter pill
                        Positioned(
                          bottom: 38,
                          right: 18,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                            decoration: BoxDecoration(
                              color: HhColors.navy.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${safeIdx + 1} / $total',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Overlapping detail sheet (-30px radius 30)
                  Transform.translate(
                    offset: const Offset(0, -30),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1A101C2C),
                            blurRadius: 30,
                            offset: Offset(0, -12),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.fromLTRB(22, 24, 22, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (h.isVerified) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: HhColors.tealSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  HhIcons.verifiedTick(size: 15),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'Verified by Hostel Finder',
                                    style: TextStyle(
                                      color: HhColors.tealDark,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  h.name,
                                  style: HhTheme.displayStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                    height: 1.22,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                              if (h.isVerified) ...[
                                const SizedBox(width: 8),
                                HhIcons.verifiedTick(size: 21),
                              ],
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 16,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  HhIcons.star(size: 16),
                                  const SizedBox(width: 5),
                                  Text(
                                    h.rating.toStringAsFixed(1),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: p.ink,
                                    ),
                                  ),
                                  Text(
                                    ' · ${h.reviewsCount} reviews',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: p.muted,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  HhIcons.pin(color: p.isDark ? '#FFB454' : '#3D9B91', size: 15),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${h.area}, ${h.city}',
                                    style: TextStyle(fontSize: 14, color: p.muted),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _FactPill(icon: HhIcons.bed(size: 16), label: h.roomType),
                              if (h.singleRoom != null)
                                _FactPill(
                                  icon: HhIcons.bed(size: 16),
                                  label: '${h.singleRoom!.availableRooms} single ${h.singleRoom!.availableRooms == 1 ? 'room' : 'rooms'} available',
                                ),
                              if (h.doubleRoom != null)
                                _FactPill(
                                  icon: HhIcons.bed(size: 16),
                                  label: '${h.doubleRoom!.availableRooms} double ${h.doubleRoom!.availableRooms == 1 ? 'room' : 'rooms'} available',
                                ),
                              if (h.sharedRoom != null)
                                _FactPill(
                                  icon: HhIcons.users(size: 16),
                                  label: '${h.sharedRoom!.availableBeds} shared ${h.sharedRoom!.availableBeds == 1 ? 'bed' : 'beds'} available',
                                ),
                              if (h.dormRoom != null)
                                _FactPill(
                                  icon: HhIcons.users(size: 16),
                                  label: '${h.dormRoom!.availableBeds} dorm ${h.dormRoom!.availableBeds == 1 ? 'bed' : 'beds'} available',
                                ),
                              if (h.singleRoom == null && h.doubleRoom == null && h.sharedRoom == null && h.dormRoom == null)
                                _FactPill(
                                  icon: HhIcons.users(size: 16),
                                  label: '${h.availableBeds} beds available',
                                ),
                              if (h.distanceKm != null)
                                _FactPill(
                                  icon: Icon(Icons.near_me_rounded, size: 15, color: p.hlText),
                                  label: '${h.distanceKm!.toStringAsFixed(1)} km away',
                                )
                              else
                                _FactPill(icon: HhIcons.pin(color: '#2C7D74', size: 15), label: h.distance),
                              _FactPill(label: h.type),
                            ],
                          ),

                          if (h.singleRoom != null || h.doubleRoom != null || h.sharedRoom != null || h.dormRoom != null) ...[
                            const SizedBox(height: 22),
                            Text(
                              'Room options & pricing',
                              style: HhTheme.displayStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                color: p.ink,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (h.singleRoom != null)
                              _RoomOptionCard(
                                title: 'Single Rooms',
                                rentLabel: '${formatPkr(h.singleRoom!.monthlyRent)} / room',
                                availLabel:
                                    '${h.singleRoom!.availableRooms} of ${h.singleRoom!.totalRooms} rooms available',
                                facilities: h.singleRoom!.facilities,
                              ),
                            if (h.doubleRoom != null)
                              _RoomOptionCard(
                                title: 'Double Rooms',
                                rentLabel: '${formatPkr(h.doubleRoom!.monthlyRent)} / room',
                                availLabel:
                                    '${h.doubleRoom!.availableRooms} of ${h.doubleRoom!.totalRooms} rooms available',
                                facilities: h.doubleRoom!.facilities,
                              ),
                            if (h.sharedRoom != null)
                              _RoomOptionCard(
                                title: 'Shared Rooms',
                                rentLabel: '${formatPkr(h.sharedRoom!.monthlyRent)} / bed',
                                availLabel:
                                    '${h.sharedRoom!.availableBeds} of ${h.sharedRoom!.totalBeds} beds available',
                                facilities: h.sharedRoom!.facilities,
                              ),
                            if (h.dormRoom != null)
                              _RoomOptionCard(
                                title: 'Dormitory',
                                rentLabel: '${formatPkr(h.dormRoom!.monthlyRent)} / bed',
                                availLabel:
                                    '${h.dormRoom!.availableBeds} of ${h.dormRoom!.totalBeds} beds available',
                                facilities: h.dormRoom!.facilities,
                              ),
                          ],

                          const SizedBox(height: 24),
                          Text(
                            'Facilities',
                            style: HhTheme.displayStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 14),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              mainAxisSpacing: 16,
                              crossAxisSpacing: 8,
                              childAspectRatio: 0.85,
                            ),
                            itemCount: h.facilities.length,
                            itemBuilder: (_, i) {
                              final f = h.facilities[i];
                              return Column(
                                children: [
                                  Container(
                                    width: 54,
                                    height: 54,
                                    decoration: const BoxDecoration(
                                      color: HhColors.tealSoft,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: HhIcons.facility(f),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    f,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: p.ink,
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),

                          const SizedBox(height: 22),
                          Text(
                            'About this hostel',
                            style: HhTheme.displayStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            h.description,
                            style: TextStyle(
                              color: p.muted,
                              fontSize: 14.5,
                              height: 1.7,
                            ),
                          ),

                          if (h.latitude != null && h.longitude != null) ...[
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Location on map',
                                    style: HhTheme.displayStyle(
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.4,
                                      color: p.ink,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    foregroundColor: p.hlText,
                                  ),
                                  onPressed: () => PlaceSearchService.openGoogleMapsDirections(
                                    latitude: h.latitude!,
                                    longitude: h.longitude!,
                                    destinationLabel: h.name,
                                  ),
                                  icon: const Icon(Icons.directions_rounded, size: 17),
                                  label: const Text('Directions', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              h.address.isNotEmpty ? h.address : '${h.area}, ${h.city}',
                              style: TextStyle(fontSize: 13, color: p.muted),
                            ),
                            const SizedBox(height: 10),
                            HostelMapWidget(
                              center: LatLng(h.latitude!, h.longitude!),
                              pinLocation: LatLng(h.latitude!, h.longitude!),
                              pinLabel: h.name,
                              height: 220,
                              showDirectionsButton: true,
                              showExpandButton: true,
                              showGpsButton: true,
                              onInteractionChanged: (touching) => setState(() => _mapTouching = touching),
                            ),
                          ],

                          const SizedBox(height: 26),
                          Text(
                            'Hostel owner',
                            style: HhTheme.displayStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                            decoration: BoxDecoration(
                              color: p.subtle,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: const BoxDecoration(
                                    color: HhColors.navy,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    ownerInitial.isNotEmpty ? ownerInitial[0].toUpperCase() : 'O',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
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
                                        h.ownerName.isNotEmpty ? h.ownerName : 'Hostel Owner',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: p.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Owner · usually responds within a day',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: p.muted,
                                          height: 1.45,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                HhButton(
                                  label: 'Contact',
                                  style: HhButtonStyle.navy,
                                  fullWidth: false,
                                  minHeight: 44,
                                  fontSize: 13.5,
                                  onPressed: () {
                                    if (widget.appState.isOwner) {
                                      showHhToast(context, 'This is your own listing in owner view');
                                      return;
                                    }
                                    showContactOwnerSheet(
                                      context,
                                      ownerName: h.ownerName.isNotEmpty ? h.ownerName : 'Hostel Owner',
                                      hostelName: h.name,
                                      phone: h.ownerPhone,
                                      onTrackContact: (ch) =>
                                          widget.appState.api.trackHostelContact(h.id, channel: ch),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 26),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Resident reviews',
                                  style: HhTheme.displayStyle(
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                              if (widget.appState.isSeeker && h.canReview)
                                TextButton(
                                  onPressed: () => _openWriteReviewSheet(h),
                                  child: Text(
                                    'Write review',
                                    style: TextStyle(
                                      color: p.hlText,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (h.reviews.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'No reviews yet.',
                                style: TextStyle(fontSize: 14, color: p.muted),
                              ),
                            )
                          else
                            ...h.reviews.asMap().entries.map((entry) {
                              final r = entry.value;
                              return Container(
                                padding: EdgeInsets.only(top: entry.key == 0 ? 4 : 16, bottom: 16),
                                decoration: entry.key == 0
                                    ? null
                                    : BoxDecoration(
                                        border: Border(top: BorderSide(color: p.line)),
                                      ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: p.tint,
                                            shape: BoxShape.circle,
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            r.name.isNotEmpty ? r.name[0].toUpperCase() : 'R',
                                            style: TextStyle(
                                              color: p.hlText,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 11),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                r.name,
                                                style: TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: p.ink,
                                                ),
                                              ),
                                              Text(
                                                r.meta,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: p.muted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          '★' * r.rating + '☆' * (5 - r.rating),
                                          style: const TextStyle(
                                            color: HhColors.amber,
                                            fontSize: 13,
                                            letterSpacing: 1.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      r.text,
                                      style: TextStyle(
                                        color: p.muted,
                                        fontSize: 14,
                                        height: 1.65,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),

                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: HhColors.inspectBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: HhColors.inspectBorder),
                            ),
                            child: const Text(
                              'Tip: visit and physically inspect the hostel before paying or making a final decision.',
                              style: TextStyle(
                                color: HhColors.inspectText,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                height: 1.6,
                              ),
                            ),
                          ),
                          if (widget.appState.isSeeker) ...[
                            const SizedBox(height: 12),
                            Center(
                              child: TextButton.icon(
                                onPressed: () => _openReportSheet(h),
                                icon: const Icon(Icons.flag_outlined, size: 17, color: HhColors.redText),
                                label: const Text(
                                  'Report this listing',
                                  style: TextStyle(
                                    color: HhColors.redText,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Sticky bottom footer bar
          Container(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 16 + botPad),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(top: BorderSide(color: p.line)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0F101C2C),
                  blurRadius: 24,
                  offset: Offset(0, -8),
                ),
              ],
            ),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatPkr(h.pricePerMonth),
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: p.ink,
                      ),
                    ),
                    Text(
                      'starting / month · ${h.roomType}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: p.muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: HhButton(
                    label: 'Apply Now',
                    onPressed: () {
                      if (widget.appState.isOwner) {
                        showHhToast(context, 'Owners cannot apply — log out and log in as a hostel seeker');
                        return;
                      }
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ApplyScreen(appState: widget.appState, hostel: h),
                        ),
                      );
                    },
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

class _RoundHeroButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _RoundHeroButton({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.96),
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(color: Color(0x380A121C), blurRadius: 16, offset: Offset(0, 5)),
          ],
        ),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

class _FactPill extends StatelessWidget {
  final Widget? icon;
  final String label;

  const _FactPill({this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: p.subtle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 7)],
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomOptionCard extends StatelessWidget {
  final String title;
  final String rentLabel;
  final String availLabel;
  final List<String> facilities;

  const _RoomOptionCard({
    required this.title,
    required this.rentLabel,
    required this.availLabel,
    required this.facilities,
  });

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.subtle,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: p.ink),
                ),
              ),
              Text(
                rentLabel,
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: p.hlText),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            availLabel,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.muted),
          ),
          if (facilities.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: facilities
                  .map(
                    (f) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.line),
                      ),
                      child: Text(
                        f,
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: p.ink),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

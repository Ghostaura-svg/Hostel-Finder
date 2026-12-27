import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/place_search_service.dart';
import '../theme/hh_theme.dart';
import '../widgets/hh_widgets.dart';
import '../widgets/hostel_map_widget.dart';

/// Fullscreen Google-style Location Picker for Hostel Owners ("Set Location")
/// and anyone searching any city/area/campus across Pakistan.
class LocationPickerScreen extends StatefulWidget {
  final LatLng? initialLocation;
  final String? initialCity;
  final String? initialArea;
  final String title;
  final String confirmLabel;

  const LocationPickerScreen({
    super.key,
    this.initialLocation,
    this.initialCity,
    this.initialArea,
    this.title = 'Set Hostel Location',
    this.confirmLabel = 'Confirm Location',
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  final _mapCtrl = MapController();
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  late LatLng _selected;
  String _city = '';
  String _area = '';
  String _address = '';
  bool _geocoding = false;
  bool _searching = false;
  bool _locating = false;
  List<PlaceSuggestion> _suggestions = const [];

  @override
  void initState() {
    super.initState();
    _selected = widget.initialLocation ?? PlaceSearchService.defaultPakistanCenter;
    _city = widget.initialCity ?? '';
    _area = widget.initialArea ?? '';
    if (_area.isNotEmpty || _city.isNotEmpty) {
      _address = [_area, _city].where((s) => s.isNotEmpty).join(', ');
    }
    if (widget.initialLocation != null && _address.isEmpty) {
      _reverseLookup(_selected);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _mapCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String raw) {
    _debounce?.cancel();
    final q = raw.trim();
    if (q.length < 2) {
      setState(() {
        _suggestions = const [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 280), () async {
      final hits = await PlaceSearchService.searchPlaces(
        q,
        lat: _selected.latitude,
        lng: _selected.longitude,
      );
      if (!mounted || _searchCtrl.text.trim() != q) return;
      setState(() {
        _suggestions = hits;
        _searching = false;
      });
    });
  }

  Future<void> _selectSuggestion(PlaceSuggestion s) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = s.point;
      _city = s.city;
      _area = s.area;
      _address = s.displayName;
      _searchCtrl.text = s.title;
      _suggestions = const [];
      _searching = false;
    });
    _mapCtrl.move(s.point, 16.0);
  }

  Future<void> _reverseLookup(LatLng pt) async {
    setState(() => _geocoding = true);
    final res = await PlaceSearchService.reverseGeocode(pt.latitude, pt.longitude);
    if (!mounted) return;
    setState(() {
      _geocoding = false;
      if (res.city.isNotEmpty) _city = res.city;
      if (res.area.isNotEmpty) _area = res.area;
      _address = res.address;
    });
  }

  Future<void> _useMyGps() async {
    if (_locating) return;
    setState(() => _locating = true);
    final pos = await PlaceSearchService.captureRealLocation(context: context, forceFresh: true);
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos == null) {
      showHhToast(context, 'Unable to read GPS — tap on the map or search your area.');
      return;
    }
    setState(() {
      _selected = pos;
      _suggestions = const [];
    });
    _mapCtrl.move(pos, 16.5);
    await _reverseLookup(pos);
  }

  void _confirm() {
    Navigator.of(context).pop(
      PickedHostelLocation(
        latitude: _selected.latitude,
        longitude: _selected.longitude,
        city: _city.trim().isNotEmpty ? _city.trim() : 'Islamabad',
        area: _area.trim().isNotEmpty ? _area.trim() : 'Main Road',
        address: _address.trim().isNotEmpty
            ? _address.trim()
            : '${_selected.latitude.toStringAsFixed(5)}, ${_selected.longitude.toStringAsFixed(5)}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    final topPad = MediaQuery.of(context).viewPadding.top;
    final botPad = MediaQuery.of(context).viewPadding.bottom;
    final screenH = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: p.page,
      body: Stack(
        children: [
          // Fullscreen Interactive Map
          HostelMapWidget(
            externalController: _mapCtrl,
            center: _selected,
            pinLocation: _selected,
            pinLabel: _area.isNotEmpty ? _area : 'Selected',
            initialZoom: widget.initialLocation != null ? 16.0 : 12.0,
            height: screenH,
            interactive: true,
            showDirectionsButton: false,
            showExpandButton: false,
            showGpsButton: false,
            borderRadius: BorderRadius.zero,
            onLocationTapped: (pt) {
              setState(() {
                _selected = pt;
                _suggestions = const [];
              });
              _reverseLookup(pt);
            },
          ),

          // Top Search Bar + Live Autocomplete Dropdown
          Positioned(
            top: topPad + 10,
            left: 14,
            right: 14,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.line, width: 1.2),
                    boxShadow: HhShadows.pill,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.arrow_back_rounded, color: p.ink),
                        visualDensity: VisualDensity.compact,
                      ),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: _onSearchChanged,
                          style: TextStyle(fontSize: 14.5, color: p.ink, fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: 'Search city, area, university or road…',
                            hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.78), fontSize: 14),
                          ),
                        ),
                      ),
                      if (_searching)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: p.hl),
                          ),
                        )
                      else if (_searchCtrl.text.isNotEmpty)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _suggestions = const []);
                          },
                          icon: Icon(Icons.close_rounded, color: p.muted, size: 19),
                        ),
                    ],
                  ),
                ),

                // Autocomplete dropdown results
                if (_suggestions.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: const BoxConstraints(maxHeight: 260),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.line),
                      boxShadow: HhShadows.pill,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: _suggestions.length,
                      separatorBuilder: (_, _) => Divider(height: 1, color: p.line),
                      itemBuilder: (_, i) {
                        final item = _suggestions[i];
                        return InkWell(
                          onTap: () => _selectSuggestion(item),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            child: Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: p.tint,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(Icons.location_on_rounded, size: 17, color: p.hlText),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.8,
                                          fontWeight: FontWeight.w700,
                                          color: p.ink,
                                        ),
                                      ),
                                      Text(
                                        item.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 11.8, color: p.muted),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),

          // Bottom Confirmation Sheet
          Positioned(
            left: 12,
            right: 12,
            bottom: botPad + 12,
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: p.surface.withValues(alpha: 0.97),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.line, width: 1.2),
                boxShadow: HhShadows.pill,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.pin_drop_rounded, size: 18, color: p.hlText),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          widget.title,
                          style: HhTheme.displayStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: p.ink,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          backgroundColor: p.tint,
                          foregroundColor: p.hlText,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                        onPressed: _locating ? null : _useMyGps,
                        icon: _locating
                            ? SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(strokeWidth: 2, color: p.hlText),
                              )
                            : const Icon(Icons.my_location_rounded, size: 15),
                        label: const Text('Use GPS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_geocoding)
                    Text('Finding address…', style: TextStyle(fontSize: 13, color: p.muted))
                  else ...[
                    Text(
                      _address.isNotEmpty
                          ? _address
                          : 'Tap anywhere on the map or search above to pin exact location.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.ink),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_city.isNotEmpty ? '$_city · ' : ''}${_selected.latitude.toStringAsFixed(5)}, ${_selected.longitude.toStringAsFixed(5)}',
                      style: TextStyle(fontSize: 11.5, color: p.muted),
                    ),
                  ],
                  const SizedBox(height: 12),
                  HhButton(
                    label: widget.confirmLabel,
                    minHeight: 46,
                    onPressed: _confirm,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

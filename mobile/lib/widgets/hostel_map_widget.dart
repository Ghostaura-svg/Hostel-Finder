import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/cached_map_tile_provider.dart';
import '../services/place_search_service.dart';
import '../theme/hh_theme.dart';

enum HostelMapLayer { streets, satellite }

/// Reusable Hostel Finder interactive map backed by sharded Google Streets/Satellite tiles
/// with OpenStreetMap/Esri failover, HTTP cancellation, and RAM + disk caching.
class HostelMapWidget extends StatefulWidget {
  final LatLng center;
  final LatLng? pinLocation;
  final String? pinLabel;
  final double initialZoom;
  final double height;
  final bool interactive;
  final bool showDirectionsButton;
  final bool showExpandButton;
  final bool showGpsButton;
  final BorderRadius? borderRadius;
  final ValueChanged<LatLng>? onLocationTapped;
  final ValueChanged<bool>? onInteractionChanged;
  final MapController? externalController;

  const HostelMapWidget({
    super.key,
    required this.center,
    this.pinLocation,
    this.pinLabel,
    this.initialZoom = 15.5,
    this.height = 220,
    this.interactive = true,
    this.showDirectionsButton = true,
    this.showExpandButton = true,
    this.showGpsButton = false,
    this.borderRadius,
    this.onLocationTapped,
    this.onInteractionChanged,
    this.externalController,
  });

  @override
  State<HostelMapWidget> createState() => _HostelMapWidgetState();
}

class _HostelMapWidgetState extends State<HostelMapWidget> {
  static final CachedMapTileProvider _streetsProvider =
      CachedMapTileProvider(layerKey: 'hf_streets_gmap_v1');
  static final CachedMapTileProvider _satelliteProvider =
      CachedMapTileProvider(layerKey: 'hf_sat_ghyb_v1');

  late final MapController _controller;
  late final bool _ownsController;
  HostelMapLayer _layer = HostelMapLayer.streets;
  LatLng? _pin;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    CachedMapTileProvider.warmUp();
    _ownsController = widget.externalController == null;
    _controller = widget.externalController ?? MapController();
    _pin = widget.pinLocation;
  }

  @override
  void didUpdateWidget(covariant HostelMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pinLocation != oldWidget.pinLocation) {
      _pin = widget.pinLocation;
    }
    if (widget.center != oldWidget.center && widget.onLocationTapped == null) {
      try {
        final z = _controller.camera.zoom < 10 ? widget.initialZoom : _controller.camera.zoom;
        _controller.move(widget.center, z);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _zoomBy(double delta) {
    final next = (_controller.camera.zoom + delta).clamp(4.0, 20.0);
    _controller.move(_controller.camera.center, next);
  }

  Future<void> _goToGps() async {
    if (_locating) return;
    setState(() => _locating = true);
    final pos = await PlaceSearchService.captureRealLocation(context: context);
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos != null) {
      _controller.move(pos, 16.5);
      if (widget.onLocationTapped != null) {
        setState(() => _pin = pos);
        widget.onLocationTapped!(pos);
      }
    }
  }

  Future<void> _openFullscreen() async {
    final target = _pin ?? widget.pinLocation ?? widget.center;
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => Dialog.fullscreen(
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              HostelMapWidget(
                center: target,
                pinLocation: _pin ?? widget.pinLocation,
                pinLabel: widget.pinLabel,
                initialZoom: _controller.camera.zoom.clamp(13.0, 19.0),
                height: MediaQuery.of(ctx).size.height,
                interactive: true,
                showDirectionsButton: widget.showDirectionsButton,
                showExpandButton: false,
                showGpsButton: true,
                borderRadius: BorderRadius.zero,
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        onTap: () => Navigator.pop(ctx),
                        borderRadius: BorderRadius.circular(999),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.close_rounded, color: Colors.white, size: 18),
                              SizedBox(width: 4),
                              Text(
                                'Close',
                                style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static TileUpdateTransformer _smartTileTransformer() {
    Timer? zoomTimer;
    Timer? panTimer;
    TileUpdateEvent? pendingZoom;
    TileUpdateEvent? pendingPan;
    double? lastZoom;

    return StreamTransformer.fromHandlers(
      handleData: (event, sink) {
        if (event.wasTriggeredByTap()) return;
        final curZoom = event.zoom;
        final zoomChanged = lastZoom != null && (curZoom - lastZoom!).abs() > 0.01;
        lastZoom = curZoom;

        if (zoomChanged) {
          panTimer?.cancel();
          panTimer = null;
          pendingPan = null;
          pendingZoom = event;
          zoomTimer?.cancel();
          zoomTimer = Timer(const Duration(milliseconds: 120), () {
            final ev = pendingZoom;
            pendingZoom = null;
            zoomTimer = null;
            if (ev != null) sink.add(ev);
          });
        } else {
          if (zoomTimer != null) {
            pendingZoom = event;
            return;
          }
          if (panTimer == null) {
            sink.add(event);
            panTimer = Timer(const Duration(milliseconds: 60), () {
              panTimer = null;
              final trailing = pendingPan;
              pendingPan = null;
              if (trailing != null) sink.add(trailing);
            });
          } else {
            pendingPan = event;
          }
        }
      },
      handleDone: (sink) {
        zoomTimer?.cancel();
        panTimer?.cancel();
        sink.close();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    final activePin = _pin ?? widget.pinLocation;

    const streetsUrl = 'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}';
    const streetsFallback = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    const satUrl = 'https://mt{s}.google.com/vt/lyrs=y&x={x}&y={y}&z={z}';
    const satFallback =
        'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';

    return Listener(
      onPointerDown: (_) => widget.onInteractionChanged?.call(true),
      onPointerUp: (_) => widget.onInteractionChanged?.call(false),
      onPointerCancel: (_) => widget.onInteractionChanged?.call(false),
      child: Container(
        height: widget.height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: _layer == HostelMapLayer.satellite
              ? const Color(0xFF182230)
              : const Color(0xFFE7ECE9),
          borderRadius: widget.borderRadius ?? BorderRadius.circular(18),
          border: widget.borderRadius == BorderRadius.zero
              ? null
              : Border.all(color: p.line, width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _controller,
              options: MapOptions(
                initialCenter: activePin ?? widget.center,
                initialZoom: widget.initialZoom.clamp(4.0, 20.0),
                minZoom: 4,
                maxZoom: 20,
                interactionOptions: InteractionOptions(
                  flags: widget.interactive
                      ? (InteractiveFlag.all & ~InteractiveFlag.rotate)
                      : InteractiveFlag.none,
                ),
                onTap: widget.interactive && widget.onLocationTapped != null
                    ? (_, pt) {
                        setState(() => _pin = pt);
                        widget.onLocationTapped!(pt);
                      }
                    : null,
              ),
              children: [
                if (_layer == HostelMapLayer.streets)
                  TileLayer(
                    key: const ValueKey('hf_layer_streets'),
                    urlTemplate: streetsUrl,
                    subdomains: const ['0', '1', '2', '3'],
                    fallbackUrl: streetsFallback,
                    tileProvider: _streetsProvider,
                    userAgentPackageName: 'com.makdeveloperspk.hostelfinder',
                    maxZoom: 20,
                    maxNativeZoom: 20,
                    panBuffer: widget.height < 420 ? 0 : 1,
                    keepBuffer: 6,
                    retinaMode: false,
                    tileDisplay: const TileDisplay.instantaneous(),
                    tileUpdateTransformer: _smartTileTransformer(),
                    evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                  )
                else
                  TileLayer(
                    key: const ValueKey('hf_layer_sat'),
                    urlTemplate: satUrl,
                    subdomains: const ['0', '1', '2', '3'],
                    fallbackUrl: satFallback,
                    tileProvider: _satelliteProvider,
                    userAgentPackageName: 'com.makdeveloperspk.hostelfinder',
                    maxZoom: 20,
                    maxNativeZoom: 20,
                    panBuffer: widget.height < 420 ? 0 : 1,
                    keepBuffer: 6,
                    retinaMode: false,
                    tileDisplay: const TileDisplay.instantaneous(),
                    tileUpdateTransformer: _smartTileTransformer(),
                    evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                  ),
                if (activePin != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: activePin,
                        width: 140,
                        height: 68,
                        alignment: Alignment.bottomCenter,
                        child: _HostelPinMarker(
                          label: widget.pinLabel,
                          isSatellite: _layer == HostelMapLayer.satellite,
                        ),
                      ),
                    ],
                  ),
              ],
            ),

            // Top-left Street / Satellite switcher
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(color: Color(0x260A121C), blurRadius: 10, offset: Offset(0, 3)),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _LayerChip(
                      label: 'Map',
                      active: _layer == HostelMapLayer.streets,
                      onTap: () => setState(() => _layer = HostelMapLayer.streets),
                    ),
                    _LayerChip(
                      label: 'Satellite',
                      active: _layer == HostelMapLayer.satellite,
                      onTap: () => setState(() => _layer = HostelMapLayer.satellite),
                    ),
                  ],
                ),
              ),
            ),

            // Top-right Expand button
            if (widget.showExpandButton)
              Positioned(
                top: 10,
                right: 10,
                child: _MapIconButton(
                  icon: Icons.open_in_full_rounded,
                  tooltip: 'Fullscreen map',
                  onTap: _openFullscreen,
                ),
              ),

            // Right-side Zoom (+ / -) and optional GPS button
            Positioned(
              right: 10,
              bottom: widget.showDirectionsButton && activePin != null ? 54 : 10,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.showGpsButton) ...[
                    _MapIconButton(
                      icon: _locating ? Icons.hourglass_top_rounded : Icons.my_location_rounded,
                      tooltip: 'My GPS location',
                      onTap: _goToGps,
                    ),
                    const SizedBox(height: 6),
                  ],
                  _MapIconButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Zoom in',
                    onTap: () => _zoomBy(1),
                  ),
                  const SizedBox(height: 6),
                  _MapIconButton(
                    icon: Icons.remove_rounded,
                    tooltip: 'Zoom out',
                    onTap: () => _zoomBy(-1),
                  ),
                ],
              ),
            ),

            // Bottom-left Open Google Maps Directions CTA
            if (widget.showDirectionsButton && activePin != null)
              Positioned(
                left: 10,
                bottom: 10,
                child: Material(
                  color: const Color(0xFF003B29),
                  borderRadius: BorderRadius.circular(999),
                  elevation: 4,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => PlaceSearchService.openGoogleMapsDirections(
                      latitude: activePin.latitude,
                      longitude: activePin.longitude,
                      destinationLabel: widget.pinLabel,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.directions_rounded, size: 16, color: Colors.white),
                          SizedBox(width: 5),
                          Text(
                            'Directions',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LayerChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _LayerChip({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF003B29) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : const Color(0xFF1F2937),
          ),
        ),
      ),
    );
  }
}

class _MapIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _MapIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.94),
        shape: const CircleBorder(),
        elevation: 3,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 19, color: const Color(0xFF003B29)),
          ),
        ),
      ),
    );
  }
}

class _HostelPinMarker extends StatelessWidget {
  final String? label;
  final bool isSatellite;

  const _HostelPinMarker({this.label, required this.isSatellite});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (label != null && label!.trim().isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 3),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
            decoration: BoxDecoration(
              color: isSatellite
                  ? Colors.black.withValues(alpha: 0.82)
                  : const Color(0xFF003B29).withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white, width: 1.2),
            ),
            child: Text(
              label!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFE67E22),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.6),
            boxShadow: const [
              BoxShadow(color: Color(0x4D000000), blurRadius: 8, offset: Offset(0, 3)),
            ],
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.apartment_rounded, size: 17, color: Colors.white),
        ),
        Container(
          width: 3,
          height: 7,
          decoration: BoxDecoration(
            color: const Color(0xFF003B29),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}

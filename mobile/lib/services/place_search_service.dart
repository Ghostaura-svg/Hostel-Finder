import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/hh_theme.dart';

class PlaceSuggestion {
  final String displayName;
  final String title;
  final String subtitle;
  final String city;
  final String area;
  final double lat;
  final double lng;
  final String source;

  const PlaceSuggestion({
    required this.displayName,
    required this.title,
    required this.subtitle,
    required this.city,
    required this.area,
    required this.lat,
    required this.lng,
    required this.source,
  });

  LatLng get point => LatLng(lat, lng);
}

class PickedHostelLocation {
  final double latitude;
  final double longitude;
  final String city;
  final String area;
  final String address;

  const PickedHostelLocation({
    required this.latitude,
    required this.longitude,
    required this.city,
    required this.area,
    required this.address,
  });

  LatLng get point => LatLng(latitude, longitude);
}

/// Zero-cost Pakistan geocoding, live autocomplete, GPS capture & Google Maps navigation.
/// Uses Photon (Komoot) + OpenStreetMap Nominatim in parallel (no hardcoded city DB wall, no SQLite).
class PlaceSearchService {
  PlaceSearchService._();

  static const LatLng defaultPakistanCenter = LatLng(33.6844, 73.0479); // Islamabad
  static const String _ua = 'HostelFinderApp/1.0 (https://hostelfinder.makdeveloperspk.com)';

  static final http.Client _client = http.Client();
  static final Map<String, List<PlaceSuggestion>> _searchCache = {};
  static final Map<String, ({String city, String area, String address})> _revCache = {};

  static LatLng? _lastCapturedLocation;
  static DateTime? _lastCapturedAt;
  static const Duration _memoryCacheTtl = Duration(seconds: 45);
  static const Duration _lastKnownFreshAge = Duration(minutes: 2);

  static String _cleanCity(String raw) {
    final c = raw
        .replaceAll(RegExp(r'\s+(District|Division|Tehsil|Metropolitan|City District)$', caseSensitive: false), '')
        .trim();
    return c.isEmpty ? raw.trim() : c;
  }

  static void _rememberPos(LatLng pt) {
    _lastCapturedLocation = pt;
    _lastCapturedAt = DateTime.now();
  }

  static void _refreshPositionSilently() {
    unawaited(() async {
      try {
        final fresh = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 5),
          ),
        );
        if (fresh.latitude != 0.0 || fresh.longitude != 0.0) {
          _rememberPos(LatLng(fresh.latitude, fresh.longitude));
        }
      } catch (_) {}
    }());
  }

  /// Captures verified device GPS location with clear dialogs when GPS is off or permanently denied.
  static Future<LatLng?> captureRealLocation({
    BuildContext? context,
    bool promptIfDisabled = true,
    bool forceFresh = false,
  }) async {
    try {
      if (!forceFresh &&
          _lastCapturedLocation != null &&
          _lastCapturedAt != null &&
          DateTime.now().difference(_lastCapturedAt!) < _memoryCacheTtl) {
        _refreshPositionSilently();
        return _lastCapturedLocation;
      }

      var serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (promptIfDisabled && context != null && context.mounted) {
          await _showLocationSettingsDialog(context);
          serviceEnabled = await Geolocator.isLocationServiceEnabled();
        }
        if (!serviceEnabled) return null;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (promptIfDisabled && context != null && context.mounted) {
          await _showPermissionDialog(context);
        }
        return null;
      }

      Position? lastKnown;
      try {
        lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null && (lastKnown.latitude != 0.0 || lastKnown.longitude != 0.0)) {
          final pt = LatLng(lastKnown.latitude, lastKnown.longitude);
          final age = DateTime.now().difference(lastKnown.timestamp);
          if (!forceFresh && age < _lastKnownFreshAge && lastKnown.accuracy <= 150) {
            _rememberPos(pt);
            _refreshPositionSilently();
            return pt;
          }
        }
      } catch (_) {}

      try {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: LocationSettings(
            accuracy: forceFresh ? LocationAccuracy.high : LocationAccuracy.medium,
            timeLimit: const Duration(seconds: 6),
          ),
        );
        if (pos.latitude != 0.0 || pos.longitude != 0.0) {
          final resolved = LatLng(pos.latitude, pos.longitude);
          _rememberPos(resolved);
          return resolved;
        }
      } catch (_) {
        if (lastKnown != null && (lastKnown.latitude != 0.0 || lastKnown.longitude != 0.0)) {
          final fb = LatLng(lastKnown.latitude, lastKnown.longitude);
          _rememberPos(fb);
          return fb;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _showLocationSettingsDialog(BuildContext context) async {
    final p = HhTheme.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Icon(Icons.location_off_rounded, color: p.hlText, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Location Services Disabled',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: p.ink),
              ),
            ),
          ],
        ),
        content: Text(
          'Turn on GPS / Location services on your phone to use Search Nearby or pin your hostel automatically.',
          style: TextStyle(fontSize: 13.5, color: p.muted, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: p.muted)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: p.hl,
              foregroundColor: p.btnInk,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.settings_rounded, size: 16),
            label: const Text('Turn On GPS', style: TextStyle(fontWeight: FontWeight.w700)),
            onPressed: () async {
              Navigator.pop(ctx);
              await Geolocator.openLocationSettings();
            },
          ),
        ],
      ),
    );
  }

  static Future<void> _showPermissionDialog(BuildContext context) async {
    final p = HhTheme.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: HhColors.red, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Location Permission Needed',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: p.ink),
              ),
            ),
          ],
        ),
        content: Text(
          'Location access is permanently denied. Enable it in App Settings to find nearby hostels or center the map on your position.',
          style: TextStyle(fontSize: 13.5, color: p.muted, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: p.muted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: p.hl,
              foregroundColor: p.btnInk,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await Geolocator.openAppSettings();
            },
            child: const Text('Open Settings', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  /// Google-style autocomplete search across all of Pakistan via Photon + Nominatim in parallel.
  static Future<List<PlaceSuggestion>> searchPlaces(
    String query, {
    double? lat,
    double? lng,
  }) async {
    final clean = query.trim();
    if (clean.length < 2) return const [];

    final latKey = lat != null ? lat.toStringAsFixed(1) : 'x';
    final lngKey = lng != null ? lng.toStringAsFixed(1) : 'x';
    final cacheKey = '$latKey|$lngKey|${clean.toLowerCase()}';
    final hit = _searchCache[cacheKey];
    if (hit != null) return hit;

    Future<List<PlaceSuggestion>> fetchPhoton() async {
      try {
        final uri = Uri.parse('https://photon.komoot.io/api/').replace(
          queryParameters: {
            'q': clean,
            'limit': '15',
            'lang': 'en',
            'bbox': '60.8,23.5,77.9,37.2',
            if (lat != null && lat != 0.0) 'lat': lat.toString(),
            if (lng != null && lng != 0.0) 'lon': lng.toString(),
          },
        );
        final res = await _client.get(uri, headers: {'User-Agent': _ua}).timeout(
              const Duration(milliseconds: 3500),
            );
        if (res.statusCode != 200) return const [];
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final features = data['features'] as List? ?? const [];
        final out = <PlaceSuggestion>[];
        for (final f in features) {
          if (f is! Map<String, dynamic>) continue;
          final props = f['properties'] as Map<String, dynamic>? ?? const {};
          final cc = (props['countrycode']?.toString() ?? '').toUpperCase();
          if (cc.isNotEmpty && cc != 'PK') continue;
          final coords = f['geometry']?['coordinates'] as List?;
          if (coords == null || coords.length < 2) continue;
          final itemLng = (coords[0] as num).toDouble();
          final itemLat = (coords[1] as num).toDouble();

          final name = props['name']?.toString().trim() ?? '';
          final street = props['street']?.toString().trim() ?? '';
          final district = props['district']?.toString().trim() ?? '';
          final cityRaw = props['city']?.toString().trim() ??
              props['county']?.toString().trim() ??
              props['state']?.toString().trim() ??
              '';
          final city = _cleanCity(cityRaw.isNotEmpty ? cityRaw : name);
          final areaParts = [
            if (name.isNotEmpty && name.toLowerCase() != city.toLowerCase()) name,
            if (district.isNotEmpty &&
                district.toLowerCase() != name.toLowerCase() &&
                district.toLowerCase() != city.toLowerCase())
              district,
            if (street.isNotEmpty && street.toLowerCase() != name.toLowerCase()) street,
          ];
          final area = areaParts.isNotEmpty ? areaParts.first : (name.isNotEmpty ? name : city);
          final title = name.isNotEmpty ? name : area;
          final subtitle = [
            if (district.isNotEmpty && district.toLowerCase() != title.toLowerCase()) district,
            if (city.isNotEmpty && city.toLowerCase() != title.toLowerCase()) city,
            'Pakistan',
          ].join(', ');
          final display = [title, if (city.isNotEmpty && city.toLowerCase() != title.toLowerCase()) city, 'Pakistan'].join(', ');

          out.add(PlaceSuggestion(
            displayName: display,
            title: title,
            subtitle: subtitle,
            city: city.isNotEmpty ? city : 'Islamabad',
            area: area.isNotEmpty ? area : title,
            lat: itemLat,
            lng: itemLng,
            source: 'photon',
          ));
        }
        return out;
      } catch (_) {
        return const [];
      }
    }

    Future<List<PlaceSuggestion>> fetchNominatim() async {
      try {
        final hasLoc = lat != null && lng != null && (lat != 0.0 || lng != 0.0);
        final viewbox = hasLoc
            ? '&viewbox=${(lng - 0.6).clamp(60.8, 77.9).toStringAsFixed(4)},${(lat + 0.6).clamp(23.4, 37.2).toStringAsFixed(4)},${(lng + 0.6).clamp(60.8, 77.9).toStringAsFixed(4)},${(lat - 0.6).clamp(23.4, 37.2).toStringAsFixed(4)}'
            : '';
        final uri = Uri.parse(
          'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(clean)}&countrycodes=pk&format=jsonv2&addressdetails=1&accept-language=en&limit=6$viewbox',
        );
        final res = await _client.get(uri, headers: {
          'User-Agent': _ua,
          'Accept-Language': 'en',
        }).timeout(const Duration(milliseconds: 3500));
        if (res.statusCode != 200) return const [];
        final decoded = jsonDecode(res.body);
        if (decoded is! List) return const [];
        final out = <PlaceSuggestion>[];
        for (final item in decoded.whereType<Map<String, dynamic>>()) {
          final itemLat = double.tryParse(item['lat']?.toString() ?? '');
          final itemLng = double.tryParse(item['lon']?.toString() ?? '');
          if (itemLat == null || itemLng == null) continue;
          final addr = item['address'] as Map<String, dynamic>? ?? const {};
          final rawCity = (addr['city'] ??
                  addr['town'] ??
                  addr['village'] ??
                  addr['county'] ??
                  addr['state_district'] ??
                  addr['state'] ??
                  '')
              .toString();
          final areaRaw = (addr['neighbourhood'] ??
                  addr['suburb'] ??
                  addr['residential'] ??
                  addr['quarter'] ??
                  addr['road'] ??
                  item['name'] ??
                  rawCity)
              .toString()
              .trim();
          final title = (item['name']?.toString().trim().isNotEmpty == true)
              ? item['name'].toString().trim()
              : (areaRaw.isNotEmpty ? areaRaw : (item['display_name']?.toString().split(',').first ?? ''));
          final city = _cleanCity(rawCity.isNotEmpty ? rawCity : title);
          final disp = item['display_name']?.toString().trim() ?? '$title, $city, Pakistan';
          final parts = disp.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          final subtitle = parts.length > 1 ? parts.skip(1).take(3).join(', ') : city;

          out.add(PlaceSuggestion(
            displayName: disp,
            title: title,
            subtitle: subtitle,
            city: city.isNotEmpty ? city : 'Islamabad',
            area: areaRaw.isNotEmpty ? areaRaw : title,
            lat: itemLat,
            lng: itemLng,
            source: 'nominatim',
          ));
        }
        return out;
      } catch (_) {
        return const [];
      }
    }

    final batches = await Future.wait([fetchPhoton(), fetchNominatim()]);
    final merged = <PlaceSuggestion>[];
    final seen = <String>{};
    for (final batch in batches) {
      for (final s in batch) {
        final key = '${s.title.toLowerCase()}|${s.lat.toStringAsFixed(3)}|${s.lng.toStringAsFixed(3)}';
        if (seen.add(key)) {
          merged.add(s);
        }
      }
    }

    final qLow = clean.toLowerCase();
    merged.sort((a, b) {
      final aExact = a.title.toLowerCase().startsWith(qLow) ? 0 : (a.title.toLowerCase().contains(qLow) ? 1 : 2);
      final bExact = b.title.toLowerCase().startsWith(qLow) ? 0 : (b.title.toLowerCase().contains(qLow) ? 1 : 2);
      if (aExact != bExact) return aExact.compareTo(bExact);
      if (lat != null && lng != null) {
        final dist = const Distance();
        final da = dist.as(LengthUnit.Kilometer, LatLng(lat, lng), a.point);
        final db = dist.as(LengthUnit.Kilometer, LatLng(lat, lng), b.point);
        return da.compareTo(db);
      }
      return 0;
    });

    final capped = merged.take(10).toList();
    if (capped.isNotEmpty) {
      if (_searchCache.length >= 60) {
        _searchCache.remove(_searchCache.keys.first);
      }
      _searchCache[cacheKey] = capped;
    }
    return capped;
  }

  /// Reverse-geocodes map pin coordinates into structured Pakistani city, area, and address.
  static Future<({String city, String area, String address})> reverseGeocode(
    double lat,
    double lng,
  ) async {
    final key = '${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}';
    final cached = _revCache[key];
    if (cached != null) return cached;

    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?lat=$lat&lon=$lng&format=jsonv2&addressdetails=1&accept-language=en',
      );
      final res = await _client.get(uri, headers: {
        'User-Agent': _ua,
        'Accept-Language': 'en',
      }).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final addr = data['address'] as Map<String, dynamic>? ?? const {};
        final road = (addr['road'] ?? addr['residential'] ?? addr['pedestrian'] ?? '').toString().trim();
        final neighbourhood =
            (addr['neighbourhood'] ?? addr['suburb'] ?? addr['quarter'] ?? addr['hamlet'] ?? '').toString().trim();
        final rawCity = (addr['city'] ??
                addr['town'] ??
                addr['village'] ??
                addr['county'] ??
                addr['state_district'] ??
                addr['state'] ??
                '')
            .toString()
            .trim();
        final city = _cleanCity(rawCity);
        final area = neighbourhood.isNotEmpty
            ? neighbourhood
            : (road.isNotEmpty ? road : (city.isNotEmpty ? city : 'Pinned Location'));
        final addressParts = [
          if (road.isNotEmpty) road,
          if (neighbourhood.isNotEmpty && neighbourhood != road) neighbourhood,
          if (city.isNotEmpty && city != neighbourhood) city,
        ];
        final address = addressParts.isNotEmpty
            ? addressParts.join(', ')
            : (data['display_name']?.toString().split(',').take(3).join(', ').trim() ??
                '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}');
        final out = (
          city: city.isNotEmpty ? city : 'Islamabad',
          area: area,
          address: address,
        );
        _revCache[key] = out;
        return out;
      }
    } catch (_) {}

    return (
      city: '',
      area: '',
      address: '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
    );
  }

  /// Opens native Google Maps turn-by-turn directions (`$0`, zero API key).
  static Future<bool> openGoogleMapsDirections({
    required double latitude,
    required double longitude,
    String? destinationLabel,
  }) async {
    final navUri = Uri.parse('google.navigation:q=$latitude,$longitude&mode=d');
    try {
      if (await canLaunchUrl(navUri)) {
        return await launchUrl(navUri, mode: LaunchMode.externalNonBrowserApplication);
      }
    } catch (_) {}

    final label = destinationLabel != null && destinationLabel.isNotEmpty
        ? Uri.encodeComponent(destinationLabel)
        : '';
    final geoUri = Uri.parse(
      'geo:$latitude,$longitude?q=$latitude,$longitude${label.isNotEmpty ? '($label)' : ''}',
    );
    try {
      if (await canLaunchUrl(geoUri)) {
        return await launchUrl(geoUri, mode: LaunchMode.externalNonBrowserApplication);
      }
    } catch (_) {}

    final webUri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
    );
    try {
      return await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

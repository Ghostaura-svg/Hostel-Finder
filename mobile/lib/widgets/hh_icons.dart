import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Exact SVG icon set copied verbatim from Hostel_Hunt_App_Final.html.
class HhIcons {
  static Widget stayPin({double size = 48, double radius = 14}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        'assets/icons/stay_pin_512.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }

  /// Dynamic Hostel Finder arch+house+wave brand logo matching the website header.
  static Widget brandMark({
    double size = 56,
    Color primary = const Color(0xFF003B29),
    Color accent = const Color(0xFFFF7900),
  }) {
    final pHex = '#${primary.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
    final aHex = '#${accent.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
    return SvgPicture.string(
      '<svg viewBox="0 0 88 86" fill="none" xmlns="http://www.w3.org/2000/svg">'
      '<path d="M44 4C22.46 4 5 21.46 5 43c0 10.6 4.23 20.22 11.1 27.26C21.2 66.2 29.5 64 38 64c4.5 0 9 .6 13.4 1.8V42.5L44 35.8l-7.4 6.7V60h-7.8V39.2L44 25.4l15.2 13.8V68c4.2 1.4 8.3 2.3 12.1 2.7C78.4 63.7 83 53.9 83 43 83 21.46 65.54 4 44 4Z" fill="$pHex"/>'
      '<path d="M39.5 46.8c0-2.1 1.7-3.8 3.8-3.8h1.4c2.1 0 3.8 1.7 3.8 3.8V62c-3-.3-6-.4-9-.3V46.8Z" fill="$aHex"/>'
      '<path d="M10 75.5c13-8.5 27.2-8.2 40.5-1.2 11.8 6.2 21.6 5.2 28.5-1.2-9 9.6-21.3 12.3-35 5.4-12.5-6.3-23.2-6.7-34-3Z" fill="$pHex"/>'
      '</svg>',
      width: size,
      height: size,
    );
  }

  static Widget svg(String rawSvg, {double size = 20}) {
    return SvgPicture.string(rawSvg, width: size, height: size);
  }

  static Widget verifiedTick({double size = 17}) => svg(
        '<svg viewBox="0 0 24 24"><path fill="#3D9B91" d="M12 1.7 14.5 4l3.3-.3 1 3.2 3 1.5-1.3 3.1 1.3 3.1-3 1.5-1 3.2-3.3-.3L12 21.3 9.5 19l-3.3.3-1-3.2-3-1.5L3.5 11.5 2.2 8.4l3-1.5 1-3.2 3.3.3Z"/><path d="m8.6 12.3 2.3 2.3 4.5-4.8" fill="none" stroke="#fff" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/></svg>',
        size: size,
      );

  static Widget star({double size = 15}) => svg(
        '<svg viewBox="0 0 24 24" fill="#F5A623"><path d="m12 2.5 2.9 6 6.6.9-4.8 4.6 1.2 6.5L12 17.4l-5.9 3.1 1.2-6.5L2.5 9.4l6.6-.9Z"/></svg>',
        size: size,
      );

  static Widget heart({bool saved = false, double size = 20, String stroke = '#14181D'}) {
    final fill = saved ? '#E5484D' : 'none';
    final st = saved ? '#E5484D' : stroke;
    return svg(
      '<svg viewBox="0 0 24 24" fill="$fill" stroke="$st" stroke-width="2" stroke-linejoin="round"><path d="M12 20.5C6 16.5 3 13.3 3 9.6 3 6.9 5 5 7.6 5c1.8 0 3.4 1 4.4 2.5C13 6 14.6 5 16.4 5 19 5 21 6.9 21 9.6c0 3.7-3 6.9-9 10.9Z"/></svg>',
      size: size,
    );
  }

  static Widget pin({String color = '#3D9B91', double size = 15}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M12 21.5S5 15.8 5 10a7 7 0 0 1 14 0c0 5.8-7 11.5-7 11.5Z"/><circle cx="12" cy="10" r="2.6"/></svg>',
        size: size,
      );

  static Widget search({String color = '#6E767F', double size = 20}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2.2" stroke-linecap="round"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.8-3.8"/></svg>',
        size: size,
      );

  static Widget filterSliders({double size = 20}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round"><path d="M4 7h9M17 7h3M4 12h3M11 12h9M4 17h11M19 17h1"/><circle cx="15" cy="7" r="2.2" fill="#3D9B91"/><circle cx="9" cy="12" r="2.2" fill="#3D9B91"/><circle cx="17" cy="17" r="2.2" fill="#3D9B91"/></svg>',
        size: size,
      );

  static Widget bell({String color = '#14181D', double size = 20}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 9a6 6 0 1 0-12 0c0 6-2.5 7-2.5 7h17S18 15 18 9Z"/><path d="M10 20a2.2 2.2 0 0 0 4 0"/></svg>',
        size: size,
      );

  static Widget home({String color = '#9AA2AB', double size = 23}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m3.5 11 8.5-7.5L20.5 11"/><path d="M5.5 9.5V20h13V9.5"/><path d="M10 20v-5h4v5"/></svg>',
        size: size,
      );

  static Widget profile({String color = '#9AA2AB', double size = 23}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="8" r="4"/><path d="M4.5 20.5c1.6-3.4 4.3-5 7.5-5s5.9 1.6 7.5 5"/></svg>',
        size: size,
      );

  static Widget dashboard({String color = '#9AA2AB', double size = 23}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3.5" y="3.5" width="7" height="7" rx="2"/><rect x="13.5" y="3.5" width="7" height="7" rx="2"/><rect x="3.5" y="13.5" width="7" height="7" rx="2"/><rect x="13.5" y="13.5" width="7" height="7" rx="2"/></svg>',
        size: size,
      );

  static Widget building({String color = '#2C7D74', double size = 22}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 21h18"/><path d="M5 21V8l7-5 7 5v13"/><path d="M10 21v-5h4v5"/></svg>',
        size: size,
      );

  static Widget inbox({String color = '#2C7D74', double size = 22}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 12h-6l-2 3h-4l-2-3H2"/><path d="M5.5 5.1 2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.5-6.9A2 2 0 0 0 16.7 4H7.3a2 2 0 0 0-1.8 1.1Z"/></svg>',
        size: size,
      );

  static Widget shieldCheck({String color = '#2C7D74', double size = 20}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3 5 5.8v5.4c0 4.6 3 8 7 9.8 4-1.8 7-5.2 7-9.8V5.8Z"/><path d="m9 11.6 2.2 2.2 4.2-4.2"/></svg>',
        size: size,
      );

  static Widget eye({String color = '#2C7D74', double size = 19}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M2 12s3.5-6.5 10-6.5S22 12 22 12s-3.5 6.5-10 6.5S2 12 2 12Z"/><circle cx="12" cy="12" r="3"/></svg>',
        size: size,
      );

  static Widget bed({String color = '#2C7D74', double size = 19}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 18v-6a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2v6"/><path d="M3 18h18M5 10V6h14v4"/></svg>',
        size: size,
      );

  static Widget wallet({String color = '#2C7D74', double size = 19}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 7a2 2 0 0 1 2-2h13a1 1 0 0 1 1 1v2"/><path d="M3 7v10a2 2 0 0 0 2 2h15a1 1 0 0 0 1-1v-8a1 1 0 0 0-1-1H5a2 2 0 0 1-2-2Z"/><circle cx="16.5" cy="14" r="1.2" fill="$color" stroke="none"/></svg>',
        size: size,
      );

  static Widget logout({String color = '#B4232A', double size = 19}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H6a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h3"/><path d="m16 17 5-5-5-5"/><path d="M21 12H9"/></svg>',
        size: size,
      );

  static Widget help({String color = '#2C7D74', double size = 19}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2.1" stroke-linecap="round"><circle cx="12" cy="12" r="9"/><path d="M9.5 9.3A2.6 2.6 0 1 1 12 12.6V14"/><circle cx="12" cy="17.2" r="1" fill="$color" stroke="none"/></svg>',
        size: size,
      );

  static Widget plus({String color = '#2C7D74', double size = 20}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2.2" stroke-linecap="round"><path d="M12 5v14M5 12h14"/></svg>',
        size: size,
      );

  static Widget check({String color = '#fff', double size = 16, double strokeWidth = 2.6}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="$strokeWidth" stroke-linecap="round" stroke-linejoin="round"><path d="m4.5 12.5 5 5 10-11"/></svg>',
        size: size,
      );

  static Widget chat({String color = '#fff', double size = 18}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a8 8 0 0 1-8 8H4l-1 1V12a8 8 0 0 1 8-8h2a8 8 0 0 1 8 8Z"/></svg>',
        size: size,
      );

  static Widget phone({String color = '#14181D', double size = 18}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M5 4h4l2 5-2.5 1.5a12 12 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16.5 16.5 0 0 1 3 6a2 2 0 0 1 2-2Z"/></svg>',
        size: size,
      );

  static Widget share({String color = '#14181D', double size = 19}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M12 15V4m0 0L8 7.5M12 4l4 3.5"/><path d="M5 13v6a1.5 1.5 0 0 0 1.5 1.5h11A1.5 1.5 0 0 0 19 19v-6"/></svg>',
        size: size,
      );

  static Widget users({String color = '#2C7D74', double size = 16}) => svg(
        '<svg viewBox="0 0 24 24" fill="none" stroke="$color" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="9" cy="8" r="3.2"/><path d="M3.5 19.5c.8-3 2.8-4.5 5.5-4.5s4.7 1.5 5.5 4.5"/><path d="M16 5.4a3.2 3.2 0 0 1 0 5.9M17.8 15.3c1.5.7 2.4 2 2.8 4.2"/></svg>',
        size: size,
      );

  static const Map<String, String> _facilityPaths = {
    'Wi-Fi': '<path d="M2.5 9a15 15 0 0 1 19 0"/><path d="M5.5 12.5a10.5 10.5 0 0 1 13 0"/><path d="M8.6 16a6 6 0 0 1 6.8 0"/><circle cx="12" cy="19.4" r="1.3" fill="#2C7D74" stroke="none"/>',
    'Meals': '<path d="M4 17h16"/><path d="M5 17a7 7 0 0 1 14 0"/><path d="M12 10V8.5"/><circle cx="12" cy="7" r="1.2"/>',
    'Laundry': '<rect x="5" y="3" width="14" height="18" rx="2.5"/><circle cx="12" cy="13.5" r="4.2"/><path d="M8.2 6.2h.01M11 6.2h3"/>',
    'CCTV': '<path d="m3 8 13-4 2 5.5L5 13.5Z"/><path d="M8 12.5v4a2.5 2.5 0 0 0 5 0v-1.8"/><circle cx="16.4" cy="6.6" r="1" fill="#2C7D74" stroke="none"/>',
    'Study Room': '<path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20V3H6.5A2.5 2.5 0 0 0 4 5.5Z"/><path d="M4 19.5A2.5 2.5 0 0 0 6.5 22H20v-5"/>',
    'Generator': '<path d="M13 2 4.5 13.5H11L9.5 22 19 10h-6.5Z"/>',
    'AC Rooms': '<path d="M12 3v18M5 6l14 12M19 6 5 18M12 3l-2.2 2.4M12 3l2.2 2.4M12 21l-2.2-2.4M12 21l2.2-2.4"/>',
    'Attached Bath': '<path d="M4 12h16v2a5 5 0 0 1-5 5H9a5 5 0 0 1-5-5Z"/><path d="M6 12V6a2 2 0 0 1 4 0"/><path d="M7 21l-1 1.5M17 21l1 1.5"/>',
    'Parking': '<rect x="4" y="4" width="16" height="16" rx="3"/><path d="M10 17V7.5h3.2a3 3 0 0 1 0 6H10"/>',
    'Warden': '<path d="M12 3 5 5.8v5.4c0 4.6 3 8 7 9.8 4-1.8 7-5.2 7-9.8V5.8Z"/><path d="m9 11.6 2.2 2.2L15.4 9.6"/>',
  };

  static const List<String> allFacilities = [
    'Wi-Fi',
    'Meals',
    'Laundry',
    'CCTV',
    'Study Room',
    'Generator',
    'AC Rooms',
    'Attached Bath',
    'Parking',
    'Warden',
  ];

  static Widget facility(String name, {double size = 22}) {
    final inner = _facilityPaths[name] ?? _facilityPaths['Wi-Fi']!;
    return svg(
      '<svg viewBox="0 0 24 24" fill="none" stroke="#2C7D74" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">$inner</svg>',
      size: size,
    );
  }
}

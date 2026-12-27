import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/place_search_service.dart';
import '../state/app_state.dart';
import '../theme/hh_theme.dart';
import '../widgets/hh_icons.dart';
import '../widgets/hh_widgets.dart';
import '../widgets/hostel_map_widget.dart';
import 'location_picker_screen.dart';

class OwnerHostelFormScreen extends StatefulWidget {
  final AppState appState;
  final OwnerListingModel? editing;

  const OwnerHostelFormScreen({super.key, required this.appState, this.editing});

  @override
  State<OwnerHostelFormScreen> createState() => _OwnerHostelFormScreenState();
}

class _OwnerHostelFormScreenState extends State<OwnerHostelFormScreen> {
  static const List<String> _singleFacilityOptions = [
    'Kitchen Access',
    'Air Conditioning (AC)',
    'Ceiling Fan',
    'Cupboard / Wardrobe',
    'Study Table',
    'Chair',
    'Wi-Fi',
    'Bed & Mattress',
    'Laundry',
    'CCTV',
    'Generator',
    'Meals',
  ];

  static const List<String> _sharedFacilityOptions = [
    'Kitchen Access',
    'Air Conditioning (AC)',
    'Ceiling Fan',
    'Individual Cupboard',
    'Study Table',
    'Chair',
    'Wi-Fi',
    'Individual Bed & Mattress',
    'Laundry',
    'CCTV',
    'Generator',
    'Meals',
  ];

  // Hostel core fields
  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _type = '';
  double? _latitude;
  double? _longitude;
  bool _mapTouching = false;
  File? _pickedPhoto;
  File? _hostelDoc;

  // Multi-select accommodation types
  bool _hasSingle = false;
  bool _hasDouble = false;
  bool _hasShared = true;
  bool _hasDorm = false;
  bool _singleExpanded = true;
  bool _doubleExpanded = true;
  bool _sharedExpanded = true;
  bool _dormExpanded = true;

  // Single room independent fields
  final _sTotalRoomsCtrl = TextEditingController();
  final _sAvailRoomsCtrl = TextEditingController();
  final _sRentCtrl = TextEditingController();
  String _sBathroom = ''; // '' | 'Attached Bathroom' | 'Shared Bathroom'
  final Set<String> _sFacilities = {'Wi-Fi', 'Ceiling Fan', 'Bed & Mattress'};

  // Double room independent fields
  final _dTotalRoomsCtrl = TextEditingController();
  final _dAvailRoomsCtrl = TextEditingController();
  final _dRentCtrl = TextEditingController();
  String _dBathroom = '';
  final Set<String> _dFacilities = {'Wi-Fi', 'Ceiling Fan', 'Bed & Mattress'};

  // Shared room independent fields
  final _shTotalBedsCtrl = TextEditingController();
  final _shAvailBedsCtrl = TextEditingController();
  final _shRentCtrl = TextEditingController();
  final _shRoomsCountCtrl = TextEditingController();
  final _shBedsPerRoomCtrl = TextEditingController();
  String _shBathroom = ''; // '' | 'Attached Bathroom' | 'Shared Bathroom'
  final Set<String> _shFacilities = {'Wi-Fi', 'Ceiling Fan', 'Individual Bed & Mattress'};

  // Dormitory independent fields
  final _dmTotalBedsCtrl = TextEditingController();
  final _dmAvailBedsCtrl = TextEditingController();
  final _dmRentCtrl = TextEditingController();
  String _dmBathroom = '';
  final Set<String> _dmFacilities = {'Wi-Fi', 'Ceiling Fan', 'Individual Bed & Mattress'};

  bool _submitting = false;
  Map<String, dynamic>? _submitted;
  final Map<String, String?> _errs = {};

  bool get _isEdit => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    if (e != null) {
      _nameCtrl.text = e.name;
      _cityCtrl.text = e.city;
      _areaCtrl.text = e.area;
      _addressCtrl.text = e.address.isNotEmpty ? e.address : '${e.area}, ${e.city}';
      _latitude = e.latitude;
      _longitude = e.longitude;
      _type = e.type;
      _descCtrl.text = e.description;

      _hasSingle = e.singleRoom != null;
      _hasDouble = e.doubleRoom != null;
      _hasShared = e.sharedRoom != null;
      _hasDorm = e.dormRoom != null;
      if (!_hasSingle && !_hasDouble && !_hasShared && !_hasDorm) {
        if (e.roomType == 'Single') {
          _hasSingle = true;
        } else if (e.roomType == 'Double') {
          _hasDouble = true;
        } else if (e.roomType.toLowerCase().contains('dorm')) {
          _hasDorm = true;
        } else {
          _hasShared = true;
        }
      }

      if (e.singleRoom != null) {
        final sr = e.singleRoom!;
        _sTotalRoomsCtrl.text = '${sr.totalRooms}';
        _sAvailRoomsCtrl.text = '${sr.availableRooms}';
        _sRentCtrl.text = '${sr.monthlyRent}';
        _sFacilities.clear();
        for (final f in sr.facilities) {
          if (f == 'Attached Bathroom' || f == 'Shared Bathroom') {
            _sBathroom = f;
          } else {
            _sFacilities.add(f);
          }
        }
      }

      if (e.doubleRoom != null) {
        final dr = e.doubleRoom!;
        _dTotalRoomsCtrl.text = '${dr.totalRooms}';
        _dAvailRoomsCtrl.text = '${dr.availableRooms}';
        _dRentCtrl.text = '${dr.monthlyRent}';
        _dFacilities.clear();
        for (final f in dr.facilities) {
          if (f == 'Attached Bathroom' || f == 'Shared Bathroom') {
            _dBathroom = f;
          } else {
            _dFacilities.add(f);
          }
        }
      }

      if (e.sharedRoom != null) {
        final sh = e.sharedRoom!;
        _shTotalBedsCtrl.text = '${sh.totalBeds}';
        _shAvailBedsCtrl.text = '${sh.availableBeds}';
        _shRentCtrl.text = '${sh.monthlyRent}';
        if (sh.totalRooms > 0) _shRoomsCountCtrl.text = '${sh.totalRooms}';
        if (sh.bedsPerRoom != null && sh.bedsPerRoom! > 0) {
          _shBedsPerRoomCtrl.text = '${sh.bedsPerRoom}';
        }
        _shFacilities.clear();
        for (final f in sh.facilities) {
          if (f == 'Attached Bathroom' || f == 'Shared Bathroom') {
            _shBathroom = f;
          } else {
            _shFacilities.add(f);
          }
        }
      }

      if (e.dormRoom != null) {
        final dm = e.dormRoom!;
        _dmTotalBedsCtrl.text = '${dm.totalBeds}';
        _dmAvailBedsCtrl.text = '${dm.availableBeds}';
        _dmRentCtrl.text = '${dm.monthlyRent}';
        _dmFacilities.clear();
        for (final f in dm.facilities) {
          if (f == 'Attached Bathroom' || f == 'Shared Bathroom') {
            _dmBathroom = f;
          } else {
            _dmFacilities.add(f);
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _areaCtrl.dispose();
    _addressCtrl.dispose();
    _descCtrl.dispose();
    _sTotalRoomsCtrl.dispose();
    _sAvailRoomsCtrl.dispose();
    _sRentCtrl.dispose();
    _dTotalRoomsCtrl.dispose();
    _dAvailRoomsCtrl.dispose();
    _dRentCtrl.dispose();
    _shTotalBedsCtrl.dispose();
    _shAvailBedsCtrl.dispose();
    _shRentCtrl.dispose();
    _shRoomsCountCtrl.dispose();
    _shBedsPerRoomCtrl.dispose();
    _dmTotalBedsCtrl.dispose();
    _dmAvailBedsCtrl.dispose();
    _dmRentCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
      if (picked != null && mounted) {
        setState(() => _pickedPhoto = File(picked.path));
      }
    } on PlatformException catch (e) {
      if (mounted) showHhToast(context, e.message ?? 'Could not open gallery on this device.');
    } catch (_) {
      if (mounted) showHhToast(context, 'Could not pick cover photo. Please try again.');
    }
  }

  Future<void> _pickHostelDocument() async {
    final file = await pickHhDocumentImage(
      context,
      title: 'Upload Hostel Document',
    );
    if (file != null && mounted) {
      setState(() {
        _hostelDoc = file;
        _errs.remove('document');
      });
    }
  }

  Future<void> _openLocationPicker() async {
    final initial = (_latitude != null && _longitude != null)
        ? LatLng(_latitude!, _longitude!)
        : null;
    final picked = await Navigator.of(context).push<PickedHostelLocation>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          initialLocation: initial,
          initialCity: _cityCtrl.text.trim(),
          initialArea: _areaCtrl.text.trim(),
          title: 'Set Hostel Location',
          confirmLabel: 'Confirm Hostel Location',
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _latitude = picked.latitude;
      _longitude = picked.longitude;
      _cityCtrl.text = picked.city;
      if (picked.area.isNotEmpty) _areaCtrl.text = picked.area;
      _addressCtrl.text = picked.address;
      _errs.remove('city');
      _errs.remove('area');
      _errs.remove('location');
    });
  }

  Future<void> _toggleAccommodationType(String type) async {
    final (bool currentlySelected, bool hasSavedOrEntered, String label) = switch (type) {
      'single' => (
          _hasSingle,
          _sTotalRoomsCtrl.text.trim().isNotEmpty || _sRentCtrl.text.trim().isNotEmpty || widget.editing?.singleRoom != null,
          'Single Rooms',
        ),
      'double' => (
          _hasDouble,
          _dTotalRoomsCtrl.text.trim().isNotEmpty || _dRentCtrl.text.trim().isNotEmpty || widget.editing?.doubleRoom != null,
          'Double Rooms',
        ),
      'dorm' => (
          _hasDorm,
          _dmTotalBedsCtrl.text.trim().isNotEmpty || _dmRentCtrl.text.trim().isNotEmpty || widget.editing?.dormRoom != null,
          'Dormitory',
        ),
      _ => (
          _hasShared,
          _shTotalBedsCtrl.text.trim().isNotEmpty || _shRentCtrl.text.trim().isNotEmpty || widget.editing?.sharedRoom != null,
          'Shared Rooms',
        ),
    };

    if (currentlySelected && hasSavedOrEntered) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            'Remove $label?',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          content: Text(
            'Deselecting $label will exclude it when you save. Active bookings cannot be removed.',
            style: const TextStyle(fontSize: 13.5, color: HhColors.body, height: 1.45),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Deselect', style: TextStyle(color: HhColors.redText, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() {
      switch (type) {
        case 'single':
          _hasSingle = !_hasSingle;
          if (_hasSingle) _singleExpanded = true;
        case 'double':
          _hasDouble = !_hasDouble;
          if (_hasDouble) _doubleExpanded = true;
        case 'dorm':
          _hasDorm = !_hasDorm;
          if (_hasDorm) _dormExpanded = true;
        default:
          _hasShared = !_hasShared;
          if (_hasShared) _sharedExpanded = true;
      }
      _errs.remove('room_types');
    });
  }

  List<String> _composeFacilities(String bathroom, Set<String> items) {
    final out = <String>[];
    if (bathroom.isNotEmpty) out.add(bathroom);
    out.addAll(items);
    return out;
  }

  Future<void> _submit() async {
    if (_submitting) return;

    final name = _nameCtrl.text.trim();
    final city = _cityCtrl.text.trim();
    final area = _areaCtrl.text.trim();
    final address = _addressCtrl.text.trim().isNotEmpty ? _addressCtrl.text.trim() : '$area, $city';
    final desc = _descCtrl.text.trim();

    final errs = <String, String?>{};
    if (name.length < 3) errs['name'] = 'Enter the hostel name (at least 3 characters).';
    if (city.length < 2) errs['city'] = 'Set location or enter the city.';
    if (area.length < 2) errs['area'] = 'Enter the area or sector.';
    if (_latitude == null || _longitude == null) {
      errs['location'] = 'Tap "Set Location" to pin your hostel on the map so seekers can find it nearby.';
    }
    if (_type.isEmpty) errs['gender'] = 'Select boys or girls hostel.';
    if (desc.length < 20) errs['description'] = 'Write a short description (at least 20 characters).';

    if (!_hasSingle && !_hasDouble && !_hasShared && !_hasDorm) {
      errs['room_types'] = 'Select at least one accommodation type (Single, Double, Shared, or Dormitory).';
    }

    final roomConfigs = <String, dynamic>{};

    if (_hasSingle) {
      final sTotal = int.tryParse(_sTotalRoomsCtrl.text.trim());
      final sAvail = int.tryParse(_sAvailRoomsCtrl.text.trim());
      final sRent = int.tryParse(_sRentCtrl.text.trim());

      if (sTotal == null || sTotal < 1 || sTotal > 500) {
        errs['single_total_rooms'] = 'Enter total single rooms (1 or more).';
      }
      if (sAvail == null || sAvail < 0) {
        errs['single_available_rooms'] = 'Available rooms cannot be negative.';
      } else if (sTotal != null && sAvail > sTotal) {
        errs['single_available_rooms'] = 'Available single rooms cannot exceed total single rooms.';
      }
      if (sRent == null || sRent < 1000 || sRent > 500000) {
        errs['single_monthly_rent'] = 'Enter valid monthly rent per room (Rs 1,000 – Rs 500,000).';
      }

      roomConfigs['single'] = {
        'total_rooms': sTotal ?? 0,
        'available_rooms': sAvail ?? 0,
        'monthly_rent': sRent ?? 0,
        'facilities': _composeFacilities(_sBathroom, _sFacilities),
      };
    }

    if (_hasDouble) {
      final dTotal = int.tryParse(_dTotalRoomsCtrl.text.trim());
      final dAvail = int.tryParse(_dAvailRoomsCtrl.text.trim());
      final dRent = int.tryParse(_dRentCtrl.text.trim());

      if (dTotal == null || dTotal < 1 || dTotal > 500) {
        errs['double_total_rooms'] = 'Enter total double rooms (1 or more).';
      }
      if (dAvail == null || dAvail < 0) {
        errs['double_available_rooms'] = 'Available double rooms cannot be negative.';
      } else if (dTotal != null && dAvail > dTotal) {
        errs['double_available_rooms'] = 'Available double rooms cannot exceed total double rooms.';
      }
      if (dRent == null || dRent < 1000 || dRent > 500000) {
        errs['double_monthly_rent'] = 'Enter valid monthly rent per double room (Rs 1,000 – Rs 500,000).';
      }

      roomConfigs['double'] = {
        'total_rooms': dTotal ?? 0,
        'available_rooms': dAvail ?? 0,
        'monthly_rent': dRent ?? 0,
        'facilities': _composeFacilities(_dBathroom, _dFacilities),
      };
    }

    if (_hasDorm) {
      final dmTotal = int.tryParse(_dmTotalBedsCtrl.text.trim());
      final dmAvail = int.tryParse(_dmAvailBedsCtrl.text.trim());
      final dmRent = int.tryParse(_dmRentCtrl.text.trim());

      if (dmTotal == null || dmTotal < 1 || dmTotal > 2000) {
        errs['dorm_total_beds'] = 'Enter total dormitory beds (1 or more).';
      }
      if (dmAvail == null || dmAvail < 0) {
        errs['dorm_available_beds'] = 'Available dormitory beds cannot be negative.';
      } else if (dmTotal != null && dmAvail > dmTotal) {
        errs['dorm_available_beds'] = 'Available dormitory beds cannot exceed total dormitory beds.';
      }
      if (dmRent == null || dmRent < 1000 || dmRent > 500000) {
        errs['dorm_monthly_rent'] = 'Enter valid monthly rent per dorm bed (Rs 1,000 – Rs 500,000).';
      }

      roomConfigs['dorm'] = {
        'total_beds': dmTotal ?? 0,
        'available_beds': dmAvail ?? 0,
        'monthly_rent': dmRent ?? 0,
        'facilities': _composeFacilities(_dmBathroom, _dmFacilities),
      };
    }

    if (_hasShared) {
      final shTotalBeds = int.tryParse(_shTotalBedsCtrl.text.trim());
      final shAvailBeds = int.tryParse(_shAvailBedsCtrl.text.trim());
      final shRent = int.tryParse(_shRentCtrl.text.trim());
      final shRoomsRaw = _shRoomsCountCtrl.text.trim();
      final shBedsPerRoomRaw = _shBedsPerRoomCtrl.text.trim();
      final shRooms = shRoomsRaw.isEmpty ? null : int.tryParse(shRoomsRaw);
      final shBedsPerRoom = shBedsPerRoomRaw.isEmpty ? null : int.tryParse(shBedsPerRoomRaw);

      if (shTotalBeds == null || shTotalBeds < 1 || shTotalBeds > 2000) {
        errs['shared_total_beds'] = 'Enter total beds (1 or more).';
      }
      if (shAvailBeds == null || shAvailBeds < 0) {
        errs['shared_available_beds'] = 'Available beds cannot be negative.';
      } else if (shTotalBeds != null && shAvailBeds > shTotalBeds) {
        errs['shared_available_beds'] = 'Available beds cannot exceed total beds.';
      }
      if (shRent == null || shRent < 1000 || shRent > 500000) {
        errs['shared_monthly_rent'] = 'Enter valid monthly rent per bed (Rs 1,000 – Rs 500,000).';
      }
      if (shRooms != null && shRooms < 0) {
        errs['shared_total_rooms'] = 'Shared rooms count cannot be negative.';
      }
      if (shBedsPerRoom != null && (shBedsPerRoom < 1 || shBedsPerRoom > 30)) {
        errs['shared_beds_per_room'] = 'Beds per room must be between 1 and 30.';
      }
      if (shRooms != null &&
          shRooms > 0 &&
          shBedsPerRoom != null &&
          shTotalBeds != null &&
          shTotalBeds > (shRooms * shBedsPerRoom)) {
        errs['shared_total_beds'] =
            'Total beds cannot exceed rooms × beds per room (${shRooms * shBedsPerRoom}).';
      }

      roomConfigs['shared'] = {
        'total_beds': shTotalBeds ?? 0,
        'available_beds': shAvailBeds ?? 0,
        'monthly_rent': shRent ?? 0,
        'total_rooms': ?shRooms,
        'beds_per_room': ?shBedsPerRoom,
        'facilities': _composeFacilities(_shBathroom, _shFacilities),
      };
    }

    if (!_isEdit && _hostelDoc == null) {
      errs['document'] = 'Upload a hostel document (deed, rent agreement, utility bill, or registration).';
    }

    setState(() {
      _errs
        ..clear()
        ..addAll(errs);
    });
    if (errs.isNotEmpty) {
      showHhToast(context, 'Please fix the highlighted fields');
      return;
    }

    setState(() => _submitting = true);
    try {
      final res = await widget.appState.saveOwnerHostel(
        editingId: widget.editing?.id,
        imageFile: _pickedPhoto,
        documentFile: _hostelDoc,
        payload: {
          'name': name,
          'city': city,
          'area': area,
          'address': address,
          'latitude': _latitude,
          'longitude': _longitude,
          'type': _type,
          'description': desc,
          'room_configs': roomConfigs,
        },
      );
      if (!mounted) return;
      if (_isEdit) {
        showHhToast(context, _hostelDoc != null ? 'Saved — document sent for admin review' : 'Changes saved for $name');
        Navigator.of(context).pop();
      } else {
        setState(() => _submitted = {
              'name': name,
              'area': area,
              'city': city,
              'price': (res['price_per_month'] as num?)?.toInt() ?? 0,
              'room': (res['room_type'] as String?) ?? 'Hostel',
              'status': 'Live (Document pending admin review)',
            });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.errors.isNotEmpty) {
        final serverErrs = <String, String?>{};
        e.errors.forEach((k, v) {
          if (v.isNotEmpty) serverErrs[k] = v.first;
        });
        setState(() => _errs.addAll(serverErrs));
      }
      showHhToast(context, e.message);
    } catch (_) {
      if (mounted) showHhToast(context, 'Could not save hostel. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _dec(String hint, {bool invalid = false}) {
    final p = HhTheme.of(context);
    return InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.72), fontSize: 14.5),
        filled: true,
        fillColor: p.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: invalid ? HhColors.red : p.line, width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: invalid ? HhColors.red : p.line, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: invalid ? HhColors.red : p.hl, width: 1.8),
        ),
      );
  }

  Widget _field(String label, Widget child, {String? err, String? hint}) {
    final p = HhTheme.of(context);
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.ink)),
          const SizedBox(height: 6),
          child,
          if (hint != null) ...[
            const SizedBox(height: 5),
            Text(hint, style: TextStyle(fontSize: 11.5, color: p.muted)),
          ],
          if (err != null) ...[
            const SizedBox(height: 5),
            Text(err, style: const TextStyle(color: HhColors.redErr, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ],
      );
  }

  Widget _bathroomSelector({
    required String selected,
    required ValueChanged<String> onChanged,
  }) {
    final p = HhTheme.of(context);
    return Row(
      children: ['Attached Bathroom', 'Shared Bathroom'].map((opt) {
        final on = selected == opt;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: opt == 'Attached Bathroom' ? 8 : 0),
            child: InkWell(
              onTap: () => onChanged(on ? '' : opt),
              borderRadius: BorderRadius.circular(11),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(
                  color: on ? p.tint : p.surface,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: on ? p.hl : p.line, width: 1.3),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      on ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                      size: 16,
                      color: on ? p.hlText : p.muted,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        opt,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: on ? p.hlText : p.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _facilityChips({
    required List<String> options,
    required Set<String> selected,
    required ValueChanged<String> onToggle,
  }) {
    final p = HhTheme.of(context);
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: options.map((f) {
        final on = selected.contains(f);
        return GestureDetector(
          onTap: () => onToggle(f),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: on ? p.hl : p.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: on ? p.hl : p.line, width: 1.2),
            ),
            child: Text(
              f,
              style: TextStyle(
                color: on ? p.btnInk : p.ink,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted != null) return _buildSuccess(context);

    final sTotalVal = int.tryParse(_sTotalRoomsCtrl.text.trim()) ?? 0;
    final sAvailVal = int.tryParse(_sAvailRoomsCtrl.text.trim()) ?? 0;
    final sOccupied = (sTotalVal - sAvailVal).clamp(0, sTotalVal);

    final dTotalVal = int.tryParse(_dTotalRoomsCtrl.text.trim()) ?? 0;
    final dAvailVal = int.tryParse(_dAvailRoomsCtrl.text.trim()) ?? 0;
    final dOccupied = (dTotalVal - dAvailVal).clamp(0, dTotalVal);

    final shTotalVal = int.tryParse(_shTotalBedsCtrl.text.trim()) ?? 0;
    final shAvailVal = int.tryParse(_shAvailBedsCtrl.text.trim()) ?? 0;
    final shOccupied = (shTotalVal - shAvailVal).clamp(0, shTotalVal);

    final dmTotalVal = int.tryParse(_dmTotalBedsCtrl.text.trim()) ?? 0;
    final dmAvailVal = int.tryParse(_dmAvailBedsCtrl.text.trim()) ?? 0;
    final dmOccupied = (dmTotalVal - dmAvailVal).clamp(0, dmTotalVal);

    final p = HhTheme.of(context);
    return Scaffold(
      backgroundColor: p.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: _mapTouching ? const NeverScrollableScrollPhysics() : null,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chevron_left, color: HhColors.tealDark, size: 22),
                      SizedBox(width: 2),
                      Text(
                        'Back to My Hostels',
                        style: TextStyle(color: HhColors.tealDark, fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isEdit ? 'Edit Hostel & Rooms' : 'Add Hostel',
                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.5),
              ),
              const SizedBox(height: 16),

              // Core Hostel Information
              _field(
                'Hostel Name',
                TextField(
                  controller: _nameCtrl,
                  onChanged: (_) => setState(() => _errs.remove('name')),
                  decoration: _dec('e.g. Margalla Student Lodge', invalid: _errs['name'] != null),
                ),
                err: _errs['name'],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _field(
                      'City',
                      TextField(
                        controller: _cityCtrl,
                        onChanged: (_) => setState(() => _errs.remove('city')),
                        decoration: _dec('Any city (e.g. Mianwali)', invalid: _errs['city'] != null),
                      ),
                      err: _errs['city'],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _field(
                      'Hostel Type',
                      DropdownButtonFormField<String>(
                        initialValue: _type.isEmpty ? null : _type,
                        isExpanded: true,
                        dropdownColor: p.surface,
                        style: TextStyle(color: p.ink, fontSize: 14),
                        decoration: _dec('Boys / Girls', invalid: _errs['gender'] != null),
                        items: const [
                          DropdownMenuItem(value: 'Boys Hostel', child: Text('Boys Hostel')),
                          DropdownMenuItem(value: 'Girls Hostel', child: Text('Girls Hostel')),
                        ],
                        onChanged: (v) => setState(() {
                          _type = v ?? '';
                          _errs.remove('gender');
                        }),
                      ),
                      err: _errs['gender'],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _field(
                'Area / Sector',
                TextField(
                  controller: _areaCtrl,
                  onChanged: (_) => setState(() => _errs.remove('area')),
                  decoration: _dec('e.g. G-11 Markaz or Johar Town', invalid: _errs['area'] != null),
                ),
                err: _errs['area'],
              ),
              const SizedBox(height: 14),
              _field(
                'Map Location',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HhButton(
                      label: _latitude != null && _longitude != null
                          ? 'Update Map Pin'
                          : 'Set Location on Map',
                      style: _latitude != null ? HhButtonStyle.ghost : HhButtonStyle.navy,
                      icon: Icon(
                        Icons.pin_drop_rounded,
                        size: 18,
                        color: _latitude != null ? p.hlText : Colors.white,
                      ),
                      minHeight: 46,
                      onPressed: _openLocationPicker,
                    ),
                    if (_latitude != null && _longitude != null) ...[
                      const SizedBox(height: 10),
                      HostelMapWidget(
                        key: ValueKey('owner_pin_${_latitude!.toStringAsFixed(5)}_${_longitude!.toStringAsFixed(5)}'),
                        center: LatLng(_latitude!, _longitude!),
                        pinLocation: LatLng(_latitude!, _longitude!),
                        pinLabel: _nameCtrl.text.trim().isNotEmpty ? _nameCtrl.text.trim() : 'Hostel Pin',
                        height: 180,
                        showDirectionsButton: false,
                        showExpandButton: true,
                        onInteractionChanged: (touching) => setState(() => _mapTouching = touching),
                        onLocationTapped: (pt) async {
                          setState(() {
                            _latitude = pt.latitude;
                            _longitude = pt.longitude;
                          });
                          final rev = await PlaceSearchService.reverseGeocode(pt.latitude, pt.longitude);
                          if (!mounted) return;
                          setState(() {
                            if (rev.city.isNotEmpty) _cityCtrl.text = rev.city;
                            if (rev.area.isNotEmpty) _areaCtrl.text = rev.area;
                            _addressCtrl.text = rev.address;
                          });
                        },
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${_addressCtrl.text.isNotEmpty ? '${_addressCtrl.text} · ' : ''}${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}',
                        style: TextStyle(fontSize: 11.5, color: p.muted),
                      ),
                    ],
                  ],
                ),
                err: _errs['location'],
                hint: 'Search any Pakistani city, road, or university and pin the exact hostel building.',
              ),

              const SizedBox(height: 20),
              // Multi-Select Accommodation Types
              Text(
                'Available Room Types',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: p.ink),
              ),
              const SizedBox(height: 4),
              Text(
                'Select one or more accommodation types offered in this hostel.',
                style: TextStyle(fontSize: 12.5, color: p.muted),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _RoomTypeSelectCard(
                      title: 'Single Rooms',
                      subtitle: 'Tracked by rooms',
                      icon: Icons.door_front_door_outlined,
                      selected: _hasSingle,
                      onTap: () => _toggleAccommodationType('single'),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _RoomTypeSelectCard(
                      title: 'Double Rooms',
                      subtitle: '2-bed rooms',
                      icon: Icons.king_bed_outlined,
                      selected: _hasDouble,
                      onTap: () => _toggleAccommodationType('double'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    child: _RoomTypeSelectCard(
                      title: 'Shared Rooms',
                      subtitle: 'Tracked by beds',
                      icon: Icons.bed_outlined,
                      selected: _hasShared,
                      onTap: () => _toggleAccommodationType('shared'),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _RoomTypeSelectCard(
                      title: 'Dormitory',
                      subtitle: 'Hall beds',
                      icon: Icons.groups_outlined,
                      selected: _hasDorm,
                      onTap: () => _toggleAccommodationType('dorm'),
                    ),
                  ),
                ],
              ),
              if (_errs['room_types'] != null) ...[
                const SizedBox(height: 6),
                Text(
                  _errs['room_types']!,
                  style: const TextStyle(color: HhColors.redErr, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],

              // Dynamic Single Room Details Section
              if (_hasSingle) ...[
                const SizedBox(height: 16),
                _RoomConfigSection(
                  title: 'Single Room Details',
                  badge: sTotalVal > 0 ? '$sAvailVal avail · $sOccupied occupied' : 'Rooms',
                  expanded: _singleExpanded,
                  onToggleExpand: () => setState(() => _singleExpanded = !_singleExpanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _field(
                              'Total Single Rooms',
                              TextField(
                                controller: _sTotalRoomsCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                onChanged: (_) => setState(() => _errs.remove('single_total_rooms')),
                                decoration: _dec('e.g. 10', invalid: _errs['single_total_rooms'] != null),
                              ),
                              err: _errs['single_total_rooms'],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _field(
                              'Available Single Rooms',
                              TextField(
                                controller: _sAvailRoomsCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                onChanged: (_) => setState(() => _errs.remove('single_available_rooms')),
                                decoration: _dec('e.g. 4', invalid: _errs['single_available_rooms'] != null),
                              ),
                              err: _errs['single_available_rooms'],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _field(
                        'Monthly Rent per Room (Rs)',
                        TextField(
                          controller: _sRentCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          onChanged: (_) => setState(() => _errs.remove('single_monthly_rent')),
                          decoration: _dec('e.g. 22000', invalid: _errs['single_monthly_rent'] != null),
                        ),
                        err: _errs['single_monthly_rent'],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Bathroom',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink),
                      ),
                      const SizedBox(height: 6),
                      _bathroomSelector(
                        selected: _sBathroom,
                        onChanged: (v) => setState(() => _sBathroom = v),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Single Room Facilities',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink),
                      ),
                      const SizedBox(height: 7),
                      _facilityChips(
                        options: _singleFacilityOptions,
                        selected: _sFacilities,
                        onToggle: (f) => setState(() {
                          if (_sFacilities.contains(f)) {
                            _sFacilities.remove(f);
                          } else {
                            _sFacilities.add(f);
                          }
                        }),
                      ),
                    ],
                  ),
                ),
              ],

              // Dynamic Double Room Details Section
              if (_hasDouble) ...[
                const SizedBox(height: 16),
                _RoomConfigSection(
                  title: 'Double Room Details',
                  badge: dTotalVal > 0 ? '$dAvailVal avail · $dOccupied occupied' : 'Rooms',
                  expanded: _doubleExpanded,
                  onToggleExpand: () => setState(() => _doubleExpanded = !_doubleExpanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _field(
                              'Total Double Rooms',
                              TextField(
                                controller: _dTotalRoomsCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                onChanged: (_) => setState(() => _errs.remove('double_total_rooms')),
                                decoration: _dec('e.g. 6', invalid: _errs['double_total_rooms'] != null),
                              ),
                              err: _errs['double_total_rooms'],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _field(
                              'Available Double Rooms',
                              TextField(
                                controller: _dAvailRoomsCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                onChanged: (_) => setState(() => _errs.remove('double_available_rooms')),
                                decoration: _dec('e.g. 3', invalid: _errs['double_available_rooms'] != null),
                              ),
                              err: _errs['double_available_rooms'],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _field(
                        'Monthly Rent per Double Room (Rs)',
                        TextField(
                          controller: _dRentCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          onChanged: (_) => setState(() => _errs.remove('double_monthly_rent')),
                          decoration: _dec('e.g. 28000', invalid: _errs['double_monthly_rent'] != null),
                        ),
                        err: _errs['double_monthly_rent'],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Bathroom',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink),
                      ),
                      const SizedBox(height: 6),
                      _bathroomSelector(
                        selected: _dBathroom,
                        onChanged: (v) => setState(() => _dBathroom = v),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Double Room Facilities',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink),
                      ),
                      const SizedBox(height: 7),
                      _facilityChips(
                        options: _singleFacilityOptions,
                        selected: _dFacilities,
                        onToggle: (f) => setState(() {
                          if (_dFacilities.contains(f)) {
                            _dFacilities.remove(f);
                          } else {
                            _dFacilities.add(f);
                          }
                        }),
                      ),
                    ],
                  ),
                ),
              ],

              // Dynamic Shared Room Details Section
              if (_hasShared) ...[
                const SizedBox(height: 16),
                _RoomConfigSection(
                  title: 'Shared Room Details',
                  badge: shTotalVal > 0 ? '$shAvailVal beds avail · $shOccupied occupied' : 'Beds',
                  expanded: _sharedExpanded,
                  onToggleExpand: () => setState(() => _sharedExpanded = !_sharedExpanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _field(
                              'Total Beds',
                              TextField(
                                controller: _shTotalBedsCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                onChanged: (_) => setState(() => _errs.remove('shared_total_beds')),
                                decoration: _dec('e.g. 20', invalid: _errs['shared_total_beds'] != null),
                              ),
                              err: _errs['shared_total_beds'],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _field(
                              'Available Beds',
                              TextField(
                                controller: _shAvailBedsCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                onChanged: (_) => setState(() => _errs.remove('shared_available_beds')),
                                decoration: _dec('e.g. 7', invalid: _errs['shared_available_beds'] != null),
                              ),
                              err: _errs['shared_available_beds'],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _field(
                        'Monthly Rent per Bed (Rs)',
                        TextField(
                          controller: _shRentCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          onChanged: (_) => setState(() => _errs.remove('shared_monthly_rent')),
                          decoration: _dec('e.g. 12000', invalid: _errs['shared_monthly_rent'] != null),
                        ),
                        err: _errs['shared_monthly_rent'],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _field(
                              'Shared Rooms (optional)',
                              TextField(
                                controller: _shRoomsCountCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                onChanged: (_) => setState(() => _errs.remove('shared_total_rooms')),
                                decoration: _dec('e.g. 5', invalid: _errs['shared_total_rooms'] != null),
                              ),
                              err: _errs['shared_total_rooms'],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _field(
                              'Beds per Room (optional)',
                              TextField(
                                controller: _shBedsPerRoomCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                onChanged: (_) => setState(() => _errs.remove('shared_beds_per_room')),
                                decoration: _dec('e.g. 4', invalid: _errs['shared_beds_per_room'] != null),
                              ),
                              err: _errs['shared_beds_per_room'],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Bathroom',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink),
                      ),
                      const SizedBox(height: 6),
                      _bathroomSelector(
                        selected: _shBathroom,
                        onChanged: (v) => setState(() => _shBathroom = v),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Shared Room Facilities',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink),
                      ),
                      const SizedBox(height: 7),
                      _facilityChips(
                        options: _sharedFacilityOptions,
                        selected: _shFacilities,
                        onToggle: (f) => setState(() {
                          if (_shFacilities.contains(f)) {
                            _shFacilities.remove(f);
                          } else {
                            _shFacilities.add(f);
                          }
                        }),
                      ),
                    ],
                  ),
                ),
              ],

              // Dynamic Dormitory Details Section
              if (_hasDorm) ...[
                const SizedBox(height: 16),
                _RoomConfigSection(
                  title: 'Dormitory Details',
                  badge: dmTotalVal > 0 ? '$dmAvailVal beds avail · $dmOccupied occupied' : 'Beds',
                  expanded: _dormExpanded,
                  onToggleExpand: () => setState(() => _dormExpanded = !_dormExpanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _field(
                              'Total Dorm Beds',
                              TextField(
                                controller: _dmTotalBedsCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                onChanged: (_) => setState(() => _errs.remove('dorm_total_beds')),
                                decoration: _dec('e.g. 24', invalid: _errs['dorm_total_beds'] != null),
                              ),
                              err: _errs['dorm_total_beds'],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _field(
                              'Available Dorm Beds',
                              TextField(
                                controller: _dmAvailBedsCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                onChanged: (_) => setState(() => _errs.remove('dorm_available_beds')),
                                decoration: _dec('e.g. 10', invalid: _errs['dorm_available_beds'] != null),
                              ),
                              err: _errs['dorm_available_beds'],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _field(
                        'Monthly Rent per Dorm Bed (Rs)',
                        TextField(
                          controller: _dmRentCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          onChanged: (_) => setState(() => _errs.remove('dorm_monthly_rent')),
                          decoration: _dec('e.g. 9000', invalid: _errs['dorm_monthly_rent'] != null),
                        ),
                        err: _errs['dorm_monthly_rent'],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Bathroom',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink),
                      ),
                      const SizedBox(height: 6),
                      _bathroomSelector(
                        selected: _dmBathroom,
                        onChanged: (v) => setState(() => _dmBathroom = v),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Dormitory Facilities',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink),
                      ),
                      const SizedBox(height: 7),
                      _facilityChips(
                        options: _sharedFacilityOptions,
                        selected: _dmFacilities,
                        onToggle: (f) => setState(() {
                          if (_dmFacilities.contains(f)) {
                            _dmFacilities.remove(f);
                          } else {
                            _dmFacilities.add(f);
                          }
                        }),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),
              _field(
                'Cover Photo',
                GestureDetector(
                  onTap: _pickPhoto,
                  child: Container(
                    width: double.infinity,
                    height: 124,
                    decoration: BoxDecoration(
                      color: p.subtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _pickedPhoto != null ? p.hl : p.line,
                        width: 1.4,
                      ),
                    ),
                    child: _pickedPhoto != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: Image.file(_pickedPhoto!, fit: BoxFit.cover),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              HhIcons.plus(color: p.isDark ? '#FFB454' : '#2C7D74', size: 24),
                              const SizedBox(height: 6),
                              Text(
                                _isEdit ? 'Replace cover photo (optional)' : 'Choose cover photo',
                                style: TextStyle(
                                  color: p.hlText,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _field(
                _isEdit ? 'Hostel Verification Document (Optional replace)' : 'Hostel Verification Document (Required)',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_isEdit && widget.editing != null && widget.editing!.documentStatus != 'none') ...[
                      Row(
                        children: [
                          HhStatusChip(
                            switch (widget.editing!.documentStatus) {
                              'approved' => 'Doc approved',
                              'pending' => 'Doc pending review',
                              'rejected' => 'Doc rejected',
                              _ => 'Document',
                            },
                          ),
                          if (widget.editing!.documentNote.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.editing!.documentNote,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11.5, color: p.muted),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    HhDocUploadTile(
                      label: _isEdit ? 'Replace Hostel Document' : 'Upload Hostel Document',
                      hint: 'Ownership deed, rent agreement, utility bill, or hostel registration',
                      file: _hostelDoc,
                      hasExisting: widget.editing?.hasDocument == true,
                      error: _errs['document'],
                      onPick: _pickHostelDocument,
                      onClear: () => setState(() => _hostelDoc = null),
                    ),
                  ],
                ),
                hint: 'Your hostel goes live right away. Our admin reviews this document privately.',
              ),
              const SizedBox(height: 14),
              _field(
                'About the Hostel',
                TextField(
                  controller: _descCtrl,
                  minLines: 3,
                  maxLines: 5,
                  onChanged: (_) => setState(() => _errs.remove('description')),
                  decoration: _dec(
                    'Location, meals, rules, and nearby universities or offices.',
                    invalid: _errs['description'] != null,
                  ),
                ),
                err: _errs['description'],
              ),
              const SizedBox(height: 20),
              HhButton(
                label: _submitting
                    ? 'Saving…'
                    : (_isEdit ? 'Save Changes' : 'Submit Hostel'),
                onPressed: _submitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccess(BuildContext context) {
    final s = _submitted!;
    final rows = <(String, String)>[
      ('Hostel', s['name'] as String),
      ('Location', '${s['area']}, ${s['city']}'),
      ('Starting Rent', formatPkr(s['price'] as int)),
      ('Accommodation', s['room'] as String),
      ('Status', s['status'] as String),
    ];

    final p = HhTheme.of(context);
    return Scaffold(
      backgroundColor: p.page,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
          child: Column(
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(color: p.hl, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Icon(Icons.check_rounded, color: p.btnInk, size: 44),
              ),
              const SizedBox(height: 20),
              Text(
                'Hostel Is Live!',
                style: HhTheme.displayStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Your hostel is live for seekers right now. Our admin will review your uploaded document privately.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.muted, fontSize: 13.5, height: 1.5),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.line),
                ),
                child: Column(
                  children: rows.asMap().entries.map((e) {
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: e.key == 0
                          ? null
                          : BoxDecoration(border: Border(top: BorderSide(color: p.line))),
                      child: Row(
                        children: [
                          Text(e.value.$1, style: TextStyle(color: p.muted, fontSize: 13)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              e.value.$2,
                              textAlign: TextAlign.right,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.ink, fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),
              HhButton(
                label: 'View My Hostels',
                style: HhButtonStyle.navy,
                onPressed: () {
                  widget.appState.setOwnerTab(1);
                  Navigator.of(context).pop();
                },
              ),
              const SizedBox(height: 10),
              HhButton(
                label: 'Back to Dashboard',
                style: HhButtonStyle.ghost,
                onPressed: () {
                  widget.appState.setOwnerTab(0);
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomTypeSelectCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoomTypeSelectCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? p.tint : p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? p.hl : p.line, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
              color: selected ? p.hlText : p.muted,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: p.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomConfigSection extends StatelessWidget {
  final String title;
  final String badge;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final Widget child;

  const _RoomConfigSection({
    required this.title,
    required this.badge,
    required this.expanded,
    required this.onToggleExpand,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.subtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggleExpand,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.ink),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.line),
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.hlText),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: p.muted,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
              child: child,
            ),
        ],
      ),
    );
  }
}

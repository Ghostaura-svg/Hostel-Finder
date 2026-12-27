import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/hh_theme.dart';
import '../widgets/hh_icons.dart';
import '../widgets/hh_widgets.dart';

class ApplyScreen extends StatefulWidget {
  final AppState appState;
  final HostelModel hostel;

  const ApplyScreen({
    super.key,
    required this.appState,
    required this.hostel,
  });

  @override
  State<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends State<ApplyScreen> {
  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _uniCtrl = TextEditingController();
  final _courseCtrl = TextEditingController();
  final _orgCtrl = TextEditingController();
  final _jobCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();

  String _applyType = 'Student';
  String _selectedAccomType = 'shared'; // 'single' | 'shared'
  String _month = '';
  bool _submitting = false;
  Map<String, dynamic>? _submittedReceipt;
  final Map<String, String?> _errs = {};

  static const _months = [
    'January 2027',
    'February 2027',
    'March 2027',
    'April 2027',
    'May 2027',
    'June 2027',
  ];

  @override
  void initState() {
    super.initState();
    final h = widget.hostel;
    if (h.singleRoom != null) {
      _selectedAccomType = 'single';
    } else if (h.doubleRoom != null) {
      _selectedAccomType = 'double';
    } else if (h.sharedRoom != null) {
      _selectedAccomType = 'shared';
    } else if (h.dormRoom != null) {
      _selectedAccomType = 'dorm';
    } else if (h.roomType == 'Single') {
      _selectedAccomType = 'single';
    } else if (h.roomType == 'Double') {
      _selectedAccomType = 'double';
    } else if (h.roomType.toLowerCase().contains('dorm')) {
      _selectedAccomType = 'dorm';
    }
    final u = widget.appState.user;
    if (u != null) {
      _nameCtrl.text = u.name;
      _mobileCtrl.text = u.phone;
      if (u.seekerType == 'working') {
        _applyType = 'Working / organizational person';
        _orgCtrl.text = u.organization.isNotEmpty ? u.organization : u.detail;
        _jobCtrl.text = u.designation;
      } else if (u.seekerType == 'other') {
        _applyType = 'Other seeker';
        _reasonCtrl.text = u.stayReason.isNotEmpty ? u.stayReason : u.detail;
      } else {
        _applyType = 'Student';
        _uniCtrl.text = u.university.isNotEmpty ? u.university : u.detail;
        _courseCtrl.text = u.course;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _uniCtrl.dispose();
    _courseCtrl.dispose();
    _orgCtrl.dispose();
    _jobCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final mobile = _mobileCtrl.text.replaceAll(RegExp(r'[\s-]'), '');
    final errs = <String, String?>{};

    if (name.length < 3) errs['name'] = 'Please enter your full name.';
    if (!RegExp(r'^03\d{9}$').hasMatch(mobile)) {
      errs['mobile'] = 'Enter a valid 11-digit mobile number starting with 03.';
    }
    if (_applyType == 'Student' && _uniCtrl.text.trim().length < 2) {
      errs['uni'] = 'Please enter your university or college name.';
    }
    if (_applyType == 'Working / organizational person' && _orgCtrl.text.trim().length < 2) {
      errs['org'] = 'Please enter your organization or company name.';
    }
    if (_applyType == 'Other seeker' && _reasonCtrl.text.trim().length < 3) {
      errs['reason'] = 'Please tell the owner your reason for stay or occupation.';
    }
    if (_month.isEmpty) errs['month'] = 'Please select your move-in month.';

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
      final res = await widget.appState.submitApplication(widget.hostel.id, {
        'name': name,
        'phone': mobile,
        'seeker_type': _applyType,
        'accommodation_type': _selectedAccomType,
        'university': _uniCtrl.text.trim(),
        'course': _courseCtrl.text.trim(),
        'organization': _orgCtrl.text.trim(),
        'designation': _jobCtrl.text.trim(),
        'stay_reason': _reasonCtrl.text.trim(),
        'move_in_month': _month,
      });
      if (mounted) {
        setState(() => _submittedReceipt = res);
      }
    } on ApiException catch (e) {
      if (mounted) showHhToast(context, e.message);
    } catch (e) {
      if (mounted) showHhToast(context, e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _dec(String hint, {bool invalid = false}) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: HhColors.placeholder, fontSize: 15.5),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: invalid ? HhColors.red : HhColors.line, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: invalid ? HhColors.red : HhColors.line, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: invalid ? HhColors.red : HhColors.teal, width: 1.8),
        ),
      );

  Widget _field({
    required String label,
    String? optionalTag,
    required Widget child,
    String? hint,
    String? error,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: HhColors.ink,
            ),
            children: optionalTag != null
                ? [
                    TextSpan(
                      text: ' $optionalTag',
                      style: const TextStyle(
                        color: HhColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ]
                : [],
          ),
        ),
        const SizedBox(height: 8),
        child,
        if (hint != null) ...[
          const SizedBox(height: 7),
          Text(hint, style: const TextStyle(fontSize: 12.5, color: HhColors.muted)),
        ],
        if (error != null) ...[
          const SizedBox(height: 7),
          Text(
            error,
            style: const TextStyle(
              color: HhColors.redErr,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_submittedReceipt != null) {
      return _buildSuccessScreen(context);
    }

    final h = widget.hostel;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chevron_left, color: HhColors.tealDark, size: 20),
                      SizedBox(width: 4),
                      Text(
                        'Back to hostel',
                        style: TextStyle(
                          color: HhColors.tealDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Apply for this hostel',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: HhColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'The owner can accept or reject your application.',
                style: TextStyle(fontSize: 14.5, color: HhColors.muted, height: 1.6),
              ),

              // Summary card
              Container(
                margin: const EdgeInsets.only(top: 20, bottom: 20),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: HhColors.line),
                  boxShadow: HhShadows.card,
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: HhHostelImage(src: h.coverPhoto, width: 72, height: 60),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            h.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: HhColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${h.area}, ${h.city} · ${h.roomType} room',
                            style: const TextStyle(fontSize: 12.5, color: HhColors.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatPkr(h.pricePerMonth),
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: HhColors.ink,
                          ),
                        ),
                        const Text(
                          '/ month',
                          style: TextStyle(fontSize: 12, color: HhColors.muted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if ([h.singleRoom, h.doubleRoom, h.sharedRoom, h.dormRoom].where((c) => c != null).length > 1) ...[
                const Text(
                  'Accommodation type',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: HhColors.ink),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (h.singleRoom != null)
                      _RoomChoiceChip(
                        title: 'Single Room',
                        sub: '${formatPkr(h.singleRoom!.monthlyRent)}/room · ${h.singleRoom!.availableRooms} avail',
                        selected: _selectedAccomType == 'single',
                        onTap: () => setState(() => _selectedAccomType = 'single'),
                      ),
                    if (h.doubleRoom != null)
                      _RoomChoiceChip(
                        title: 'Double Room',
                        sub: '${formatPkr(h.doubleRoom!.monthlyRent)}/room · ${h.doubleRoom!.availableRooms} avail',
                        selected: _selectedAccomType == 'double',
                        onTap: () => setState(() => _selectedAccomType = 'double'),
                      ),
                    if (h.sharedRoom != null)
                      _RoomChoiceChip(
                        title: 'Shared Room',
                        sub: '${formatPkr(h.sharedRoom!.monthlyRent)}/bed · ${h.sharedRoom!.availableBeds} beds',
                        selected: _selectedAccomType == 'shared',
                        onTap: () => setState(() => _selectedAccomType = 'shared'),
                      ),
                    if (h.dormRoom != null)
                      _RoomChoiceChip(
                        title: 'Dormitory',
                        sub: '${formatPkr(h.dormRoom!.monthlyRent)}/bed · ${h.dormRoom!.availableBeds} beds',
                        selected: _selectedAccomType == 'dorm',
                        onTap: () => setState(() => _selectedAccomType = 'dorm'),
                      ),
                  ],
                ),
                const SizedBox(height: 17),
              ],

              _field(
                label: 'Full name',
                error: _errs['name'],
                child: TextField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() => _errs.remove('name')),
                  decoration: _dec('e.g. Ahmed Raza', invalid: _errs['name'] != null),
                ),
              ),
              const SizedBox(height: 17),
              _field(
                label: 'Mobile number',
                hint: 'The owner will contact you on this number.',
                error: _errs['mobile'],
                child: TextField(
                  controller: _mobileCtrl,
                  keyboardType: TextInputType.phone,
                  onChanged: (_) => setState(() => _errs.remove('mobile')),
                  decoration: _dec('03XX XXXXXXX', invalid: _errs['mobile'] != null),
                ),
              ),
              const SizedBox(height: 17),

              // 3-column seeker type selector
              const Text(
                'I am applying as',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: HhColors.ink),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _TypeOpt(
                    title: 'Student',
                    sub: 'University / college',
                    selected: _applyType == 'Student',
                    onTap: () => setState(() => _applyType = 'Student'),
                  ),
                  const SizedBox(width: 8),
                  _TypeOpt(
                    title: 'Working person',
                    sub: 'Organization / company',
                    selected: _applyType == 'Working / organizational person',
                    onTap: () => setState(() => _applyType = 'Working / organizational person'),
                  ),
                  const SizedBox(width: 8),
                  _TypeOpt(
                    title: 'Other seeker',
                    sub: 'Reason for stay',
                    selected: _applyType == 'Other seeker',
                    onTap: () => setState(() => _applyType = 'Other seeker'),
                  ),
                ],
              ),
              const SizedBox(height: 17),

              if (_applyType == 'Student') ...[
                _field(
                  label: 'University / college name',
                  error: _errs['uni'],
                  child: TextField(
                    controller: _uniCtrl,
                    onChanged: (_) => setState(() => _errs.remove('uni')),
                    decoration: _dec('e.g. University of the Punjab', invalid: _errs['uni'] != null),
                  ),
                ),
                const SizedBox(height: 17),
                _field(
                  label: 'Course / year',
                  optionalTag: '(optional)',
                  child: TextField(
                    controller: _courseCtrl,
                    decoration: _dec('e.g. BS Computer Science, 5th semester'),
                  ),
                ),
              ],
              if (_applyType == 'Working / organizational person') ...[
                _field(
                  label: 'Organization / company name',
                  error: _errs['org'],
                  child: TextField(
                    controller: _orgCtrl,
                    onChanged: (_) => setState(() => _errs.remove('org')),
                    decoration: _dec('e.g. City Hospital, Lahore', invalid: _errs['org'] != null),
                  ),
                ),
                const SizedBox(height: 17),
                _field(
                  label: 'Job / designation',
                  optionalTag: '(optional)',
                  child: TextField(
                    controller: _jobCtrl,
                    decoration: _dec('e.g. Staff nurse'),
                  ),
                ),
              ],
              if (_applyType == 'Other seeker')
                _field(
                  label: 'Reason for stay / occupation',
                  error: _errs['reason'],
                  child: TextField(
                    controller: _reasonCtrl,
                    onChanged: (_) => setState(() => _errs.remove('reason')),
                    decoration: _dec(
                      'e.g. In the city for a 2-month training course',
                      invalid: _errs['reason'] != null,
                    ),
                  ),
                ),

              const SizedBox(height: 17),
              _field(
                label: 'Move-in month',
                error: _errs['month'],
                child: DropdownButtonFormField<String>(
                  initialValue: _month.isEmpty ? null : _month,
                  decoration: _dec('Select a month…', invalid: _errs['month'] != null),
                  items: _months.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                  onChanged: (v) => setState(() {
                    _month = v ?? '';
                    _errs.remove('month');
                  }),
                ),
              ),
              const SizedBox(height: 22),
              HhButton(
                label: _submitting ? 'Submitting…' : 'Submit Application',
                onPressed: _submitting ? null : _submit,
              ),
              const SizedBox(height: 14),
              const Center(
                child: Text(
                  'Free for hostel seekers.',
                  style: TextStyle(color: HhColors.muted, fontSize: 12.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessScreen(BuildContext context) {
    final h = widget.hostel;
    final rec = _submittedReceipt!;
    final detailLabel = _applyType == 'Working / organizational person'
        ? 'Organization / company'
        : _applyType == 'Other seeker'
            ? 'Reason for stay / occupation'
            : 'University / college';
    final detailVal = _applyType == 'Working / organizational person'
        ? _orgCtrl.text.trim()
        : _applyType == 'Other seeker'
            ? _reasonCtrl.text.trim()
            : _uniCtrl.text.trim();
    final extraLabel = _applyType == 'Working / organizational person'
        ? 'Job / designation'
        : _applyType == 'Student'
            ? 'Course / year'
            : '';
    final extraVal = _applyType == 'Working / organizational person'
        ? _jobCtrl.text.trim()
        : _applyType == 'Student'
            ? _courseCtrl.text.trim()
            : '';

    final rows = <(String, String)>[
      ('Hostel', h.name),
      ('Location', '${h.area}, ${h.city}'),
      ('Monthly rent', formatPkr(h.pricePerMonth)),
      ('Applicant', _nameCtrl.text.trim()),
      ('Applying as', _applyType),
      (detailLabel, detailVal),
      if (extraVal.isNotEmpty) (extraLabel, extraVal),
      ('Move-in month', _month),
      ('Application ref', (rec['reference'] as String?) ?? 'HH-2027-001'),
      ('Status', 'Pending owner review'),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(26, 48, 26, 32),
          child: Column(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: HhColors.teal,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x663D9B91),
                      blurRadius: 36,
                      offset: Offset(0, 18),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: HhIcons.check(color: '#fff', size: 46, strokeWidth: 3),
              ),
              const SizedBox(height: 24),
              const Text(
                'Application submitted!',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: HhColors.ink,
                ),
              ),
              const SizedBox(height: 9),
              const Text(
                'The owner will contact you on your mobile number.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: HhColors.muted,
                  fontSize: 14.5,
                  height: 1.65,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: HhColors.soft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: rows.asMap().entries.map((e) {
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: e.key == 0
                          ? null
                          : const BoxDecoration(
                              border: Border(top: BorderSide(color: HhColors.dashed)),
                            ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.value.$1,
                            style: const TextStyle(color: HhColors.muted, fontSize: 13.5),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              e.value.$2,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                color: HhColors.ink,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 24),
              HhButton(
                label: 'View My Applications',
                style: HhButtonStyle.navy,
                onPressed: () {
                  widget.appState.setSeekerTab(1);
                  Navigator.of(context).popUntil((r) => r.isFirst);
                },
              ),
              const SizedBox(height: 11),
              HhButton(
                label: 'Back to Home',
                style: HhButtonStyle.ghost,
                onPressed: () {
                  widget.appState.setSeekerTab(0);
                  Navigator.of(context).popUntil((r) => r.isFirst);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomChoiceChip extends StatelessWidget {
  final String title;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  const _RoomChoiceChip({
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minWidth: 148, minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? p.tint : p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? p.hl : p.line,
            width: selected ? 1.6 : 1.2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? p.hlText : p.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: p.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeOpt extends StatelessWidget {
  final String title;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  const _TypeOpt({
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? HhColors.tealSoft : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? HhColors.teal : HhColors.line,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? HhColors.tealDark : HhColors.ink,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                sub,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? HhColors.tealSubText : HhColors.muted,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

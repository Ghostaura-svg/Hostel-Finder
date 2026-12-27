import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/hh_theme.dart';
import '../widgets/hh_icons.dart';
import '../widgets/hh_widgets.dart';
import '../widgets/owner_verification_banner.dart';

class OwnerVerifyScreen extends StatefulWidget {
  final AppState appState;

  const OwnerVerifyScreen({super.key, required this.appState});

  @override
  State<OwnerVerifyScreen> createState() => _OwnerVerifyScreenState();
}

class _OwnerVerifyScreenState extends State<OwnerVerifyScreen> {
  final _docsCtrl = TextEditingController();
  final _cnicCtrl = TextEditingController();
  String _city = '';
  File? _cnicFront;
  File? _cnicBack;
  String? _cnicFrontErr;
  bool _submittingAccountVerif = false;
  String? _accountErr;

  String? _busyPlan;
  int? _selectedHostelId;

  @override
  void initState() {
    super.initState();
    _city = widget.appState.user?.city ?? '';
    final list = widget.appState.ownerListings;
    if (list.isNotEmpty) {
      final unverified = list.where((l) => !l.isVerified).firstOrNull;
      _selectedHostelId = (unverified ?? list.first).id;
    }
  }

  @override
  void dispose() {
    _docsCtrl.dispose();
    _cnicCtrl.dispose();
    super.dispose();
  }

  OwnerListingModel? get _selectedHostel {
    final list = widget.appState.ownerListings;
    if (list.isEmpty) return null;
    return list.where((l) => l.id == _selectedHostelId).firstOrNull ?? list.first;
  }

  Future<void> _pickCnic(bool isFront) async {
    final file = await pickHhDocumentImage(
      context,
      title: isFront ? 'Upload CNIC Front' : 'Upload CNIC Back',
    );
    if (file == null || !mounted) return;
    setState(() {
      if (isFront) {
        _cnicFront = file;
        _cnicFrontErr = null;
      } else {
        _cnicBack = file;
      }
      _accountErr = null;
    });
  }

  Future<void> _submitOwnerVerification() async {
    if (_submittingAccountVerif) return;
    final u = widget.appState.user;
    final needsCnic = (u?.cnicMasked ?? '').isEmpty;
    final needsFrontFile = !(u?.hasCnicFront ?? false);
    final cnic = _cnicCtrl.text.trim();
    final docs = _docsCtrl.text.trim();

    if (needsCnic && !RegExp(r'^\d{13}$').hasMatch(cnic.replaceAll(RegExp(r'\D'), ''))) {
      setState(() => _accountErr = 'Enter a valid 13-digit Pakistani CNIC number.');
      return;
    }
    if (needsFrontFile && _cnicFront == null) {
      setState(() {
        _cnicFrontErr = 'Upload a clear photo of your CNIC front side.';
        _accountErr = 'Please upload your CNIC front photo for owner verification.';
      });
      return;
    }

    setState(() {
      _submittingAccountVerif = true;
      _accountErr = null;
      _cnicFrontErr = null;
    });
    try {
      final msg = await widget.appState.submitOwnerAccountVerification(
        docsNote: docs,
        city: _city,
        cnic: needsCnic ? cnic : null,
        cnicFront: _cnicFront,
        cnicBack: _cnicBack,
      );
      if (mounted) {
        _docsCtrl.clear();
        _cnicFront = null;
        _cnicBack = null;
        showHhToast(context, msg);
        setState(() {});
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _accountErr = e.message);
    } catch (_) {
      if (mounted) setState(() => _accountErr = 'Unable to submit right now. Please try again.');
    } finally {
      if (mounted) setState(() => _submittingAccountVerif = false);
    }
  }

  Future<void> _requestPlan(String planId) async {
    final target = _selectedHostel;
    if (target == null) {
      showHhToast(context, 'Add a hostel listing first.');
      return;
    }
    setState(() => _busyPlan = planId);
    try {
      final msg = await widget.appState.requestPlan(planId, hostelId: target.id);
      if (mounted) showHhToast(context, msg);
    } on ApiException catch (e) {
      if (mounted) showHhToast(context, e.message);
    } catch (e) {
      if (mounted) showHhToast(context, e.toString());
    } finally {
      if (mounted) setState(() => _busyPlan = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.appState;
    final p = HhTheme.of(context);
    final u = s.user;
    final st = s.settings;
    final listings = s.ownerListings;
    final selected = _selectedHostel;
    final status = s.ownerVerificationStatus;
    final note = s.ownerVerificationNote;
    final needsCnic = (u?.cnicMasked ?? '').isEmpty;

    final plans = [
      (
        id: 'verify',
        title: 'Hostel Verified Badge',
        price: formatPkr(st.verificationPrice),
        per: 'one-time · per hostel',
        featured: true,
        points: const [
          'Physical hostel check by Hostel Finder team',
          'Verified badge on listing and search results',
        ],
        cta: 'Request Hostel Badge',
      ),
      (
        id: 'promo7',
        title: 'Featured Listing — ${st.promotionDays} Days',
        price: formatPkr(st.promotionPrice),
        per: 'one-time',
        featured: false,
        points: const [
          'Top placement in city search results',
          'Featured label on your listing card',
        ],
        cta: 'Promote for ${st.promotionDays} Days',
      ),
      (
        id: 'promo30',
        title: 'Featured Listing — ${st.promotionDays30d} Days',
        price: formatPkr(st.promotionPrice30d),
        per: 'one-time',
        featured: false,
        points: const [
          'Top city placement for a full month',
          'Best visibility during admission season',
        ],
        cta: 'Promote for ${st.promotionDays30d} Days',
      ),
    ];

    return Scaffold(
      backgroundColor: p.page,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chevron_left, color: p.hlText, size: 22),
                      const SizedBox(width: 2),
                      Text(
                        'Back',
                        style: TextStyle(color: p.hlText, fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Owner Verification',
                style: HhTheme.displayStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 14),

              // Section 1: Owner Account Verification (Separate from Email Verification)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Account Status',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.ink),
                          ),
                        ),
                        OwnerVerificationChip(status: status),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          u?.emailVerified == true ? Icons.check_circle_rounded : Icons.mail_outline_rounded,
                          size: 16,
                          color: u?.emailVerified == true ? p.hlText : p.muted,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            u?.emailVerified == true
                                ? 'Email Verified (${u!.email})'
                                : 'Email: ${u?.email ?? 'Not set'}',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.ink),
                          ),
                        ),
                      ],
                    ),
                    if (!needsCnic) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.badge_outlined, size: 16, color: p.muted),
                          const SizedBox(width: 7),
                          Text(
                            'CNIC on file: ${u!.cnicMasked}',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.ink),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (status == 'verified')
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.isDark ? const Color(0xFF143A2F) : HhColors.tealSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Your hostel owner account is verified. You can add and manage hostels.',
                          style: TextStyle(
                            color: p.isDark ? const Color(0xFF6EE7B7) : HhColors.tealDeepText,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else if (status == 'pending')
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.tint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Your verification request is being reviewed. Hostel management unlocks automatically once approved.',
                          style: TextStyle(color: p.ink, fontSize: 13, fontWeight: FontWeight.w600, height: 1.45),
                        ),
                      )
                    else ...[
                      if (status == 'rejected' && note.isNotEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(11),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: p.isDark ? const Color(0xFF3F1D20) : HhColors.redBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: p.isDark ? const Color(0xFF7F1D1D) : HhColors.redBorder,
                            ),
                          ),
                          child: Text(
                            'Reason: $note',
                            style: TextStyle(
                              color: p.isDark ? const Color(0xFFFCA5A5) : HhColors.redText,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      if (_accountErr != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(11),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: p.isDark ? const Color(0xFF3F1D20) : HhColors.redBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: p.isDark ? const Color(0xFF7F1D1D) : HhColors.redBorder,
                            ),
                          ),
                          child: Text(
                            _accountErr!,
                            style: TextStyle(
                              color: p.isDark ? const Color(0xFFFCA5A5) : HhColors.redText,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      if (needsCnic) ...[
                        TextField(
                          controller: _cnicCtrl,
                          keyboardType: TextInputType.number,
                          style: TextStyle(color: p.ink),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[\d\-]')),
                            LengthLimitingTextInputFormatter(15),
                          ],
                          decoration: InputDecoration(
                            labelText: 'CNIC Number',
                            hintText: '12345-1234567-1',
                            filled: true,
                            fillColor: p.subtle,
                            labelStyle: TextStyle(color: p.muted),
                            hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.7)),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: p.line),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      HhDocUploadTile(
                        label: 'CNIC Front (Required)',
                        hint: 'Upload a clear photo or PDF of the front side',
                        file: _cnicFront,
                        hasExisting: u?.hasCnicFront == true,
                        error: _cnicFrontErr,
                        onPick: () => _pickCnic(true),
                        onClear: () => setState(() => _cnicFront = null),
                      ),
                      const SizedBox(height: 10),
                      HhDocUploadTile(
                        label: 'CNIC Back (Optional)',
                        hint: 'Upload a clear photo or PDF of the back side',
                        file: _cnicBack,
                        hasExisting: u?.hasCnicBack == true,
                        onPick: () => _pickCnic(false),
                        onClear: () => setState(() => _cnicBack = null),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _city.isEmpty || !s.cities.contains(_city) ? null : _city,
                        dropdownColor: p.surface,
                        style: TextStyle(color: p.ink, fontSize: 14, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          labelText: 'City',
                          filled: true,
                          fillColor: p.subtle,
                          labelStyle: TextStyle(color: p.muted),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.line),
                          ),
                        ),
                        items: s.cities.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (v) => setState(() => _city = v ?? ''),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _docsCtrl,
                        minLines: 2,
                        maxLines: 3,
                        style: TextStyle(color: p.ink),
                        onChanged: (_) => setState(() => _accountErr = null),
                        decoration: InputDecoration(
                          labelText: 'Additional Note (Optional)',
                          hintText: 'Any extra note for the admin reviewer',
                          filled: true,
                          fillColor: p.subtle,
                          labelStyle: TextStyle(color: p.muted),
                          hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.7)),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.line),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Your CNIC (photo or PDF) is stored privately and only visible to Hostel Finder admins.',
                        style: TextStyle(fontSize: 11.5, color: p.muted),
                      ),
                      const SizedBox(height: 14),
                      HhButton(
                        label: _submittingAccountVerif
                            ? 'Uploading CNIC…'
                            : (status == 'rejected' ? 'Resubmit CNIC Verification' : 'Submit CNIC for Verification'),
                        minHeight: 46,
                        onPressed: _submittingAccountVerif ? null : _submitOwnerVerification,
                      ),
                    ],
                  ],
                ),
              ),

              // Section 2: Optional Hostel Badge & Featured Promotion (Existing Functionality Preserved)
              if (listings.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  'Hostel Upgrades',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.ink),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: selected?.id,
                  dropdownColor: p.surface,
                  style: TextStyle(color: p.ink, fontSize: 14, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    labelText: 'Select Hostel',
                    filled: true,
                    fillColor: p.subtle,
                    labelStyle: TextStyle(color: p.muted),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: p.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: p.line),
                    ),
                  ),
                  items: listings
                      .map((l) => DropdownMenuItem<int>(
                            value: l.id,
                            child: Text('${l.name} (${l.city})', overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedHostelId = v),
                ),
                const SizedBox(height: 14),
                ...plans.map((pl) {
                  final busy = _busyPlan == pl.id;
                  String? disabledLabel;
                  if (pl.id == 'verify' && selected != null) {
                    if (selected.isVerified || selected.verificationStatus == 'approved') {
                      disabledLabel = 'Already Verified';
                    } else if (selected.verificationStatus == 'pending') {
                      disabledLabel = 'Badge Pending Review';
                    }
                  } else if (pl.id != 'verify' && selected != null && selected.promotionStatus == 'active') {
                    disabledLabel = 'Featured Active (${selected.promotionPlan})';
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: pl.featured ? p.hl : p.line, width: 1.4),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      pl.title,
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.ink),
                                    ),
                                  ),
                                  if (pl.featured) ...[
                                    const SizedBox(width: 6),
                                    HhIcons.verifiedTick(size: 16),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(pl.price, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.ink)),
                                Text(pl.per, style: TextStyle(fontSize: 11, color: p.muted)),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...pl.points.map((pt) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  HhIcons.check(color: p.isDark ? '#FFB454' : '#2C7D74', size: 14),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(pt, style: TextStyle(fontSize: 13, color: p.muted)),
                                  ),
                                ],
                              ),
                            )),
                        const SizedBox(height: 8),
                        if (disabledLabel != null)
                          HhButton(label: disabledLabel, style: HhButtonStyle.ghost, minHeight: 42, onPressed: null)
                        else
                          HhButton(
                            label: busy ? 'Sending…' : pl.cta,
                            style: pl.featured ? HhButtonStyle.teal : HhButtonStyle.navy,
                            minHeight: 42,
                            onPressed: busy ? null : () => _requestPlan(pl.id),
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

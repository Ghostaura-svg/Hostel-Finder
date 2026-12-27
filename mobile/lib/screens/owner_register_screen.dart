import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/hh_theme.dart';
import '../widgets/hh_icons.dart';
import '../widgets/hh_widgets.dart';
import 'auth_screen.dart';
import 'email_otp_screen.dart';

class OwnerRegisterScreen extends StatefulWidget {
  final AppState appState;
  final VoidCallback? onSuccess;

  const OwnerRegisterScreen({
    super.key,
    required this.appState,
    this.onSuccess,
  });

  @override
  State<OwnerRegisterScreen> createState() => _OwnerRegisterScreenState();
}

class _OwnerRegisterScreenState extends State<OwnerRegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _cnicCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  bool _showPass = false;
  bool _showConfirmPass = false;
  bool _submitting = false;
  String? _bannerError;
  final Map<String, String?> _errs = {};

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _cnicCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  bool _validEmail(String v) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(v.trim().toLowerCase());

  bool _validPhone(String v) {
    final cleaned = v.trim().replaceAll(RegExp(r'[\s\-]'), '');
    return RegExp(r'^03\d{9}$').hasMatch(cleaned);
  }

  bool _validCnic(String v) {
    final digits = v.replaceAll(RegExp(r'\D'), '');
    return RegExp(r'^\d{13}$').hasMatch(digits);
  }

  Future<void> _submit() async {
    if (_submitting) return;

    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim().toLowerCase();
    final cnic = _cnicCtrl.text.trim();
    final phone = _phoneCtrl.text.trim().replaceAll(RegExp(r'[\s\-]'), '');
    final pass = _passCtrl.text;
    final confirmPass = _confirmPassCtrl.text;

    final errs = <String, String?>{};
    if (name.length < 3) {
      errs['name'] = 'Enter your full name (at least 3 characters).';
    }
    if (!_validEmail(email)) {
      errs['email'] = 'Enter a valid email address.';
    }
    if (!_validCnic(cnic)) {
      errs['cnic'] = 'Enter a valid 13-digit CNIC (e.g. 12345-1234567-1).';
    }
    if (!_validPhone(phone)) {
      errs['phone'] = 'Enter a valid 11-digit Pakistani mobile number (03XX-XXXXXXX).';
    }
    if (pass.length < 6) {
      errs['password'] = 'Password must be at least 6 characters.';
    }
    if (confirmPass.isEmpty) {
      errs['confirm_password'] = 'Please confirm your password.';
    } else if (confirmPass != pass) {
      errs['confirm_password'] = 'Passwords do not match.';
    }

    setState(() {
      _errs
        ..clear()
        ..addAll(errs);
      _bannerError = null;
    });
    if (errs.isNotEmpty) return;

    setState(() => _submitting = true);
    try {
      final res = await widget.appState.api.ownerRegisterInit(
        name: name,
        email: email,
        cnic: cnic,
        phone: phone,
        password: pass,
        confirmPassword: confirmPass,
      );
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EmailOtpScreen(
            appState: widget.appState,
            otpId: res.otpId,
            email: res.email,
            maskedEmail: res.maskedEmail,
            initialResendSeconds: res.resendInSeconds,
            onSuccess: widget.onSuccess,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      final serverErrs = <String, String?>{};
      e.errors.forEach((key, msgs) {
        if (msgs.isNotEmpty) serverErrs[key] = msgs.first;
      });
      setState(() {
        _errs
          ..clear()
          ..addAll(serverErrs);
        _bannerError = serverErrs.isEmpty ? e.message : null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _bannerError = 'Could not connect right now. Check your internet and try again.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _dec(String hint, {bool invalid = false, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: HhColors.placeholder, fontSize: 15),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
      suffixIcon: suffix,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: invalid ? HhColors.red : HhColors.line, width: 1.4),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: invalid ? HhColors.red : HhColors.line, width: 1.4),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: invalid ? HhColors.red : HhColors.teal, width: 1.8),
      ),
    );
  }

  Widget _field({required String label, required Widget child, String? error}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: HhColors.ink),
        ),
        const SizedBox(height: 6),
        child,
        if (error != null) ...[
          const SizedBox(height: 5),
          Text(
            error,
            style: const TextStyle(color: HhColors.redErr, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(false),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: HhColors.line),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.chevron_left, color: HhColors.ink, size: 22),
                        ),
                      ),
                      const SizedBox(width: 12),
                      HhIcons.stayPin(size: 38, radius: 11),
                      const SizedBox(width: 10),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hostel Finder',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: HhColors.ink),
                          ),
                          Text(
                            'Hostel Owner Registration',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: HhColors.muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Create Your Account',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: HhColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Enter your details below. We will verify your email next.',
                    style: TextStyle(fontSize: 13.5, color: HhColors.muted),
                  ),
                  const SizedBox(height: 18),
                  if (_bannerError != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: HhColors.redBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: HhColors.redBorder),
                      ),
                      child: Text(
                        _bannerError!,
                        style: const TextStyle(color: HhColors.redText, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  _field(
                    label: 'Full Name',
                    error: _errs['name'],
                    child: TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setState(() => _errs.remove('name')),
                      decoration: _dec('e.g. Ahmed Raza', invalid: _errs['name'] != null),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'Email Address',
                    error: _errs['email'],
                    child: TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setState(() => _errs.remove('email')),
                      decoration: _dec('you@example.com', invalid: _errs['email'] != null),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'CNIC Number',
                    error: _errs['cnic'],
                    child: TextField(
                      controller: _cnicCtrl,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(13),
                        _CnicFormatter(),
                      ],
                      onChanged: (_) => setState(() => _errs.remove('cnic')),
                      decoration: _dec('12345-1234567-1', invalid: _errs['cnic'] != null),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'Mobile Number',
                    error: _errs['phone'],
                    child: TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[\d\-\s]')),
                        LengthLimitingTextInputFormatter(13),
                      ],
                      onChanged: (_) => setState(() => _errs.remove('phone')),
                      decoration: _dec('03XX-XXXXXXX', invalid: _errs['phone'] != null),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'Password',
                    error: _errs['password'],
                    child: TextField(
                      controller: _passCtrl,
                      obscureText: !_showPass,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setState(() => _errs.remove('password')),
                      decoration: _dec(
                        'At least 6 characters',
                        invalid: _errs['password'] != null,
                        suffix: IconButton(
                          icon: Icon(
                            _showPass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            color: _showPass ? HhColors.tealDark : HhColors.muted,
                            size: 20,
                          ),
                          onPressed: () => setState(() => _showPass = !_showPass),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'Confirm Password',
                    error: _errs['confirm_password'],
                    child: TextField(
                      controller: _confirmPassCtrl,
                      obscureText: !_showConfirmPass,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      onChanged: (_) => setState(() => _errs.remove('confirm_password')),
                      decoration: _dec(
                        'Re-enter your password',
                        invalid: _errs['confirm_password'] != null,
                        suffix: IconButton(
                          icon: Icon(
                            _showConfirmPass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            color: _showConfirmPass ? HhColors.tealDark : HhColors.muted,
                            size: 20,
                          ),
                          onPressed: () => setState(() => _showConfirmPass = !_showConfirmPass),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Row(
                    children: [
                      Icon(Icons.lock_outline_rounded, size: 14, color: HhColors.muted),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Your CNIC is used only for owner verification and is never shown publicly.',
                          style: TextStyle(fontSize: 11.5, color: HhColors.muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  HhButton(
                    label: _submitting ? 'Sending verification code…' : 'Next',
                    onPressed: _submitting ? null : _submit,
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Already have an account? ',
                          style: TextStyle(color: HhColors.muted, fontSize: 13.5),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => AuthScreen(
                                appState: widget.appState,
                                role: 'owner',
                                initialPane: 'login',
                                onSuccess: widget.onSuccess,
                              ),
                            ),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                            child: Text(
                              'Log in',
                              style: TextStyle(
                                color: HhColors.tealDark,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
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
    );
  }
}

class _CnicFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final clipped = digits.length > 13 ? digits.substring(0, 13) : digits;
    final buf = StringBuffer();
    for (int i = 0; i < clipped.length; i++) {
      if (i == 5 || i == 12) buf.write('-');
      buf.write(clipped[i]);
    }
    final formatted = buf.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/hh_theme.dart';
import '../widgets/hh_icons.dart';
import '../widgets/hh_widgets.dart';
import 'owner_register_screen.dart';

class AuthScreen extends StatefulWidget {
  final AppState appState;
  final String role; // 'seeker' | 'owner' | '' (any role login)
  final String initialPane; // 'login' | 'signup' | 'forgot'
  final VoidCallback? onSuccess;

  const AuthScreen({
    super.key,
    required this.appState,
    required this.role,
    this.initialPane = 'login',
    this.onSuccess,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late String _pane;
  bool _submitting = false;

  // Login
  final _loginIdCtrl = TextEditingController();
  final _loginPassCtrl = TextEditingController();
  bool _showLoginPass = false;
  String? _loginError;
  String? _loginIdErr;
  String? _loginPassErr;

  // Signup
  final _signupNameCtrl = TextEditingController();
  final _signupEmailCtrl = TextEditingController();
  final _signupPhoneCtrl = TextEditingController();
  final _signupPassCtrl = TextEditingController();
  final _signupExtraCtrl = TextEditingController();
  bool _showSignupPass = false;
  String _seekerType = 'Student';
  String _ownerCity = '';
  String? _signupError;
  final Map<String, String?> _signupErrs = {};

  // Forgot & Reset
  final _forgotIdCtrl = TextEditingController();
  final _resetCodeCtrl = TextEditingController();
  final _resetPassCtrl = TextEditingController();
  bool _showResetPass = false;
  bool _codeSent = false;
  String? _forgotOk;
  String? _forgotErr;

  bool get _isOwner => widget.role == 'owner';

  @override
  void initState() {
    super.initState();
    _pane = widget.initialPane;
  }

  @override
  void dispose() {
    _loginIdCtrl.dispose();
    _loginPassCtrl.dispose();
    _signupNameCtrl.dispose();
    _signupEmailCtrl.dispose();
    _signupPhoneCtrl.dispose();
    _signupPassCtrl.dispose();
    _signupExtraCtrl.dispose();
    _forgotIdCtrl.dispose();
    _resetCodeCtrl.dispose();
    _resetPassCtrl.dispose();
    super.dispose();
  }

  bool _validPhone(String v) {
    final n = v.trim().replaceAll(RegExp(r'[\s-]'), '');
    return RegExp(r'^03\d{9}$').hasMatch(n);
  }

  bool _validEmail(String v) {
    final n = v.trim().toLowerCase();
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(n);
  }

  bool _validId(String v) => _validPhone(v) || _validEmail(v);

  String get _extraLabel {
    if (_isOwner) return 'Hostel name';
    if (_seekerType == 'Working / organizational person') return 'Organization / company name';
    if (_seekerType == 'Other seeker') return 'Reason for stay / occupation';
    return 'University / college name';
  }

  String get _extraPlaceholder {
    if (_isOwner) return 'e.g. Margalla Student Lodge';
    if (_seekerType == 'Working / organizational person') return 'e.g. City Hospital, Lahore';
    if (_seekerType == 'Other seeker') return 'e.g. In the city for a training course';
    return 'e.g. University of the Punjab';
  }

  String get _extraErrMsg {
    if (_isOwner) return 'Please enter your hostel name.';
    if (_seekerType == 'Working / organizational person') return 'Please enter your organization or company name.';
    if (_seekerType == 'Other seeker') return 'Please enter your reason for stay or occupation.';
    return 'Please enter your university or college name.';
  }

  Future<void> _submitLogin() async {
    final id = _loginIdCtrl.text.trim();
    final pass = _loginPassCtrl.text;
    setState(() {
      _loginError = null;
      _loginIdErr = _validId(id) ? null : 'Enter a valid mobile number (03…) or email address.';
      _loginPassErr = pass.length >= 6 ? null : 'Enter your password (at least 6 characters).';
    });
    if (_loginIdErr != null || _loginPassErr != null) {
      setState(() {
        _loginError = _loginIdErr ?? 'Your password must be at least 6 characters.';
      });
      return;
    }

    setState(() => _submitting = true);
    try {
      final user = await widget.appState.login(
        identifier: id,
        password: pass,
        expectedRole: widget.role.isEmpty ? null : (_isOwner ? 'owner' : 'seeker'),
      );
      if (!mounted) return;
      showHhToast(context, 'Welcome back, ${user.firstName}');
      if (widget.onSuccess != null) {
        Navigator.of(context).pop(true);
        widget.onSuccess!();
      } else {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _loginError = e.message);
    } catch (e) {
      if (mounted) setState(() => _loginError = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _submitSignup() async {
    final name = _signupNameCtrl.text.trim();
    final email = _signupEmailCtrl.text.trim().toLowerCase();
    final phone = _signupPhoneCtrl.text.trim();
    final pass = _signupPassCtrl.text;
    final extra = _signupExtraCtrl.text.trim();

    final errs = <String, String?>{};
    if (name.length < 3) errs['name'] = 'Please enter your full name.';
    if (!_validEmail(email)) errs['email'] = 'Enter a valid email address (used for password reset codes).';
    if (!_validPhone(phone)) errs['phone'] = 'Enter a valid 11-digit mobile number starting with 03.';
    if (pass.length < 6) errs['pass'] = 'Password must be at least 6 characters.';
    final needsExtra = _isOwner || _seekerType != 'Other seeker';
    if (needsExtra && extra.length < 3) errs['extra'] = _extraErrMsg;
    if (_isOwner && _ownerCity.isEmpty) errs['city'] = 'Please select your city.';

    setState(() {
      _signupErrs
        ..clear()
        ..addAll(errs);
      _signupError = errs.isNotEmpty ? 'Please fix the highlighted fields.' : null;
    });
    if (errs.isNotEmpty) return;

    setState(() => _submitting = true);
    try {
      final payload = <String, dynamic>{
        'role': _isOwner ? 'owner' : 'seeker',
        'name': name,
        'email': email,
        'phone': phone,
        'password': pass,
      };
      if (_isOwner) {
        payload['hostel_name'] = extra;
        payload['city'] = _ownerCity;
      } else {
        payload['seeker_type'] = _seekerType;
        if (_seekerType != 'Other seeker' && extra.isNotEmpty) {
          payload['detail'] = extra;
        }
      }
      final user = await widget.appState.register(payload);
      if (!mounted) return;
      showHhToast(context, 'Account created — welcome, ${user.firstName}');
      if (widget.onSuccess != null) {
        Navigator.of(context).pop(true);
        widget.onSuccess!();
      } else {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _signupError = e.message);
    } catch (e) {
      if (mounted) setState(() => _signupError = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _sendResetCode() async {
    final id = _forgotIdCtrl.text.trim();
    if (!_validId(id)) {
      setState(() {
        _forgotErr = 'Enter a valid mobile number (03…) or email address.';
        _forgotOk = null;
      });
      return;
    }
    setState(() {
      _forgotErr = null;
      _submitting = true;
    });
    try {
      final msg = await widget.appState.api.forgotPassword(id);
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _forgotOk = msg;
      });
      showHhToast(context, 'Reset link sent to your email');
    } on ApiException catch (e) {
      if (mounted) setState(() => _forgotErr = e.message);
    } catch (e) {
      if (mounted) setState(() => _forgotErr = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _submitForgot() async {
    if (!_codeSent) {
      await _sendResetCode();
      return;
    }
    final id = _forgotIdCtrl.text.trim();
    final code = _resetCodeCtrl.text.trim();
    final newPass = _resetPassCtrl.text;
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _forgotErr = 'Enter the 6-digit reset code from your email.');
      return;
    }
    if (newPass.length < 6) {
      setState(() => _forgotErr = 'New password must be at least 6 characters.');
      return;
    }
    setState(() {
      _forgotErr = null;
      _submitting = true;
    });
    try {
      final msg = await widget.appState.api.resetPassword(
        identifier: id,
        code: code,
        password: newPass,
      );
      if (!mounted) return;
      showHhToast(context, msg);
      setState(() {
        _pane = 'login';
        _codeSent = false;
        _forgotOk = null;
        _resetCodeCtrl.clear();
        _resetPassCtrl.clear();
        _loginIdCtrl.text = id;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _forgotErr = e.message);
    } catch (e) {
      if (mounted) setState(() => _forgotErr = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _inputDec(String placeholder, {bool invalid = false, Widget? suffix}) {
    return InputDecoration(
      hintText: placeholder,
      hintStyle: const TextStyle(color: HhColors.placeholder, fontSize: 15.5),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      suffixIcon: suffix,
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
  }

  Widget _field({
    required String label,
    required Widget child,
    String? error,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: HhColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        child,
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
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top back + brand header
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(false),
                        child: Container(
                          width: 42,
                          height: 42,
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
                      HhIcons.stayPin(size: 42, radius: 12),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Hostel Finder',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: HhColors.ink,
                            ),
                          ),
                          Text(
                            widget.role.isEmpty
                                ? 'Sign in to your account'
                                : (_isOwner ? 'Hostel owner account' : 'Seeker account'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: HhColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),

                  if (_pane == 'login') _buildLoginPane(),
                  if (_pane == 'signup') _buildSignupPane(),
                  if (_pane == 'forgot') _buildForgotPane(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginPane() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.role.isEmpty ? 'Log in' : (_isOwner ? 'Owner login' : 'Seeker login'),
          style: const TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            color: HhColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.role.isEmpty
              ? 'Log in with your email or mobile number.'
              : (_isOwner
                  ? 'Log in to manage listings and applications.'
                  : 'Log in to view hostels, save and apply.'),
          style: const TextStyle(fontSize: 14, color: HhColors.muted, height: 1.6),
        ),
        const SizedBox(height: 20),
        if (_loginError != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: HhColors.redBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: HhColors.redBorder),
            ),
            child: Text(
              _loginError!,
              style: const TextStyle(
                color: HhColors.redText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.55,
              ),
            ),
          ),
        ],
        _field(
          label: 'Mobile number or email',
          error: _loginIdErr,
          child: TextField(
            controller: _loginIdCtrl,
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) => setState(() {
              _loginIdErr = null;
              _loginError = null;
            }),
            decoration: _inputDec('03XX XXXXXXX or you@example.com', invalid: _loginIdErr != null),
          ),
        ),
        const SizedBox(height: 16),
        _field(
          label: 'Password',
          error: _loginPassErr,
          child: TextField(
            controller: _loginPassCtrl,
            obscureText: !_showLoginPass,
            onChanged: (_) => setState(() {
              _loginPassErr = null;
              _loginError = null;
            }),
            decoration: _inputDec(
              'Your password',
              invalid: _loginPassErr != null,
              suffix: IconButton(
                icon: Icon(
                  _showLoginPass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: _showLoginPass ? HhColors.tealDark : HhColors.muted,
                  size: 21,
                ),
                onPressed: () => setState(() => _showLoginPass = !_showLoginPass),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => setState(() {
              _forgotIdCtrl.text = _loginIdCtrl.text;
              _pane = 'forgot';
              _codeSent = false;
              _forgotErr = null;
              _forgotOk = null;
            }),
            child: const Text(
              'Forgot password?',
              style: TextStyle(
                color: HhColors.tealDark,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        HhButton(
          label: _submitting ? 'Logging in…' : 'Log in',
          onPressed: _submitting ? null : _submitLogin,
        ),
        const SizedBox(height: 22),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('New here? ', style: TextStyle(color: HhColors.muted, fontSize: 13.5)),
            GestureDetector(
              onTap: () {
                if (_isOwner) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => OwnerRegisterScreen(
                        appState: widget.appState,
                        onSuccess: widget.onSuccess,
                      ),
                    ),
                  );
                } else {
                  setState(() => _pane = 'signup');
                }
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Text(
                  'Create account',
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
      ],
    );
  }

  Widget _buildSignupPane() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _isOwner ? 'Create owner account' : 'Create seeker account',
          style: const TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            color: HhColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _isOwner ? 'List your hostel free.' : 'Free for hostel seekers.',
          style: const TextStyle(fontSize: 14, color: HhColors.muted, height: 1.6),
        ),
        const SizedBox(height: 20),
        if (_signupError != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: HhColors.redBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: HhColors.redBorder),
            ),
            child: Text(
              _signupError!,
              style: const TextStyle(
                color: HhColors.redText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.55,
              ),
            ),
          ),
        ],
        _field(
          label: 'Full name',
          error: _signupErrs['name'],
          child: TextField(
            controller: _signupNameCtrl,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() => _signupErrs.remove('name')),
            decoration: _inputDec('e.g. Ahmed Raza', invalid: _signupErrs['name'] != null),
          ),
        ),
        const SizedBox(height: 16),
        _field(
          label: 'Email address',
          error: _signupErrs['email'],
          child: TextField(
            controller: _signupEmailCtrl,
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) => setState(() => _signupErrs.remove('email')),
            decoration: _inputDec('you@example.com', invalid: _signupErrs['email'] != null),
          ),
        ),
        const SizedBox(height: 16),
        _field(
          label: 'Mobile number',
          error: _signupErrs['phone'],
          child: TextField(
            controller: _signupPhoneCtrl,
            keyboardType: TextInputType.phone,
            onChanged: (_) => setState(() => _signupErrs.remove('phone')),
            decoration: _inputDec('03XX XXXXXXX', invalid: _signupErrs['phone'] != null),
          ),
        ),
        const SizedBox(height: 16),
        _field(
          label: 'Create password',
          error: _signupErrs['pass'],
          child: TextField(
            controller: _signupPassCtrl,
            obscureText: !_showSignupPass,
            onChanged: (_) => setState(() => _signupErrs.remove('pass')),
            decoration: _inputDec(
              'At least 6 characters',
              invalid: _signupErrs['pass'] != null,
              suffix: IconButton(
                icon: Icon(
                  _showSignupPass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: _showSignupPass ? HhColors.tealDark : HhColors.muted,
                  size: 21,
                ),
                onPressed: () => setState(() => _showSignupPass = !_showSignupPass),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (!_isOwner) ...[
          _field(
            label: 'I am a',
            child: DropdownButtonFormField<String>(
              initialValue: _seekerType,
              decoration: _inputDec(''),
              items: const [
                DropdownMenuItem(value: 'Student', child: Text('Student')),
                DropdownMenuItem(
                  value: 'Working / organizational person',
                  child: Text('Job holder'),
                ),
                DropdownMenuItem(value: 'Other seeker', child: Text('Other')),
              ],
              onChanged: (v) {
                if (v != null) {
                  setState(() {
                    _seekerType = v;
                    _signupErrs.remove('extra');
                    if (v == 'Other seeker') _signupExtraCtrl.clear();
                  });
                }
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (_isOwner || _seekerType != 'Other seeker')
          _field(
            label: _extraLabel,
            error: _signupErrs['extra'],
            child: TextField(
              controller: _signupExtraCtrl,
              onChanged: (_) => setState(() => _signupErrs.remove('extra')),
              decoration: _inputDec(_extraPlaceholder, invalid: _signupErrs['extra'] != null),
            ),
          ),
        if (_isOwner) ...[
          const SizedBox(height: 16),
          _field(
            label: 'City',
            error: _signupErrs['city'],
            child: DropdownButtonFormField<String>(
              initialValue: _ownerCity.isEmpty ? null : _ownerCity,
              decoration: _inputDec('Select a city…', invalid: _signupErrs['city'] != null),
              items: widget.appState.cities
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() {
                _ownerCity = v ?? '';
                _signupErrs.remove('city');
              }),
            ),
          ),
        ],
        const SizedBox(height: 20),
        HhButton(
          label: _submitting ? 'Creating account…' : 'Create account',
          onPressed: _submitting ? null : _submitSignup,
        ),
        const SizedBox(height: 22),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Already have an account? ', style: TextStyle(color: HhColors.muted, fontSize: 13.5)),
            GestureDetector(
              onTap: () => setState(() => _pane = 'login'),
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
      ],
    );
  }

  Widget _buildForgotPane() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Forgot password?',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            color: HhColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Enter your email address or mobile number. We will email a password reset link (and 6-digit code) to your account.',
          style: TextStyle(fontSize: 14, color: HhColors.muted, height: 1.6),
        ),
        const SizedBox(height: 20),
        if (_forgotOk != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: HhColors.tealSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFCBE7E1)),
            ),
            child: Text(
              _forgotOk!,
              style: const TextStyle(
                color: HhColors.tealDeepText,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                height: 1.6,
              ),
            ),
          ),
        if (_forgotErr != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: HhColors.redBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: HhColors.redBorder),
            ),
            child: Text(
              _forgotErr!,
              style: const TextStyle(
                color: HhColors.redText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        _field(
          label: 'Mobile number or email',
          child: TextField(
            controller: _forgotIdCtrl,
            decoration: _inputDec('03XX XXXXXXX or you@example.com'),
          ),
        ),
        if (_codeSent) ...[
          const SizedBox(height: 16),
          _field(
            label: '6-digit reset code',
            child: TextField(
              controller: _resetCodeCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: _inputDec('Enter 6-digit code').copyWith(counterText: ''),
            ),
          ),
          const SizedBox(height: 16),
          _field(
            label: 'New password',
            child: TextField(
              controller: _resetPassCtrl,
              obscureText: !_showResetPass,
              decoration: _inputDec(
                'At least 6 characters',
                suffix: IconButton(
                  icon: Icon(
                    _showResetPass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: _showResetPass ? HhColors.tealDark : HhColors.muted,
                    size: 21,
                  ),
                  onPressed: () => setState(() => _showResetPass = !_showResetPass),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _submitting ? null : _sendResetCode,
              child: const Text(
                'Resend code',
                style: TextStyle(color: HhColors.tealDark, fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        HhButton(
          label: _submitting
              ? 'Please wait…'
              : (_codeSent ? 'Update password' : 'Send reset link'),
          onPressed: _submitting ? null : _submitForgot,
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Remembered it? ', style: TextStyle(color: HhColors.muted, fontSize: 13.5)),
            GestureDetector(
              onTap: () => setState(() => _pane = 'login'),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Text(
                  'Back to log in',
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
      ],
    );
  }
}

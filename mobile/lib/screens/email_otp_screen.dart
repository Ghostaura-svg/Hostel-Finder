import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/hh_theme.dart';
import '../widgets/hh_icons.dart';
import '../widgets/hh_widgets.dart';

class EmailOtpScreen extends StatefulWidget {
  final AppState appState;
  final int otpId;
  final String email;
  final String maskedEmail;
  final int initialResendSeconds;
  final VoidCallback? onSuccess;

  const EmailOtpScreen({
    super.key,
    required this.appState,
    required this.otpId,
    required this.email,
    required this.maskedEmail,
    this.initialResendSeconds = 60,
    this.onSuccess,
  });

  @override
  State<EmailOtpScreen> createState() => _EmailOtpScreenState();
}

class _EmailOtpScreenState extends State<EmailOtpScreen> {
  final List<TextEditingController> _digitCtrls = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  late int _otpId;
  late String _email;
  late String _maskedEmail;
  late int _secondsLeft;
  Timer? _timer;

  bool _verifying = false;
  bool _resending = false;
  String? _errorMsg;
  String? _infoMsg;

  @override
  void initState() {
    super.initState();
    _otpId = widget.otpId;
    _email = widget.email;
    _maskedEmail = widget.maskedEmail;
    _secondsLeft = widget.initialResendSeconds;
    _startCountdown(_secondsLeft);
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _digitCtrls) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startCountdown(int seconds) {
    _timer?.cancel();
    setState(() => _secondsLeft = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  String get _code => _digitCtrls.map((c) => c.text.trim()).join();

  void _clearDigits() {
    for (final c in _digitCtrls) {
      c.clear();
    }
    if (_focusNodes.isNotEmpty) {
      _focusNodes.first.requestFocus();
    }
  }

  void _onDigitChanged(int index, String value) {
    setState(() => _errorMsg = null);
    final digitsOnly = value.replaceAll(RegExp(r'\D'), '');

    // Support pasting full 6-digit OTP into any cell
    if (digitsOnly.length > 1) {
      for (int i = 0; i < 6; i++) {
        _digitCtrls[i].text = i < digitsOnly.length ? digitsOnly[i] : '';
      }
      final nextIdx = digitsOnly.length >= 6 ? 5 : digitsOnly.length;
      _focusNodes[nextIdx].requestFocus();
      if (digitsOnly.length >= 6) {
        _verify();
      }
      return;
    }

    if (digitsOnly.isNotEmpty) {
      _digitCtrls[index].text = digitsOnly;
      _digitCtrls[index].selection = const TextSelection.collapsed(offset: 1);
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
    }
  }

  Future<void> _verify() async {
    if (_verifying) return;
    final code = _code;
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _errorMsg = 'Enter the 6-digit verification code sent to your email.');
      return;
    }

    setState(() {
      _verifying = true;
      _errorMsg = null;
      _infoMsg = null;
    });
    try {
      final res = await widget.appState.api.ownerRegisterVerify(
        otpId: _otpId,
        email: _email,
        otp: code,
      );
      await widget.appState.completeOwnerOtpSession(
        token: res.token,
        ownerUser: res.user,
      );
      if (!mounted) return;
      showHhToast(context, 'Email verified — welcome, ${res.user.firstName}');
      if (widget.onSuccess != null) {
        Navigator.of(context).popUntil((r) => r.isFirst);
        widget.onSuccess!();
      } else {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorMsg = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _errorMsg = 'Unable to verify right now. Please check your internet connection.');
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend({String? newEmail}) async {
    if (_resending) return;
    if (newEmail == null && _secondsLeft > 0) return;

    setState(() {
      _resending = true;
      _errorMsg = null;
      _infoMsg = null;
    });
    try {
      final res = await widget.appState.api.ownerRegisterResend(
        otpId: _otpId,
        email: _email,
        newEmail: newEmail,
      );
      if (!mounted) return;
      setState(() {
        _otpId = res.otpId;
        _email = res.email;
        _maskedEmail = res.maskedEmail;
        _infoMsg = res.message;
      });
      _clearDigits();
      _startCountdown(res.resendInSeconds);
      showHhToast(context, 'Verification code sent');
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorMsg = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _errorMsg = 'Unable to resend code right now. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Future<void> _openEditEmailDialog() async {
    final ctrl = TextEditingController(text: _email);
    String? err;
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Update Email Address', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter the correct email address to receive a new verification code.',
                style: TextStyle(fontSize: 13, color: HhColors.muted),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.emailAddress,
                autofocus: true,
                onChanged: (_) => setDState(() => err = null),
                decoration: InputDecoration(
                  hintText: 'you@example.com',
                  errorText: err,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                final val = ctrl.text.trim().toLowerCase();
                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(val)) {
                  setDState(() => err = 'Enter a valid email address.');
                  return;
                }
                Navigator.pop(ctx, val);
              },
              child: const Text('Send Code', style: TextStyle(color: HhColors.tealDark, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (updated != null && updated.isNotEmpty && mounted) {
      await _resend(newEmail: updated);
    }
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
                        onTap: () => Navigator.of(context).pop(),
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
                      const Text(
                        'Hostel Finder',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: HhColors.ink),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: HhColors.tealSoft,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.mark_email_read_outlined, color: HhColors.tealDark, size: 26),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Verify Your Email',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: HhColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Enter the verification code sent to your email address.',
                    style: TextStyle(fontSize: 14, color: HhColors.muted, height: 1.5),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(
                        _maskedEmail,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: HhColors.navy),
                      ),
                      GestureDetector(
                        onTap: _resending ? null : _openEditEmailDialog,
                        child: const Text(
                          'Change email',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: HhColors.tealDark,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  if (_infoMsg != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: HhColors.tealSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _infoMsg!,
                        style: const TextStyle(color: HhColors.tealDeepText, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  if (_errorMsg != null) ...[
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
                        _errorMsg!,
                        style: const TextStyle(color: HhColors.redText, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (i) {
                      return SizedBox(
                        width: 48,
                        child: KeyboardListener(
                          focusNode: FocusNode(),
                          onKeyEvent: (event) {
                            if (event is KeyDownEvent &&
                                event.logicalKey == LogicalKeyboardKey.backspace &&
                                _digitCtrls[i].text.isEmpty &&
                                i > 0) {
                              _digitCtrls[i - 1].clear();
                              _focusNodes[i - 1].requestFocus();
                            }
                          },
                          child: TextField(
                            controller: _digitCtrls[i],
                            focusNode: _focusNodes[i],
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            maxLength: 6,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: HhColors.ink,
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              filled: true,
                              fillColor: HhColors.soft,
                              contentPadding: const EdgeInsets.symmetric(vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(13),
                                borderSide: const BorderSide(color: HhColors.line, width: 1.4),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(13),
                                borderSide: const BorderSide(color: HhColors.line, width: 1.4),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(13),
                                borderSide: const BorderSide(color: HhColors.teal, width: 2),
                              ),
                            ),
                            onChanged: (v) => _onDigitChanged(i, v),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  HhButton(
                    label: _verifying ? 'Verifying…' : 'Verify',
                    onPressed: _verifying ? null : _verify,
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: _secondsLeft > 0
                        ? Text(
                            'Resend code in ${_secondsLeft}s',
                            style: const TextStyle(fontSize: 13.5, color: HhColors.muted, fontWeight: FontWeight.w600),
                          )
                        : TextButton(
                            onPressed: _resending ? null : () => _resend(),
                            child: Text(
                              _resending ? 'Sending new code…' : 'Resend Code',
                              style: const TextStyle(
                                color: HhColors.tealDark,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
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

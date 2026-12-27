import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/hh_theme.dart';
import '../widgets/hh_icons.dart';
import '../widgets/hh_widgets.dart';
import 'auth_screen.dart';
import 'owner_register_screen.dart';

class EntryScreen extends StatefulWidget {
  final AppState appState;

  const EntryScreen({super.key, required this.appState});

  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _logoSlide;
  late final Animation<double> _titleSlide;
  late final Animation<double> _taglineSlide;
  late final Animation<double> _seekerBtnSlide;
  late final Animation<double> _ownerBtnSlide;
  late final Animation<double> _footerFade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoSlide = CurvedAnimation(parent: _ctrl, curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic));
    _titleSlide = CurvedAnimation(parent: _ctrl, curve: const Interval(0.10, 0.65, curve: Curves.easeOutCubic));
    _taglineSlide = CurvedAnimation(parent: _ctrl, curve: const Interval(0.18, 0.72, curve: Curves.easeOutCubic));
    _seekerBtnSlide = CurvedAnimation(parent: _ctrl, curve: const Interval(0.28, 0.84, curve: Curves.easeOutCubic));
    _ownerBtnSlide = CurvedAnimation(parent: _ctrl, curve: const Interval(0.36, 0.92, curve: Curves.easeOutCubic));
    _footerFade = CurvedAnimation(parent: _ctrl, curve: const Interval(0.50, 1.0, curve: Curves.easeOut));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _slideIn({
    required Animation<double> anim,
    required Offset from,
    required bool reduced,
    required Widget child,
  }) {
    if (reduced) return child;
    return AnimatedBuilder(
      animation: anim,
      builder: (_, c) {
        final v = anim.value;
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(from.dx * (1 - v), from.dy * (1 - v)),
            child: c,
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final appState = widget.appState;

    return Scaffold(
      backgroundColor: p.page,
      body: Stack(
        children: [
          // Soft borderless sky wash matching the website hero arc
          Positioned(
            top: -110,
            right: -90,
            child: IgnorePointer(
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      p.sky.withValues(alpha: 0.9),
                      p.sky.withValues(alpha: 0.28),
                      p.sky.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight - 40),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Brand lockup sliding in from top
                            _slideIn(
                              anim: _logoSlide,
                              from: const Offset(0, -48),
                              reduced: reduced,
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    HhIcons.brandMark(size: 58, primary: p.ink, accent: p.hl),
                                    const SizedBox(width: 11),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Hostel',
                                          style: HhTheme.displayStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                            color: p.ink,
                                            height: 0.95,
                                            letterSpacing: -0.6,
                                          ),
                                        ),
                                        Text(
                                          'Finder',
                                          style: HhTheme.displayStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                            color: p.hl,
                                            height: 0.95,
                                            letterSpacing: -0.6,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 30),

                            // Heading sliding in from left
                            _slideIn(
                              anim: _titleSlide,
                              from: const Offset(-64, 0),
                              reduced: reduced,
                              child: Text(
                                'Welcome to Hostel Finder',
                                textAlign: TextAlign.center,
                                style: HhTheme.displayStyle(
                                  fontSize: 31,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.8,
                                  height: 1.12,
                                  color: p.ink,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Tagline sliding in from right
                            _slideIn(
                              anim: _taglineSlide,
                              from: const Offset(64, 0),
                              reduced: reduced,
                              child: Text(
                                'Find your ideal hostel. Make your next move easier.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: p.muted,
                                  height: 1.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 36),

                            // Join as Seeker sliding in from left
                            _slideIn(
                              anim: _seekerBtnSlide,
                              from: const Offset(-72, 14),
                              reduced: reduced,
                              child: _WelcomeRoleButton(
                                icon: Icon(Icons.search_rounded, color: p.btnInk, size: 22),
                                label: 'Join as Hostel Seeker',
                                primary: true,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => AuthScreen(
                                      appState: appState,
                                      role: 'seeker',
                                      initialPane: 'signup',
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 13),

                            // Join as Hostel Owner sliding in from right
                            _slideIn(
                              anim: _ownerBtnSlide,
                              from: const Offset(72, 14),
                              reduced: reduced,
                              child: _WelcomeRoleButton(
                                icon: Icon(Icons.apartment_rounded, color: p.ink, size: 22),
                                label: 'Join as Hostel Owner',
                                primary: false,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => OwnerRegisterScreen(appState: appState),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Guest & login link rising softly from bottom
                            _slideIn(
                              anim: _footerFade,
                              from: const Offset(0, 32),
                              reduced: reduced,
                              child: Column(
                                children: [
                                  TextButton(
                                    onPressed: () async {
                                      await appState.enterGuestMode();
                                      if (context.mounted) {
                                        showHhToast(context, 'Browsing as guest');
                                      }
                                    },
                                    child: Text(
                                      'Continue as Guest',
                                      style: TextStyle(
                                        color: p.muted,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        'Already have an account? ',
                                        style: TextStyle(color: p.muted, fontSize: 14),
                                      ),
                                      GestureDetector(
                                        onTap: () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => AuthScreen(
                                              appState: appState,
                                              role: '',
                                              initialPane: 'login',
                                            ),
                                          ),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                                          child: Text(
                                            'Log in',
                                            style: TextStyle(
                                              color: p.hlText,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeRoleButton extends StatelessWidget {
  final Widget icon;
  final String label;
  final bool primary;
  final VoidCallback onTap;

  const _WelcomeRoleButton({
    required this.icon,
    required this.label,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = HhTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: primary ? null : p.surface,
        gradient: primary ? p.actionGradient : null,
        borderRadius: BorderRadius.circular(999),
        border: primary ? null : Border.all(color: p.line, width: 1.4),
        boxShadow: primary
            ? [
                BoxShadow(
                  color: Color.lerp(p.hl, Colors.black, 0.34)!,
                  blurRadius: 0,
                  offset: const Offset(0, 3),
                ),
                BoxShadow(
                  color: p.hl.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : HhShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                icon,
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: primary ? p.btnInk : p.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

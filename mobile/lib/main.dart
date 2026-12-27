import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/entry_screen.dart';
import 'screens/owner_shell.dart';
import 'screens/seeker_shell.dart';
import 'state/app_state.dart';
import 'theme/hh_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const HostelFinderApp());
}

class HostelFinderApp extends StatefulWidget {
  const HostelFinderApp({super.key});

  @override
  State<HostelFinderApp> createState() => _HostelFinderAppState();
}

class _HostelFinderAppState extends State<HostelFinderApp> with WidgetsBindingObserver {
  final AppState _appState = AppState();
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appState.init();
    Future<void>.delayed(const Duration(milliseconds: 1150), () {
      if (mounted) {
        setState(() => _splashDone = true);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _appState.initialized) {
      _appState.syncAll();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _appState,
      builder: (context, _) {
        final palette = HhPaletteTokens.forPalette(_appState.themePalette);
        final showSplash = !_appState.initialized || !_splashDone;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: palette.isDark
              ? SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent)
              : SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
          child: MaterialApp(
            title: 'Hostel Finder',
            debugShowCheckedModeBanner: false,
            theme: HhTheme.build(_appState.themePalette),
            home: AnimatedSwitcher(
              duration: const Duration(milliseconds: 360),
              child: showSplash
                  ? _HostelLaunchSplash(key: const ValueKey('splash'), palette: palette)
                  : _appState.isOwner
                      ? OwnerShell(key: const ValueKey('owner'), appState: _appState)
                      : (_appState.isSeeker || _appState.isGuest)
                          ? SeekerShell(key: const ValueKey('seeker'), appState: _appState)
                          : EntryScreen(key: const ValueKey('entry'), appState: _appState),
            ),
          ),
        );
      },
    );
  }
}

/// Minimal animated brand splash displaying the official Hostel Finder app icon & wordmark.
class _HostelLaunchSplash extends StatefulWidget {
  final HhPaletteTokens palette;

  const _HostelLaunchSplash({super.key, required this.palette});

  @override
  State<_HostelLaunchSplash> createState() => _HostelLaunchSplashState();
}

class _HostelLaunchSplashState extends State<_HostelLaunchSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _markScale;
  late final Animation<double> _markFade;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
    _markScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: const Interval(0.0, 0.65, curve: Curves.easeOutBack)),
    );
    _markFade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    _textFade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.32, 0.90, curve: Curves.easeOut),
    );
    _textSlide = Tween<Offset>(begin: const Offset(0, 0.28), end: Offset.zero).animate(
      CurvedAnimation(parent: _ctrl, curve: const Interval(0.32, 0.92, curve: Curves.easeOutCubic)),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Scaffold(
      backgroundColor: p.page,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeTransition(
              opacity: _markFade,
              child: ScaleTransition(
                scale: _markScale,
                child: Container(
                  width: 102,
                  height: 102,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFEB6C0B).withValues(alpha: p.isDark ? 0.34 : 0.24),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset(
                      'assets/icons/stay_pin_512.png',
                      width: 102,
                      height: 102,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FadeTransition(
              opacity: _textFade,
              child: SlideTransition(
                position: _textSlide,
                child: RichText(
                  text: TextSpan(
                    style: HhTheme.displayStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.9,
                      height: 1.05,
                    ),
                    children: [
                      TextSpan(text: 'Hostel ', style: TextStyle(color: p.ink)),
                      TextSpan(text: 'Finder', style: TextStyle(color: p.hl)),
                    ],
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

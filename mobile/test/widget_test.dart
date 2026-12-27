import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hostel_hunt/models/models.dart';
import 'package:hostel_hunt/screens/auth_screen.dart';
import 'package:hostel_hunt/screens/entry_screen.dart';
import 'package:hostel_hunt/screens/owner_hostel_form_screen.dart';
import 'package:hostel_hunt/screens/owner_register_screen.dart';
import 'package:hostel_hunt/screens/owner_verify_screen.dart';
import 'package:hostel_hunt/state/app_state.dart';
import 'package:hostel_hunt/theme/hh_theme.dart';
import 'package:hostel_hunt/widgets/hh_widgets.dart';
import 'package:hostel_hunt/widgets/hostel_map_widget.dart';
import 'package:hostel_hunt/widgets/owner_verification_banner.dart';
import 'package:latlong2/latlong.dart';

void main() {
  testWidgets('Redesigned Welcome screen shows Join as Seeker, no live clock/palette pill, and no Admin',
      (tester) async {
    final appState = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(),
        home: EntryScreen(appState: appState),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Hostel Finder'), findsOneWidget);
    expect(find.text('Find your ideal hostel. Make your next move easier.'), findsOneWidget);
    expect(find.text('Join as Hostel Seeker'), findsOneWidget);
    expect(find.text('Join as Seeker'), findsNothing);
    expect(find.text('Join as Student'), findsNothing);
    expect(find.text('Join as Hostel Owner'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Continue as Guest'), findsOneWidget);
    expect(find.text('Auto Time'), findsNothing);
    expect(find.textContaining('Admin'), findsNothing);
    expect(find.textContaining('Demo'), findsNothing);
  });

  testWidgets('Owner registration screen displays all 6 required fields and validates inline', (tester) async {
    final appState = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(),
        home: OwnerRegisterScreen(appState: appState),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create Your Account'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('CNIC Number'), findsOneWidget);
    expect(find.text('Mobile Number'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Hostel name'), findsNothing);

    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Enter your full name'), findsOneWidget);
    expect(find.textContaining('valid email'), findsOneWidget);
    expect(find.textContaining('13-digit CNIC'), findsOneWidget);
  });

  testWidgets('Owner verification banner reflects not_verified, pending, rejected, and hides when verified',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(),
        home: Scaffold(
          body: Column(
            children: [
              OwnerVerificationBanner(status: 'not_verified', onVerifyTap: () {}),
              OwnerVerificationBanner(status: 'pending', onVerifyTap: () {}),
              OwnerVerificationBanner(status: 'rejected', note: 'CNIC unclear', onVerifyTap: () {}),
              OwnerVerificationBanner(status: 'verified', onVerifyTap: () {}),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Account Not Verified'), findsOneWidget);
    expect(find.text('Verify Now'), findsOneWidget);
    expect(find.text('Verification Under Review'), findsOneWidget);
    expect(find.text('Verification Rejected'), findsOneWidget);
    expect(find.text('CNIC unclear'), findsOneWidget);
  });

  testWidgets('Owner hostel form supports Single, Double, Shared, and Dormitory dynamically', (tester) async {
    final appState = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(),
        home: OwnerHostelFormScreen(appState: appState),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Set Location on Map'), findsOneWidget);
    expect(find.text('Available Room Types'), findsOneWidget);
    expect(find.text('Single Rooms'), findsOneWidget);
    expect(find.text('Double Rooms'), findsOneWidget);
    expect(find.text('Shared Rooms'), findsOneWidget);
    expect(find.text('Dormitory'), findsOneWidget);
    expect(find.text('Shared Room Details'), findsOneWidget);
    expect(find.text('Double Room Details'), findsNothing);
    expect(find.text('Dormitory Details'), findsNothing);

    await tester.ensureVisible(find.text('Double Rooms'));
    await tester.tap(find.text('Double Rooms'));
    await tester.pumpAndSettle();

    expect(find.text('Double Room Details'), findsOneWidget);
    expect(find.text('Total Double Rooms'), findsOneWidget);

    await tester.ensureVisible(find.text('Dormitory'));
    await tester.tap(find.text('Dormitory'));
    await tester.pumpAndSettle();

    expect(find.text('Dormitory Details'), findsOneWidget);
    expect(find.text('Total Dorm Beds'), findsOneWidget);
    expect(find.text('Hostel Verification Document (Required)'), findsOneWidget);
    expect(find.text('Upload Hostel Document'), findsOneWidget);
  });

  testWidgets('Owner verification screen requires CNIC front photo upload', (tester) async {
    final appState = AppState()
      ..role = 'owner'
      ..user = const UserModel(
        id: 99,
        role: 'owner',
        name: 'Ahmed Khan',
        email: 'ahmed@example.com',
        phone: '03001234567',
        cnicMasked: '*****-*****45-1',
        emailVerified: true,
        isVerified: false,
        ownerVerificationStatus: 'not_verified',
      );
    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(),
        home: OwnerVerifyScreen(appState: appState),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CNIC Front (Required)'), findsOneWidget);
    expect(find.text('CNIC Back (Optional)'), findsOneWidget);
    expect(find.text('Submit CNIC for Verification'), findsOneWidget);

    await tester.ensureVisible(find.text('Submit CNIC for Verification'));
    await tester.tap(find.text('Submit CNIC for Verification'));
    await tester.pumpAndSettle();

    expect(find.text('Upload a clear photo of your CNIC front side.'), findsOneWidget);
  });

  testWidgets('HhDocUploadTile renders PDF files cleanly in Night theme without Image.file crash',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(HhPaletteId.night),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: HhDocUploadTile(
              label: 'Hostel Document',
              hint: 'PDF or image',
              file: File('/tmp/lease_agreement.pdf'),
              onPick: () {},
              onClear: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hostel Document'), findsOneWidget);
    expect(find.text('PDF: lease_agreement.pdf'), findsOneWidget);
    expect(find.byIcon(Icons.picture_as_pdf_rounded), findsOneWidget);
  });

  testWidgets('Guest sign-in gate offers both Seeker and Owner choices (no Admin)', (tester) async {
    GuestAuthSelection? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  picked = await showSignInGateSheet(
                    context,
                    action: 'view this hostel',
                    directPane: 'login',
                  );
                },
                child: const Text('Open Gate'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Gate'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in as'), findsOneWidget);
    expect(find.text('I am a Hostel Seeker'), findsOneWidget);
    expect(find.text('I am a Hostel Owner'), findsOneWidget);
    expect(find.textContaining('Admin'), findsNothing);

    await tester.tap(find.text('I am a Hostel Owner'));
    await tester.pumpAndSettle();
    expect(picked?.role, 'owner');
    expect(picked?.pane, 'login');
  });

  testWidgets('Two-column hostel grid card hides prices/beds/facilities and displays city + GPS distance',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const sample = HostelModel(
      id: 1,
      name: 'Canal View Residency',
      area: 'Johar Town',
      city: 'Lahore',
      distanceKm: 2.4,
      pricePerMonth: 16500,
      roomType: 'Single & Double',
      type: 'Boys Hostel',
      availableBeds: 6,
      isVerified: true,
      rating: 4.8,
      reviewsCount: 22,
      facilities: ['Wi-Fi', 'Meals', 'AC'],
      photos: ['assets/images/hostel_01.jpg'],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                mainAxisExtent: 216,
              ),
              itemCount: 2,
              itemBuilder: (_, i) => HhHostelCard(
                hostel: sample,
                isSaved: i == 1,
                onTap: () {},
                onToggleSave: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Canal View Residency'), findsNWidgets(2));
    expect(find.text('Verified'), findsNWidgets(2));
    expect(find.text('Boys Hostel'), findsNWidgets(2));
    expect(find.text('Lahore'), findsNWidgets(2));
    expect(find.text('2.4 km away'), findsNWidgets(2));
    // Hidden on Home/Saved summary card
    expect(find.textContaining('16,500'), findsNothing);
    expect(find.textContaining('Meals'), findsNothing);
    expect(find.textContaining('Single & Double'), findsNothing);
    expect(find.textContaining('Johar Town'), findsNothing);
  });

  testWidgets('Edit profile & password and Help & support render as native animated modal sheets',
      (tester) async {
    final appState = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                ElevatedButton(
                  onPressed: () => showEditProfileSheet(context, appState),
                  child: const Text('Open Edit'),
                ),
                ElevatedButton(
                  onPressed: () => showSupportSheet(context, appState),
                  child: const Text('Open Support'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit profile & password'), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Support'));
    await tester.pumpAndSettle();
    expect(find.text('Help & support'), findsOneWidget);
    expect(find.text('Send request'), findsOneWidget);
  });

  testWidgets('Fixed palette picker (no Auto Time) switches to Night and Mint cleanly', (tester) async {
    final appState = AppState();
    await tester.pumpWidget(
      AnimatedBuilder(
        animation: appState,
        builder: (context, _) => MaterialApp(
          theme: HhTheme.build(appState.themePalette),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showThemePickerSheet(context, appState),
                  child: const Text('Open Appearance'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Appearance'));
    await tester.pumpAndSettle();

    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Auto Time'), findsNothing);
    expect(find.text('Daytime'), findsOneWidget);
    expect(find.text('Morning'), findsOneWidget);
    expect(find.text('Sunset'), findsOneWidget);
    expect(find.text('Night'), findsOneWidget);
    expect(find.text('Mint'), findsOneWidget);

    await tester.ensureVisible(find.text('Night'));
    await tester.tap(find.text('Night'));
    await tester.pumpAndSettle();
    expect(appState.themePalette, HhPaletteId.night);
    expect(HhPaletteTokens.forPalette(appState.themePalette).isDark, isTrue);

    await tester.ensureVisible(find.text('Mint'));
    await tester.tap(find.text('Mint'));
    await tester.pumpAndSettle();
    expect(appState.themePalette, HhPaletteId.mint);
  });

  testWidgets('Floating pill nav (Applied tab) & 2-second hold-to-confirm dialog work safely', (tester) async {
    int selected = 0;
    bool? confirmed;

    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(),
        home: StatefulBuilder(
          builder: (context, setSt) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  confirmed = await showHoldToConfirmDialog(
                    context,
                    title: 'Delete hostel?',
                    itemName: 'Test Residency',
                    consequence: 'Permanent removal test.',
                  );
                },
                child: const Text('Trigger Delete'),
              ),
            ),
            bottomNavigationBar: HhFloatingPillNav(
              selectedIndex: selected,
              onSelected: (i) => setSt(() => selected = i),
              items: const [
                HhPillNavItem(label: 'Home', icon: Icons.home_outlined),
                HhPillNavItem(label: 'Applied', icon: Icons.assignment_turned_in_outlined),
                HhPillNavItem(label: 'Saved', icon: Icons.favorite_border_rounded),
                HhPillNavItem(label: 'Profile', icon: Icons.person_outline_rounded),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Applied'));
    await tester.pumpAndSettle();
    expect(selected, 1);

    await tester.tap(find.text('Trigger Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Hold to delete · 2s'), findsOneWidget);

    await tester.tap(find.text('Hold to delete · 2s'));
    await tester.pumpAndSettle();
    expect(find.text('Delete hostel?'), findsOneWidget);
    expect(confirmed, isNull);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(confirmed, isFalse);
  });

  testWidgets('HostelMapWidget renders Map/Satellite switcher, pin label, and Directions button',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(),
        home: const Scaffold(
          body: HostelMapWidget(
            center: LatLng(33.6844, 73.0479),
            pinLocation: LatLng(33.6844, 73.0479),
            pinLabel: 'Margalla Lodge',
            height: 240,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Map'), findsOneWidget);
    expect(find.text('Satellite'), findsOneWidget);
    expect(find.text('Directions'), findsOneWidget);
    expect(find.text('Margalla Lodge'), findsOneWidget);

    await tester.tap(find.text('Satellite'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Satellite'), findsOneWidget);
  });

  testWidgets('Contact sheet shows Call and Send SMS only (no Chat)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(),
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => showContactOwnerSheet(
                context,
                ownerName: 'Malik Tariq',
                hostelName: 'Margalla Lodge',
                phone: '03001234567',
              ),
              child: const Text('Contact'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Contact'));
    await tester.pumpAndSettle();

    expect(find.text('Call 03001234567'), findsOneWidget);
    expect(find.text('Send SMS'), findsOneWidget);
    expect(find.textContaining('Chat'), findsNothing);
  });

  testWidgets('Seeker signup hides extra field when Other is selected', (tester) async {
    final appState = AppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: HhTheme.build(),
        home: AuthScreen(
          appState: appState,
          role: 'seeker',
          initialPane: 'signup',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('University / college name'), findsOneWidget);
    await tester.ensureVisible(find.text('Student'));
    await tester.tap(find.text('Student').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other').last);
    await tester.pumpAndSettle();

    expect(find.text('Reason for stay / occupation'), findsNothing);
    expect(find.text('University / college name'), findsNothing);
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../theme/hh_theme.dart';

class PendingGuestIntent {
  final String type; // 'view' | 'save' | 'apply' | 'message'
  final int? hostelId;

  const PendingGuestIntent({required this.type, this.hostelId});
}

class AppState extends ChangeNotifier {
  static const _kToken = 'hh_auth_token';
  static const _kUser = 'hh_auth_user';
  static const _kTheme = 'hh_theme';

  final ApiClient api = ApiClient();

  HhPaletteId themePalette = HhPaletteId.day;

  bool initialized = false;
  bool loadingHostels = false;
  bool loadingOwner = false;
  String? lastError;

  // 'guest' | 'seeker' | 'owner' | null (entry screen)
  String? role;
  UserModel? user;
  PendingGuestIntent? pendingIntent;

  // Navigation
  int seekerTabIndex = 0; // 0: Home, 1: Search, 2: Saved, 3: Profile
  int ownerTabIndex = 0; // 0: Dashboard, 1: My Hostels, 2: Applications, 3: Profile

  // Public data & filters
  List<String> cities = ['Islamabad', 'Lahore', 'Multan', 'Karachi', 'Faisalabad'];
  PublicSettingsModel settings = const PublicSettingsModel();
  List<HostelModel> hostels = [];

  String selectedCity = 'All';
  String selectedCat = 'All'; // All | Boys | Girls | Verified
  String query = '';
  String selectedRoom = 'All rooms'; // All rooms | Single | Double | Shared | Dormitory
  int maxPrice = 50000;
  bool verifiedOnly = false;
  bool savedOnlyFilter = false;
  String sort = 'recommended'; // recommended | nearest | price-low | price-high | rating
  double? userLat;
  double? userLng;
  String? nearbyLabel;

  bool get nearbyActive => userLat != null && userLng != null && sort == 'nearest';

  // Seeker state
  Set<int> savedIds = {};
  List<HostelModel> savedHostels = [];
  List<SeekerApplicationModel> seekerApplications = [];
  bool notificationsOn = true;

  // Shared real notifications & messaging
  List<NotificationModel> notifications = [];
  int unreadNotifications = 0;
  List<MessageThreadModel> messageThreads = [];
  int unreadMessages = 0;

  // Owner state
  OwnerDashboardModel ownerDashboard = const OwnerDashboardModel();
  List<OwnerListingModel> ownerListings = [];
  List<OwnerApplicationModel> ownerApplications = [];
  String ownerAppFilter = 'All'; // All | Pending | Accepted | Rejected
  int commissionFee = 3000;

  bool get isGuest => role == 'guest';
  bool get isSeeker => role == 'seeker';
  bool get isOwner => role == 'owner';

  String get ownerVerificationStatus {
    if (!isOwner) return 'verified';
    if (user?.isOwnerVerified == true) return 'verified';
    final dStatus = ownerDashboard.ownerVerificationStatus;
    if (dStatus == 'verified') return 'verified';
    if (user != null && user!.ownerVerificationStatus != 'not_verified') {
      return user!.ownerVerificationStatus;
    }
    return dStatus;
  }

  String get ownerVerificationNote {
    final uNote = user?.ownerVerificationNote ?? '';
    if (uNote.isNotEmpty) return uNote;
    return ownerDashboard.ownerVerificationNote;
  }

  bool get isOwnerVerified => !isOwner || ownerVerificationStatus == 'verified';

  Future<void> setThemePalette(HhPaletteId palette) async {
    if (themePalette == palette) return;
    themePalette = palette;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kTheme, palette.key);
    } catch (_) {}
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      themePalette = HhPaletteId.fromKey(prefs.getString(_kTheme));
      final tok = prefs.getString(_kToken);
      final rawUser = prefs.getString(_kUser);
      if (tok != null && tok.isNotEmpty) {
        api.setToken(tok);
        if (rawUser != null) {
          try {
            user = UserModel.fromJson(jsonDecode(rawUser) as Map<String, dynamic>);
            role = user!.role;
            notificationsOn = user!.notificationsOn;
          } catch (_) {}
        }
        try {
          user = await api.me();
          role = user!.role;
          notificationsOn = user!.notificationsOn;
          await prefs.setString(_kUser, jsonEncode(user!.toJson()));
        } on ApiException catch (e) {
          if (e.statusCode == 401 || e.statusCode == 403) {
            await _clearStoredSession();
          }
        } catch (_) {}
      }
    } finally {
      initialized = true;
      notifyListeners();
    }

    await refreshPublicConfig();
    if (isSeeker) {
      await Future.wait([refreshHostels(), refreshSeekerData(), refreshNotifications(), refreshMessageThreads()]);
    } else if (isOwner) {
      await Future.wait([refreshOwnerData(), refreshNotifications(), refreshMessageThreads()]);
    }
  }

  Future<void> syncAll() async {
    await refreshPublicConfig();
    if (isGuest) {
      await refreshHostels();
    } else if (isSeeker) {
      await Future.wait([refreshHostels(), refreshSeekerData(), refreshNotifications(), refreshMessageThreads()]);
    } else if (isOwner) {
      await Future.wait([refreshOwnerData(), refreshNotifications(), refreshMessageThreads()]);
    }
  }

  Future<void> _saveSession(String token, UserModel u) async {
    api.setToken(token);
    user = u;
    role = u.role;
    notificationsOn = u.notificationsOn;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    await prefs.setString(_kUser, jsonEncode(u.toJson()));
  }

  Future<void> _clearStoredSession() async {
    api.setToken(null);
    user = null;
    role = null;
    pendingIntent = null;
    savedIds.clear();
    savedHostels = [];
    seekerApplications = [];
    notifications = [];
    unreadNotifications = 0;
    messageThreads = [];
    unreadMessages = 0;
    ownerListings = [];
    ownerApplications = [];
    ownerDashboard = const OwnerDashboardModel();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
  }

  Future<void> enterGuestMode() async {
    await _clearStoredSession();
    role = 'guest';
    seekerTabIndex = 0;
    notifyListeners();
    await Future.wait([refreshPublicConfig(), refreshHostels()]);
  }

  Future<void> signOut() async {
    if (api.token != null) {
      await api.logout();
    }
    await _clearStoredSession();
    seekerTabIndex = 0;
    ownerTabIndex = 0;
    notifyListeners();
  }

  Future<UserModel> login({
    required String identifier,
    required String password,
    String? expectedRole,
  }) async {
    final res = await api.login(
      identifier: identifier,
      password: password,
      role: expectedRole,
    );
    await _saveSession(res.token, res.user);
    seekerTabIndex = 0;
    ownerTabIndex = 0;
    notifyListeners();

    if (res.user.role == 'owner') {
      await Future.wait([refreshPublicConfig(), refreshOwnerData(), refreshNotifications(), refreshMessageThreads()]);
    } else {
      await Future.wait([refreshPublicConfig(), refreshHostels(), refreshSeekerData(), refreshNotifications(), refreshMessageThreads()]);
    }
    return res.user;
  }

  Future<UserModel> register(Map<String, dynamic> payload) async {
    final res = await api.register(payload);
    await _saveSession(res.token, res.user);
    seekerTabIndex = 0;
    ownerTabIndex = 0;
    notifyListeners();

    if (res.user.role == 'owner') {
      await Future.wait([refreshPublicConfig(), refreshOwnerData(), refreshNotifications(), refreshMessageThreads()]);
    } else {
      await Future.wait([refreshPublicConfig(), refreshHostels(), refreshSeekerData(), refreshNotifications(), refreshMessageThreads()]);
    }
    return res.user;
  }

  Future<UserModel> completeOwnerOtpSession({
    required String token,
    required UserModel ownerUser,
  }) async {
    await _saveSession(token, ownerUser);
    seekerTabIndex = 0;
    ownerTabIndex = 0;
    ownerListings = [];
    ownerApplications = [];
    ownerDashboard = OwnerDashboardModel(
      ownerVerificationStatus: ownerUser.ownerVerificationStatus,
      ownerVerificationNote: ownerUser.ownerVerificationNote,
      emailVerified: ownerUser.emailVerified,
    );
    notifyListeners();
    await Future.wait([refreshPublicConfig(), refreshOwnerData(), refreshNotifications(), refreshMessageThreads()]);
    return ownerUser;
  }

  Future<String> submitOwnerAccountVerification({
    String docsNote = '',
    String? city,
    String? cnic,
    File? cnicFront,
    File? cnicBack,
  }) async {
    final res = await api.requestOwnerAccountVerification(
      docsNote: docsNote,
      city: city,
      cnic: cnic,
      cnicFront: cnicFront,
      cnicBack: cnicBack,
    );
    user = res.user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUser, jsonEncode(res.user.toJson()));
    notifyListeners();
    await refreshOwnerData();
    return res.message;
  }

  Future<void> refreshPublicConfig() async {
    try {
      final results = await Future.wait([
        api.fetchCities(),
        api.fetchPublicSettings(),
      ]);
      final fetchedCities = results[0] as List<String>;
      if (fetchedCities.isNotEmpty) cities = fetchedCities;
      settings = results[1] as PublicSettingsModel;
      commissionFee = settings.commissionFee;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshHostels() async {
    loadingHostels = true;
    lastError = null;
    notifyListeners();
    try {
      hostels = await api.fetchHostels(
        lat: nearbyActive ? userLat : null,
        lng: nearbyActive ? userLng : null,
        sort: nearbyActive ? 'nearest' : null,
      );
    } catch (e) {
      lastError = e.toString();
    } finally {
      loadingHostels = false;
      notifyListeners();
    }
  }

  Future<void> refreshSeekerData() async {
    if (!isSeeker) return;
    try {
      final res = await Future.wait([
        api.fetchSaved(),
        api.fetchMyApplications(),
      ]);
      savedHostels = res[0] as List<HostelModel>;
      savedIds = savedHostels.map((h) => h.id).toSet();
      seekerApplications = res[1] as List<SeekerApplicationModel>;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshNotifications() async {
    if (!isSeeker && !isOwner) return;
    try {
      final res = await api.fetchNotifications();
      notifications = res.items;
      unreadNotifications = res.unreadCount;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markNotificationsRead() async {
    if (!isSeeker && !isOwner) return;
    try {
      await api.markNotificationsRead();
      unreadNotifications = 0;
      notifications = notifications
          .map((n) => NotificationModel(
                id: n.id,
                type: n.type,
                title: n.title,
                body: n.body,
                isRead: true,
                createdAt: n.createdAt,
              ))
          .toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshMessageThreads() async {
    if (!isSeeker && !isOwner) return;
    try {
      final res = await api.fetchMessageThreads();
      messageThreads = res.threads;
      unreadMessages = res.unreadTotal;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> updateProfile({
    required String name,
    required String email,
    required String phone,
    String? city,
  }) async {
    final updated = await api.updateProfile(name: name, email: email, phone: phone, city: city);
    user = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUser, jsonEncode(updated.toJson()));
    notifyListeners();
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      api.changePassword(currentPassword: currentPassword, newPassword: newPassword);

  Future<String> submitSupport({required String subject, required String message}) =>
      api.submitSupport(subject: subject, message: message);

  Future<void> refreshOwnerData() async {
    if (!isOwner) return;
    loadingOwner = true;
    notifyListeners();
    try {
      final res = await Future.wait([
        api.fetchOwnerDashboard(),
        api.fetchOwnerHostels(),
        api.fetchOwnerApplications(),
        api.me(),
      ]);
      ownerDashboard = res[0] as OwnerDashboardModel;
      ownerListings = res[1] as List<OwnerListingModel>;
      final appRes = res[2] as ({int commissionFee, List<OwnerApplicationModel> apps});
      commissionFee = appRes.commissionFee;
      ownerApplications = appRes.apps;
      final freshUser = res[3] as UserModel;
      user = freshUser;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kUser, jsonEncode(freshUser.toJson()));
    } catch (e) {
      lastError = e.toString();
    } finally {
      loadingOwner = false;
      notifyListeners();
    }
  }

  // ---- Filtering ----
  bool _catMatch(HostelModel h) {
    if (selectedCat == 'Boys') return h.type.startsWith('Boys');
    if (selectedCat == 'Girls') return h.type.startsWith('Girls');
    if (selectedCat == 'Verified') return h.isVerified;
    return true;
  }

  List<HostelModel> filteredHostels({required bool forSearch}) {
    final q = query.trim().toLowerCase();
    final list = hostels.where((h) {
      if (savedOnlyFilter && !savedIds.contains(h.id)) return false;
      if (selectedCity != 'All' && h.city != selectedCity) return false;
      if (!_catMatch(h)) return false;
      if (verifiedOnly && !h.isVerified) return false;
      if (h.pricePerMonth > maxPrice) return false;
      if (selectedRoom != 'All rooms') {
        final rtLow = selectedRoom.toLowerCase();
        if (rtLow == 'single') {
          if (h.singleRoom == null && !h.roomTypes.contains('single') && !h.roomType.toLowerCase().contains('single')) return false;
        } else if (rtLow == 'double') {
          if (h.doubleRoom == null && !h.roomTypes.contains('double') && !h.roomType.toLowerCase().contains('double')) return false;
        } else if (rtLow == 'shared') {
          if (h.sharedRoom == null && !h.roomTypes.contains('shared') && !h.roomType.toLowerCase().contains('shared')) return false;
        } else if (rtLow == 'dormitory' || rtLow == 'dorm') {
          if (h.dormRoom == null && !h.roomTypes.contains('dorm') && !h.roomType.toLowerCase().contains('dorm')) return false;
        } else if (h.roomType != selectedRoom) {
          return false;
        }
      }
      if (q.isNotEmpty) {
        final hay = '${h.name} ${h.area} ${h.city} ${h.type}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    list.sort((a, b) {
      if (sort == 'nearest' && userLat != null && userLng != null) {
        final da = a.distanceKm ?? double.infinity;
        final db = b.distanceKm ?? double.infinity;
        final cmp = da.compareTo(db);
        if (cmp != 0) return cmp;
      }
      if (a.isPromoted != b.isPromoted) return b.isPromoted ? 1 : -1;
      if (sort == 'price-low') return a.pricePerMonth.compareTo(b.pricePerMonth);
      if (sort == 'price-high') return b.pricePerMonth.compareTo(a.pricePerMonth);
      if (sort == 'rating') return b.rating.compareTo(a.rating);
      if (a.isVerified != b.isVerified) return b.isVerified ? 1 : -1;
      return b.rating.compareTo(a.rating);
    });
    return list;
  }

  void setCity(String city) {
    selectedCity = city;
    notifyListeners();
  }

  void setCategory(String cat) {
    selectedCat = cat;
    savedOnlyFilter = false;
    notifyListeners();
  }

  void setQuery(String q) {
    query = q;
    notifyListeners();
  }

  void setRoom(String r) {
    selectedRoom = r;
    notifyListeners();
  }

  void setMaxPrice(int p) {
    maxPrice = p;
    notifyListeners();
  }

  void setSort(String s) {
    sort = s;
    notifyListeners();
  }

  void setVerifiedOnly(bool v) {
    verifiedOnly = v;
    notifyListeners();
  }

  void setSavedOnlyFilter(bool v) {
    savedOnlyFilter = v;
    notifyListeners();
  }

  Future<void> setNearbyLocation(double lat, double lng, {String? label}) async {
    userLat = lat;
    userLng = lng;
    nearbyLabel = label;
    sort = 'nearest';
    savedOnlyFilter = false;
    selectedCity = 'All';
    notifyListeners();
    await refreshHostels();
  }

  Future<void> clearNearby() async {
    userLat = null;
    userLng = null;
    nearbyLabel = null;
    if (sort == 'nearest') sort = 'recommended';
    notifyListeners();
    await refreshHostels();
  }

  void resetFilters() {
    selectedCity = 'All';
    selectedCat = 'All';
    query = '';
    selectedRoom = 'All rooms';
    maxPrice = 50000;
    verifiedOnly = false;
    savedOnlyFilter = false;
    sort = 'recommended';
    userLat = null;
    userLng = null;
    nearbyLabel = null;
    notifyListeners();
  }

  int get activeFilterCount {
    int c = 0;
    if (selectedCity != 'All') c++;
    if (selectedCat != 'All') c++;
    if (selectedRoom != 'All rooms') c++;
    if (maxPrice < 50000) c++;
    if (verifiedOnly) c++;
    if (savedOnlyFilter) c++;
    if (sort != 'recommended') c++;
    return c;
  }

  void setSeekerTab(int idx) {
    seekerTabIndex = idx;
    notifyListeners();
    if (idx == 0) {
      refreshHostels();
    } else if (isSeeker && (idx == 1 || idx == 2 || idx == 3)) {
      refreshSeekerData();
      refreshNotifications();
      refreshMessageThreads();
    }
  }

  void setOwnerTab(int idx) {
    ownerTabIndex = idx;
    notifyListeners();
    refreshOwnerData();
    refreshNotifications();
    refreshMessageThreads();
  }

  void setOwnerAppFilter(String f) {
    ownerAppFilter = f;
    notifyListeners();
  }

  Future<bool> toggleSave(HostelModel h) async {
    final wasSaved = savedIds.contains(h.id);
    if (wasSaved) {
      savedIds.remove(h.id);
      savedHostels.removeWhere((x) => x.id == h.id);
    } else {
      savedIds.add(h.id);
      savedHostels.insert(0, h);
    }
    notifyListeners();

    try {
      if (wasSaved) {
        await api.unsaveHostel(h.id);
      } else {
        await api.saveHostel(h.id);
      }
      return !wasSaved;
    } catch (_) {
      // Revert on failure
      if (wasSaved) {
        savedIds.add(h.id);
        savedHostels.insert(0, h);
      } else {
        savedIds.remove(h.id);
        savedHostels.removeWhere((x) => x.id == h.id);
      }
      notifyListeners();
      rethrow;
    }
  }

  Future<void> toggleNotifications(bool next) async {
    notificationsOn = next;
    notifyListeners();
    try {
      await api.updateNotifications(next);
    } catch (_) {}
  }

  Future<Map<String, dynamic>> submitApplication(int hostelId, Map<String, dynamic> payload) async {
    final res = await api.submitApplication(hostelId, payload);
    await refreshSeekerData();
    return res;
  }

  Future<Map<String, dynamic>> saveOwnerHostel({
    int? editingId,
    required Map<String, dynamic> payload,
    File? imageFile,
    File? documentFile,
  }) async {
    final Map<String, dynamic> res;
    if (editingId != null) {
      res = await api.updateOwnerHostel(editingId, payload);
      if (documentFile != null) {
        await api.uploadHostelDocument(editingId, documentFile);
      }
    } else {
      if (documentFile == null) {
        throw ApiException(422, 'Upload a hostel verification document before publishing.');
      }
      res = await api.createOwnerHostel(payload, documentFile: documentFile);
    }
    final hostelId = editingId ?? (res['id'] as num?)?.toInt();
    if (imageFile != null && hostelId != null) {
      await api.uploadHostelImage(hostelId, imageFile, isCover: true);
    }
    await refreshOwnerData();
    return res;
  }

  Future<String> toggleOwnerPause(OwnerListingModel l) async {
    final msg = l.status == 'paused'
        ? await api.resumeOwnerHostel(l.id)
        : await api.pauseOwnerHostel(l.id);
    await refreshOwnerData();
    return msg;
  }

  Future<String> deleteOwnerHostel(int hostelId) async {
    final msg = await api.deleteOwnerHostel(hostelId);
    await refreshOwnerData();
    return msg;
  }

  Future<String> decideOwnerApplication(int appId, bool accept) async {
    final msg = accept ? await api.acceptApplication(appId) : await api.rejectApplication(appId);
    await refreshOwnerData();
    return msg;
  }

  Future<String> requestPlan(String planId, {int? hostelId}) async {
    if (ownerListings.isEmpty) {
      throw ApiException(422, 'Add a hostel listing first before requesting verification or promotion.');
    }
    final targetId = hostelId ??
        ownerListings
            .firstWhere((l) => !l.isVerified, orElse: () => ownerListings.first)
            .id;
    final msg = planId == 'verify'
        ? await api.requestVerification(targetId)
        : await api.requestPromotion(targetId, planId);
    await refreshOwnerData();
    return msg;
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/models.dart';
import 'api_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final Map<String, List<String>> errors;

  ApiException(this.statusCode, this.message, [this.errors = const {}]);

  @override
  String toString() => message;
}

/// REST API Client for Hostinger PHP/MySQL backend.
/// Contains strictly Auth, Public/Guest, Seeker, and Owner routes.
/// Zero admin routes exist anywhere in the mobile app.
class ApiClient {
  String? _token;

  void setToken(String? token) => _token = token;
  String? get token => _token;

  Map<String, String> _headers({bool json = true}) {
    final h = <String, String>{'Accept': 'application/json'};
    if (json) h['Content-Type'] = 'application/json';
    if (_token != null && _token!.isNotEmpty) {
      h['Authorization'] = 'Bearer $_token';
    }
    return h;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
        : ApiConfig.baseUrl;
    final uri = Uri.parse('$base$path');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Map<String, dynamic> _decode(http.Response res) {
    Map<String, dynamic> body = {};
    if (res.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) body = decoded;
      } catch (_) {}
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final rawErrs = body['errors'];
      final errors = <String, List<String>>{};
      if (rawErrs is Map) {
        rawErrs.forEach((k, v) {
          if (v is List) {
            errors[k.toString()] = v.map((e) => e.toString()).toList();
          }
        });
      }
      throw ApiException(
        res.statusCode,
        (body['message'] as String?) ?? 'Request failed (${res.statusCode})',
        errors,
      );
    }
    return body;
  }

  Future<Map<String, dynamic>> _get(String path, [Map<String, String>? query]) async {
    try {
      final res = await http
          .get(_uri(path, query), headers: _headers())
          .timeout(const Duration(seconds: 15));
      return _decode(res);
    } on SocketException {
      throw ApiException(0, 'Unable to reach Hostel Finder server. Check your internet connection.');
    }
  }

  Future<Map<String, dynamic>> _post(String path, [Map<String, dynamic>? body]) async {
    try {
      final res = await http
          .post(_uri(path), headers: _headers(), body: jsonEncode(body ?? {}))
          .timeout(const Duration(seconds: 15));
      return _decode(res);
    } on SocketException {
      throw ApiException(0, 'Unable to reach Hostel Finder server. Check your internet connection.');
    }
  }

  Future<Map<String, dynamic>> _put(String path, Map<String, dynamic> body) async {
    try {
      final res = await http
          .put(_uri(path), headers: _headers(), body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      return _decode(res);
    } on SocketException {
      throw ApiException(0, 'Unable to reach Hostel Finder server. Check your internet connection.');
    }
  }

  Future<Map<String, dynamic>> _delete(String path) async {
    try {
      final res = await http
          .delete(_uri(path), headers: _headers())
          .timeout(const Duration(seconds: 15));
      return _decode(res);
    } on SocketException {
      throw ApiException(0, 'Unable to reach Hostel Finder server. Check your internet connection.');
    }
  }

  // ---- Auth ----
  Future<({String token, UserModel user})> login({
    required String identifier,
    required String password,
    String? role,
  }) async {
    final res = await _post('/auth/login', {
      'identifier': identifier,
      'password': password,
      if (role != null && role.isNotEmpty) 'role': role,
    });
    return (
      token: res['token'] as String,
      user: UserModel.fromJson(res['user'] as Map<String, dynamic>),
    );
  }

  Future<({String token, UserModel user})> register(Map<String, dynamic> payload) async {
    final res = await _post('/auth/register', payload);
    return (
      token: res['token'] as String,
      user: UserModel.fromJson(res['user'] as Map<String, dynamic>),
    );
  }

  Future<({int otpId, String email, String maskedEmail, int resendInSeconds, String message})> ownerRegisterInit({
    required String name,
    required String email,
    required String cnic,
    required String phone,
    required String password,
    required String confirmPassword,
  }) async {
    final res = await _post('/auth/owner/register-init', {
      'name': name,
      'email': email,
      'cnic': cnic,
      'phone': phone,
      'password': password,
      'confirm_password': confirmPassword,
    });
    return (
      otpId: (res['otp_id'] as num?)?.toInt() ?? 0,
      email: (res['email'] as String?) ?? email,
      maskedEmail: (res['masked_email'] as String?) ?? email,
      resendInSeconds: (res['resend_in_seconds'] as num?)?.toInt() ?? 60,
      message: (res['message'] as String?) ?? 'Verification code sent.',
    );
  }

  Future<({String token, UserModel user, String message})> ownerRegisterVerify({
    required int otpId,
    required String email,
    required String otp,
  }) async {
    final res = await _post('/auth/owner/register-verify', {
      'otp_id': otpId,
      'email': email,
      'otp': otp,
    });
    return (
      token: res['token'] as String,
      user: UserModel.fromJson(res['user'] as Map<String, dynamic>),
      message: (res['message'] as String?) ?? 'Email verified!',
    );
  }

  Future<({int otpId, String email, String maskedEmail, int resendInSeconds, String message})> ownerRegisterResend({
    required int otpId,
    required String email,
    String? newEmail,
  }) async {
    final res = await _post('/auth/owner/register-resend', {
      'otp_id': otpId,
      'email': email,
      if (newEmail != null && newEmail.isNotEmpty) 'new_email': newEmail,
    });
    return (
      otpId: (res['otp_id'] as num?)?.toInt() ?? otpId,
      email: (res['email'] as String?) ?? (newEmail ?? email),
      maskedEmail: (res['masked_email'] as String?) ?? (newEmail ?? email),
      resendInSeconds: (res['resend_in_seconds'] as num?)?.toInt() ?? 60,
      message: (res['message'] as String?) ?? 'New verification code sent.',
    );
  }

  Future<void> logout() async {
    try {
      await _post('/auth/logout');
    } catch (_) {}
  }

  Future<UserModel> me() async {
    final res = await _get('/auth/me');
    return UserModel.fromJson(res['user'] as Map<String, dynamic>);
  }

  Future<String> forgotPassword(String identifier) async {
    final res = await _post('/auth/forgot-password', {'identifier': identifier});
    return (res['message'] as String?) ?? 'Reset code sent.';
  }

  Future<String> resetPassword({
    required String identifier,
    required String code,
    required String password,
  }) async {
    final res = await _post('/auth/reset-password', {
      'identifier': identifier,
      'code': code,
      'password': password,
    });
    return (res['message'] as String?) ?? 'Password updated.';
  }

  Future<void> updateNotifications(bool on) async {
    await _put('/auth/preferences', {'notifications_on': on});
  }

  Future<UserModel> updateProfile({
    required String name,
    required String email,
    required String phone,
    String? city,
  }) async {
    final res = await _put('/auth/profile', {
      'name': name,
      'email': email,
      'phone': phone,
      'city': ?city,
    });
    return UserModel.fromJson(res['user'] as Map<String, dynamic>);
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final res = await _post('/auth/change-password', {
      'current_password': currentPassword,
      'new_password': newPassword,
    });
    return (res['message'] as String?) ?? 'Password updated.';
  }

  Future<({int unreadCount, List<NotificationModel> items})> fetchNotifications() async {
    final res = await _get('/me/notifications');
    final rows = (res['data'] as List?) ?? [];
    return (
      unreadCount: (res['unread_count'] as num?)?.toInt() ?? 0,
      items: rows.whereType<Map<String, dynamic>>().map(NotificationModel.fromJson).toList(),
    );
  }

  Future<void> markNotificationsRead() async {
    await _post('/me/notifications/read');
  }

  Future<String> submitSupport({required String subject, required String message}) async {
    final res = await _post('/me/support', {'subject': subject, 'message': message});
    return (res['message'] as String?) ?? 'Support request submitted.';
  }

  // ---- In-App Messaging ----
  Future<({int unreadTotal, List<MessageThreadModel> threads})> fetchMessageThreads() async {
    final res = await _get('/messages/threads');
    final rows = (res['data'] as List?) ?? [];
    return (
      unreadTotal: (res['unread_total'] as num?)?.toInt() ?? 0,
      threads: rows.whereType<Map<String, dynamic>>().map(MessageThreadModel.fromJson).toList(),
    );
  }

  Future<List<ChatMessageModel>> fetchMessageThread({
    required int hostelId,
    int? otherUserId,
  }) async {
    final params = <String, String>{'hostel_id': '$hostelId'};
    if (otherUserId != null && otherUserId > 0) {
      params['other_user_id'] = '$otherUserId';
    }
    final res = await _get('/messages/thread', params);
    final rows = (res['data'] as List?) ?? [];
    return rows.whereType<Map<String, dynamic>>().map(ChatMessageModel.fromJson).toList();
  }

  Future<ChatMessageModel> sendMessage({
    required int hostelId,
    required String body,
    int? otherUserId,
  }) async {
    final res = await _post('/messages', {
      'hostel_id': hostelId,
      'body': body,
      if (otherUserId != null && otherUserId > 0) 'other_user_id': otherUserId,
    });
    return ChatMessageModel.fromJson(res['message'] as Map<String, dynamic>);
  }

  // ---- Public / Guest ----
  Future<List<String>> fetchCities() async {
    final res = await _get('/cities');
    final list = (res['cities'] as List?) ?? [];
    return list.map((e) => (e as Map)['name'].toString()).toList();
  }

  Future<PublicSettingsModel> fetchPublicSettings() async {
    final res = await _get('/settings/public');
    return PublicSettingsModel.fromJson(res);
  }

  Future<List<HostelModel>> fetchHostels({
    String? city,
    String? gender,
    bool? verified,
    int? maxPrice,
    String? roomType,
    String? q,
    String? sort,
    double? lat,
    double? lng,
  }) async {
    final params = <String, String>{'per_page': '50'};
    if (city != null && city != 'All') params['city'] = city;
    if (gender != null) params['gender'] = gender;
    if (verified == true) params['verified'] = '1';
    if (maxPrice != null) params['max_price'] = '$maxPrice';
    if (roomType != null && roomType != 'All rooms') params['room_type'] = roomType;
    if (q != null && q.trim().isNotEmpty) params['q'] = q.trim();
    if (sort != null) params['sort'] = sort;
    if (lat != null && lng != null) {
      params['lat'] = lat.toStringAsFixed(6);
      params['lng'] = lng.toStringAsFixed(6);
    }

    final res = await _get('/hostels', params);
    final rows = (res['data'] as List?) ?? [];
    return rows.whereType<Map<String, dynamic>>().map(HostelModel.fromJson).toList();
  }

  // ---- Seeker ----
  Future<HostelModel> fetchHostelDetail(int id) async {
    final res = await _get('/hostels/$id');
    return HostelModel.fromJson(res['hostel'] as Map<String, dynamic>);
  }

  Future<void> saveHostel(int id) => _post('/hostels/$id/save');
  Future<void> unsaveHostel(int id) => _delete('/hostels/$id/save');

  Future<List<HostelModel>> fetchSaved() async {
    final res = await _get('/me/saved');
    final rows = (res['data'] as List?) ?? [];
    return rows.whereType<Map<String, dynamic>>().map(HostelModel.fromJson).toList();
  }

  Future<Map<String, dynamic>> submitApplication(int hostelId, Map<String, dynamic> payload) async {
    final res = await _post('/hostels/$hostelId/applications', payload);
    return (res['application'] as Map<String, dynamic>?) ?? {};
  }

  Future<List<SeekerApplicationModel>> fetchMyApplications() async {
    final res = await _get('/me/applications');
    final rows = (res['data'] as List?) ?? [];
    return rows.whereType<Map<String, dynamic>>().map(SeekerApplicationModel.fromJson).toList();
  }

  Future<String> addReview(int hostelId, {required int rating, required String comment}) async {
    final res = await _post('/hostels/$hostelId/reviews', {
      'rating': rating,
      'comment': comment,
    });
    return (res['message'] as String?) ?? 'Review submitted.';
  }

  Future<String> reportHostel(int hostelId, String reason, String detail) async {
    final res = await _post('/hostels/$hostelId/reports', {'reason': reason, 'detail': detail});
    return (res['message'] as String?) ?? 'Report submitted.';
  }

  Future<void> trackHostelContact(int hostelId, {String channel = 'call'}) async {
    try {
      await _post('/hostels/$hostelId/contact', {'channel': channel, 'source': 'app'});
    } catch (_) {
      // Never block user from calling/messaging if tracking hiccups
    }
  }

  // ---- Owner ----
  Future<OwnerDashboardModel> fetchOwnerDashboard() async {
    final res = await _get('/owner/dashboard');
    return OwnerDashboardModel.fromJson(res['dashboard'] as Map<String, dynamic>);
  }

  Future<({UserModel user, String message})> requestOwnerAccountVerification({
    String docsNote = '',
    String? city,
    String? cnic,
    File? cnicFront,
    File? cnicBack,
  }) async {
    final req = http.MultipartRequest('POST', _uri('/owner/account-verification'));
    req.headers.addAll(_headers(json: false));
    if (docsNote.trim().isNotEmpty) req.fields['docs_note'] = docsNote.trim();
    if (city != null && city.isNotEmpty) req.fields['city'] = city;
    if (cnic != null && cnic.isNotEmpty) req.fields['cnic'] = cnic;
    if (cnicFront != null) {
      req.files.add(await http.MultipartFile.fromPath('cnic_front', cnicFront.path));
    }
    if (cnicBack != null) {
      req.files.add(await http.MultipartFile.fromPath('cnic_back', cnicBack.path));
    }
    try {
      final streamed = await req.send().timeout(const Duration(seconds: 40));
      final res = await http.Response.fromStream(streamed);
      final decoded = _decode(res);
      return (
        user: UserModel.fromJson(decoded['user'] as Map<String, dynamic>),
        message: (decoded['message'] as String?) ?? 'CNIC submitted for verification.',
      );
    } on SocketException {
      throw ApiException(0, 'Unable to reach Hostel Finder server. Check your internet connection.');
    }
  }

  Future<List<OwnerListingModel>> fetchOwnerHostels() async {
    final res = await _get('/owner/hostels');
    final rows = (res['data'] as List?) ?? [];
    return rows.whereType<Map<String, dynamic>>().map(OwnerListingModel.fromJson).toList();
  }

  Future<Map<String, dynamic>> createOwnerHostel(
    Map<String, dynamic> payload, {
    required File documentFile,
  }) async {
    final req = http.MultipartRequest('POST', _uri('/owner/hostels'));
    req.headers.addAll(_headers(json: false));
    req.fields['payload'] = jsonEncode(payload);
    req.files.add(await http.MultipartFile.fromPath('document', documentFile.path));
    try {
      final streamed = await req.send().timeout(const Duration(seconds: 45));
      final res = await http.Response.fromStream(streamed);
      return _decode(res);
    } on SocketException {
      throw ApiException(0, 'Unable to reach Hostel Finder server. Check your internet connection.');
    }
  }

  Future<Map<String, dynamic>> uploadHostelDocument(int hostelId, File file) async {
    final req = http.MultipartRequest('POST', _uri('/owner/hostels/$hostelId/document'));
    req.headers.addAll(_headers(json: false));
    req.files.add(await http.MultipartFile.fromPath('document', file.path));
    try {
      final streamed = await req.send().timeout(const Duration(seconds: 40));
      final res = await http.Response.fromStream(streamed);
      return _decode(res);
    } on SocketException {
      throw ApiException(0, 'Unable to reach Hostel Finder server. Check your internet connection.');
    }
  }

  Future<Map<String, dynamic>> updateOwnerHostel(int id, Map<String, dynamic> payload) =>
      _put('/owner/hostels/$id', payload);

  Future<String> deleteOwnerHostel(int id) async {
    final res = await _delete('/owner/hostels/$id');
    return (res['message'] as String?) ?? 'Listing deleted';
  }

  Future<String> pauseOwnerHostel(int id) async {
    final res = await _post('/owner/hostels/$id/pause');
    return (res['message'] as String?) ?? 'Listing paused';
  }

  Future<String> resumeOwnerHostel(int id) async {
    final res = await _post('/owner/hostels/$id/resume');
    return (res['message'] as String?) ?? 'Listing is live again';
  }

  Future<String> uploadHostelImage(int hostelId, File file, {bool isCover = true}) async {
    final req = http.MultipartRequest('POST', _uri('/owner/hostels/$hostelId/images'));
    req.headers.addAll(_headers(json: false));
    req.fields['is_cover'] = isCover ? '1' : '0';
    req.files.add(await http.MultipartFile.fromPath('image', file.path));
    final streamed = await req.send().timeout(const Duration(seconds: 30));
    final res = await http.Response.fromStream(streamed);
    final decoded = _decode(res);
    return (decoded['url'] as String?) ?? '';
  }

  Future<({int commissionFee, List<OwnerApplicationModel> apps})> fetchOwnerApplications() async {
    final res = await _get('/owner/applications');
    final rows = (res['data'] as List?) ?? [];
    return (
      commissionFee: (res['commission_fee'] as num?)?.toInt() ?? 3000,
      apps: rows.whereType<Map<String, dynamic>>().map(OwnerApplicationModel.fromJson).toList(),
    );
  }

  Future<String> acceptApplication(int appId) async {
    final res = await _post('/owner/applications/$appId/accept');
    return (res['message'] as String?) ?? 'Placement confirmed';
  }

  Future<String> rejectApplication(int appId) async {
    final res = await _post('/owner/applications/$appId/reject');
    return (res['message'] as String?) ?? 'Application rejected';
  }

  Future<String> requestVerification(int hostelId) async {
    final res = await _post('/owner/hostels/$hostelId/verification-request', {});
    return (res['message'] as String?) ?? 'Request received — our team will contact you';
  }

  Future<String> requestPromotion(int hostelId, String plan) async {
    final res = await _post('/owner/hostels/$hostelId/promote', {'plan': plan});
    return (res['message'] as String?) ?? 'Request received — our team will contact you';
  }
}

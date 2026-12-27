class RoomConfigModel {
  final String accommodationType; // 'single' | 'shared'
  final int totalRooms;
  final int availableRooms;
  final int occupiedRooms;
  final int totalBeds;
  final int availableBeds;
  final int occupiedBeds;
  final int? bedsPerRoom;
  final int monthlyRent;
  final List<String> facilities;

  const RoomConfigModel({
    required this.accommodationType,
    this.totalRooms = 0,
    this.availableRooms = 0,
    this.occupiedRooms = 0,
    this.totalBeds = 0,
    this.availableBeds = 0,
    this.occupiedBeds = 0,
    this.bedsPerRoom,
    required this.monthlyRent,
    this.facilities = const [],
  });

  bool get isSingle => accommodationType == 'single';
  bool get isDouble => accommodationType == 'double';
  bool get isShared => accommodationType == 'shared';
  bool get isDorm => accommodationType == 'dorm';

  factory RoomConfigModel.fromJson(Map<String, dynamic> j) => RoomConfigModel(
        accommodationType: (j['accommodation_type'] as String?) ?? 'shared',
        totalRooms: (j['total_rooms'] as num?)?.toInt() ?? 0,
        availableRooms: (j['available_rooms'] as num?)?.toInt() ?? 0,
        occupiedRooms: (j['occupied_rooms'] as num?)?.toInt() ?? 0,
        totalBeds: (j['total_beds'] as num?)?.toInt() ?? 0,
        availableBeds: (j['available_beds'] as num?)?.toInt() ?? 0,
        occupiedBeds: (j['occupied_beds'] as num?)?.toInt() ?? 0,
        bedsPerRoom: (j['beds_per_room'] as num?)?.toInt(),
        monthlyRent: (j['monthly_rent'] as num?)?.toInt() ?? 0,
        facilities: (j['facilities'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      );

  Map<String, dynamic> toPayload() => {
        'accommodation_type': accommodationType,
        'total_rooms': totalRooms,
        'available_rooms': availableRooms,
        'total_beds': totalBeds,
        'available_beds': availableBeds,
        'beds_per_room': ?bedsPerRoom,
        'monthly_rent': monthlyRent,
        'facilities': facilities,
      };
}

class UserModel {
  final int id;
  final String role; // 'seeker' | 'owner'
  final String name;
  final String email;
  final String phone;
  final String cnicMasked;
  final bool hasCnicFront;
  final bool hasCnicBack;
  final String cnicUploadedAt;
  final String? seekerType; // 'student' | 'working' | 'other'
  final String? seekerTypeLabel;
  final String university;
  final String course;
  final String organization;
  final String designation;
  final String stayReason;
  final String detail;
  final String city;
  final String primaryHostel;
  final bool notificationsOn;
  final bool emailVerified;
  final bool isVerified;
  final String ownerVerificationStatus; // not_verified | pending | verified | rejected
  final String ownerVerificationNote;

  const UserModel({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    required this.phone,
    this.cnicMasked = '',
    this.hasCnicFront = false,
    this.hasCnicBack = false,
    this.cnicUploadedAt = '',
    this.seekerType,
    this.seekerTypeLabel,
    this.university = '',
    this.course = '',
    this.organization = '',
    this.designation = '',
    this.stayReason = '',
    this.detail = '',
    this.city = '',
    this.primaryHostel = '',
    this.notificationsOn = true,
    this.emailVerified = false,
    this.isVerified = false,
    this.ownerVerificationStatus = 'not_verified',
    this.ownerVerificationNote = '',
  });

  bool get isOwnerVerified => ownerVerificationStatus == 'verified' || isVerified;

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  String get avatarLetter {
    final cleaned = name.replaceFirst(RegExp(r'^(Ch\.|Mrs\.|Mr\.|Haji|Malik|Rana|Syed)\s+'), '');
    return cleaned.isNotEmpty ? cleaned[0].toUpperCase() : 'H';
  }

  factory UserModel.fromJson(Map<String, dynamic> j) {
    final verified = j['is_verified'] == true;
    final status = (j['owner_verification_status'] as String?) ??
        (verified ? 'verified' : 'not_verified');
    return UserModel(
      id: (j['id'] as num?)?.toInt() ?? 0,
      role: (j['role'] as String?) ?? 'seeker',
      name: (j['name'] as String?) ?? '',
      email: (j['email'] as String?) ?? '',
      phone: (j['phone'] as String?) ?? '',
      cnicMasked: (j['cnic_masked'] as String?) ?? '',
      hasCnicFront: j['has_cnic_front'] == true,
      hasCnicBack: j['has_cnic_back'] == true,
      cnicUploadedAt: (j['cnic_uploaded_at'] as String?) ?? '',
      seekerType: j['seeker_type'] as String?,
      seekerTypeLabel: j['seeker_type_label'] as String?,
      university: (j['university'] as String?) ?? '',
      course: (j['course'] as String?) ?? '',
      organization: (j['organization'] as String?) ?? '',
      designation: (j['designation'] as String?) ?? '',
      stayReason: (j['stay_reason'] as String?) ?? '',
      detail: (j['detail'] as String?) ?? '',
      city: (j['city'] as String?) ?? '',
      primaryHostel: (j['primary_hostel'] as String?) ?? '',
      notificationsOn: j['notifications_on'] != false,
      emailVerified: j['email_verified'] == true,
      isVerified: verified || status == 'verified',
      ownerVerificationStatus: status,
      ownerVerificationNote: (j['owner_verification_note'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role,
        'name': name,
        'email': email,
        'phone': phone,
        'cnic_masked': cnicMasked,
        'has_cnic_front': hasCnicFront,
        'has_cnic_back': hasCnicBack,
        'cnic_uploaded_at': cnicUploadedAt,
        'seeker_type': seekerType,
        'seeker_type_label': seekerTypeLabel,
        'university': university,
        'course': course,
        'organization': organization,
        'designation': designation,
        'stay_reason': stayReason,
        'detail': detail,
        'city': city,
        'primary_hostel': primaryHostel,
        'notifications_on': notificationsOn,
        'email_verified': emailVerified,
        'is_verified': isVerified,
        'owner_verification_status': ownerVerificationStatus,
        'owner_verification_note': ownerVerificationNote,
      };
}

class ReviewModel {
  final int id;
  final String name;
  final String meta;
  final int rating;
  final String text;
  final String date;

  const ReviewModel({
    required this.id,
    required this.name,
    required this.meta,
    required this.rating,
    required this.text,
    this.date = '',
  });

  factory ReviewModel.fromJson(Map<String, dynamic> j) => ReviewModel(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: (j['name'] as String?) ?? '',
        meta: (j['meta'] as String?) ?? 'Resident',
        rating: (j['rating'] as num?)?.toInt() ?? 5,
        text: (j['text'] as String?) ?? '',
        date: (j['date'] as String?) ?? '',
      );
}

class HostelModel {
  final int id;
  final String name;
  final String area;
  final String address;
  final String city;
  final double? latitude;
  final double? longitude;
  final String distance;
  final double? distanceKm;
  final int pricePerMonth;
  final String roomType; // 'Single' | 'Double' | 'Shared' | 'Dormitory'
  final List<String> roomTypes; // ['single', 'double', 'shared', 'dorm']
  final RoomConfigModel? singleRoom;
  final RoomConfigModel? doubleRoom;
  final RoomConfigModel? sharedRoom;
  final RoomConfigModel? dormRoom;
  final String type; // 'Boys Hostel' | 'Girls Hostel'
  final int totalBeds;
  final int availableBeds;
  final bool isVerified;
  final bool isPromoted;
  final double rating;
  final int reviewsCount;
  final List<String> facilities;
  final List<String> photos;
  final String description;
  final int ownerId;
  final String ownerName;
  final String ownerPhone;
  final bool isSaved;
  final bool canReview;
  final List<ReviewModel> reviews;

  const HostelModel({
    required this.id,
    required this.name,
    required this.area,
    this.address = '',
    required this.city,
    this.latitude,
    this.longitude,
    this.distance = '1.2 km from city centre',
    this.distanceKm,
    required this.pricePerMonth,
    required this.roomType,
    this.roomTypes = const [],
    this.singleRoom,
    this.doubleRoom,
    this.sharedRoom,
    this.dormRoom,
    required this.type,
    this.totalBeds = 20,
    required this.availableBeds,
    required this.isVerified,
    this.isPromoted = false,
    required this.rating,
    required this.reviewsCount,
    required this.facilities,
    required this.photos,
    this.description = '',
    this.ownerId = 0,
    this.ownerName = '',
    this.ownerPhone = '',
    this.isSaved = false,
    this.canReview = false,
    this.reviews = const [],
  });

  String get coverPhoto => photos.isNotEmpty ? photos.first : 'assets/images/hostel_01.jpg';

  factory HostelModel.fromJson(Map<String, dynamic> j) {
    final owner = j['owner'] is Map<String, dynamic> ? j['owner'] as Map<String, dynamic> : null;
    final rawPhotos = (j['photos'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final rawFacs = (j['facilities'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final rawReviews = (j['reviews'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(ReviewModel.fromJson)
            .toList() ??
        [];
    final rawRoomTypes = (j['room_types'] as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
    final singleRoom = j['single_room'] is Map<String, dynamic>
        ? RoomConfigModel.fromJson(j['single_room'] as Map<String, dynamic>)
        : null;
    final doubleRoom = j['double_room'] is Map<String, dynamic>
        ? RoomConfigModel.fromJson(j['double_room'] as Map<String, dynamic>)
        : null;
    final sharedRoom = j['shared_room'] is Map<String, dynamic>
        ? RoomConfigModel.fromJson(j['shared_room'] as Map<String, dynamic>)
        : null;
    final dormRoom = j['dorm_room'] is Map<String, dynamic>
        ? RoomConfigModel.fromJson(j['dorm_room'] as Map<String, dynamic>)
        : null;

    return HostelModel(
      id: (j['id'] as num).toInt(),
      name: (j['name'] as String?) ?? '',
      area: (j['area'] as String?) ?? '',
      address: (j['address'] as String?) ?? '',
      city: (j['city'] as String?) ?? '',
      latitude: (j['latitude'] as num?)?.toDouble(),
      longitude: (j['longitude'] as num?)?.toDouble(),
      distance: (j['distance'] as String?) ?? '1.2 km from city centre',
      distanceKm: (j['distance_km'] as num?)?.toDouble(),
      pricePerMonth: (j['price_per_month'] as num?)?.toInt() ?? 0,
      roomType: (j['room_type'] as String?) ?? 'Shared',
      roomTypes: rawRoomTypes,
      singleRoom: singleRoom,
      doubleRoom: doubleRoom,
      sharedRoom: sharedRoom,
      dormRoom: dormRoom,
      type: (j['type'] as String?) ?? 'Boys Hostel',
      totalBeds: (j['total_beds'] as num?)?.toInt() ?? 20,
      availableBeds: (j['available_beds'] as num?)?.toInt() ?? 0,
      isVerified: j['is_verified'] == true,
      isPromoted: j['is_promoted'] == true,
      rating: (j['rating'] as num?)?.toDouble() ?? 4.5,
      reviewsCount: (j['reviews_count'] as num?)?.toInt() ?? rawReviews.length,
      facilities: rawFacs,
      photos: rawPhotos.isNotEmpty ? rawPhotos : ['assets/images/hostel_01.jpg'],
      description: (j['description'] as String?) ?? '',
      ownerId: owner != null ? ((owner['id'] as num?)?.toInt() ?? 0) : 0,
      ownerName: owner != null ? (owner['name'] as String? ?? '') : '',
      ownerPhone: owner != null ? (owner['phone'] as String? ?? '') : '',
      isSaved: j['is_saved'] == true,
      canReview: j['can_review'] == true,
      reviews: rawReviews,
    );
  }
}

class SeekerApplicationModel {
  final int id;
  final String reference;
  final int hostelId;
  final String hostelName;
  final String area;
  final String city;
  final int pricePerMonth;
  final String roomType;
  final String coverPhoto;
  final String seekerTypeLabel;
  final String detail;
  final String extra;
  final String moveInMonth;
  final String status;

  const SeekerApplicationModel({
    required this.id,
    required this.reference,
    required this.hostelId,
    required this.hostelName,
    required this.area,
    required this.city,
    required this.pricePerMonth,
    required this.roomType,
    required this.coverPhoto,
    required this.seekerTypeLabel,
    required this.detail,
    required this.extra,
    required this.moveInMonth,
    required this.status,
  });

  factory SeekerApplicationModel.fromJson(Map<String, dynamic> j) => SeekerApplicationModel(
        id: (j['id'] as num?)?.toInt() ?? 0,
        reference: (j['reference'] as String?) ?? '',
        hostelId: (j['hostel_id'] as num?)?.toInt() ?? 0,
        hostelName: (j['hostel_name'] as String?) ?? '',
        area: (j['area'] as String?) ?? '',
        city: (j['city'] as String?) ?? '',
        pricePerMonth: (j['price_per_month'] as num?)?.toInt() ?? 0,
        roomType: (j['room_type'] as String?) ?? 'Shared',
        coverPhoto: (j['cover_photo'] as String?) ?? 'assets/images/hostel_01.jpg',
        seekerTypeLabel: (j['seeker_type_label'] as String?) ?? 'Student',
        detail: (j['detail'] as String?) ?? '',
        extra: (j['extra'] as String?) ?? '',
        moveInMonth: (j['move_in_month'] as String?) ?? '',
        status: (j['status'] as String?) ?? 'pending',
      );
}

class OwnerListingModel {
  final int id;
  final String name;
  final String city;
  final String area;
  final String address;
  final double? latitude;
  final double? longitude;
  final int pricePerMonth;
  final String roomType;
  final List<String> roomTypes;
  final RoomConfigModel? singleRoom;
  final RoomConfigModel? doubleRoom;
  final RoomConfigModel? sharedRoom;
  final RoomConfigModel? dormRoom;
  final String type;
  final int totalBeds;
  final int availableBeds;
  final int bedsFilled;
  final String status; // pending | approved | paused | rejected
  final String? rejectionReason;
  final bool isVerified;
  final String verificationStatus; // none | pending | approved | rejected
  final bool hasDocument;
  final String documentStatus; // none | pending | approved | rejected
  final String documentNote;
  final String documentMime;
  final String documentUploadedAt;
  final String promotionStatus; // none | active | paused | expired
  final String promotionPlan;
  final int viewsCount;
  final int callClicks;
  final int contactClicks;
  final String description;
  final List<String> facilities;
  final String coverPhoto;

  const OwnerListingModel({
    required this.id,
    required this.name,
    required this.city,
    required this.area,
    this.address = '',
    this.latitude,
    this.longitude,
    required this.pricePerMonth,
    required this.roomType,
    this.roomTypes = const [],
    this.singleRoom,
    this.doubleRoom,
    this.sharedRoom,
    this.dormRoom,
    required this.type,
    required this.totalBeds,
    required this.availableBeds,
    required this.bedsFilled,
    required this.status,
    this.rejectionReason,
    required this.isVerified,
    this.verificationStatus = 'none',
    this.hasDocument = false,
    this.documentStatus = 'none',
    this.documentNote = '',
    this.documentMime = '',
    this.documentUploadedAt = '',
    this.promotionStatus = 'none',
    this.promotionPlan = '',
    required this.viewsCount,
    this.callClicks = 0,
    this.contactClicks = 0,
    required this.description,
    required this.facilities,
    required this.coverPhoto,
  });

  String get displayStatus {
    switch (status) {
      case 'approved':
        return 'Approved';
      case 'pending':
        return 'Pending approval';
      case 'paused':
        return 'Paused';
      case 'rejected':
        return 'Rejected';
      default:
        return status;
    }
  }

  factory OwnerListingModel.fromJson(Map<String, dynamic> j) => OwnerListingModel(
        id: (j['id'] as num).toInt(),
        name: (j['name'] as String?) ?? '',
        city: (j['city'] as String?) ?? '',
        area: (j['area'] as String?) ?? '',
        address: (j['address'] as String?) ?? '',
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        pricePerMonth: (j['price_per_month'] as num?)?.toInt() ?? 0,
        roomType: (j['room_type'] as String?) ?? 'Shared',
        roomTypes: (j['room_types'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        singleRoom: j['single_room'] is Map<String, dynamic>
            ? RoomConfigModel.fromJson(j['single_room'] as Map<String, dynamic>)
            : null,
        doubleRoom: j['double_room'] is Map<String, dynamic>
            ? RoomConfigModel.fromJson(j['double_room'] as Map<String, dynamic>)
            : null,
        sharedRoom: j['shared_room'] is Map<String, dynamic>
            ? RoomConfigModel.fromJson(j['shared_room'] as Map<String, dynamic>)
            : null,
        dormRoom: j['dorm_room'] is Map<String, dynamic>
            ? RoomConfigModel.fromJson(j['dorm_room'] as Map<String, dynamic>)
            : null,
        type: (j['type'] as String?) ?? 'Boys Hostel',
        totalBeds: (j['total_beds'] as num?)?.toInt() ?? 0,
        availableBeds: (j['available_beds'] as num?)?.toInt() ?? 0,
        bedsFilled: (j['beds_filled'] as num?)?.toInt() ?? 0,
        status: (j['status'] as String?) ?? 'pending',
        rejectionReason: j['rejection_reason'] as String?,
        isVerified: j['is_verified'] == true,
        verificationStatus: (j['verification_status'] as String?) ?? (j['is_verified'] == true ? 'approved' : 'none'),
        hasDocument: j['has_document'] == true,
        documentStatus: (j['document_status'] as String?) ?? 'none',
        documentNote: (j['document_note'] as String?) ?? '',
        documentMime: (j['document_mime'] as String?) ?? '',
        documentUploadedAt: (j['document_uploaded_at'] as String?) ?? '',
        promotionStatus: (j['promotion_status'] as String?) ?? 'none',
        promotionPlan: (j['promotion_plan'] as String?) ?? '',
        viewsCount: (j['views_count'] as num?)?.toInt() ?? 0,
        callClicks: (j['call_clicks'] as num?)?.toInt() ?? 0,
        contactClicks: (j['contact_clicks'] as num?)?.toInt() ?? 0,
        description: (j['description'] as String?) ?? '',
        facilities: (j['facilities'] as List?)?.map((e) => e.toString()).toList() ?? [],
        coverPhoto: (j['cover_photo'] as String?) ?? 'assets/images/hostel_01.jpg',
      );
}

class OwnerApplicationModel {
  final int id;
  final String reference;
  final int seekerId;
  final String name;
  final String phone;
  final String seekerTypeLabel;
  final String detailLabel;
  final String detail;
  final String extraLabel;
  final String extra;
  final int hostelId;
  final String hostelName;
  final String roomType;
  final String moveInMonth;
  final String applied;
  final String status; // pending | accepted | placed | rejected

  const OwnerApplicationModel({
    required this.id,
    required this.reference,
    this.seekerId = 0,
    required this.name,
    required this.phone,
    required this.seekerTypeLabel,
    required this.detailLabel,
    required this.detail,
    required this.extraLabel,
    required this.extra,
    required this.hostelId,
    required this.hostelName,
    required this.roomType,
    required this.moveInMonth,
    required this.applied,
    required this.status,
  });

  String get displayStatus {
    switch (status) {
      case 'accepted':
      case 'placed':
        return 'Accepted';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Pending';
    }
  }

  factory OwnerApplicationModel.fromJson(Map<String, dynamic> j) => OwnerApplicationModel(
        id: (j['id'] as num).toInt(),
        reference: (j['reference'] as String?) ?? '',
        seekerId: (j['seeker_id'] as num?)?.toInt() ?? 0,
        name: (j['name'] as String?) ?? '',
        phone: (j['phone'] as String?) ?? '',
        seekerTypeLabel: (j['seeker_type_label'] as String?) ?? 'Student',
        detailLabel: (j['detail_label'] as String?) ?? 'University / college',
        detail: (j['detail'] as String?) ?? '',
        extraLabel: (j['extra_label'] as String?) ?? '',
        extra: (j['extra'] as String?) ?? '',
        hostelId: (j['hostel_id'] as num?)?.toInt() ?? 0,
        hostelName: (j['hostel_name'] as String?) ?? '',
        roomType: (j['room_type'] as String?) ?? 'Shared room',
        moveInMonth: (j['move_in_month'] as String?) ?? '',
        applied: (j['applied'] as String?) ?? '',
        status: (j['status'] as String?) ?? 'pending',
      );
}

class OwnerDashboardModel {
  final int views;
  final int callClicks;
  final int contactClicks;
  final int pendingApps;
  final int acceptedApps;
  final int totalApps;
  final int totalListings;
  final int pendingListings;
  final int totalRooms;
  final int totalSingleRooms;
  final int availableSingleRooms;
  final int occupiedSingleRooms;
  final int totalSharedRooms;
  final int totalSharedBeds;
  final int availableSharedBeds;
  final int occupiedSharedBeds;
  final int availableRooms;
  final int availableBeds;
  final int bedsTotal;
  final int bedsFilled;
  final int occupancyPercent;
  final int commissionDue;
  final int commissionFee;
  final bool hasVerifiedHostel;
  final String ownerVerificationStatus;
  final String ownerVerificationNote;
  final bool emailVerified;
  final double avgRating;
  final int reviewsCount;
  final String primaryHostelName;
  final String primaryHostelArea;

  const OwnerDashboardModel({
    this.views = 0,
    this.callClicks = 0,
    this.contactClicks = 0,
    this.pendingApps = 0,
    this.acceptedApps = 0,
    this.totalApps = 0,
    this.totalListings = 0,
    this.pendingListings = 0,
    this.totalRooms = 0,
    this.totalSingleRooms = 0,
    this.availableSingleRooms = 0,
    this.occupiedSingleRooms = 0,
    this.totalSharedRooms = 0,
    this.totalSharedBeds = 0,
    this.availableSharedBeds = 0,
    this.occupiedSharedBeds = 0,
    this.availableRooms = 0,
    this.availableBeds = 0,
    this.bedsTotal = 0,
    this.bedsFilled = 0,
    this.occupancyPercent = 0,
    this.commissionDue = 0,
    this.commissionFee = 0,
    this.hasVerifiedHostel = false,
    this.ownerVerificationStatus = 'not_verified',
    this.ownerVerificationNote = '',
    this.emailVerified = false,
    this.avgRating = 0,
    this.reviewsCount = 0,
    this.primaryHostelName = '',
    this.primaryHostelArea = '',
  });

  factory OwnerDashboardModel.fromJson(Map<String, dynamic> j) => OwnerDashboardModel(
        views: (j['views'] as num?)?.toInt() ?? 0,
        callClicks: (j['call_clicks'] as num?)?.toInt() ?? 0,
        contactClicks: (j['contact_clicks'] as num?)?.toInt() ?? 0,
        pendingApps: (j['pending_apps'] as num?)?.toInt() ?? 0,
        acceptedApps: (j['accepted_apps'] as num?)?.toInt() ?? 0,
        totalApps: (j['total_apps'] as num?)?.toInt() ?? 0,
        totalListings: (j['total_listings'] as num?)?.toInt() ?? 0,
        pendingListings: (j['pending_listings'] as num?)?.toInt() ?? 0,
        totalRooms: (j['total_rooms'] as num?)?.toInt() ?? 0,
        totalSingleRooms: (j['total_single_rooms'] as num?)?.toInt() ?? 0,
        availableSingleRooms: (j['available_single_rooms'] as num?)?.toInt() ?? 0,
        occupiedSingleRooms: (j['occupied_single_rooms'] as num?)?.toInt() ?? 0,
        totalSharedRooms: (j['total_shared_rooms'] as num?)?.toInt() ?? 0,
        totalSharedBeds: (j['total_shared_beds'] as num?)?.toInt() ?? 0,
        availableSharedBeds: (j['available_shared_beds'] as num?)?.toInt() ?? 0,
        occupiedSharedBeds: (j['occupied_shared_beds'] as num?)?.toInt() ?? 0,
        availableRooms: (j['available_rooms'] as num?)?.toInt() ?? 0,
        availableBeds: (j['available_beds'] as num?)?.toInt() ?? 0,
        bedsTotal: (j['beds_total'] as num?)?.toInt() ?? 0,
        bedsFilled: (j['beds_filled'] as num?)?.toInt() ?? 0,
        occupancyPercent: (j['occupancy_percent'] as num?)?.toInt() ?? 0,
        commissionDue: (j['commission_due'] as num?)?.toInt() ?? 0,
        commissionFee: (j['commission_fee'] as num?)?.toInt() ?? 0,
        hasVerifiedHostel: j['has_verified_hostel'] == true,
        ownerVerificationStatus: (j['owner_verification_status'] as String?) ?? 'not_verified',
        ownerVerificationNote: (j['owner_verification_note'] as String?) ?? '',
        emailVerified: j['email_verified'] == true,
        avgRating: (j['avg_rating'] as num?)?.toDouble() ?? 0,
        reviewsCount: (j['reviews_count'] as num?)?.toInt() ?? 0,
        primaryHostelName: (j['primary_hostel_name'] as String?) ?? '',
        primaryHostelArea: (j['primary_hostel_area'] as String?) ?? '',
      );
}

class NotificationModel {
  final int id;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final String createdAt;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> j) => NotificationModel(
        id: (j['id'] as num?)?.toInt() ?? 0,
        type: (j['type'] as String?) ?? '',
        title: (j['title'] as String?) ?? '',
        body: (j['body'] as String?) ?? '',
        isRead: j['is_read'] == true,
        createdAt: (j['created_at'] as String?) ?? '',
      );
}

class MessageThreadModel {
  final int hostelId;
  final String hostelName;
  final String hostelArea;
  final String hostelCity;
  final String coverPhoto;
  final int otherUserId;
  final String otherName;
  final String otherPhone;
  final String otherRole;
  final String lastMessage;
  final bool lastFromMe;
  final String lastAt;
  final int unreadCount;

  const MessageThreadModel({
    required this.hostelId,
    required this.hostelName,
    required this.hostelArea,
    required this.hostelCity,
    required this.coverPhoto,
    required this.otherUserId,
    required this.otherName,
    required this.otherPhone,
    required this.otherRole,
    required this.lastMessage,
    required this.lastFromMe,
    required this.lastAt,
    required this.unreadCount,
  });

  factory MessageThreadModel.fromJson(Map<String, dynamic> j) => MessageThreadModel(
        hostelId: (j['hostel_id'] as num?)?.toInt() ?? 0,
        hostelName: (j['hostel_name'] as String?) ?? '',
        hostelArea: (j['hostel_area'] as String?) ?? '',
        hostelCity: (j['hostel_city'] as String?) ?? '',
        coverPhoto: (j['cover_photo'] as String?) ?? 'assets/images/hostel_01.jpg',
        otherUserId: (j['other_user_id'] as num?)?.toInt() ?? 0,
        otherName: (j['other_name'] as String?) ?? '',
        otherPhone: (j['other_phone'] as String?) ?? '',
        otherRole: (j['other_role'] as String?) ?? '',
        lastMessage: (j['last_message'] as String?) ?? '',
        lastFromMe: j['last_from_me'] == true,
        lastAt: (j['last_at'] as String?) ?? '',
        unreadCount: (j['unread_count'] as num?)?.toInt() ?? 0,
      );
}

class ChatMessageModel {
  final int id;
  final int senderId;
  final String senderName;
  final bool fromMe;
  final String body;
  final bool isRead;
  final String createdAt;

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.fromMe,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> j) => ChatMessageModel(
        id: (j['id'] as num?)?.toInt() ?? 0,
        senderId: (j['sender_id'] as num?)?.toInt() ?? 0,
        senderName: (j['sender_name'] as String?) ?? '',
        fromMe: j['from_me'] == true,
        body: (j['body'] as String?) ?? '',
        isRead: j['is_read'] == true,
        createdAt: (j['created_at'] as String?) ?? '',
      );
}

class PublicSettingsModel {
  final bool maintenanceMode;
  final String bannerMessage;
  final int commissionFee;
  final int verificationPrice;
  final int promotionPrice;
  final int promotionDays;
  final int promotionPrice30d;
  final int promotionDays30d;

  const PublicSettingsModel({
    this.maintenanceMode = false,
    this.bannerMessage = '',
    this.commissionFee = 3000,
    this.verificationPrice = 2500,
    this.promotionPrice = 1500,
    this.promotionDays = 7,
    this.promotionPrice30d = 4500,
    this.promotionDays30d = 30,
  });

  factory PublicSettingsModel.fromJson(Map<String, dynamic> j) => PublicSettingsModel(
        maintenanceMode: j['maintenance_mode'] == true,
        bannerMessage: (j['banner_message'] as String?) ?? '',
        commissionFee: (j['commission_fee'] as num?)?.toInt() ?? 3000,
        verificationPrice: (j['verification_price'] as num?)?.toInt() ?? 2500,
        promotionPrice: (j['promotion_price'] as num?)?.toInt() ?? 1500,
        promotionDays: (j['promotion_days'] as num?)?.toInt() ?? 7,
        promotionPrice30d: (j['promotion_price_30d'] as num?)?.toInt() ?? 4500,
        promotionDays30d: (j['promotion_days_30d'] as num?)?.toInt() ?? 30,
      );
}

import 'dart:convert';

/// School returned by POST /api/auth/discover-schools.
class SchoolDiscoveryItem {
  const SchoolDiscoveryItem({
    required this.schoolId,
    required this.schoolCode,
    required this.schoolName,
    required this.userType,
  });

  final String schoolId;
  final String schoolCode;
  final String schoolName;
  final String userType;

  factory SchoolDiscoveryItem.fromJson(Map<String, dynamic> json) {
    return SchoolDiscoveryItem(
      schoolId: (json['schoolId'] ?? '').toString(),
      schoolCode: (json['schoolCode'] ?? '').toString(),
      schoolName: (json['schoolName'] ?? '').toString(),
      userType: (json['userType'] ?? '').toString(),
    );
  }
}

/// Authenticated user profile returned by /api/auth/login, /api/auth/refresh, and /api/auth/me.
class UserProfile {
  const UserProfile({
    required this.userId,
    required this.schoolId,
    required this.schoolCode,
    required this.email,
    required this.fullName,
    required this.userType,
    required this.roles,
    required this.scopes,
    this.studentId,
    this.parentId,
    this.staffId,
  });

  final String userId;
  final String schoolId;
  final String schoolCode;
  final String email;
  final String fullName;
  final String userType;
  final List<String> roles;
  final List<String> scopes;
  final String? studentId;
  final String? parentId;
  final String? staffId;

  bool get isParent => userType.toLowerCase() == 'parent';
  bool get isStudent => userType.toLowerCase() == 'student';
  bool get isStaff => userType.toLowerCase() == 'staff';
  bool get isSchoolAdmin => userType.toLowerCase() == 'schooladmin';
  bool get isEndUser => isParent || isStudent;
  bool get isTeacherOrStaff => isStaff || isSchoolAdmin;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: (json['userId'] ?? '').toString(),
      schoolId: (json['schoolId'] ?? '').toString(),
      schoolCode: (json['schoolCode'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      userType: (json['userType'] ?? '').toString(),
      roles: _toStringList(json['roles']),
      scopes: _toStringList(json['scopes']),
      studentId: json['studentId']?.toString(),
      parentId: json['parentId']?.toString(),
      staffId: json['staffId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'schoolId': schoolId,
    'schoolCode': schoolCode,
    'email': email,
    'fullName': fullName,
    'userType': userType,
    'roles': roles,
    'scopes': scopes,
    if (studentId != null) 'studentId': studentId,
    if (parentId != null) 'parentId': parentId,
    if (staffId != null) 'staffId': staffId,
  };

  static List<String> _toStringList(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList(growable: false);
    }
    return const [];
  }
}

/// Token + profile payload returned by POST /api/auth/login and POST /api/auth/refresh.
class AuthResponse {
  const AuthResponse({
    required this.accessToken,
    required this.expiresAt,
    required this.refreshToken,
    required this.refreshTokenExpiresAt,
    required this.user,
  });

  final String accessToken;
  final DateTime expiresAt;
  final String refreshToken;
  final DateTime refreshTokenExpiresAt;
  final UserProfile user;

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      accessToken: (json['accessToken'] ?? '').toString(),
      expiresAt: DateTime.parse(json['expiresAt'].toString()),
      refreshToken: (json['refreshToken'] ?? '').toString(),
      refreshTokenExpiresAt: DateTime.parse(
        json['refreshTokenExpiresAt'].toString(),
      ),
      user: UserProfile.fromJson(
        Map<String, dynamic>.from(json['user'] as Map),
      ),
    );
  }
}

/// Represents the verified HTTP 200 OK response after authentication.
class AuthVerificationResult {
  const AuthVerificationResult({
    required this.statusCode,
    required this.statusMessage,
    required this.endpoint,
    required this.verifiedAt,
    required this.profile,
    required this.rawJson,
  });

  final int statusCode;
  final String statusMessage;
  final String endpoint;
  final DateTime verifiedAt;
  final UserProfile profile;
  final String rawJson;

  String get prettyJson {
    try {
      final decoded = jsonDecode(rawJson);
      return const JsonEncoder.withIndent('  ').convert(decoded);
    } catch (_) {
      return rawJson;
    }
  }
}

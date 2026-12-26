import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/attendance_models.dart';
import '../models/auth_models.dart';
import '../models/portal_models.dart';

/// Exception thrown when CampusGenAI GateKeeper returns a non-2xx response or fails to connect.
class GatekeeperApiException implements Exception {
  const GatekeeperApiException({
    required this.message,
    this.statusCode,
    this.lockedUntil,
  });

  final String message;
  final int? statusCode;
  final DateTime? lockedUntil;

  @override
  String toString() => message;
}

/// HTTP client for CampusGenAI.GateKeeper authentication and parent/student portals.
class GatekeeperApiClient {
  GatekeeperApiClient({
    required String baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 15),
  }) : _baseUrl = _normalizeBaseUrl(baseUrl),
       _http = httpClient ?? http.Client();

  String _baseUrl;
  final http.Client _http;
  final Duration timeout;

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String newBaseUrl) {
    _baseUrl = _normalizeBaseUrl(newBaseUrl);
  }

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final uri = Uri.parse('$_baseUrl$path');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: queryParameters);
  }

  Future<List<SchoolDiscoveryItem>> discoverSchools(String email) async {
    final response = await _send(
      () => _http.post(
        _uri('/api/auth/discover-schools'),
        headers: _jsonHeaders(),
        body: jsonEncode({'email': email.trim()}),
      ),
    );
    final list = _decodeJsonList(response.body);
    return list
        .map((e) => SchoolDiscoveryItem.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  Future<AuthResponse> login({
    required String schoolCode,
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _http.post(
        _uri('/api/auth/login'),
        headers: _jsonHeaders(),
        body: jsonEncode({
          'schoolCode': schoolCode.trim(),
          'email': email.trim(),
          'password': password,
        }),
      ),
    );
    final json = _decodeJsonMap(response.body);
    return AuthResponse.fromJson(json);
  }

  Future<AuthResponse> refresh({
    required String schoolCode,
    required String refreshToken,
  }) async {
    final response = await _send(
      () => _http.post(
        _uri('/api/auth/refresh'),
        headers: _jsonHeaders(),
        body: jsonEncode({
          'schoolCode': schoolCode.trim(),
          'refreshToken': refreshToken,
        }),
      ),
    );
    final json = _decodeJsonMap(response.body);
    return AuthResponse.fromJson(json);
  }

  Future<AuthVerificationResult> verifyMe(String accessToken) async {
    final response = await _send(
      () => _http.get(
        _uri('/api/auth/me'),
        headers: _jsonHeaders(accessToken: accessToken),
      ),
    );
    final profile = UserProfile.fromJson(_decodeJsonMap(response.body));
    return AuthVerificationResult(
      statusCode: response.statusCode,
      statusMessage: 'OK',
      endpoint: 'GET /api/auth/me',
      verifiedAt: DateTime.now(),
      profile: profile,
      rawJson: response.body,
    );
  }

  Future<void> logout({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _send(
      () => _http.post(
        _uri('/api/auth/logout'),
        headers: _jsonHeaders(accessToken: accessToken),
        body: jsonEncode({'refreshToken': refreshToken}),
      ),
    );
  }

  Future<List<ParentChild>> getParentChildren(String accessToken) async {
    final response = await _send(
      () => _http.get(
        _uri('/api/portal/parent/children'),
        headers: _jsonHeaders(accessToken: accessToken),
      ),
    );
    final list = _decodeJsonList(response.body);
    return list
        .map((e) => ParentChild.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  Future<List<TimetableEntry>> getParentChildTimetable(
    String accessToken,
    String studentId,
  ) async {
    final response = await _send(
      () => _http.get(
        _uri('/api/portal/parent/children/$studentId/timetable'),
        headers: _jsonHeaders(accessToken: accessToken),
      ),
    );
    final list = _decodeJsonList(response.body);
    return list
        .map((e) => TimetableEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  Future<List<ExamResult>> getParentChildResults(
    String accessToken,
    String studentId, {
    String? academicYear,
  }) async {
    final query = (academicYear != null && academicYear.trim().isNotEmpty)
        ? {'academicYear': academicYear.trim()}
        : null;
    final response = await _send(
      () => _http.get(
        _uri('/api/portal/parent/children/$studentId/results', query),
        headers: _jsonHeaders(accessToken: accessToken),
      ),
    );
    final list = _decodeJsonList(response.body);
    return list
        .map((e) => ExamResult.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  Future<List<TimetableEntry>> getStudentTimetable(String accessToken) async {
    final response = await _send(
      () => _http.get(
        _uri('/api/portal/student/timetable'),
        headers: _jsonHeaders(accessToken: accessToken),
      ),
    );
    final list = _decodeJsonList(response.body);
    return list
        .map((e) => TimetableEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  Future<List<ExamResult>> getStudentResults(
    String accessToken, {
    String? academicYear,
  }) async {
    final query = (academicYear != null && academicYear.trim().isNotEmpty)
        ? {'academicYear': academicYear.trim()}
        : null;
    final response = await _send(
      () => _http.get(
        _uri('/api/portal/student/results', query),
        headers: _jsonHeaders(accessToken: accessToken),
      ),
    );
    final list = _decodeJsonList(response.body);
    return list
        .map((e) => ExamResult.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  Future<List<SchoolClass>> getSchoolClasses({
    required String accessToken,
    required String schoolCode,
    String? academicYear,
  }) async {
    final encodedSchool = Uri.encodeComponent(schoolCode.trim());
    final query = (academicYear != null && academicYear.trim().isNotEmpty)
        ? {'academicYear': academicYear.trim()}
        : null;
    final response = await _send(
      () => _http.get(
        _uri('/api/erp/schools/$encodedSchool/classes', query),
        headers: _jsonHeaders(accessToken: accessToken),
      ),
    );
    final list = _decodeJsonList(response.body);
    return list
        .map((e) => SchoolClass.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  Future<ClassAttendanceDetails> getClassAttendanceDetails({
    required String accessToken,
    required String classId,
    required DateTime date,
  }) async {
    final encodedClassId = Uri.encodeComponent(classId.trim());
    final response = await _send(
      () => _http.get(
        _uri(
          '/api/attendance/classes/$encodedClassId',
          {'date': AttendanceSubmission.formatIsoDate(date)},
        ),
        headers: _jsonHeaders(accessToken: accessToken),
      ),
    );
    return ClassAttendanceDetails.fromJson(_decodeJsonMap(response.body));
  }

  Future<AttendanceSubmitResult> markClassAttendance({
    required String accessToken,
    required AttendanceSubmission submission,
  }) async {
    final response = await _send(
      () => _http.put(
        _uri('/api/attendance/classes'),
        headers: _jsonHeaders(accessToken: accessToken),
        body: jsonEncode(submission.toJson()),
      ),
    );
    return AttendanceSubmitResult.fromJson(_decodeJsonMap(response.body));
  }

  Map<String, String> _jsonHeaders({String? accessToken}) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (accessToken != null) 'Authorization': 'Bearer $accessToken',
    };
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    http.Response response;
    try {
      response = await request().timeout(timeout);
    } on GatekeeperApiException {
      rethrow;
    } catch (e) {
      throw GatekeeperApiException(
        message: 'Unable to reach GateKeeper API at $_baseUrl ($e).',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }

    throw _parseError(response);
  }

  GatekeeperApiException _parseError(http.Response response) {
    String message = 'Request failed with HTTP ${response.statusCode}.';
    DateTime? lockedUntil;

    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          if (decoded['error'] != null) {
            message = decoded['error'].toString();
          } else if (decoded['title'] != null) {
            message = decoded['title'].toString();
          }
          if (decoded['lockedUntil'] != null) {
            lockedUntil = DateTime.tryParse(decoded['lockedUntil'].toString());
          }
        }
      } catch (_) {
        message = response.body;
      }
    }

    if (response.statusCode == 403 && message.startsWith('Request failed')) {
      message = 'Access forbidden for this account or scope (HTTP 403).';
    }

    return GatekeeperApiException(
      message: message,
      statusCode: response.statusCode,
      lockedUntil: lockedUntil,
    );
  }

  Map<String, dynamic> _decodeJsonMap(String body) {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    throw const GatekeeperApiException(
      message: 'Unexpected JSON object format from server.',
    );
  }

  List<dynamic> _decodeJsonList(String body) {
    final decoded = jsonDecode(body);
    if (decoded is List<dynamic>) {
      return decoded;
    }
    throw const GatekeeperApiException(
      message: 'Unexpected JSON list format from server.',
    );
  }
}

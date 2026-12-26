import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/auth_models.dart';
import '../models/portal_models.dart';
import '../services/gatekeeper_api_client.dart';

/// Holds authentication state, verification status, and parent/student portal data.
class AuthSessionController extends ChangeNotifier {
  AuthSessionController({
    required GatekeeperApiClient apiClient,
    SharedPreferences? preferences,
  }) : _api = apiClient,
       _prefs = preferences;

  static const String defaultLocalBaseUrl = AppConfig.defaultLocalBaseUrl;
  static const String _prefBaseUrlKey = 'gatekeeper_base_url';
  static const String _prefSchoolCodeKey = 'last_school_code';
  static const String _prefEmailKey = 'last_email';

  final GatekeeperApiClient _api;
  final SharedPreferences? _prefs;

  GatekeeperApiClient get apiClient => _api;

  /// Executes an authenticated GateKeeper request and refreshes the access
  /// token once on HTTP 401.
  Future<T> runAuthenticated<T>(
    Future<T> Function(String accessToken) action,
  ) {
    return _runWithRefresh(action);
  }

  String _lastSchoolCode = '';
  String _lastEmail = '';

  bool _isBusy = false;
  bool _isDiscoveringSchools = false;
  bool _isLoadingPortal = false;
  String? _errorMessage;
  String? _portalError;

  List<SchoolDiscoveryItem> _discoveredSchools = const [];
  AuthResponse? _session;
  AuthVerificationResult? _verification;

  List<ParentChild> _children = const [];
  String? _selectedStudentId;
  List<TimetableEntry> _timetable = const [];
  List<ExamResult> _results = const [];

  String get baseUrl => _api.baseUrl;
  String get lastSchoolCode => _lastSchoolCode;
  String get lastEmail => _lastEmail;

  bool get isBusy => _isBusy;
  bool get isDiscoveringSchools => _isDiscoveringSchools;
  bool get isLoadingPortal => _isLoadingPortal;
  String? get errorMessage => _errorMessage;
  String? get portalError => _portalError;

  List<SchoolDiscoveryItem> get discoveredSchools => _discoveredSchools;
  AuthResponse? get session => _session;
  AuthVerificationResult? get verification => _verification;
  bool get isAuthenticated => _session != null && _verification != null;
  UserProfile? get currentUser => _verification?.profile ?? _session?.user;

  List<ParentChild> get children => _children;
  String? get selectedStudentId => _selectedStudentId;
  List<TimetableEntry> get timetable => _timetable;
  List<ExamResult> get results => _results;

  void loadPreferences() {
    _lastSchoolCode = _prefs?.getString(_prefSchoolCodeKey) ?? '';
    _lastEmail = _prefs?.getString(_prefEmailKey) ?? '';
  }

  Future<void> updateBaseUrl(String newBaseUrl) async {
    final trimmed = newBaseUrl.trim();
    if (trimmed.isEmpty) return;
    _api.updateBaseUrl(trimmed);
    await _prefs?.setString(_prefBaseUrlKey, _api.baseUrl);
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> discoverSchools(String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Enter your email address first to discover schools.';
      notifyListeners();
      return;
    }

    _isDiscoveringSchools = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final matches = await _api.discoverSchools(trimmed);
      _discoveredSchools = matches
          .where(
            (s) =>
                s.userType.toLowerCase() == 'staff' ||
                s.userType.toLowerCase() == 'schooladmin',
          )
          .toList(growable: false);

      if (_discoveredSchools.isEmpty) {
        _errorMessage = matches.isEmpty
            ? 'No schools found for "$trimmed". You can still enter your School Code directly.'
            : 'Found school records, but none are Teacher/Staff accounts.';
      }
    } on GatekeeperApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isDiscoveringSchools = false;
      notifyListeners();
    }
  }

  Future<bool> signIn({
    required String schoolCode,
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final authResponse = await _api.login(
        schoolCode: schoolCode,
        email: email,
        password: password,
      );

      if (!authResponse.user.isTeacherOrStaff) {
        // Best-effort revoke so non-staff tokens are not left active.
        try {
          await _api.logout(
            accessToken: authResponse.accessToken,
            refreshToken: authResponse.refreshToken,
          );
        } catch (_) {}

        _errorMessage =
            'This app is for Teachers and School Staff only. '
            'Account "${authResponse.user.email}" has userType "${authResponse.user.userType}".';
        return false;
      }

      // Confirm Bearer authentication with GET /api/auth/me and capture the 200 OK response.
      final verified = await _api.verifyMe(authResponse.accessToken);

      _session = authResponse;
      _verification = verified;
      _lastSchoolCode = authResponse.user.schoolCode;
      _lastEmail = authResponse.user.email;
      await _prefs?.setString(_prefSchoolCodeKey, _lastSchoolCode);
      await _prefs?.setString(_prefEmailKey, _lastEmail);
      return true;
    } on GatekeeperApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> verifyCurrentSession() async {
    final active = _session;
    if (active == null) return false;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _verification = await _runWithRefresh(
        (token) => _api.verifyMe(token),
      );
      return true;
    } on GatekeeperApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> refreshSession() async {
    final active = _session;
    if (active == null) return false;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final refreshed = await _api.refresh(
        schoolCode: active.user.schoolCode,
        refreshToken: active.refreshToken,
      );
      final verified = await _api.verifyMe(refreshed.accessToken);
      _session = refreshed;
      _verification = verified;
      return true;
    } on GatekeeperApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> loadPortalData() async {
    final user = currentUser;
    if (user == null) return;

    _isLoadingPortal = true;
    _portalError = null;
    notifyListeners();

    try {
      if (user.isParent) {
        final linkedChildren = await _runWithRefresh(
          (token) => _api.getParentChildren(token),
        );
        _children = linkedChildren;
        if (linkedChildren.isNotEmpty) {
          final stillExists = linkedChildren.any(
            (c) => c.studentId == _selectedStudentId,
          );
          _selectedStudentId = stillExists
              ? _selectedStudentId
              : linkedChildren.first.studentId;
          await _loadChildPortal(_selectedStudentId!);
        } else {
          _selectedStudentId = null;
          _timetable = const [];
          _results = const [];
        }
      } else if (user.isStudent) {
        _children = const [];
        _selectedStudentId = user.studentId;
        final resultsFuture = _runWithRefresh(
          (token) => _api.getStudentResults(token),
        );
        final timetableFuture = _runWithRefresh(
          (token) => _api.getStudentTimetable(token),
        );
        _results = await resultsFuture;
        _timetable = await timetableFuture;
      }
    } on GatekeeperApiException catch (e) {
      _portalError = e.message;
    } finally {
      _isLoadingPortal = false;
      notifyListeners();
    }
  }

  Future<void> selectChild(String studentId) async {
    if (_selectedStudentId == studentId) return;
    _selectedStudentId = studentId;
    _isLoadingPortal = true;
    _portalError = null;
    notifyListeners();

    try {
      await _loadChildPortal(studentId);
    } on GatekeeperApiException catch (e) {
      _portalError = e.message;
    } finally {
      _isLoadingPortal = false;
      notifyListeners();
    }
  }

  Future<void> _loadChildPortal(String studentId) async {
    final timetableFuture = _runWithRefresh(
      (token) => _api.getParentChildTimetable(token, studentId),
    );
    final resultsFuture = _runWithRefresh(
      (token) => _api.getParentChildResults(token, studentId),
    );
    _timetable = await timetableFuture;
    _results = await resultsFuture;
  }

  Future<T> _runWithRefresh<T>(
    Future<T> Function(String accessToken) action,
  ) async {
    final active = _session;
    if (active == null) {
      throw const GatekeeperApiException(message: 'Not authenticated.');
    }

    try {
      return await action(active.accessToken);
    } on GatekeeperApiException catch (e) {
      if (e.statusCode != 401) rethrow;
      final refreshed = await _api.refresh(
        schoolCode: active.user.schoolCode,
        refreshToken: active.refreshToken,
      );
      _session = refreshed;
      return action(refreshed.accessToken);
    }
  }

  Future<void> signOut() async {
    final active = _session;
    _isBusy = true;
    notifyListeners();

    try {
      if (active != null) {
        await _api.logout(
          accessToken: active.accessToken,
          refreshToken: active.refreshToken,
        );
      }
    } catch (_) {
      // Clear local session regardless of network errors during logout.
    } finally {
      _session = null;
      _verification = null;
      _children = const [];
      _selectedStudentId = null;
      _timetable = const [];
      _results = const [];
      _errorMessage = null;
      _portalError = null;
      _isBusy = false;
      notifyListeners();
    }
  }
}

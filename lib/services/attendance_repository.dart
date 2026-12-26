import '../models/attendance_models.dart';
import '../services/gatekeeper_api_client.dart';

/// Abstraction for loading school classes and marking daily student attendance.
abstract interface class AttendanceRepository {
  Future<List<SchoolClass>> getClasses({
    required String schoolCode,
    String? academicYear,
  });

  Future<ClassAttendanceDetails> getClassAttendance({
    required String classId,
    required DateTime date,
  });

  Future<AttendanceSubmitResult> submitAttendance(
    AttendanceSubmission submission,
  );
}

/// Callback that executes an authenticated API action with token refresh support.
typedef AuthenticatedRunner =
    Future<T> Function<T>(Future<T> Function(String accessToken) action);

/// Real HTTP-backed repository calling CampusGenAI.GateKeeper attendance APIs.
class GatekeeperAttendanceRepository implements AttendanceRepository {
  GatekeeperAttendanceRepository({
    required GatekeeperApiClient apiClient,
    required this._runAuthenticated,
  }) : _api = apiClient;

  final GatekeeperApiClient _api;
  final AuthenticatedRunner _runAuthenticated;

  @override
  Future<List<SchoolClass>> getClasses({
    required String schoolCode,
    String? academicYear,
  }) {
    return _runAuthenticated(
      (token) => _api.getSchoolClasses(
        accessToken: token,
        schoolCode: schoolCode,
        academicYear: academicYear,
      ),
    );
  }

  @override
  Future<ClassAttendanceDetails> getClassAttendance({
    required String classId,
    required DateTime date,
  }) {
    return _runAuthenticated(
      (token) => _api.getClassAttendanceDetails(
        accessToken: token,
        classId: classId,
        date: date,
      ),
    );
  }

  @override
  Future<AttendanceSubmitResult> submitAttendance(
    AttendanceSubmission submission,
  ) {
    return _runAuthenticated(
      (token) => _api.markClassAttendance(
        accessToken: token,
        submission: submission,
      ),
    );
  }
}

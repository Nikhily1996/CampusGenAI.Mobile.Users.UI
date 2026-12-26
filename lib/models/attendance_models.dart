import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Daily attendance mark supported in the teacher UI (Present or Absent).
enum AttendanceStatus {
  present(code: 'P', label: 'Present', apiValue: 'Present'),
  absent(code: 'A', label: 'Absent', apiValue: 'Absent');

  const AttendanceStatus({
    required this.code,
    required this.label,
    required this.apiValue,
  });

  final String code;
  final String label;
  final String apiValue;

  /// Parses a status string returned by the GateKeeper API.
  /// Returns null when the student has not been marked yet.
  static AttendanceStatus? tryParseApiValue(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return null;
    if (normalized == 'absent') return AttendanceStatus.absent;
    if (normalized == 'present') return AttendanceStatus.present;
    return null;
  }

  IconData get icon {
    return switch (this) {
      AttendanceStatus.present => Icons.check_circle_outline_rounded,
      AttendanceStatus.absent => Icons.cancel_outlined,
    };
  }

  /// Active foreground color using semantic theme tokens.
  Color activeForeground(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final statusColors = context.statusColors;
    return switch (this) {
      AttendanceStatus.present => statusColors.onSuccessContainer,
      AttendanceStatus.absent => colorScheme.onErrorContainer,
    };
  }

  /// Active container background color using semantic theme tokens.
  Color activeBackground(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final statusColors = context.statusColors;
    return switch (this) {
      AttendanceStatus.present => statusColors.successContainer,
      AttendanceStatus.absent => colorScheme.errorContainer,
    };
  }

  /// Solid accent color for progress indicators and highlights.
  Color solidColor(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final statusColors = context.statusColors;
    return switch (this) {
      AttendanceStatus.present => statusColors.success,
      AttendanceStatus.absent => colorScheme.error,
    };
  }
}

/// Class record returned by `GET /api/erp/schools/{schoolCode}/classes`.
class SchoolClass {
  const SchoolClass({
    required this.classId,
    required this.className,
    required this.section,
    required this.academicYear,
    required this.studentCount,
  });

  final String classId;
  final String className;
  final String section;
  final String academicYear;
  final int studentCount;

  factory SchoolClass.fromJson(Map<String, dynamic> json) {
    return SchoolClass(
      classId: (json['classId'] ?? '').toString(),
      className: (json['className'] ?? '').toString(),
      section: (json['section'] ?? '').toString(),
      academicYear: (json['academicYear'] ?? '').toString(),
      studentCount: _asInt(json['studentCount']),
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

/// Summary block returned by `GET /api/attendance/classes/{classId}`.
class AttendanceSummary {
  const AttendanceSummary({
    required this.totalStudents,
    required this.markedCount,
    required this.unmarkedCount,
    required this.presentCount,
    required this.absentCount,
    required this.lateCount,
    required this.excusedCount,
  });

  final int totalStudents;
  final int markedCount;
  final int unmarkedCount;
  final int presentCount;
  final int absentCount;
  final int lateCount;
  final int excusedCount;

  factory AttendanceSummary.fromJson(Map<String, dynamic> json) {
    return AttendanceSummary(
      totalStudents: _asInt(json['totalStudents']),
      markedCount: _asInt(json['markedCount']),
      unmarkedCount: _asInt(json['unmarkedCount']),
      presentCount: _asInt(json['presentCount']),
      absentCount: _asInt(json['absentCount']),
      lateCount: _asInt(json['lateCount']),
      excusedCount: _asInt(json['excusedCount']),
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

/// Student attendance item returned by `GET /api/attendance/classes/{classId}`.
class AttendanceStudent {
  const AttendanceStudent({
    required this.studentId,
    required this.admissionNo,
    this.rollNo,
    required this.studentName,
    this.attendanceId,
    this.status,
    this.remarks,
    this.markedByStaffId,
    this.markedByName,
    this.markedAt,
  });

  final String studentId;
  final String admissionNo;
  final String? rollNo;
  final String studentName;
  final String? attendanceId;
  final String? status;
  final String? remarks;
  final String? markedByStaffId;
  final String? markedByName;
  final DateTime? markedAt;

  AttendanceStatus? get parsedStatus =>
      AttendanceStatus.tryParseApiValue(status);

  factory AttendanceStudent.fromJson(Map<String, dynamic> json) {
    return AttendanceStudent(
      studentId: (json['studentId'] ?? '').toString(),
      admissionNo: (json['admissionNo'] ?? '').toString(),
      rollNo: json['rollNo']?.toString(),
      studentName: (json['studentName'] ?? json['fullName'] ?? '').toString(),
      attendanceId: json['attendanceId']?.toString(),
      status: json['status']?.toString(),
      remarks: json['remarks']?.toString(),
      markedByStaffId: json['markedByStaffId']?.toString(),
      markedByName: json['markedByName']?.toString(),
      markedAt: json['markedAt'] != null
          ? DateTime.tryParse(json['markedAt'].toString())
          : null,
    );
  }
}

/// Full response returned by `GET /api/attendance/classes/{classId}`.
class ClassAttendanceDetails {
  const ClassAttendanceDetails({
    required this.classId,
    required this.className,
    required this.section,
    required this.academicYear,
    required this.attendanceDate,
    this.takenByStaffId,
    this.takenByName,
    this.lastMarkedAt,
    required this.summary,
    required this.students,
  });

  final String classId;
  final String className;
  final String section;
  final String academicYear;
  final String attendanceDate;
  final String? takenByStaffId;
  final String? takenByName;
  final DateTime? lastMarkedAt;
  final AttendanceSummary summary;
  final List<AttendanceStudent> students;

  factory ClassAttendanceDetails.fromJson(Map<String, dynamic> json) {
    final rawSummary = json['summary'];
    final rawStudents = json['students'];
    return ClassAttendanceDetails(
      classId: (json['classId'] ?? '').toString(),
      className: (json['className'] ?? '').toString(),
      section: (json['section'] ?? '').toString(),
      academicYear: (json['academicYear'] ?? '').toString(),
      attendanceDate: (json['attendanceDate'] ?? '').toString(),
      takenByStaffId: json['takenByStaffId']?.toString(),
      takenByName: json['takenByName']?.toString(),
      lastMarkedAt: json['lastMarkedAt'] != null
          ? DateTime.tryParse(json['lastMarkedAt'].toString())
          : null,
      summary: rawSummary is Map
          ? AttendanceSummary.fromJson(Map<String, dynamic>.from(rawSummary))
          : const AttendanceSummary(
              totalStudents: 0,
              markedCount: 0,
              unmarkedCount: 0,
              presentCount: 0,
              absentCount: 0,
              lateCount: 0,
              excusedCount: 0,
            ),
      students: rawStudents is List
          ? rawStudents
                .map(
                  (e) => AttendanceStudent.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList(growable: false)
          : const [],
    );
  }
}

/// Request entry for `PUT /api/attendance/classes`.
class StudentAttendanceSubmissionEntry {
  const StudentAttendanceSubmissionEntry({
    required this.studentId,
    required this.status,
    this.remarks,
  });

  final String studentId;
  final AttendanceStatus status;
  final String? remarks;

  Map<String, dynamic> toJson() => {
    'studentId': studentId,
    'status': status.apiValue,
    'remarks': remarks,
  };
}

/// Payload submitted to `PUT /api/attendance/classes`.
class AttendanceSubmission {
  const AttendanceSubmission({
    required this.classId,
    required this.attendanceDate,
    required this.students,
  });

  final String classId;
  final DateTime attendanceDate;
  final List<StudentAttendanceSubmissionEntry> students;

  Map<String, dynamic> toJson() => {
    'classId': classId,
    'attendanceDate': formatIsoDate(attendanceDate),
    'students': students.map((e) => e.toJson()).toList(growable: false),
  };

  static String formatIsoDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}

/// Response returned by `PUT /api/attendance/classes`.
class AttendanceSubmitResult {
  const AttendanceSubmitResult({
    required this.classId,
    required this.attendanceDate,
    required this.processedCount,
    this.markedByStaffId,
    this.markedByName,
    this.markedAt,
  });

  final String classId;
  final String attendanceDate;
  final int processedCount;
  final String? markedByStaffId;
  final String? markedByName;
  final DateTime? markedAt;

  factory AttendanceSubmitResult.fromJson(Map<String, dynamic> json) {
    return AttendanceSubmitResult(
      classId: (json['classId'] ?? '').toString(),
      attendanceDate: (json['attendanceDate'] ?? '').toString(),
      processedCount: json['processedCount'] is int
          ? json['processedCount'] as int
          : int.tryParse(json['processedCount']?.toString() ?? '') ?? 0,
      markedByStaffId: json['markedByStaffId']?.toString(),
      markedByName: json['markedByName']?.toString(),
      markedAt: json['markedAt'] != null
          ? DateTime.tryParse(json['markedAt'].toString())
          : null,
    );
  }
}

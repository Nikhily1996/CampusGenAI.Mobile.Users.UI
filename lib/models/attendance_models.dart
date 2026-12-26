import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Daily attendance mark for an individual student.
enum AttendanceStatus {
  present(code: 'P', label: 'Present', apiValue: 'Present'),
  absent(code: 'A', label: 'Absent', apiValue: 'Absent'),
  late(code: 'L', label: 'Late', apiValue: 'Late');

  const AttendanceStatus({
    required this.code,
    required this.label,
    required this.apiValue,
  });

  final String code;
  final String label;
  final String apiValue;

  IconData get icon {
    return switch (this) {
      AttendanceStatus.present => Icons.check_circle_outline_rounded,
      AttendanceStatus.absent => Icons.cancel_outlined,
      AttendanceStatus.late => Icons.schedule_rounded,
    };
  }

  /// Active foreground color using semantic theme tokens.
  Color activeForeground(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final statusColors = context.statusColors;
    return switch (this) {
      AttendanceStatus.present => statusColors.onSuccessContainer,
      AttendanceStatus.absent => colorScheme.onErrorContainer,
      AttendanceStatus.late => statusColors.onWarningContainer,
    };
  }

  /// Active container background color using semantic theme tokens.
  Color activeBackground(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final statusColors = context.statusColors;
    return switch (this) {
      AttendanceStatus.present => statusColors.successContainer,
      AttendanceStatus.absent => colorScheme.errorContainer,
      AttendanceStatus.late => statusColors.warningContainer,
    };
  }

  /// Solid accent color for progress indicators and dots.
  Color solidColor(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final statusColors = context.statusColors;
    return switch (this) {
      AttendanceStatus.present => statusColors.success,
      AttendanceStatus.absent => colorScheme.error,
      AttendanceStatus.late => statusColors.warning,
    };
  }
}

/// Class and its available sections for attendance filtering.
class ClassroomOption {
  const ClassroomOption({
    required this.className,
    required this.sections,
  });

  final String className;
  final List<String> sections;
}

/// Student record shown in the attendance roster.
class AttendanceStudent {
  const AttendanceStudent({
    required this.studentId,
    required this.rollNo,
    required this.admissionNo,
    required this.fullName,
    required this.className,
    required this.section,
  });

  final String studentId;
  final String rollNo;
  final String admissionNo;
  final String fullName;
  final String className;
  final String section;

  factory AttendanceStudent.fromJson(Map<String, dynamic> json) {
    return AttendanceStudent(
      studentId: (json['studentId'] ?? '').toString(),
      rollNo: (json['rollNo'] ?? '').toString(),
      admissionNo: (json['admissionNo'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      className: (json['className'] ?? '').toString(),
      section: (json['section'] ?? '').toString(),
    );
  }
}

/// Payload submitted when a teacher saves attendance for a class/section/date.
class AttendanceSubmission {
  const AttendanceSubmission({
    required this.schoolCode,
    required this.className,
    required this.section,
    required this.date,
    required this.records,
    this.teacherId,
  });

  final String schoolCode;
  final String className;
  final String section;
  final DateTime date;
  final String? teacherId;
  final Map<String, AttendanceStatus> records;

  Map<String, dynamic> toJson() => {
    'schoolCode': schoolCode,
    'className': className,
    'section': section,
    'date':
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}',
    if (teacherId != null) 'teacherId': teacherId,
    'entries': records.entries
        .map(
          (entry) => {
            'studentId': entry.key,
            'status': entry.value.apiValue,
          },
        )
        .toList(growable: false),
  };
}

/// Confirmation summary returned after submitting attendance.
class AttendanceSubmitResult {
  const AttendanceSubmitResult({
    required this.submittedAt,
    required this.totalStudents,
    required this.presentCount,
    required this.absentCount,
    required this.lateCount,
    required this.message,
  });

  final DateTime submittedAt;
  final int totalStudents;
  final int presentCount;
  final int absentCount;
  final int lateCount;
  final String message;
}

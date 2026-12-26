import '../models/attendance_models.dart';

/// Abstraction for loading class rosters and submitting daily attendance.
///
/// Replace [MockAttendanceRepository] with an HTTP-backed implementation
/// (using GatekeeperApiClient) once the attendance endpoints are finalized.
abstract interface class AttendanceRepository {
  Future<List<ClassroomOption>> getAssignedClasses({
    required String schoolCode,
    String? teacherId,
  });

  Future<List<AttendanceStudent>> getStudents({
    required String schoolCode,
    required String className,
    required String section,
    required DateTime date,
  });

  Future<Map<String, AttendanceStatus>> getExistingMarks({
    required String schoolCode,
    required String className,
    required String section,
    required DateTime date,
  });

  Future<AttendanceSubmitResult> submitAttendance(
    AttendanceSubmission submission,
  );
}

/// In-memory mock repository with realistic Indian school sample data so
/// teachers can test class/section filtering and marking end to end.
class MockAttendanceRepository implements AttendanceRepository {
  MockAttendanceRepository({this.simulatedDelay = Duration.zero});

  final Duration simulatedDelay;

  /// Stores submitted marks in memory keyed by school/class/section/date.
  final Map<String, Map<String, AttendanceStatus>> _savedByKey = {};

  static const List<ClassroomOption> _classes = [
    ClassroomOption(className: 'Grade 6', sections: ['A', 'B']),
    ClassroomOption(className: 'Grade 7', sections: ['A', 'B']),
    ClassroomOption(className: 'Grade 8', sections: ['A', 'B', 'C']),
    ClassroomOption(className: 'Grade 9', sections: ['A', 'B']),
    ClassroomOption(className: 'Grade 10', sections: ['A', 'B']),
  ];

  static const List<String> _firstNames = [
    'Aarav',
    'Ananya',
    'Vihaan',
    'Diya',
    'Arjun',
    'Ishita',
    'Rohan',
    'Kavya',
    'Aditya',
    'Meera',
    'Siddharth',
    'Priya',
    'Karthik',
    'Sneha',
    'Dev',
    'Riya',
    'Nikhil',
    'Tanvi',
  ];

  static const List<String> _lastNames = [
    'Sharma',
    'Reddy',
    'Patel',
    'Nair',
    'Iyer',
    'Gupta',
    'Verma',
    'Rao',
    'Menon',
    'Joshi',
    'Kulkarni',
    'Desai',
  ];

  String _storageKey(
    String schoolCode,
    String className,
    String section,
    DateTime date,
  ) {
    final day =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    return '$schoolCode|$className|$section|$day';
  }

  @override
  Future<List<ClassroomOption>> getAssignedClasses({
    required String schoolCode,
    String? teacherId,
  }) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
    return _classes;
  }

  @override
  Future<List<AttendanceStudent>> getStudents({
    required String schoolCode,
    required String className,
    required String section,
    required DateTime date,
  }) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    final classSeed = className.hashCode.abs();
    final sectionOffset = section.codeUnitAt(0) - 'A'.codeUnitAt(0);
    final classNumber = className.replaceAll(RegExp(r'[^0-9]'), '');
    final count = 12 + ((classSeed + sectionOffset) % 5);

    return List.generate(count, (index) {
      final first = _firstNames[(index + classSeed + sectionOffset * 3) % _firstNames.length];
      final last = _lastNames[(index * 2 + classSeed + sectionOffset) % _lastNames.length];
      final roll = (index + 1).toString().padLeft(2, '0');
      return AttendanceStudent(
        studentId: 'stu-$classNumber-$section-$roll',
        rollNo: roll,
        admissionNo: 'ADM-$classNumber$section${(101 + index)}',
        fullName: '$first $last',
        className: className,
        section: section,
      );
    }, growable: false);
  }

  @override
  Future<Map<String, AttendanceStatus>> getExistingMarks({
    required String schoolCode,
    required String className,
    required String section,
    required DateTime date,
  }) async {
    final key = _storageKey(schoolCode, className, section, date);
    final existing = _savedByKey[key];
    if (existing == null) return const {};
    return Map<String, AttendanceStatus>.unmodifiable(existing);
  }

  @override
  Future<AttendanceSubmitResult> submitAttendance(
    AttendanceSubmission submission,
  ) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    final key = _storageKey(
      submission.schoolCode,
      submission.className,
      submission.section,
      submission.date,
    );
    _savedByKey[key] = Map<String, AttendanceStatus>.from(submission.records);

    int present = 0;
    int absent = 0;
    int late = 0;
    for (final status in submission.records.values) {
      switch (status) {
        case AttendanceStatus.present:
          present++;
        case AttendanceStatus.absent:
          absent++;
        case AttendanceStatus.late:
          late++;
      }
    }

    return AttendanceSubmitResult(
      submittedAt: DateTime.now(),
      totalStudents: submission.records.length,
      presentCount: present,
      absentCount: absent,
      lateCount: late,
      message:
          'Attendance saved for ${submission.className} - ${submission.section} '
          '($present Present, $absent Absent, $late Late).',
    );
  }
}

/// Child linked to an authenticated parent from GET /api/portal/parent/children.
class ParentChild {
  const ParentChild({
    required this.studentId,
    required this.admissionNo,
    required this.fullName,
    this.className,
    this.section,
    this.rollNo,
    required this.relationship,
  });

  final String studentId;
  final String admissionNo;
  final String fullName;
  final String? className;
  final String? section;
  final String? rollNo;
  final String relationship;

  String get classLabel {
    final parts = [
      if (className != null && className!.isNotEmpty) className!,
      if (section != null && section!.isNotEmpty) section!,
    ];
    return parts.isEmpty ? 'Unassigned' : parts.join(' - ');
  }

  factory ParentChild.fromJson(Map<String, dynamic> json) {
    return ParentChild(
      studentId: (json['studentId'] ?? '').toString(),
      admissionNo: (json['admissionNo'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      className: json['className']?.toString(),
      section: json['section']?.toString(),
      rollNo: json['rollNo']?.toString(),
      relationship: (json['relationship'] ?? '').toString(),
    );
  }
}

/// Timetable row returned by student and parent timetable endpoints.
class TimetableEntry {
  const TimetableEntry({
    required this.timetableId,
    required this.className,
    required this.section,
    required this.academicYear,
    required this.subjectCode,
    required this.subjectName,
    this.teacherName,
    required this.dayOfWeek,
    required this.periodNumber,
    required this.startTime,
    required this.endTime,
    this.roomNo,
  });

  final String timetableId;
  final String className;
  final String section;
  final String academicYear;
  final String subjectCode;
  final String subjectName;
  final String? teacherName;
  final int dayOfWeek;
  final int periodNumber;
  final String startTime;
  final String endTime;
  final String? roomNo;

  String get dayLabel {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    if (dayOfWeek >= 1 && dayOfWeek <= days.length) {
      return days[dayOfWeek - 1];
    }
    return 'Day $dayOfWeek';
  }

  factory TimetableEntry.fromJson(Map<String, dynamic> json) {
    return TimetableEntry(
      timetableId: (json['timetableId'] ?? '').toString(),
      className: (json['className'] ?? '').toString(),
      section: (json['section'] ?? '').toString(),
      academicYear: (json['academicYear'] ?? '').toString(),
      subjectCode: (json['subjectCode'] ?? '').toString(),
      subjectName: (json['subjectName'] ?? '').toString(),
      teacherName: json['teacherName']?.toString(),
      dayOfWeek: _asInt(json['dayOfWeek']),
      periodNumber: _asInt(json['periodNumber']),
      startTime: (json['startTime'] ?? '').toString(),
      endTime: (json['endTime'] ?? '').toString(),
      roomNo: json['roomNo']?.toString(),
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value.toString()) ?? 0;
  }
}

/// Exam result row returned by student and parent results endpoints.
class ExamResult {
  const ExamResult({
    required this.resultId,
    required this.paperId,
    required this.paperTitle,
    required this.examType,
    required this.academicYear,
    required this.subjectCode,
    required this.subjectName,
    required this.examDate,
    required this.maxMarks,
    required this.marksObtained,
    this.grade,
    this.remarks,
    this.paperFileUrl,
    required this.publishedAt,
  });

  final String resultId;
  final String paperId;
  final String paperTitle;
  final String examType;
  final String academicYear;
  final String subjectCode;
  final String subjectName;
  final String examDate;
  final double maxMarks;
  final double marksObtained;
  final String? grade;
  final String? remarks;
  final String? paperFileUrl;
  final String publishedAt;

  factory ExamResult.fromJson(Map<String, dynamic> json) {
    return ExamResult(
      resultId: (json['resultId'] ?? '').toString(),
      paperId: (json['paperId'] ?? '').toString(),
      paperTitle: (json['paperTitle'] ?? '').toString(),
      examType: (json['examType'] ?? '').toString(),
      academicYear: (json['academicYear'] ?? '').toString(),
      subjectCode: (json['subjectCode'] ?? '').toString(),
      subjectName: (json['subjectName'] ?? '').toString(),
      examDate: (json['examDate'] ?? '').toString(),
      maxMarks: _asDouble(json['maxMarks']),
      marksObtained: _asDouble(json['marksObtained']),
      grade: json['grade']?.toString(),
      remarks: json['remarks']?.toString(),
      paperFileUrl: json['paperFileUrl']?.toString(),
      publishedAt: (json['publishedAt'] ?? '').toString(),
    );
  }

  static double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }
}

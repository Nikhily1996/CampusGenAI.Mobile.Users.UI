import 'package:material_ui/material_ui.dart';

import '../models/attendance_models.dart';
import '../services/attendance_repository.dart';

/// Holds academic year, class, section, and date filters plus daily student
/// attendance marks backed by GateKeeper APIs.
class AttendanceController extends ChangeNotifier {
  AttendanceController({
    required this._repository,
    required this.schoolCode,
    DateTime? initialDate,
    String? initialAcademicYear,
    List<String>? academicYearOptions,
  }) : _selectedDate = _stripTime(initialDate ?? DateTime.now()),
       _academicYearOptions =
           academicYearOptions ?? buildAcademicYearOptions(initialDate ?? DateTime.now()),
       _selectedAcademicYear =
           initialAcademicYear ?? defaultAcademicYearFor(initialDate ?? DateTime.now());

  final AttendanceRepository _repository;
  final String schoolCode;

  final List<String> _academicYearOptions;
  String _selectedAcademicYear;
  List<SchoolClass> _classes = const [];
  String? _selectedClassName;
  String? _selectedSection;
  DateTime _selectedDate;

  ClassAttendanceDetails? _attendanceDetails;
  List<AttendanceStudent> _students = const [];
  Map<String, AttendanceStatus> _records = {};
  Map<String, String?> _remarks = {};

  String _searchQuery = '';
  AttendanceStatus? _statusFilter;

  bool _isLoadingClasses = false;
  bool _isLoadingStudents = false;
  bool _isSubmitting = false;
  bool _hasUnsavedChanges = false;
  bool _hasSavedForCurrentFilter = false;
  String? _errorMessage;
  AttendanceSubmitResult? _lastSubmitResult;

  /// Generates Indian school academic years (April–March) around [now].
  static String defaultAcademicYearFor(DateTime now) {
    final startYear = now.month >= 4 ? now.year : now.year - 1;
    return '$startYear-${startYear + 1}';
  }

  static List<String> buildAcademicYearOptions(DateTime now) {
    final currentStart = now.month >= 4 ? now.year : now.year - 1;
    return [
      '${currentStart - 1}-$currentStart',
      '$currentStart-${currentStart + 1}',
      '${currentStart + 1}-${currentStart + 2}',
    ];
  }

  List<String> get academicYearOptions => _academicYearOptions;
  String get selectedAcademicYear => _selectedAcademicYear;
  List<SchoolClass> get classes => _classes;
  String? get selectedClassName => _selectedClassName;
  String? get selectedSection => _selectedSection;
  DateTime get selectedDate => _selectedDate;
  ClassAttendanceDetails? get attendanceDetails => _attendanceDetails;

  /// Distinct class names returned by `GET /api/erp/schools/{schoolCode}/classes`.
  List<String> get availableClassNames {
    final seen = <String>{};
    final result = <String>[];
    for (final c in _classes) {
      if (seen.add(c.className)) {
        result.add(c.className);
      }
    }
    return result;
  }

  /// Distinct sections for the currently selected [selectedClassName].
  List<String> get availableSections {
    final className = _selectedClassName;
    if (className == null) return const [];
    final seen = <String>{};
    final result = <String>[];
    for (final c in _classes) {
      if (c.className == className && seen.add(c.section)) {
        result.add(c.section);
      }
    }
    return result;
  }

  /// Selected [SchoolClass] resolving the `classId` for attendance APIs.
  SchoolClass? get selectedClassObj {
    final className = _selectedClassName;
    final section = _selectedSection;
    if (className == null || section == null) return null;
    for (final c in _classes) {
      if (c.className == className && c.section == section) return c;
    }
    return null;
  }

  List<AttendanceStudent> get students => _students;
  String get searchQuery => _searchQuery;
  AttendanceStatus? get statusFilter => _statusFilter;

  bool get isLoadingClasses => _isLoadingClasses;
  bool get isLoadingStudents => _isLoadingStudents;
  bool get isSubmitting => _isSubmitting;
  bool get hasUnsavedChanges => _hasUnsavedChanges;
  bool get hasSavedForCurrentFilter => _hasSavedForCurrentFilter;
  String? get errorMessage => _errorMessage;
  AttendanceSubmitResult? get lastSubmitResult => _lastSubmitResult;

  int get totalCount => _students.length;

  int get presentCount =>
      _records.values.where((s) => s == AttendanceStatus.present).length;

  int get absentCount =>
      _records.values.where((s) => s == AttendanceStatus.absent).length;

  double get attendancePercent {
    if (totalCount == 0) return 0;
    return (presentCount / totalCount) * 100;
  }

  bool get allMarkedPresent => totalCount > 0 && presentCount == totalCount;

  AttendanceStatus statusFor(String studentId) {
    return _records[studentId] ?? AttendanceStatus.present;
  }

  List<AttendanceStudent> get filteredStudents {
    final query = _searchQuery.trim().toLowerCase();
    return _students.where((student) {
      if (_statusFilter != null &&
          statusFor(student.studentId) != _statusFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return student.studentName.toLowerCase().contains(query) ||
          (student.rollNo ?? '').toLowerCase().contains(query) ||
          student.admissionNo.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  static DateTime _stripTime(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  Future<void> initialize() async {
    await loadClasses();
  }

  Future<void> selectAcademicYear(String academicYear) async {
    if (_selectedAcademicYear == academicYear) return;
    _selectedAcademicYear = academicYear;
    _selectedClassName = null;
    _selectedSection = null;
    _statusFilter = null;
    _lastSubmitResult = null;
    notifyListeners();
    await loadClasses();
  }

  Future<void> loadClasses() async {
    _isLoadingClasses = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loaded = await _repository.getClasses(
        schoolCode: schoolCode,
        academicYear: _selectedAcademicYear,
      );
      _classes = loaded;
      _attendanceDetails = null;

      if (loaded.isNotEmpty) {
        final classNames = availableClassNames;
        if (_selectedClassName == null ||
            !classNames.contains(_selectedClassName)) {
          _selectedClassName = classNames.first;
        }
        final sections = availableSections;
        if (sections.isNotEmpty &&
            (_selectedSection == null || !sections.contains(_selectedSection))) {
          _selectedSection = sections.first;
        }
        await loadStudents();
      } else {
        _selectedClassName = null;
        _selectedSection = null;
        _students = const [];
        _records = {};
        _remarks = {};
        _hasSavedForCurrentFilter = false;
        _hasUnsavedChanges = false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      _classes = const [];
      _students = const [];
      _records = {};
      _remarks = {};
    } finally {
      _isLoadingClasses = false;
      notifyListeners();
    }
  }

  Future<void> selectClass(String className) async {
    if (_selectedClassName == className) return;
    _selectedClassName = className;
    final sections = availableSections;
    _selectedSection = sections.isNotEmpty ? sections.first : null;
    _statusFilter = null;
    _lastSubmitResult = null;
    notifyListeners();
    await loadStudents();
  }

  Future<void> selectSection(String section) async {
    if (_selectedSection == section) return;
    _selectedSection = section;
    _statusFilter = null;
    _lastSubmitResult = null;
    notifyListeners();
    await loadStudents();
  }

  Future<void> selectDate(DateTime date) async {
    final normalized = _stripTime(date);
    if (_selectedDate == normalized) return;
    _selectedDate = normalized;
    _lastSubmitResult = null;
    notifyListeners();
    await loadStudents();
  }

  Future<void> loadStudents() async {
    final classObj = selectedClassObj;
    if (classObj == null) {
      _attendanceDetails = null;
      _students = const [];
      _records = {};
      _remarks = {};
      notifyListeners();
      return;
    }

    _isLoadingStudents = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final details = await _repository.getClassAttendance(
        classId: classObj.classId,
        date: _selectedDate,
      );
      _attendanceDetails = details;
      _students = details.students;
      _records = {
        for (final student in details.students)
          student.studentId: student.parsedStatus ?? AttendanceStatus.present,
      };
      _remarks = {
        for (final student in details.students)
          student.studentId: student.remarks,
      };
      _hasSavedForCurrentFilter = details.summary.markedCount > 0;
      _hasUnsavedChanges = false;
    } catch (e) {
      _errorMessage = e.toString();
      _attendanceDetails = null;
      _students = const [];
      _records = {};
      _remarks = {};
    } finally {
      _isLoadingStudents = false;
      notifyListeners();
    }
  }

  void setStudentStatus(String studentId, AttendanceStatus status) {
    if (_records[studentId] == status) return;
    _records[studentId] = status;
    _hasUnsavedChanges = true;
    _lastSubmitResult = null;
    notifyListeners();
  }

  void markAllPresent() {
    if (_students.isEmpty) return;
    var changed = false;
    for (final student in _students) {
      if (_records[student.studentId] != AttendanceStatus.present) {
        _records[student.studentId] = AttendanceStatus.present;
        changed = true;
      }
    }
    if (changed) {
      _hasUnsavedChanges = true;
      _lastSubmitResult = null;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(AttendanceStatus? filter) {
    if (_statusFilter == filter) {
      _statusFilter = null;
    } else {
      _statusFilter = filter;
    }
    notifyListeners();
  }

  Future<AttendanceSubmitResult?> submitAttendance() async {
    final classObj = selectedClassObj;
    if (classObj == null || _students.isEmpty) return null;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final submission = AttendanceSubmission(
        classId: classObj.classId,
        attendanceDate: _selectedDate,
        students: _students
            .map(
              (student) => StudentAttendanceSubmissionEntry(
                studentId: student.studentId,
                status: statusFor(student.studentId),
                remarks: _remarks[student.studentId],
              ),
            )
            .toList(growable: false),
      );
      final result = await _repository.submitAttendance(submission);
      _lastSubmitResult = result;
      _hasUnsavedChanges = false;
      _hasSavedForCurrentFilter = true;
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}

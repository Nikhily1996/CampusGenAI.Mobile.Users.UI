import 'package:material_ui/material_ui.dart';

import '../models/attendance_models.dart';
import '../services/attendance_repository.dart';

/// Holds class/section filter state, student roster, and attendance marks.
class AttendanceController extends ChangeNotifier {
  AttendanceController({
    required this._repository,
    required this.schoolCode,
    this.teacherId,
    DateTime? initialDate,
  }) : _selectedDate = _stripTime(initialDate ?? DateTime.now());

  final AttendanceRepository _repository;
  final String schoolCode;
  final String? teacherId;

  List<ClassroomOption> _classes = const [];
  String? _selectedClass;
  String? _selectedSection;
  DateTime _selectedDate;

  List<AttendanceStudent> _students = const [];
  Map<String, AttendanceStatus> _records = {};

  String _searchQuery = '';
  AttendanceStatus? _statusFilter;

  bool _isLoadingClasses = false;
  bool _isLoadingStudents = false;
  bool _isSubmitting = false;
  bool _hasUnsavedChanges = false;
  bool _hasSavedForCurrentFilter = false;
  String? _errorMessage;
  AttendanceSubmitResult? _lastSubmitResult;

  List<ClassroomOption> get classes => _classes;
  String? get selectedClass => _selectedClass;
  String? get selectedSection => _selectedSection;
  DateTime get selectedDate => _selectedDate;

  List<String> get availableSections {
    final current = _selectedClass;
    if (current == null) return const [];
    for (final c in _classes) {
      if (c.className == current) return c.sections;
    }
    return const [];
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

  int get lateCount =>
      _records.values.where((s) => s == AttendanceStatus.late).length;

  double get attendancePercent {
    if (totalCount == 0) return 0;
    return ((presentCount + lateCount) / totalCount) * 100;
  }

  bool get allMarkedPresent =>
      totalCount > 0 && presentCount == totalCount;

  AttendanceStatus statusFor(String studentId) {
    return _records[studentId] ?? AttendanceStatus.present;
  }

  List<AttendanceStudent> get filteredStudents {
    final query = _searchQuery.trim().toLowerCase();
    return _students.where((student) {
      if (_statusFilter != null && statusFor(student.studentId) != _statusFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return student.fullName.toLowerCase().contains(query) ||
          student.rollNo.toLowerCase().contains(query) ||
          student.admissionNo.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  static DateTime _stripTime(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  Future<void> initialize() async {
    await loadClasses();
  }

  Future<void> loadClasses() async {
    _isLoadingClasses = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loaded = await _repository.getAssignedClasses(
        schoolCode: schoolCode,
        teacherId: teacherId,
      );
      _classes = loaded;
      if (loaded.isNotEmpty) {
        _selectedClass ??= loaded.first.className;
        final sections = availableSections;
        if (sections.isNotEmpty &&
            (_selectedSection == null || !sections.contains(_selectedSection))) {
          _selectedSection = sections.first;
        }
        await loadStudents();
      } else {
        _students = const [];
        _records = {};
      }
    } catch (e) {
      _errorMessage = 'Unable to load classes: $e';
    } finally {
      _isLoadingClasses = false;
      notifyListeners();
    }
  }

  Future<void> selectClass(String className) async {
    if (_selectedClass == className) return;
    _selectedClass = className;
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
    final className = _selectedClass;
    final section = _selectedSection;
    if (className == null || section == null) {
      _students = const [];
      _records = {};
      notifyListeners();
      return;
    }

    _isLoadingStudents = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final roster = await _repository.getStudents(
        schoolCode: schoolCode,
        className: className,
        section: section,
        date: _selectedDate,
      );
      final existing = await _repository.getExistingMarks(
        schoolCode: schoolCode,
        className: className,
        section: section,
        date: _selectedDate,
      );

      _students = roster;
      _records = {
        for (final student in roster)
          student.studentId:
              existing[student.studentId] ?? AttendanceStatus.present,
      };
      _hasSavedForCurrentFilter = existing.isNotEmpty;
      _hasUnsavedChanges = false;
    } catch (e) {
      _errorMessage = 'Unable to load students: $e';
      _students = const [];
      _records = {};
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
    final className = _selectedClass;
    final section = _selectedSection;
    if (className == null || section == null || _students.isEmpty) {
      return null;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.submitAttendance(
        AttendanceSubmission(
          schoolCode: schoolCode,
          className: className,
          section: section,
          date: _selectedDate,
          teacherId: teacherId,
          records: Map<String, AttendanceStatus>.unmodifiable(_records),
        ),
      );
      _lastSubmitResult = result;
      _hasUnsavedChanges = false;
      _hasSavedForCurrentFilter = true;
      return result;
    } catch (e) {
      _errorMessage = 'Failed to submit attendance: $e';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}

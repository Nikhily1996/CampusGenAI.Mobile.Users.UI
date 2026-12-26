import 'dart:convert';

import 'package:campus_genai_users/config/app_config.dart';
import 'package:campus_genai_users/main.dart';
import 'package:campus_genai_users/services/gatekeeper_api_client.dart';
import 'package:campus_genai_users/state/auth_session_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _tapByKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

const _class10AId = 'a6d5702a-8b1e-4025-8903-37c1b70b4dc6';
const _class10BId = 'b7d5702a-8b1e-4025-8903-37c1b70b4dc7';
const _student1Id = '11111111-1111-1111-1111-111111111111';
const _student2Id = '22222222-2222-2222-2222-222222222222';

MockClient _createTeacherMockClient({
  void Function(Map<String, dynamic> payload)? onSubmitAttendance,
  List<String>? requestedUrls,
}) {
  return MockClient((request) async {
    requestedUrls?.add('${request.method} ${request.url}');

    if (request.url.path == '/api/auth/login') {
      return http.Response(
        jsonEncode(_authPayload(userType: 'Staff', staffId: 'staff-1')),
        200,
      );
    }
    if (request.url.path == '/api/auth/me') {
      return http.Response(
        jsonEncode(_userPayload(userType: 'Staff', staffId: 'staff-1')),
        200,
      );
    }
    if (request.url.path == '/api/erp/schools/GREENVALLEY/classes') {
      final year = request.url.queryParameters['academicYear'] ?? '2026-2027';
      return http.Response(
        jsonEncode([
          {
            'classId': _class10AId,
            'className': 'Grade 10',
            'section': 'A',
            'academicYear': year,
            'studentCount': 2,
          },
          {
            'classId': _class10BId,
            'className': 'Grade 10',
            'section': 'B',
            'academicYear': year,
            'studentCount': 2,
          },
        ]),
        200,
      );
    }
    if (request.url.path == '/api/attendance/classes/$_class10AId' ||
        request.url.path == '/api/attendance/classes/$_class10BId') {
      final isB = request.url.path.endsWith(_class10BId);
      final classId = isB ? _class10BId : _class10AId;
      final section = isB ? 'B' : 'A';
      return http.Response(
        jsonEncode({
          'classId': classId,
          'className': 'Grade 10',
          'section': section,
          'academicYear': '2026-2027',
          'attendanceDate': request.url.queryParameters['date'] ?? '2026-12-26',
          'takenByStaffId': 'staff-1',
          'takenByName': 'Priya Nair',
          'lastMarkedAt': '2026-12-26T09:00:00Z',
          'summary': {
            'totalStudents': 2,
            'markedCount': 0,
            'unmarkedCount': 2,
            'presentCount': 0,
            'absentCount': 0,
            'lateCount': 0,
            'excusedCount': 0,
          },
          'students': [
            {
              'studentId': _student1Id,
              'admissionNo': 'ADM-10$section-01',
              'rollNo': '01',
              'studentName': 'Aarav Sharma',
              'attendanceId': null,
              'status': null,
              'remarks': null,
              'markedByStaffId': null,
              'markedByName': null,
              'markedAt': null,
            },
            {
              'studentId': _student2Id,
              'admissionNo': 'ADM-10$section-02',
              'rollNo': '02',
              'studentName': 'Ananya Reddy',
              'attendanceId': null,
              'status': null,
              'remarks': null,
              'markedByStaffId': null,
              'markedByName': null,
              'markedAt': null,
            },
          ],
        }),
        200,
      );
    }
    if (request.method == 'PUT' && request.url.path == '/api/attendance/classes') {
      final decoded = jsonDecode(request.body) as Map<String, dynamic>;
      onSubmitAttendance?.call(decoded);
      return http.Response(
        jsonEncode({
          'classId': decoded['classId'],
          'attendanceDate': decoded['attendanceDate'],
          'processedCount': (decoded['students'] as List).length,
          'markedByStaffId': 'staff-1',
          'markedByName': 'Priya Nair',
          'markedAt': '2026-12-26T14:45:01Z',
        }),
        200,
      );
    }
    if (request.url.path == '/api/auth/logout') {
      return http.Response('', 204);
    }
    return http.Response('Not found', 404);
  });
}

void main() {
  group('CampusGenAI Teacher App', () {
    testWidgets(
      'Staff login navigates to Home with header, side nav drawer, and Attendance card',
      (WidgetTester tester) async {
        final controller = AuthSessionController(
          apiClient: GatekeeperApiClient(
            baseUrl: AppConfig.defaultLocalBaseUrl,
            httpClient: _createTeacherMockClient(),
          ),
        );

        await tester.pumpWidget(CampusGenAiUsersApp(controller: controller));

        await tester.enterText(
          find.byKey(const Key('emailField')),
          'teacher@greenvalley.edu',
        );
        await tester.enterText(
          find.byKey(const Key('schoolCodeField')),
          'GREENVALLEY',
        );
        await tester.enterText(
          find.byKey(const Key('passwordField')),
          'SecretPass123!',
        );

        await _tapByKey(tester, 'signInButton');

        expect(find.byKey(const Key('drawerButton')), findsOneWidget);
        expect(find.text('Hello, Test'), findsOneWidget);
        expect(find.byKey(const Key('attendanceFeatureCard')), findsOneWidget);
        expect(find.text('More features coming soon'), findsOneWidget);

        await _tapByKey(tester, 'drawerButton');
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Test Staff'), findsOneWidget);

        await _tapByKey(tester, 'signOutButton');
        expect(find.byKey(const Key('signInButton')), findsOneWidget);
      },
    );

    testWidgets(
      'Attendance loads classes by academic year, fetches roster by classId, hides Late, and submits PUT payload',
      (WidgetTester tester) async {
        Map<String, dynamic>? submittedPayload;
        final requestedUrls = <String>[];

        final controller = AuthSessionController(
          apiClient: GatekeeperApiClient(
            baseUrl: AppConfig.defaultLocalBaseUrl,
            httpClient: _createTeacherMockClient(
              onSubmitAttendance: (payload) => submittedPayload = payload,
              requestedUrls: requestedUrls,
            ),
          ),
        );

        await tester.pumpWidget(CampusGenAiUsersApp(controller: controller));

        await tester.enterText(
          find.byKey(const Key('emailField')),
          'teacher@greenvalley.edu',
        );
        await tester.enterText(
          find.byKey(const Key('schoolCodeField')),
          'GREENVALLEY',
        );
        await tester.enterText(
          find.byKey(const Key('passwordField')),
          'SecretPass123!',
        );
        await _tapByKey(tester, 'signInButton');

        await _tapByKey(tester, 'attendanceFeatureCard');

        expect(find.byKey(const Key('academicYearFilter')), findsOneWidget);
        expect(find.byKey(const Key('classFilter')), findsOneWidget);
        expect(find.text('Grade 10 • Section A'), findsOneWidget);
        expect(find.text('Late'), findsNothing);
        expect(find.text('L'), findsNothing);

        await tester.drag(find.byType(CustomScrollView), const Offset(0, -350));
        await tester.pumpAndSettle();
        expect(find.text('Aarav Sharma'), findsOneWidget);
        expect(find.text('Ananya Reddy'), findsOneWidget);

        expect(
          requestedUrls.any(
            (u) => u.contains(
              'GET ${AppConfig.defaultLocalBaseUrl}/api/erp/schools/GREENVALLEY/classes?academicYear=',
            ),
          ),
          isTrue,
        );
        expect(
          requestedUrls.any(
            (u) => u.contains(
              'GET ${AppConfig.defaultLocalBaseUrl}/api/attendance/classes/$_class10AId?date=',
            ),
          ),
          isTrue,
        );

        // Scroll back up to switch section filter to B (resolves to _class10BId).
        await tester.drag(find.byType(CustomScrollView), const Offset(0, 350));
        await tester.pumpAndSettle();
        await _tapByKey(tester, 'sectionChip-B');
        expect(find.text('Grade 10 • Section B'), findsOneWidget);
        expect(
          requestedUrls.any(
            (u) => u.contains(
              'GET ${AppConfig.defaultLocalBaseUrl}/api/attendance/classes/$_class10BId?date=',
            ),
          ),
          isTrue,
        );

        // Mark first student Absent and verify bottom summary updates.
        await _tapByKey(tester, 'status-$_student1Id-A');
        expect(find.textContaining('1 P • 1 A'), findsOneWidget);

        // Submit attendance and confirm dialog.
        await _tapByKey(tester, 'submitAttendanceButton');
        await _tapByKey(tester, 'confirmSubmitButton');

        expect(find.text('Saved'), findsOneWidget);
        expect(submittedPayload, isNotNull);
        expect(submittedPayload!['classId'], _class10BId);
        final entries = submittedPayload!['students'] as List;
        expect(entries.length, 2);
        expect(entries[0]['studentId'], _student1Id);
        expect(entries[0]['status'], 'Absent');
        expect(entries[1]['studentId'], _student2Id);
        expect(entries[1]['status'], 'Present');
      },
    );

    testWidgets(
      'Rejects non-staff Parent/Student accounts cleanly',
      (WidgetTester tester) async {
        var logoutCalled = false;
        final mockClient = MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            return http.Response(
              jsonEncode(_authPayload(userType: 'Parent', parentId: 'p-1')),
              200,
            );
          }
          if (request.url.path == '/api/auth/logout') {
            logoutCalled = true;
            return http.Response('', 204);
          }
          return http.Response('Not found', 404);
        });

        final controller = AuthSessionController(
          apiClient: GatekeeperApiClient(
            baseUrl: AppConfig.defaultLocalBaseUrl,
            httpClient: mockClient,
          ),
        );

        await tester.pumpWidget(CampusGenAiUsersApp(controller: controller));
        await tester.enterText(
          find.byKey(const Key('emailField')),
          'parent@greenvalley.edu',
        );
        await tester.enterText(
          find.byKey(const Key('schoolCodeField')),
          'GREENVALLEY',
        );
        await tester.enterText(
          find.byKey(const Key('passwordField')),
          'SecretPass123!',
        );

        await _tapByKey(tester, 'signInButton');

        expect(logoutCalled, isTrue);
        expect(find.byKey(const Key('attendanceFeatureCard')), findsNothing);
        expect(
          find.textContaining('for Teachers and School Staff only'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Discovers schools by email and auto-fills single school code for Staff',
      (WidgetTester tester) async {
        final mockClient = MockClient((request) async {
          if (request.url.path == '/api/auth/discover-schools') {
            return http.Response(
              jsonEncode([
                {
                  'schoolId': 'sch-1',
                  'schoolCode': 'GREENVALLEY',
                  'schoolName': 'Green Valley High School',
                  'userType': 'Staff',
                },
              ]),
              200,
            );
          }
          return http.Response('Not found', 404);
        });

        final controller = AuthSessionController(
          apiClient: GatekeeperApiClient(
            baseUrl: AppConfig.defaultLocalBaseUrl,
            httpClient: mockClient,
          ),
        );

        await tester.pumpWidget(CampusGenAiUsersApp(controller: controller));
        await tester.enterText(
          find.byKey(const Key('emailField')),
          'teacher@greenvalley.edu',
        );
        await tester.tap(find.text('Find School'));
        await tester.pumpAndSettle();

        expect(
          find.text('Green Valley High School (GREENVALLEY) • Staff'),
          findsOneWidget,
        );
        final schoolField = tester.widget<TextFormField>(
          find.byKey(const Key('schoolCodeField')),
        );
        expect(schoolField.controller?.text, 'GREENVALLEY');
      },
    );
  });
}

Map<String, dynamic> _userPayload({
  required String userType,
  String? studentId,
  String? parentId,
  String? staffId,
}) {
  return {
    'userId': 'u-1',
    'schoolId': 'sch-1',
    'schoolCode': 'GREENVALLEY',
    'email': '${userType.toLowerCase()}@greenvalley.edu',
    'fullName': 'Test $userType',
    'userType': userType,
    'roles': [userType],
    'scopes': [
      'erp:students:read',
      'erp:attendance:read',
      'erp:attendance:write',
    ],
    'studentId': studentId,
    'parentId': parentId,
    'staffId': staffId,
  };
}

Map<String, dynamic> _authPayload({
  required String userType,
  String? studentId,
  String? parentId,
  String? staffId,
}) {
  return {
    'accessToken': 'jwt-access-token',
    'expiresAt': '2026-12-18T12:00:00Z',
    'refreshToken': 'refresh-token',
    'refreshTokenExpiresAt': '2026-12-31T12:00:00Z',
    'user': _userPayload(
      userType: userType,
      studentId: studentId,
      parentId: parentId,
      staffId: staffId,
    ),
  };
}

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

MockClient _createParentMockClient() {
  return MockClient((request) async {
    if (request.url.path == '/api/auth/login') {
      return http.Response(
        jsonEncode(_authPayload(userType: 'Parent', parentId: 'p-1')),
        200,
      );
    }
    if (request.url.path == '/api/auth/me') {
      return http.Response(
        jsonEncode(_userPayload(userType: 'Parent', parentId: 'p-1')),
        200,
      );
    }
    if (request.url.path == '/api/portal/parent/children') {
      return http.Response(
        jsonEncode([
          {
            'studentId': 's-1',
            'admissionNo': 'ADM-101',
            'fullName': 'Aarav Sharma',
            'className': 'Grade 10',
            'section': 'A',
            'rollNo': '12',
            'relationship': 'Father',
          },
        ]),
        200,
      );
    }
    if (request.url.path == '/api/portal/parent/children/s-1/timetable') {
      return http.Response(jsonEncode([]), 200);
    }
    if (request.url.path == '/api/portal/parent/children/s-1/results') {
      return http.Response(jsonEncode([]), 200);
    }
    if (request.url.path == '/api/auth/logout') {
      return http.Response('', 204);
    }
    return http.Response('Not found', 404);
  });
}

void main() {
  group('CampusGenAI App', () {
    testWidgets(
      'Login navigates to Home with header, side nav drawer, and Attendance card',
      (WidgetTester tester) async {
        final controller = AuthSessionController(
          apiClient: GatekeeperApiClient(
            baseUrl: AppConfig.defaultLocalBaseUrl,
            httpClient: _createParentMockClient(),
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

        // Home screen header, greeting, and Attendance-only feature card.
        expect(find.byKey(const Key('drawerButton')), findsOneWidget);
        expect(find.text('Hello, Test'), findsOneWidget);
        expect(find.byKey(const Key('attendanceFeatureCard')), findsOneWidget);
        expect(find.text('More features coming soon'), findsOneWidget);

        // Open side navigation drawer and sign out.
        await _tapByKey(tester, 'drawerButton');
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Test Parent'), findsOneWidget);

        await _tapByKey(tester, 'signOutButton');
        expect(find.byKey(const Key('signInButton')), findsOneWidget);
      },
    );

    testWidgets(
      'Attendance flow filters by section, toggles marks, and submits',
      (WidgetTester tester) async {
        final controller = AuthSessionController(
          apiClient: GatekeeperApiClient(
            baseUrl: AppConfig.defaultLocalBaseUrl,
            httpClient: _createParentMockClient(),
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

        // Open Attendance from Home feature card.
        await _tapByKey(tester, 'attendanceFeatureCard');
        expect(find.text('Grade 6 • Section A'), findsOneWidget);
        expect(find.byKey(const Key('classFilter')), findsOneWidget);
        expect(find.byKey(const Key('sectionChip-B')), findsOneWidget);

        // Switch section filter to B.
        await _tapByKey(tester, 'sectionChip-B');
        expect(find.text('Grade 6 • Section B'), findsOneWidget);

        // Mark first student Absent and second student Late.
        await _tapByKey(tester, 'status-stu-6-B-01-A');
        await _tapByKey(tester, 'status-stu-6-B-02-L');
        expect(find.textContaining('1 A • 1 L'), findsOneWidget);

        // Scroll back to top filter chips and verify live counts.
        await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
        await tester.pumpAndSettle();
        expect(find.text('Absent (1)'), findsOneWidget);
        expect(find.text('Late (1)'), findsOneWidget);

        // Submit attendance and confirm dialog.
        await _tapByKey(tester, 'submitAttendanceButton');
        await _tapByKey(tester, 'confirmSubmitButton');

        expect(find.text('Saved'), findsOneWidget);
      },
    );

    testWidgets(
      'Student login authenticates and lands on Home screen',
      (WidgetTester tester) async {
        final mockClient = MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            return http.Response(
              jsonEncode(_authPayload(userType: 'Student', studentId: 's-99')),
              200,
            );
          }
          if (request.url.path == '/api/auth/me') {
            return http.Response(
              jsonEncode(_userPayload(userType: 'Student', studentId: 's-99')),
              200,
            );
          }
          if (request.url.path == '/api/portal/student/timetable') {
            return http.Response(jsonEncode([]), 200);
          }
          if (request.url.path == '/api/portal/student/results') {
            return http.Response(jsonEncode([]), 200);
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
          'student@greenvalley.edu',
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

        expect(find.byKey(const Key('attendanceFeatureCard')), findsOneWidget);
        expect(find.text('Hello, Test'), findsOneWidget);
      },
    );

    testWidgets(
      'Rejects non-end-user Staff/Admin accounts cleanly',
      (WidgetTester tester) async {
        var logoutCalled = false;
        final mockClient = MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            return http.Response(
              jsonEncode(_authPayload(userType: 'SchoolAdmin')),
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
          'principal@greenvalley.edu',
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
          find.textContaining('for Parents and Students only'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Discovers schools by email and auto-fills single school code',
      (WidgetTester tester) async {
        final mockClient = MockClient((request) async {
          if (request.url.path == '/api/auth/discover-schools') {
            return http.Response(
              jsonEncode([
                {
                  'schoolId': 'sch-1',
                  'schoolCode': 'GREENVALLEY',
                  'schoolName': 'Green Valley High School',
                  'userType': 'Parent',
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
          'parent@greenvalley.edu',
        );
        await tester.tap(find.text('Find School'));
        await tester.pumpAndSettle();

        expect(
          find.text('Green Valley High School (GREENVALLEY) • Parent'),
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
}) {
  return {
    'userId': 'u-1',
    'schoolId': 'sch-1',
    'schoolCode': 'GREENVALLEY',
    'email': '${userType.toLowerCase()}@greenvalley.edu',
    'fullName': 'Test $userType',
    'userType': userType,
    'roles': [userType],
    'scopes': ['portal:timetable:read', 'portal:results:read'],
    'studentId': studentId,
    'parentId': parentId,
    'staffId': null,
  };
}

Map<String, dynamic> _authPayload({
  required String userType,
  String? studentId,
  String? parentId,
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
    ),
  };
}

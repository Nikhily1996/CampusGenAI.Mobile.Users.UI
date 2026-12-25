import 'dart:convert';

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

void main() {
  group('CampusGenAI End-User Auth App', () {
    testWidgets(
      'Parent login authenticates and displays 200 OK response',
      (WidgetTester tester) async {
        final mockClient = MockClient((request) async {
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

        final controller = AuthSessionController(
          apiClient: GatekeeperApiClient(
            baseUrl: 'http://10.0.2.2:5293',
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

        expect(find.byKey(const Key('authOkCard')), findsOneWidget);
        expect(find.text('Response: OK (200)'), findsOneWidget);
        expect(
          find.text('User authenticated via GET /api/auth/me'),
          findsOneWidget,
        );
        expect(find.text('Test Parent (Parent)'), findsOneWidget);

        await _tapByKey(tester, 'signOutButton');
        expect(find.byKey(const Key('signInButton')), findsOneWidget);
      },
    );

    testWidgets(
      'Student login authenticates and displays 200 OK response',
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
            baseUrl: 'http://10.0.2.2:5293',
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

        expect(find.text('Response: OK (200)'), findsOneWidget);
        expect(find.text('Test Student (Student)'), findsOneWidget);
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
            baseUrl: 'http://10.0.2.2:5293',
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
        expect(find.byKey(const Key('authOkCard')), findsNothing);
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
            baseUrl: 'http://10.0.2.2:5293',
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

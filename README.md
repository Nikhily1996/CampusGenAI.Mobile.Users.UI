# CampusGenAI Teacher App

Flutter mobile application (**Android & iOS**) for school teachers to sign in and manage daily classroom workflows such as marking student attendance.

For product scope, architecture, and styling rules, see:
- [AGENTS.md](AGENTS.md)
- [docs/PRODUCT.md](docs/PRODUCT.md)
- [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md)

---

## Local Development

### Prerequisites
- Flutter SDK (`3.50+` / Dart `3.14+`)
- JDK 17 (for Android builds)
- Android SDK (with NDK `28.2.13676358` if building Android)

### Running the App
```powershell
flutter pub get
flutter run
```

When running on a **physical Android phone** against your local GateKeeper API on port `5293`, forward the port over ADB:
```powershell
adb reverse tcp:5293 tcp:5293
```

### Environment / API Base URL
Configured in `lib/config/app_config.dart`:
- **Debug / local builds:** `http://localhost:5293`
- **Release / prod builds:** `AppConfig.defaultProdBaseUrl` (override via `--dart-define`)

```powershell
# Android emulator without `adb reverse`
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5293

# Production release build
flutter build apk --release --dart-define=API_BASE_URL=https://api.your-domain.com
```

### Analysis & Tests
```powershell
flutter analyze
flutter test
```

---

## GateKeeper API Contracts

All protected endpoints require the JWT access token returned from login:
```http
Authorization: Bearer <accessToken>
Content-Type: application/json
```

### Authentication
| Method | Endpoint | Purpose |
| :--- | :--- | :--- |
| `POST` | `/api/auth/discover-schools` | Discover matching schools for an email (`{ "email": "..." }`). |
| `POST` | `/api/auth/login` | Sign in with `{ "schoolCode", "email", "password" }`. |
| `POST` | `/api/auth/refresh` | Refresh tokens with `{ "schoolCode", "refreshToken" }`. |
| `GET` | `/api/auth/me` | Verify active Bearer session and fetch profile. |
| `POST` | `/api/auth/logout` | Revoke active refresh token. |

---

### Attendance APIs

#### 1. List School Classes
```http
GET /api/erp/schools/{schoolCode}/classes?academicYear=2026-2027
```
- **Path param:** `schoolCode` *(required)* — entered on the login page.
- **Query param:** `academicYear` *(optional)* — e.g. `2026-2027`.
- **Auth:** `Staff`, `Principal`, `VicePrincipal`, or `SchoolAdmin` (`erp:students:read`).

**Response (`200 OK`):**
```json
[
  {
    "classId": "a6d5702a-8b1e-4025-8903-37c1b70b4dc6",
    "className": "Grade 10",
    "section": "A",
    "academicYear": "2026-2027",
    "studentCount": 0
  }
]
```

#### 2. Get Class Attendance Details & Student Roster
```http
GET /api/attendance/classes/{classId}?date=2026-12-26
```
- **Path param:** `classId` *(required GUID)* — selected from the classes API.
- **Query param:** `date` *(optional, `YYYY-MM-DD`)* — defaults to today's UTC date if omitted.
- **Auth:** `erp:attendance:read`.

**Response (`200 OK`):**
```json
{
  "classId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
  "className": "Grade 10",
  "section": "A",
  "academicYear": "2026-2027",
  "attendanceDate": "2026-12-26",
  "takenByStaffId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
  "takenByName": "Priya Nair",
  "lastMarkedAt": "2026-12-26T14:45:01.171Z",
  "summary": {
    "totalStudents": 0,
    "markedCount": 0,
    "unmarkedCount": 0,
    "presentCount": 0,
    "absentCount": 0,
    "lateCount": 0,
    "excusedCount": 0
  },
  "students": [
    {
      "studentId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
      "admissionNo": "ADM-101",
      "rollNo": "01",
      "studentName": "Aarav Sharma",
      "attendanceId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
      "status": "Present",
      "remarks": null,
      "markedByStaffId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
      "markedByName": "Priya Nair",
      "markedAt": "2026-12-26T14:45:01.171Z"
    }
  ]
}
```

#### 3. Submit / Update Class Attendance
```http
PUT /api/attendance/classes
```
- **Auth:** `erp:attendance:write` (requires a `staffId` claim on the authenticated user).
- **UI statuses:** `Present` and `Absent` only (`Late` removed from the UI).

**Request Body:**
```json
{
  "classId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
  "attendanceDate": "2026-12-26",
  "students": [
    {
      "studentId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
      "status": "Present",
      "remarks": null
    }
  ]
}
```

**Response (`200 OK`):**
```json
{
  "classId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
  "attendanceDate": "2026-12-26",
  "processedCount": 1,
  "markedByStaffId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
  "markedByName": "Priya Nair",
  "markedAt": "2026-12-26T14:45:01.171Z"
}
```

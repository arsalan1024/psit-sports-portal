# 🏟️ PSIT Sports Booking Portal

A full-featured **Flutter + Firebase** sports facility booking system for Pranveer Singh Institute of Technology, Kanpur — designed to serve **3,000+ campus residents** with real-time availability, QR check-ins, and admin analytics.

---

## 📱 Features

### Student / Faculty
| Feature | Details |
|---|---|
| 🔐 Auth | Email registration restricted to `@psit.ac.in` |
| 🏟️ Facilities | Browse 8+ facilities with real-time availability |
| 📅 Booking | Calendar + hourly slot selection (6 AM – 10 PM) |
| 🔒 Conflict prevention | Firebase Transactions prevent double booking |
| 📲 QR Code | Auto-generated QR for facility entry check-in |
| 🔔 Notifications | Local + push reminders 1 hour before slot |
| 📋 My Bookings | Upcoming / completed / cancelled with tab view |
| ❌ Cancellation | Cancel up to 2 hours before, with reason |
| 👤 Profile | View bookings stats, department, roll number |

### Admin / Sports In-charge
| Feature | Details |
|---|---|
| 📊 Dashboard | Booking stats, charts by facility |
| 📋 All Bookings | Real-time stream of all bookings |
| 🏟️ Facility Management | Toggle availability per facility |
| 📢 Announcements | Push announcements (Cloud Firestore) |

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK `>=3.0.0`
- Firebase CLI: `npm install -g firebase-tools`
- Node.js 18+ (for Cloud Functions)
- FlutterFire CLI: `dart pub global activate flutterfire_cli`

### 1. Clone and Install
```bash
flutter pub get
```

### 2. Firebase Setup
```bash
# Login to Firebase
firebase login

# Create a new Firebase project named "psit-sports-portal"
firebase projects:create psit-sports-portal

# Configure Firebase in the Flutter project
flutterfire configure --project=psit-sports-portal
# This auto-generates lib/firebase_options.dart
```

### 3. Enable Firebase Services in Console
Go to [Firebase Console](https://console.firebase.google.com):
- ✅ **Authentication** → Email/Password
- ✅ **Cloud Firestore** → Create in Production mode
- ✅ **Firebase Storage** (for profile images)
- ✅ **Firebase Cloud Messaging** (push notifications)
- ✅ **Cloud Functions** (for auto-expiry + reminders)

### 4. Deploy Firestore Rules & Indexes
```bash
firebase deploy --only firestore:rules
firebase deploy --only firestore:indexes
```

### 5. Deploy Cloud Functions
```bash
cd functions
npm install
cd ..
firebase deploy --only functions
```

### 6. Seed Facility Data (Run Once)
In the app, if logged in as admin, call `FacilityService().seedFacilities()`.
Or use the Firebase Console to add facility documents.

### 7. Run the App
```bash
flutter run
```

---

## 🗂️ Project Structure

```
lib/
├── main.dart
├── firebase_options.dart
├── core/
│   ├── models/
│   │   └── models.dart          # UserModel, FacilityModel, BookingModel, TimeSlot
│   ├── services/
│   │   ├── auth_service.dart    # Firebase Auth wrapper
│   │   ├── booking_service.dart # Transactional slot booking
│   │   ├── facility_service.dart
│   │   └── notification_service.dart
│   ├── theme/
│   │   └── app_theme.dart       # PSIT brand colors + Material 3 theme
│   └── router/
│       └── app_router.dart      # GoRouter with auth guards
└── features/
    ├── auth/
    │   ├── providers/auth_provider.dart
    │   └── presentation/pages/
    │       ├── splash_page.dart
    │       ├── login_page.dart
    │       ├── register_page.dart
    │       └── forgot_password_page.dart
    ├── home/
    │   └── presentation/pages/home_page.dart
    ├── facilities/
    │   └── presentation/pages/facility_detail_page.dart
    ├── booking/
    │   └── presentation/pages/
    │       ├── booking_page.dart
    │       ├── booking_confirmation_page.dart
    │       └── my_bookings_page.dart
    ├── profile/
    │   └── presentation/pages/profile_page.dart
    ├── admin/
    │   └── presentation/pages/admin_dashboard_page.dart
    └── notifications/
        └── presentation/pages/notifications_page.dart

functions/
└── index.js                     # Cloud Functions (auto-expire, reminders, no-show)

firestore.rules                  # Security rules
firestore.indexes.json           # Composite indexes for scalable queries
```

---

## ⚡ Scalability Architecture

Built to handle **3,000+ concurrent campus users** reliably:

| Layer | Solution |
|---|---|
| **No double booking** | Firestore **Transactions** atomically reserve slots |
| **Real-time availability** | Firestore `snapshots()` streams, no polling |
| **Fast queries** | Composite **Firestore Indexes** on userId+date, facilityId+date |
| **State management** | **Riverpod** — autoDispose providers free memory when not in view |
| **Slot locks** | Separate `slot_locks` sharded collection (avoids document contention) |
| **Auto-cleanup** | Cloud Functions delete expired slot locks daily |
| **Booking limits** | Max **2 bookings per user per day** enforced server-side |
| **Security** | Firestore rules validate `@psit.ac.in` email + role-based writes |
| **Caching** | Hive local cache reduces repeated Firestore reads |
| **Connectivity** | `connectivity_plus` detects offline, shows user-friendly messages |

---

## 🏟️ Facilities Available

1. Main Cricket Ground
2. Football Field
3. Indoor Badminton Courts (4 courts)
4. Basketball Court
5. Table Tennis Room (6 tables)
6. Gymkhana
7. Volleyball Court
8. Athletics Track (400m)

---

## 👥 User Roles

| Role | Access |
|---|---|
| `student` | Browse, book, cancel own bookings |
| `faculty` | Same as student |
| `sportsIncharge` | Admin dashboard, manage facilities |
| `admin` | Full access including user management |

---

## 🔐 Booking Rules

- Operating hours: **6:00 AM – 10:00 PM** (7 days a week)
- Max **2 bookings per user per day**
- Cancellation allowed up to **2 hours before** the slot
- **No-shows** automatically marked after 30 minutes (via Cloud Function)
- All bookings generate a **QR code** for facility entry

---

## 📦 Key Packages Used

| Package | Purpose |
|---|---|
| `firebase_auth` | User authentication |
| `cloud_firestore` | Realtime database |
| `flutter_riverpod` | State management |
| `go_router` | Navigation + deep links |
| `table_calendar` | Date picker for booking |
| `qr_flutter` | QR code generation |
| `mobile_scanner` | QR code scanning (check-in) |
| `fl_chart` | Admin analytics charts |
| `cached_network_image` | Efficient image loading |
| `shimmer` | Loading skeletons |
| `flutter_local_notifications` | Booking reminders |
| `firebase_messaging` | Push notifications |
| `google_fonts` | Poppins typography |
| `animate_do` | Smooth UI animations |
| `hive_flutter` | Local caching |
| `connectivity_plus` | Network detection |

---

## 📞 Support

For issues, contact the PSIT IT Department or open an issue in the project repository.

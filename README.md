<div align="center">

# FieldTrack — Offline-First Shop Visit Tracker

**Every Visit Counts.**

[![Flutter](https://img.shields.io/badge/Flutter-3.35.0%20(FVM)-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%5E3.9.0-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![GetX](https://img.shields.io/badge/State%20Management-GetX-8A2BE2)](https://pub.dev/packages/get)
[![SQLite](https://img.shields.io/badge/Local%20DB-SQLite%20(sqflite)-003B57?logo=sqlite&logoColor=white)](https://pub.dev/packages/sqflite)
[![Architecture](https://img.shields.io/badge/Architecture-Offline--First-047857)](https://flutter.dev)

FieldTrack is an offline-first Flutter application built for field sales and merchandising agents who visit multiple shops throughout the day and need reliable, zero-data-loss visit logging regardless of network quality.

</div>

> **Important Note on Backend:** This project uses a local mock/stub API (`MockVisitApi`) rather than a live production server. No external API keys, credentials, or backend setup are required to run or test the application.

---

## 🎯 Problem Statement

Field agents frequently operate in areas with unstable, slow, or completely unavailable mobile data. Traditional online-only forms lose user input or block agents from recording visits when connectivity drops. FieldTrack solves this by treating the local SQLite database as the source of truth: every visit is persisted locally first and synchronized asynchronously when connectivity is available.

---

## ✨ Key Features

- **Offline-First Visit Logging:** Save visits immediately to SQLite without waiting for network connectivity.
- **Today's Visits Dashboard:** Greeting, formatted date, live online/offline status pill, summary metrics (Total, Synced, Pending, Failed), pull-to-refresh, and visit detail bottom sheet.
- **4-State Sync Lifecycle:** Clear visual badges for `Pending`, `Syncing`, `Synced`, and `Failed`.
- **Automatic & Manual Synchronization:**
  - Syncs pending visits on app launch when online.
  - Automatically triggers sync when connectivity is restored.
  - Supports manual **Sync Now** and individual **Retry** actions.
  - Periodic foreground retry with exponential backoff for failed attempts.
- **Shop Front Photo Attachments:** Capture via camera or pick from gallery, stored persistently in the app's documents directory so photos survive app restarts without requiring internet.
- **Built-in Simulation Controls:** Toggle Simulated Offline Mode and Mock API Failure Modes (`Always Succeed`, `Simulate Server Outage`, `Fail if Shop Name Contains "fail"`, `Intermittent Failures`) directly from the dashboard's tune/settings icon.

---

## 📸 Screenshots

| Today's Visits (Dashboard) | Log New Visit | Visit Details & Sync Diagnostics |
| :---: | :---: | :---: |
| *Placeholder: Add screenshot* | *Placeholder: Add screenshot* | *Placeholder: Add screenshot* |

---

## 📦 Download APK (Preview & Review) & Live Demo

- **Android Debug APK:** [Download FieldTrack APK](https://drive.google.com/file/d/15It-LlA1j-3R8ol0ik3BeZ7YJs4Xvq--/view?usp=sharing)
- **Screen Recording:** [Watch App Demo](https://drive.google.com/file/d/1XWHVJqtZLYjeD3UC-ePO27cY3BHuUlBv/view?usp=sharing)

---

## 🛠️ Tech Stack

| Category | Packages / Technologies |
| :--- | :--- |
| **Framework** | Flutter (`3.35.0`) & Dart (`3.9.0`) |
| **State Management** | GetX (`get`) |
| **Local Database** | SQLite (`sqflite`, `path`) |
| **Network Monitoring** | `connectivity_plus` |
| **Media & Storage** | `image_picker`, `path_provider` |
| **Utilities** | `uuid`, `intl` |
| **Testing** | `flutter_test`, `sqflite_common_ffi` |

---

## 🏗️ Architecture Overview

FieldTrack follows a clean feature-first layered architecture separating UI widgets from controllers, synchronization services, and SQLite persistence:

- **Presentation (`screens/`, `widgets/`):** Stateless Material 3 UI components observing reactive GetX state.
- **State (`controllers/`):** `VisitsController` and `LogVisitController` coordinate user interactions and form validation.
- **Sync Engine (`features/sync/services/`):** `SyncService` orchestrates `ConnectivityService`, `VisitRepository`, and `MockVisitApi`.
- **Data (`data/database/`, `repositories/`, `models/`):** `AppDatabase` manages SQLite initialization/migrations; `SqliteVisitRepository` encapsulates all SQLite queries.

---

## 🔄 Offline-First Data Flow & Synchronization

### Offline-First Data Flow

1. User submits the **Log New Visit** form.
2. `LogVisitController` validates inputs and writes the `Visit` immediately to SQLite with `sync_status = pending`.
3. The UI navigates back to **Today's Visits** and displays the new visit immediately.
4. If online, `SyncService` asynchronously attempts to upload the visit. If offline, the visit remains `Pending` safely on disk.

### Synchronization Workflow

1. **Pre-flight Guard:** `SyncService` prevents concurrent batch runs and duplicate per-visit uploads (`_inFlightVisitIds`).
2. **Connectivity Check:** Verifies an active network interface and basic reachability via `ConnectivityService`.
3. **Upload Attempt:** Marks the row `syncing` in SQLite, then calls `MockVisitApi.uploadVisit(visit)`.
4. **Confirmation:** Only after `MockVisitApi` returns a success timestamp does `SyncService` mark the visit `synced` and record `synced_at`.
5. **Failure Handling:** On any exception, `SyncService` marks the visit `failed`, increments `sync_attempts`, stores `last_sync_attempt` and `last_sync_error`, and **never** deletes the visit.

### 🔁 Retry Mechanism

- **Automatic Retry:** Triggered on app launch, connectivity restoration, and a 45-second foreground timer while active. Automatic retries for `Failed` visits respect an exponential backoff (`2s * 2^attempts`) and cap at 5 automatic attempts to avoid tight retry loops.
- **Manual Retry:** Users can tap **Retry** on any failed visit card, **Retry Sync Now** in the visit detail sheet, or **Sync Now** in the dashboard header.
- **Foreground vs. Background Sync Note:** FieldTrack performs synchronization in the foreground (on launch, connectivity restoration, and periodic foreground timer). Guaranteed OS-level background execution when the app is terminated (e.g., via WorkManager on Android or BGTaskScheduler on iOS) is intentionally omitted to keep dependencies focused for this assignment.

---

## 🗄️ Database Structure

Table: `visits` (SQLite `field_track.db`, version `1`)

| Column | Type | Notes |
| :--- | :--- | :--- |
| `id` | `TEXT PRIMARY KEY` | UUID v4 |
| `shop_name` | `TEXT NOT NULL` | Trimmed shop name |
| `outcome` | `TEXT NOT NULL` | Visit outcome label |
| `note` | `TEXT` | Optional multiline notes |
| `photo_path` | `TEXT` | Optional local file path |
| `created_at` | `TEXT NOT NULL` | UTC ISO-8601 timestamp |
| `updated_at` | `TEXT` | UTC ISO-8601 timestamp |
| `sync_status` | `TEXT NOT NULL` | `pending`, `syncing`, `synced`, `failed` |
| `sync_attempts` | `INTEGER NOT NULL DEFAULT 0` | Number of failed/attempted syncs |
| `last_sync_attempt` | `TEXT` | UTC ISO-8601 timestamp |
| `synced_at` | `TEXT` | UTC ISO-8601 timestamp |
| `last_sync_error` | `TEXT` | Most recent failure message |

---

## 📁 Project Folder Structure

```text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── routes/app_routes.dart
│   └── theme/app_theme.dart
├── core/
│   ├── constants/app_constants.dart
│   ├── services/
│   │   ├── connectivity_service.dart
│   │   └── photo_storage_service.dart
│   └── utils/date_utils.dart
├── data/
│   └── database/app_database.dart
└── features/
    ├── sync/services/
    │   ├── mock_visit_api.dart
    │   └── sync_service.dart
    └── visits/
        ├── controllers/
        │   ├── log_visit_controller.dart
        │   └── visits_controller.dart
        ├── models/visit.dart
        ├── repositories/visit_repository.dart
        ├── screens/
        │   ├── log_visit_screen.dart
        │   └── todays_visits_screen.dart
        └── widgets/
            ├── app_button.dart
            ├── app_text_field.dart
            ├── connectivity_banner.dart
            ├── empty_visits_state.dart
            ├── loading_indicator.dart
            ├── status_badge.dart
            ├── summary_metrics_grid.dart
            ├── sync_simulation_sheet.dart
            ├── visit_card.dart
            └── visit_detail_sheet.dart
test/
├── repositories/visit_repository_test.dart
├── services/sync_service_test.dart
└── widget_test.dart
```

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (`3.35.0` or compatible, managed via FVM or system PATH)
- Dart SDK (`3.9.0` or compatible)
- Xcode (for iOS) and/or Android Studio / Android SDK (for Android)

### Installation & Running

1. **Clone the repository and install dependencies**
   ```bash
   git clone https://github.com/RISHABH-SONII/Field-Tracker.git
   cd Field-Tracker
   fvm flutter pub get
   ```
   *(If not using FVM, run `flutter pub get`.)*

2. **Run the application**
   ```bash
   fvm flutter run
   ```
   Or specify a target device:
   ```bash
   fvm flutter devices
   fvm flutter run -d <device_id>
   ```

---

## 🧪 Running Tests & Analysis

Run automated tests:

```bash
fvm flutter test
```

Run static analysis:

```bash
fvm flutter analyze
```

---

## 📴 Simulating Offline Mode & API Failures

### How to Simulate Offline Mode

1. **In-App Simulation (Recommended):** Tap the **tune/settings** icon in the top-right of the Today's Visits screen and toggle **Simulate Offline Mode**.
2. **Device/Emulator:** Enable Airplane Mode or disable Wi-Fi/cellular data on your device or emulator.

### How to Simulate API Failures

Tap the **tune/settings** icon in the top-right of the Today's Visits screen and choose a **Mock API Behavior**:
- **Simulate Server Outage:** Fails all upload attempts with `503 Service Unavailable`.
- **Fail if Shop Name Contains "fail":** Fails uploads for shops whose name includes `"fail"` or `"error"`, allowing you to test partial batch success and individual retry.
- **Intermittent Failures (50%):** Randomly fails half of upload attempts with `504 Gateway Timeout`.

---

## ⚠️ Known Limitations

- Synchronization runs while the app is in the foreground; background sync while the app process is terminated is not implemented.
- Historical visits (from prior days) are preserved in SQLite but not yet surfaced in a separate history/archive screen.
- `MockVisitApi` simulates network latency and failures locally without persisting to a remote server.

---

## 🧭 What I Would Improve Next

- Add a **Visit History / Search** screen to browse and filter visits from previous days.
- Add OS-level background sync scheduling (`workmanager` / `BGTaskScheduler`) for guaranteed upload when the app is closed.
- Integrate a real REST/GraphQL client with multipart photo upload and auth token refresh.
- Add pagination for high-volume daily visit lists.

---

<div align="center">
  <sub>Built with Flutter &amp; GetX • Version <code>1.0.0+1</code></sub>
</div>

# RSSI Tracker — BLE Indoor Asset Tracking App

A Flutter companion app for a BLE RSSI indoor-positioning system. It reads live tag positions from **Firebase Realtime Database**, lets you name and manage tags, shows each tag on a floor-plan map, and triggers a buzzer/LED alert on the tag.

```
BLE tags ──► ESP32 anchors ──► MQTT ──► trilateration service ──► Firebase RTDB
                                                                       │
                                                              Flutter app (this repo)
```

---

## Features

- **Live tag list** — updates automatically from Firebase Realtime Database.
- **Add a tag by MAC address** — the app checks that the tag already exists in the database before saving its name.
- **Tag detail page** — floor-plan map, coordinates, zone, accuracy, RSSI, last-seen time and status.
- **Ring buzzer + LED** — runs for 10 seconds; the button is greyed out and disabled while ringing.
- **Rename / delete** — long-press a tag tile, or use the menu on the detail page.
- **Search and filters** — search by name/zone; filter by All / Active / Stale and by zone.
- **Automatic status** — a tag is Active if it reported within the last 60 minutes, otherwise Stale.
- **Demo mode repository** — `FakeTagRepository` lets you develop the UI without Firebase.

---

## Tech stack

| Layer | Technology |
|---|---|
| App | Flutter / Dart |
| Firebase | `firebase_core`, `firebase_database` (Realtime Database) |
| Backend | BLE RSSI trilateration pipeline (separate service) |
| Seeding | Node.js + `firebase-admin` (`seed.js`) |

---

## How it works

The positioning pipeline owns the live location data:

```
tags/{MAC}/location
```

The app owns the user-facing metadata:

```
tags/{MAC}/name      -> display name
tags/{MAC}/alert     -> buzzer + LED state
```

Only tags that have a **name** are shown in the list. A freshly seeded database therefore appears empty until you add and name a tag.

### Buzzer / LED

Pressing the ring button writes `alert: true`, then automatically writes `alert: false` after 10 seconds. The button is disabled during those 10 seconds.

> **Integration note:** the backend pipeline documents its buzzer downlink as
> `commands/buzz/{MAC}` with `{trigger, duration_ms, timestamp}`. If your firmware
> listens on that command node instead of `tags/{MAC}/alert`, update
> `FirebaseTagRepository.setAlert` to write the command payload as well.

---

## Data model

### `tags/{MAC}/location` — written by the positioning pipeline

```json
{
  "tag_id": "AA:BB:CC:DD:EE:FF",
  "x": 4.215,
  "y": 3.872,
  "vx": 0.124,
  "vy": -0.053,
  "confidence": 0.8912,
  "residuals": {
    "anchor_1": 0.312,
    "anchor_2": -0.184,
    "anchor_3": 0.245
  },
  "rmse_residual": 0.251,
  "gdop": 1.42,
  "raw_rssi": {
    "anchor_1": -64.0,
    "anchor_2": -71.0,
    "anchor_3": -68.0
  },
  "filtered_rssi": {
    "anchor_1": -65.2,
    "anchor_2": -70.4,
    "anchor_3": -67.8
  },
  "solver": "least_squares_huber",
  "last_updated": 1733035113.452
}
```

- `x`, `y` are metres on an **8 m × 6 m** grid.
- `last_updated` is Unix time in **seconds** (may contain decimals).
- Zones are derived from the coordinates: Zone A/B/C/D.

### `tags/{MAC}/name` and `tags/{MAC}/alert` — written by this app

```json
{
  "name": "Toolbox Tag",
  "alert": false
}
```

---

## Project structure

```
lib/
  main.dart                     App entry point + Firebase initialization
  firebase_options.dart         Generated Firebase project options
  data/
    tag_repository.dart         Repository contract
    firebase_tag_repository.dart Firebase Realtime Database implementation
    fake_tag_repository.dart    In-memory demo implementation
  models/
    tag.dart                    Tag model, zones and status
  pages/
    tags_page.dart              Tag list, search, filters
    add_tag_page.dart           Add tag by name + MAC
    tag_detail_page.dart        Map, details, ring button, rename/delete
  state/
    tag_store.dart              App state + ring timer
  theme/
    app_colors.dart
    app_theme.dart
  utils/
    time_ago.dart
  widgets/                      Reusable UI components
test/
  widget_test.dart
seed.js                         Demo data seeding script
database.rules.json             Realtime Database security rules
firebase.json                   Firebase CLI configuration
```

---

## Getting started

### Prerequisites

- Flutter SDK with **Dart 3.10+**
- A Firebase project with **Realtime Database** enabled
- Node.js 18+ (only for `seed.js`)
- Platform toolchain for your target (Windows, Android, or web)

### 1. Clone and install

```bash
git clone https://github.com/<your-username>/<your-repo>.git
cd <your-repo>
flutter pub get
```

### 2. Firebase configuration

This repo already contains `lib/firebase_options.dart` for the `blerssi` Firebase project.

If you are using your own Firebase project:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Then make sure the Realtime Database URL is correct in:

- `lib/firebase_options.dart`
- `lib/main.dart`

```dart
final database = FirebaseDatabase.instanceFor(
  app: Firebase.app(),
  databaseURL: 'https://YOUR-PROJECT-default-rtdb.REGION.firebasedatabase.app',
);
```

### 3. Database rules

The app needs to:

- read `tags/**`
- write the tag `name` and `alert` fields
- write `commands/**` if you use the pipeline's buzzer command node

Development rules used by this project:

```json
{
  "rules": {
    ".read": false,
    ".write": false,
    "tags": {
      ".read": true,
      ".write": true
    },
    "commands": {
      ".read": true,
      ".write": true
    }
  }
}
```

Deploy them with:

```bash
firebase deploy --only database --project blerssi
```

> These rules are permissive and intended for development. For production,
> restrict `tags` writes to `name` and `alert`, and add Firebase Auth / App Check.

### 4. Seed demo data (optional)

The seed script writes sample positions under `tags/{MAC}/location`.

1. Download a service account key from:
   **Firebase Console → Project settings → Service accounts → Generate new private key**
2. Save it as `serviceAccountKey.json` next to `seed.js`.
3. Run:

```bash
npm install
node seed.js --db https://blerssi-default-rtdb.asia-southeast1.firebasedatabase.app --count 5
```

Useful options:

```bash
node seed.js --clear          # delete existing tags/ first
node seed.js --target firestore
node seed.js --key ./serviceAccountKey.json
```

Seeded MAC addresses include:

```
AA:BB:CC:DD:EE:FF
AA:BB:CC:DD:EE:01
AA:BB:CC:DD:EE:02
AA:BB:CC:DD:EE:03
AA:BB:CC:DD:EE:04
```

### 5. Run the app

```bash
flutter run -d windows
flutter run -d chrome
flutter run -d <android-device-id>
```

---

## Usage

1. Tap the **+** button.
2. Enter a name and a MAC address that exists in the database.
3. Tap **Add Tag** — the app verifies `tags/{MAC}/location` exists, then saves the name.
4. Tap the tag in the list to open its detail page.
5. Tap the bell button to ring the buzzer/LED for 10 seconds.
6. Long-press a tag tile, or use the detail-page menu, to rename or delete it.

---


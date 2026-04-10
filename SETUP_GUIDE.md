# FeastIQ v2 — Setup Guide

## What changed from v1

| Area | Before | After |
|---|---|---|
| File structure | 1 file, 2,492 lines | 16 files across 6 folders |
| State management | Manual `loadData()` everywhere | Provider — data flows automatically |
| Validation | Silent fails | Inline error messages on every field |
| Delete confirmation | Instant delete | Confirm dialog before every delete |
| AI Assistant | 8 keyword if/else rules | Real Gemini AI with event context |
| Budget tracking | Total cost only | Visual progress bar + over-budget alert |
| Snackbars | Plain text | Coloured (green success, red error) |
| Tab persistence | Resets on tab switch | `IndexedStack` keeps state alive |

---

## Step 1 — Install Flutter packages

Open a terminal inside the `feastiq_upgraded` folder and run:

```bash
flutter pub get
```

This installs `provider` and `intl` (the two new packages).

---

## Step 2 — Get your free Gemini API key (AI Chat)

1. Go to **https://aistudio.google.com/app/apikey**
2. Sign in with any Google account
3. Click **"Create API Key"**
4. Copy the key
5. Open `lib/services/gemini_service.dart`
6. Find this line:
   ```dart
   static const String _apiKey = ''; // ← paste your Gemini key here
   ```
7. Paste your key between the quotes

**Free tier:** 1,500 requests/day — more than enough for personal use.

Without a key, the assistant still works with 7 built-in fallback responses.

---

## Step 3 — Get your free OpenWeatherMap key (Weather tab)

1. Go to **https://openweathermap.org/api**
2. Click **"Sign Up"** (free account)
3. Verify your email
4. Go to **API Keys** tab in your dashboard
5. Copy the default key
6. Open `lib/services/weather_service.dart`
7. Find this line:
   ```dart
   static const String apiKey = ''; // ← paste your key here
   ```
8. Paste your key between the quotes

**Note:** New keys take up to 2 hours to activate after sign-up.

---

## Step 4 — Run the app

```bash
flutter run
```

---

## Project structure

```
lib/
├── main.dart                        ← App entry, MultiProvider, navigation
├── models/
│   ├── event_model.dart
│   ├── task_model.dart
│   ├── vendor_model.dart
│   └── food_model.dart
├── database/
│   └── app_database.dart            ← All SQLite CRUD operations
├── services/
│   ├── weather_service.dart         ← OpenWeatherMap API
│   └── gemini_service.dart          ← Google Gemini AI
├── providers/
│   ├── events_provider.dart         ← Reactive state for events list
│   └── event_detail_provider.dart   ← Reactive state for one event
├── screens/
│   ├── dashboard_screen.dart
│   ├── events_screen.dart
│   ├── event_detail_screen.dart
│   └── assistant_screen.dart
└── widgets/
    ├── app_theme.dart               ← Colors + ThemeData
    └── common_widgets.dart          ← All reusable UI components
```

---

## Suggested next upgrades

1. **PDF export** — add `pdf` + `printing` packages, generate a summary PDF per event
2. **Local notifications** — add `flutter_local_notifications`, remind 1 day before event
3. **Dark mode** — add a `ThemeProvider`, toggle in settings
4. **Guest list manager** — new `guests` table, RSVP tracking per event
5. **Image picker** — add a cover photo per event using `image_picker`

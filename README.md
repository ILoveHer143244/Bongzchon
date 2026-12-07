# Bongzchon

An Android app for a lechon business: take orders, run cooking timers, track pig drop-offs and payments, and keep a history of finished orders. Built with Flutter. All data is stored on the phone (SQLite) — no server or internet needed.

## Features

- **Orders** — customer, date and time needed, delivery or pick-up (with address and delivery fee), pig from us or the customer's own pig, number of lechon and price, lamang-loob (Fried / Bopis / None), food package (₱1,500 / ₱2,500 / ₱3,500), desserts (cassava, kutsinta, puto, maja — any quantity), notes, and a down payment. The total is calculated live.
- **Saved customers** — pick a returning customer from a searchable list; add new ones right from the order form. Call or text them with one tap.
- **Order progress** — Pending → Cooking → Ready → **DONE**. Done orders move to **History** (can be moved back if pressed by mistake). Orders can also be cancelled.
- **Cooking timers** — choose the customer (and their order), set the cooking time, start now or schedule for later. Live countdown, pause, +10 min, and an alarm notification when done (even if the app is closed). Timers are sorted so the next one to finish is on top.
- **Pig drop-offs** — record who brought the customer's pig and when (plus weight). Orders still waiting for a pig are flagged.
- **Payments** — down payment, extra payments, "paid in full", and the remaining balance on every order.
- **Notifications** — timer alarms, "time to start cooking" for scheduled timers, and order reminders (30 min to 1 day before, set in Settings).
- **Home dashboard** — orders due today, late orders, what's cooking, pigs still missing, unpaid total.
- **Reports** — sales, payments received, lechon count, delivery vs pick-up, packages, desserts and lamang-loob totals for today / this week / month / year.
- **Settings** — font size (A- / A+), light / dark mode, default prices, order reminders, and **Backup & Restore**.

## Run it

1. Open the `app/` folder in Android Studio (or VS Code).
2. Run `flutter pub get` (Android Studio usually does this for you).
3. Start an emulator or plug in an Android phone with USB debugging on.
4. Press **Run**, or use `flutter run` in the `app/` folder.

To make an APK to install on the client's phone:

```
cd app
flutter build apk --release
```

The file is at `app/build/app/outputs/flutter-apk/app-release.apk`. Copy it to the phone and open it to install. The release build is signed with the debug key for now; set up your own signing key before publishing to the Play Store.

## Data and backups

Everything is saved in one SQLite file on the phone. Uninstalling the app or losing the phone loses the data, so **Settings → Back up data** creates a backup file and opens the share menu (save it to Google Drive, or send it to yourself on Messenger or email). **Restore from backup** brings it back on the same or a new phone. Before a restore, the app keeps a copy of the current data in its own folder, just in case.

## Project structure

```
app/
├── android/                  Android project (permissions, notification receivers, icons)
├── assets/images/logo.png    The logo at 1024×1024 (for printing, Facebook page, etc.)
├── lib/
│   ├── main.dart             Starts the app and sets up providers
│   ├── app.dart              MaterialApp, themes, font-size scaling
│   ├── config/               Theme colors and fixed choices (packages, reminders)
│   ├── database/             SQLite tables (database_helper.dart)
│   ├── models/               Customer, Order, OrderDessert, Payment, PigDelivery, CookingTimer
│   ├── services/             Database queries, notifications, backup, settings, reports
│   ├── providers/            App state (ChangeNotifier + provider package)
│   ├── screens/              One folder per screen
│   ├── widgets/              Shared pieces (logo, order card, timer card, pickers)
│   └── utils/                Money/date formatting, form validation, call/text
├── test/                     Model, database and screen tests
└── tool/render_icons_test.dart   Regenerates the app icons from the logo
```

## Tests

```
cd app
flutter test test/
```

The tests cover the order math, the database queries (on a real in-memory SQLite database), creating an order through the screens and marking it done, and every screen at the biggest font size on a small phone screen.

## Changing the logo

The logo is drawn in code in `lib/widgets/lechon_logo.dart`. After changing it, regenerate the launcher icons and `logo.png`:

```
cd app
flutter test tool/render_icons_test.dart
```

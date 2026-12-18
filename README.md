# LendBook

LendBook is an Android app, made with Flutter, that keeps a **record of loans between two people**. It also has a **personal cash book** that works offline.

> **LendBook does NOT send, receive or hold real money.** Payments happen outside the app (cash or bank transfer). The app only records them, so both people see the same information.

This is a university coursework project.

## The problem

People forget how much they lent or borrowed, partial payments are hard to track, and it feels awkward to remind a friend to pay you back.

With LendBook, the borrower sends a request, the lender accepts it, and both people follow the same record until the loan is paid.

## Features

**Loans**
- Find a lender by username and send a loan request with an amount, due date and note
- The lender accepts or rejects the request; the borrower can cancel it while it is pending
- Pay back all at once or little by little; the lender confirms each payment
- See the remaining amount, a progress bar and the payment history
- The lender marks the loan as paid when nothing is left to pay
- "I Lent" and "I Borrowed" tabs with search by username

**Reminders and notifications**
- Notifications inside the app for requests, answers, payments and reminders
- The lender can send a reminder with one tap
- The borrower's phone shows reminders 3 days before, 1 day before and on the due date

**Cash book (offline)**
- Add, edit and delete income and expenses
- Swipe to delete, with undo
- Balance, total income and total expenses

**Account and dashboard**
- Register and log in with email and password, or with Google
- Dashboard with the cash balance, "I owe", "Owed to me" and the next loans due

### Loan status

```
pending --> accepted --> paid
        --> rejected
        --> deleted (the borrower cancelled the request)
```

## Screenshots

_Screenshots will be added soon._

| Dashboard | Cash Book | Loans |
|:---:|:---:|:---:|
| _coming soon_ | _coming soon_ | _coming soon_ |

| New Loan Request | Loan Detail | Notifications |
|:---:|:---:|:---:|
| _coming soon_ | _coming soon_ | _coming soon_ |

<!-- To add one: save it as docs/screenshots/dashboard.png and replace
     "_coming soon_" with ![Dashboard](docs/screenshots/dashboard.png) -->

## Tech stack

| Purpose | Technology |
|---|---|
| App | Flutter / Dart |
| Login | Firebase Authentication (email/password and Google) |
| Online database | Cloud Firestore |
| Offline storage | Hive |
| State management | Provider (ChangeNotifier) |
| Reminders on the phone | flutter_local_notifications |
| Offline check | connectivity_plus |
| Date and money format | intl |

The project uses only the free Firebase Spark plan.

## Architecture

The app follows MVVM. Each layer only talks to the next one:

```
Screen  ->  Provider  ->  Service  ->  Firestore / Hive
 (UI)       (state and     (data
             rules)         access)
```

- **Screens** show the data and react to taps. They never call Firebase or Hive directly.
- **Providers** hold the state, check the rules (for example, only the lender can accept a loan) and tell the screens to rebuild.
- **Services** read and save the data, and turn technical errors into friendly messages.

Firestore security rules are in [`firestore.rules`](firestore.rules).

## Offline feature

| | Works offline? | Where the data is saved |
|---|---|---|
| Cash book | Yes, fully | On the phone (Hive) |
| Loan reminders that are already scheduled | Yes | On the phone |
| Loan requests, payments and notifications | No, they need internet | Cloud Firestore |

You need internet to log in the first time. When the phone is offline, the loan screens show a banner, and actions such as sending a request are blocked with a clear message. Each user only sees their own cash book, even if two people share one phone.

## How to run

You need:
- [Flutter](https://docs.flutter.dev/get-started/install) with Dart 3.14.2 or newer
- Android SDK 37
- A phone or emulator with Android 7.0 or newer and Google Play services

```bash
git clone https://github.com/Wimu22/lendbook.git
cd lendbook
flutter pub get
flutter run
```

### Use your own Firebase project

1. Create a project in the [Firebase Console](https://console.firebase.google.com).
2. Turn on **Authentication** (Email/Password and Google) and **Cloud Firestore**.
3. Run `flutterfire configure` to create the Firebase config files.
4. Add your SHA-1 key to the Android app in Firebase. Google sign-in needs it.
5. Publish the rules from `firestore.rules` in the Firestore **Rules** tab.

### Check the code

```bash
flutter analyze
flutter test
```

### Change the app icon

Replace the images in `assets/icon/`, then run:

```bash
dart run flutter_launcher_icons
```

## Folder structure

```
lib/
  main.dart      Starts Firebase, Hive and the providers
  models/        Data classes with toMap() and fromMap()
  services/      Talk to Firebase, Hive and phone notifications
  providers/     Hold the state and call the services
  screens/       The pages of the app
  widgets/       Reusable parts, e.g. LoanCard and BalanceHeader
  utils/         Theme, formatters, validators and constants
test/            Unit and widget tests
assets/icon/     App icon images
android/         Android project
firestore.rules  Firestore security rules
```

## Not included

Real money transfers, interest calculation, chat and push notifications between phones are not part of this app.

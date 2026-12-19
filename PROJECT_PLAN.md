# LendBook – Project Plan

This file describes the whole app. Read it before every task so each piece fits the full plan.
Only build the task you are asked to build. Tick tasks as done ( [x] ) when finished.

---

## 1. About the app

LendBook is a Flutter mobile app that keeps a **record of loans between two people** and has a **personal cash book**.

- The app does **NOT** send, receive or handle real money. Payments happen outside the app (cash, bank transfer).
  The app only records them so both people see the same information.
- Project area: Entertainment and Lifestyle (personal finance / lifestyle).

### Problem
People forget how much they lent or borrowed, partial payments are hard to track,
and lenders feel awkward reminding borrowers.

### Solution
- The borrower sends a loan request to the lender inside the app.
- The lender accepts or rejects it.
- The borrower repays all at once or little by little. The lender confirms each payment.
- The app reminds the borrower before the due date, so the lender doesn't have to.
- Each user also has a private cash book (income and expenses) that works offline.

---

## 2. Tech stack

| Purpose | Technology |
|---|---|
| App | Flutter / Dart |
| Login | Firebase Authentication (email/password + Google) |
| Online backend / database | Cloud Firestore |
| Offline storage | Hive (no code generation, data saved as Maps) |
| State management | Provider (ChangeNotifier) |
| Reminders | flutter_local_notifications (scheduled on the phone) |
| Dates / money format | intl |
| Offline check | connectivity_plus |

Firebase plan: **free Spark plan only**. No Cloud Functions, no FCM push between phones.

---

## 3. Architecture (MVVM)

```
Screen (UI)  ->  Provider (state + logic)  ->  Service (data access)  ->  Firestore / Hive
```

```
lib/
  main.dart
  models/      Data classes with toMap() / fromMap()
  services/    Talk to Firebase Auth, Firestore, Hive, notifications
  providers/   ChangeNotifier classes that hold state and call services
  screens/     UI pages
  widgets/     Reusable custom widgets (e.g. LoanCard, BalanceHeader)
  utils/       Validators, formatters, constants
```

Rule: screens never call Firebase or Hive directly.

---

## 4. Screens

Login and Register (do not count toward the 5 required screens), then:

1. **Dashboard** – cash balance, total I owe, total owed to me, recent loans
2. **Cash Book** (offline) – balance at top, list of income/expenses, add/edit/delete, swipe to delete
3. **Loans List** – two tabs: "I Lent" and "I Borrowed", status label, search/filter
4. **New Loan Request** – search lender by username, amount, due date, note, with validation
5. **Loan Detail** – amounts, progress, payment history, accept/reject, add/confirm payment, mark as paid, send reminder
6. **Notifications** – loan updates and reminders, mark as read

Navigation: bottom navigation bar with Dashboard, Cash Book, Loans, Notifications.
New Loan Request and Loan Detail open on top of it.

---

## 5. Data

### Firestore (online)

**users/{uid}**
- uid, username (lowercase, unique), displayName, email, createdAt

**loans/{loanId}**
- borrowerId, borrowerUsername
- lenderId, lenderUsername
- participants: [borrowerId, lenderId]  (used for queries and security rules)
- amount, paidAmount (sum of confirmed payments)
- dueDate, note
- status: `pending` | `accepted` | `rejected` | `paid`
- createdAt

**loans/{loanId}/payments/{paymentId}**
- amount, date, confirmed (true/false), createdAt

**notifications/{notificationId}**
- toUserId, fromUserId, fromUsername, loanId
- type: `request` | `accepted` | `rejected` | `payment` | `confirmed` | `paid` | `reminder`
- message, isRead, createdAt

### Hive (offline, on the phone)

Box **cash_entries**, each entry saved as a Map:
- id, userId, title, amount, type (`income` | `expense`), date, note
- userId = the owner's uid, so users sharing one phone only see their own entries

Balance = total income − total expenses.

---

## 6. Rules of the loan flow

```
pending --(lender accepts)--> accepted --(fully paid + lender marks paid)--> paid
pending --(lender rejects)--> rejected
pending --(borrower cancels)--> deleted
```

- Only the **borrower** creates a request and can cancel it while it is `pending`.
- Only the **lender** can accept, reject, confirm payments and mark as paid.
- The borrower adds payments (confirmed = false). The lender confirms them, which updates `paidAmount`.
- The borrower can delete their own payment while it is not confirmed.
- Remaining amount = amount − paidAmount. "Mark as paid" is only allowed when remaining is 0.
- Each important action creates a notification document for the other user.
- The lender can tap **Send reminder** on an accepted loan, which creates a `reminder` notification.

### Local reminders (on the borrower's phone)
The lender accepts on *their* phone, so reminders are scheduled on the **borrower's** phone
when the borrower's app loads their loans:
- For each `accepted` loan, cancel old reminders for that loan and schedule new ones:
  3 days before, 1 day before, and on the due date (e.g. 9:00 AM).
- When a loan becomes `paid`, cancel its reminders.

---

## 7. UI design

Style: Material 3, light mode only, clean and simple. Follow Material Design guidelines.
All colours, text styles and formats live in ONE place: `lib/utils/app_theme.dart` and `lib/utils/formatters.dart`.
Screens must use the theme, never hard-coded colours.

### Colours
| Use | Colour |
|---|---|
| Primary (brand): app bar, main buttons, FAB, selected nav item, BalanceHeader background | `#BF0000` |
| Primary dark (pressed states, gradient end) | `#8C0000` |
| Primary light (chips, selected backgrounds, light highlights) | `#FDECEC` |
| Background / cards | `#FFFFFF` (page background `#F7F7F7` so white cards stand out) |
| Text main / secondary | `#1F1F1F` / `#6B6B6B` |
| Income, Paid, success | `#2E7D32` (green) |
| Expense amounts | `#BF0000` with a "−" sign and down-arrow icon |
| Pending, due soon | `#F9A825` (amber) |
| Accepted / active | `#1565C0` (blue) |
| Rejected / cancelled | `#9E9E9E` (grey) |

Because the brand colour is red, never show meaning with colour alone: always add a sign (+ / −),
an icon, or a text label (e.g. status chip "Pending").

### Look and feel
- White text on `#BF0000` backgrounds.
- Cards: white, rounded corners (16), light shadow, 16 padding.
- Buttons: filled `#BF0000` with white text, rounded (12). Secondary buttons: outlined red.
- Inputs: outlined text fields, rounded (12), red border when focused.
- Icons: Material icons, consistent across the app.
- Every list has an empty state (icon + short message) and a loading indicator.

### Formats
- Currency: Sri Lankan Rupee, shown as `Rs. 5,000.00` (thousand separators, 2 decimals).
- Date: `2026 December 20` (intl pattern `yyyy MMMM d`).
- Reminder time: 9:00 AM.

---

## 8. Validation and errors

- Amount must be a number greater than 0.
- Due date must be in the future.
- Username must exist and cannot be your own.
- Title required for cash entries.
- Username on register: required, lowercase letters/numbers/underscore, must be unique.
- Show friendly messages (SnackBar) for: no internet, user not found, failed save, login errors.

---

## 9. Firestore security rules (summary)

- users: any logged-in user can read (needed for username search); a user can only write their own document.
- loans: only users in `participants` can read/update; only the borrower can create (with themselves as borrower).
- payments: only the loan's participants can read/write.
- notifications: a user can read/update only notifications where toUserId == their uid; logged-in users can create.

---

## 10. Out of scope (do NOT build)

- Real money transfers or bank/payment integration
- Push notifications between phones (FCM / Cloud Functions)
- Interest calculation, chat, profile photos, admin panel
- iOS-specific setup

---

## 11. Development plan (one task = one prompt = one commit + push)

### Day 1 – Sat 12 Dec – Setup and login
- [x] 1.1 Project rules (CLAUDE.md), this plan, Git and GitHub
- [x] 1.2 Connect Firebase (FlutterFire), add packages, create folder structure, initialise Firebase and Hive in main.dart, create app_theme.dart and formatters.dart (section 7)
- [x] 1.3 UserModel, AuthService, AuthProvider
- [x] 1.4 Register and Login screens (email/password) with validation; save user with unique username in Firestore
- [x] 1.5 Google sign-in (ask for a username the first time)
- [x] 1.6 Main shell with bottom navigation and placeholder screens; logout

### Day 2 – Sun 13 Dec – Cash book (offline)
- [x] 2.1 CashEntry model and CashService (Hive)
- [x] 2.2 CashProvider (add, edit, delete, balance)
- [x] 2.3 Cash Book screen with BalanceHeader widget and list
- [x] 2.4 Add/Edit entry form with validation; swipe to delete with undo

### Day 3 – Mon 14 Dec – Loan requests
- [x] 3.1 Loan model and LoanService (create, load my loans)
- [x] 3.2 LoanProvider
- [x] 3.3 New Loan Request screen (username search, amount, due date, note)
- [x] 3.4 Loans List screen with "I Lent" / "I Borrowed" tabs and search
- [x] 3.5 Firestore security rules (firestore.rules file)

### Day 4 – Tue 15 Dec – Loan detail and payments
- [x] 4.1 LoanCard custom widget with progress bar
- [x] 4.2 Loan Detail screen: accept, reject, cancel
- [x] 4.3 Payment model; add, confirm and delete payments; update paidAmount
- [x] 4.4 Mark as paid

### Day 5 – Wed 16 Dec – Notifications and dashboard
- [x] 5.1 NotificationModel, NotificationService; create notifications on loan actions
- [x] 5.2 Notifications screen; Send reminder button
- [x] 5.3 Local scheduled reminders (flutter_local_notifications)
- [x] 5.4 Dashboard screen

### Day 6 – Thu 17 Dec – Errors, polish, release
- [x] 6.1 Internet/error handling review across the app
- [x] 6.2 UI polish: colours, icons, empty states, loading indicators
- [x] 6.3 App name and icon; README for GitHub
- [x] 6.4 Release keystore, release SHA-1 in Firebase, release APK
- [x] 6.5 Test cases (docs/TEST_CASES.md) and unit tests
- [ ] 6.6 Do the test cases on a phone, fill in the results, and take screenshots

### After coding
- 18–19 Dec: report, diagrams, demo video, slides, Google Drive links
- 20 Dec: submit

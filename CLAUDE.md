# LendBook – Project Rules
This is my university coursework (Flutter mobile app). I have a viva, so I must understand all code.

## About the app
LendBook records loans between two users and has a personal offline cash book.
The app does NOT handle real money. It only keeps records.
PROJECT_PLAN.md describes the whole app: screens, data, rules, UI design and the task list.

## Coding rules
- Write simple, beginner-friendly code. Clarity is more important than clever code.
- State management: Provider with ChangeNotifier only.
- Local storage: Hive WITHOUT code generation. Save data as Maps using toMap() and fromMap().
- Firestore: use simple .get(), .add(), .update(), .delete(). No complex streams.
- Architecture: MVVM. Folders: lib/models, lib/services, lib/providers, lib/screens, lib/widgets, lib/utils.
  Screens never call Firebase or Hive directly. Screen -> Provider -> Service -> Firebase/Hive.
- Follow the UI design in PROJECT_PLAN.md section 7. Use the theme, never hard-coded colours.
- One class per file. Clear names. Short comments explaining WHY, not obvious things.
- Use normal Flutter Material widgets. Do not add extra packages without asking me first.
- Only use free Firebase features (Spark plan). No Cloud Functions, no FCM push.
- Always handle errors with try/catch and show friendly messages to the user.

## Workflow for every task
0. Read PROJECT_PLAN.md before every task.
1. Do only the task I ask. Do not build future features.
2. Run `flutter analyze` and fix any errors.
3. Explain what you did in simple English: which files changed and what each one does.
4. Tick the task as done ( [x] ) in PROJECT_PLAN.md.
5. Commit with a clear message (e.g. "Add cash book screen with Hive storage") and push to GitHub.

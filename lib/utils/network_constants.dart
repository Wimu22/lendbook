/// Shared values for saving data online.
class NetworkConstants {
  /// How long to wait for Firestore to confirm a save.
  /// Without a working connection Firestore waits FOREVER (it keeps the save
  /// in a queue on the phone), so the spinner would never stop.
  static const Duration saveTimeout = Duration(seconds: 15);

  /// Shown when [saveTimeout] is over. We can't say "it failed": Firestore
  /// may still send the queued save later, and trying again at once could
  /// save the same thing twice.
  static const String slowSaveMessage =
      'Your internet is slow, so we could not confirm this was saved. '
      'It may still go through. Please refresh and check before trying again.';
}

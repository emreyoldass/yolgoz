/// Availability state of the Supabase backend for the current session.
enum BackendStatus {
  /// Supabase is configured, initialized, and authenticated for backend calls.
  available,

  /// Supabase is unconfigured, failed to initialize, or could not sign in.
  unavailable,
}

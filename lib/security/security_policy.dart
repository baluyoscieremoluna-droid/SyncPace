/// SyncPace security guidance adapted from Claude's policy draft.
/// This is a user-facing notice, not a substitute for server-side controls.
class SyncPaceSecurityPolicy {
  static const String version = '2026-12-08-v1';
  static const String title = 'Security and privacy';
  static const List<String> notices = [
    'Keep your password and verification links private. SyncPace staff should never ask you to disclose them.',
    'Use a unique, strong password and keep your device and operating system updated.',
    'Sign out when using a shared device and report activity you do not recognize.',
    'Your tasks, notes, focus sessions, and wellness check-ins are personal records. Admin access must not be used to browse them.',
    'SyncPace records selected sign-in and security events to help protect accounts. Audit records should not contain passwords, tokens, or private study content.',
    'Report suspected account compromise, lost devices, suspicious links, or unexpected changes through Report a security concern.',
  ];
}

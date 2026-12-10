import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/firestore_account_service.dart';

import '../../app_state.dart';
import '../../db/db_service.dart';
import '../../ui/sync_ui.dart';
import '../../ui/forest_scene_painter.dart';

// ----------------------------------------------------------
// SYNCPACE AUTH THEME
// ----------------------------------------------------------

Future<void> _recordAuthAuditSafely({
  required String event,
  required String result,
  String? uid,
  String? firebaseUid,
  Map<String, Object?> metadata = const {},
}) async {
  try {
    await DbService.instance.recordAuditEvent(
      event: event,
      result: result,
      uid: uid,
      firebaseUid: firebaseUid,
      metadata: metadata,
    );
  } catch (_) {
    // Audit failures must not interrupt authentication.
  }
}

Color _authPrimary(BuildContext context) => context.syncPalette.button;

Color _authOnPrimary(BuildContext context) => context.syncPalette.buttonText;

Color _authBackground(BuildContext context) => context.syncPalette.background;

Color _authAccent(BuildContext context) => context.syncPalette.accent;

Color _authTint(BuildContext context) => context.syncPalette.nested;

Color _authInk(BuildContext context) => context.syncPalette.ink;

Color _authSubtle(BuildContext context) => context.syncPalette.subtle;

const Color _authForestText = Color(0xFFEDF3EF);
const Color _authForestSubtle = Color(0xFFC4D8CC);

class _AuthBackground extends StatelessWidget {
  const _AuthBackground({
    required this.child,
    this.welcome = false,
    this.solid = false,
  });

  final Widget child;
  final bool welcome;
  final bool solid;
  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!solid)
            const CustomPaint(
              painter: ForestScenePainter(scene: 0),
            ),
          if (solid) ColoredBox(color: context.syncPalette.background),
          child,
        ],
      ),
    );
  }
}
// WELCOME SCREEN
// ----------------------------------------------------------

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _pageAnimating = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openAuth(BuildContext context, {required bool signUp}) {
    Navigator.push(
      context,
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, animation, secondaryAnimation) =>
            AuthScreen(signUp: signUp),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            child,
      ),
    );
  }

  Future<void> _nextPage() async {
    if (_pageAnimating) return;

    if (_currentPage == 0) {
      setState(() => _pageAnimating = true);

      try {
        await _pageController.nextPage(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
        );
      } finally {
        if (mounted) {
          setState(() => _pageAnimating = false);
        }
      }
    } else {
      _openAuth(context, signUp: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ink = _authInk(context);
    final subtle = _authSubtle(context);
    final accent = _authAccent(context);

    return Scaffold(
      backgroundColor: _authBackground(context),
      body: _AuthBackground(
        welcome: true,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(25, 18, 25, 22),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: accent,
                          size: 21,
                        ),
                        const SizedBox(width: 9),
                        Text(
                          'SyncPace',
                          style: TextStyle(
                            color: ink,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        onPageChanged: (page) {
                          setState(() => _currentPage = page);
                        },
                        children: const [
                          _WelcomeSlide(
                            illustration: _NatureIllustration(
                              mainIcon: Icons.spa_rounded,
                              secondaryIcon: Icons.local_florist_rounded,
                              smallIcon: Icons.auto_awesome_rounded,
                            ),
                            eyebrow: 'A LITTLE SPACE TO GROW',
                            title: 'Find your rhythm.',
                            description:
                                'Make time for your studies, your goals, '
                                'and the little moments that make life yours.',
                          ),
                          _WelcomeSlide(
                            illustration: _NatureIllustration(
                              mainIcon: Icons.local_florist_rounded,
                              secondaryIcon: Icons.eco_rounded,
                              smallIcon: Icons.wb_twilight_rounded,
                            ),
                            eyebrow: 'STUDY WELL. LIVE WELL.',
                            title: 'Make room to bloom.',
                            description: 'Build gentle routines, stay focused, '
                                'and create a healthier balance one day at a time.',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(2, (index) {
                        final selected = _currentPage == index;

                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: selected ? 25 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: selected
                                ? accent
                                : accent.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(20),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 25),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _pageAnimating ? null : _nextPage,
                        style: FilledButton.styleFrom(
                          backgroundColor: _authPrimary(context),
                          foregroundColor: _authOnPrimary(context),
                          padding: const EdgeInsets.symmetric(vertical: 19),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(17),
                          ),
                        ),
                        child: Text(
                          _currentPage == 0 ? 'Continue' : 'Get Started',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    TextButton(
                      onPressed: () => _openAuth(context, signUp: false),
                      child: Text(
                        'Already have an account? Log in',
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      'Study smart. Live balanced.',
                      style: TextStyle(
                        color: subtle,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeSlide extends StatelessWidget {
  const _WelcomeSlide({
    required this.illustration,
    required this.eyebrow,
    required this.title,
    required this.description,
  });

  final Widget illustration;
  final String eyebrow;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(),
        illustration,
        const SizedBox(height: 30),
        Text(
          eyebrow,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _authAccent(context),
            fontSize: 10,
            letterSpacing: 2,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _authInk(context),
            fontSize: 31,
            height: 1.15,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 13),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _authSubtle(context),
              fontSize: 14,
              height: 1.65,
            ),
          ),
        ),
        const Spacer(),
      ],
    );
  }
}

class _NatureIllustration extends StatelessWidget {
  const _NatureIllustration({
    required this.mainIcon,
    required this.secondaryIcon,
    required this.smallIcon,
  });

  final IconData mainIcon;
  final IconData secondaryIcon;
  final IconData smallIcon;

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF315C45);
    const leaf = Color(0xFF79A887);
    const mint = Color(0xFFDCEDE1);
    const cream = Color(0xFFF7F5E9);

    return SizedBox(
      height: 290,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 230,
            height: 190,
            decoration: BoxDecoration(
              color: mint,
              borderRadius: BorderRadius.circular(38),
            ),
          ),
          Positioned(
            left: 28,
            top: 28,
            child: CircleAvatar(
              radius: 34,
              backgroundColor: cream,
              child: Icon(secondaryIcon, size: 35, color: leaf),
            ),
          ),
          Positioned(
            right: 28,
            top: 42,
            child: CircleAvatar(
              radius: 29,
              backgroundColor: forest,
              child: Icon(smallIcon, size: 29, color: cream),
            ),
          ),
          CircleAvatar(
            radius: 58,
            backgroundColor: cream,
            child: Icon(mainIcon, size: 66, color: forest),
          ),
        ],
      ),
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.signUp});

  final bool signUp;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({
    super.key,
    required this.username,
    this.avatar = 'male',
  });

  final String username;
  final String avatar;

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  bool _busy = false;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _resendEmail() async {
    setState(() => _busy = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please log in again to request verification.');
      }

      await user.sendEmailVerification();

      await _recordAuthAuditSafely(
        event: 'verification_email_resent',
        result: 'success',
        firebaseUid: user.uid,
      );

      if (mounted) {
        _showMessage('Verification email sent. Please check your inbox.');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        _showMessage(e.message ?? 'Could not resend verification email.');
      }
    } catch (e) {
      if (mounted) {
        _showMessage(
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkVerification() async {
    setState(() => _busy = true);

    try {
      var firebaseUser = FirebaseAuth.instance.currentUser;

      if (firebaseUser == null) {
        throw Exception('Your session expired. Please log in again.');
      }

      await firebaseUser.reload();

      firebaseUser = FirebaseAuth.instance.currentUser;

      if (firebaseUser == null || !firebaseUser.emailVerified) {
        if (mounted) {
          _showMessage(
            'Your email is not verified yet. '
            'Please check your inbox and try again.',
          );
        }
        return;
      }

      await FirestoreAccountService.instance.ensureVerifiedAccount(
        firebaseUser: firebaseUser,
        username: widget.username,
      );

      final user = await DbService.instance.getOrCreateFirebaseUser(
        firebaseUid: firebaseUser.uid,
        email: firebaseUser.email ?? '',
        username: widget.username,
        avatar: widget.avatar,
      );

      await appState.login(user);

      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        _showMessage(e.message ?? 'Could not verify your account.');
      }
    } catch (e) {
      if (mounted) {
        _showMessage(
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';

    return Scaffold(
      backgroundColor: _authBackground(context),
      body: _AuthBackground(
        solid: true,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(26),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      height: 110,
                      width: 110,
                      decoration: BoxDecoration(
                        color: _authTint(context),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.mark_email_unread_outlined,
                        size: 55,
                        color: _authAccent(context),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Verify your email',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _authInk(context),
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'We sent a verification link to:',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _authInk(context),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      email,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _authAccent(context),
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Open the email from Firebase and tap its '
                      'verification link. Then return here and '
                      'confirm your verification.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _authInk(context),
                        height: 1.7,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _busy ? null : _checkVerification,
                        style: FilledButton.styleFrom(
                          backgroundColor: _authPrimary(context),
                          foregroundColor: _authOnPrimary(context),
                          padding: const EdgeInsets.symmetric(vertical: 19),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: _busy
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                "I've Verified My Email",
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _busy ? null : _resendEmail,
                      child: Text(
                        'Resend Verification Email',
                        style: TextStyle(
                          color: _authAccent(context),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              await FirebaseAuth.instance.signOut();

                              if (context.mounted) {
                                Navigator.of(context).popUntil(
                                  (route) => route.isFirst,
                                );
                              }
                            },
                      child: Text(
                        'Back to Welcome Screen',
                        style: TextStyle(color: _authSubtle(context)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();

  final _email = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();

  final String _avatar = 'male';

  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _forgotPassword() async {
    String enteredIdentifier = '';

    final identifier = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Reset Password'),
          content: TextField(
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            onChanged: (value) {
              enteredIdentifier = value.trim();
            },
            decoration: const InputDecoration(
              labelText: 'Enter your username or email',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, enteredIdentifier);
              },
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );

    if (!mounted || identifier == null || identifier.trim().isEmpty) {
      return;
    }

    String message;

    try {
      final email = identifier.contains('@')
          ? identifier.trim().toLowerCase()
          : await DbService.instance.findFirebaseEmailByUsername(
              identifier.trim(),
            );

      if (!mounted) return;

      if (email == null) {
        message = 'Username not found. Please try using your registered email.';
      } else {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
        message = 'Password reset email sent to $email.';
      }
    } on FirebaseAuthException catch (e) {
      message = e.message ?? 'Could not send the reset email.';
    } catch (e) {
      message = e.toString().replaceFirst('Exception: ', '');
    }

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Password Reset'),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  // --------------------------------------------------------
  // AUTHENTICATION
  // --------------------------------------------------------

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;

    setState(() => _busy = true);

    try {
      final username = _username.text.trim();
      final password = _password.text;

      if (widget.signUp) {
        final email = _email.text.trim().toLowerCase();

        final credential =
            await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        final firebaseUser = credential.user;

        if (firebaseUser == null) {
          throw Exception('Firebase could not identify your account.');
        }

        await firebaseUser.updateDisplayName(username);

        await DbService.instance.getOrCreateFirebaseUser(
          firebaseUid: firebaseUser.uid,
          email: email,
          username: username,
          avatar: _avatar,
        );

        try {
          await firebaseUser.sendEmailVerification();
        } catch (e) {
          debugPrint('Verification email sending failed: $e');
        }

        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => VerificationScreen(
              username: username,
              avatar: _avatar,
            ),
          ),
        );

        return;
      }

      // LOGIN: accept either username or email.
      final loginIdentifier = username;

      final email = loginIdentifier.contains('@')
          ? loginIdentifier.toLowerCase()
          : await DbService.instance.findFirebaseEmailByUsername(
              loginIdentifier,
            );

      if (email == null) {
        _showMessage(
          'Username not found. Please try signing in with your email.',
        );
        return;
      }

      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      await credential.user?.reload();

      final firebaseUser = FirebaseAuth.instance.currentUser;

      if (firebaseUser == null) {
        throw Exception('Firebase could not identify your account.');
      }

      final savedUsername = firebaseUser.displayName?.trim();

      final resolvedUsername = savedUsername != null && savedUsername.isNotEmpty
          ? savedUsername
          : (loginIdentifier.contains('@')
              ? email.split('@').first
              : loginIdentifier);

      if (!firebaseUser.emailVerified) {
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => VerificationScreen(
              username: resolvedUsername,
            ),
          ),
        );

        return;
      }

      await FirestoreAccountService.instance.ensureVerifiedAccount(
        firebaseUser: firebaseUser,
        username: resolvedUsername,
      );

      final user = await DbService.instance.getOrCreateFirebaseUser(
        firebaseUid: firebaseUser.uid,
        email: firebaseUser.email ?? email,
        username: resolvedUsername,
      );

      await appState.login(user);

      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = 'This email is already registered. Please log in.';
          break;
        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;
        case 'user-not-found':
          message = 'No account was found with those credentials.';
          break;
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Incorrect email/username or password.';
          break;
        case 'weak-password':
          message = 'Your password is too weak.';
          break;
        case 'too-many-requests':
          message = 'Too many attempts. Please try again later.';
          break;
        default:
          message = e.message ?? 'Authentication failed.';
      }

      if (mounted) {
        _showMessage(message);
      }
    } catch (e) {
      if (mounted) {
        _showMessage(
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // --------------------------------------------------------
  // FIELD DECORATION
  // --------------------------------------------------------

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    final palette = context.syncPalette;
    final accent = palette.accent;
    final isDark = context.isSyncDark;

    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: palette.subtle,
        fontWeight: FontWeight.w500,
      ),
      floatingLabelStyle: TextStyle(
        color: accent,
        fontWeight: FontWeight.w700,
      ),
      prefixIcon: Icon(icon, color: accent),
      suffixIcon: suffixIcon,
      suffixIconColor: palette.subtle,
      filled: true,
      fillColor: Color.lerp(
        palette.nested,
        palette.card,
        isDark ? 0.12 : 0.20,
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 17,
        vertical: 18,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: palette.line,
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: accent,
          width: 1.8,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.error,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.error,
          width: 1.5,
        ),
      ),
    );
  }
  // BUILD
  // --------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final signUp = widget.signUp;

    return Scaffold(
      backgroundColor: _authBackground(context),
      body: _AuthBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top navigation
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 20, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _busy ? null : () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: _authForestText,
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'SyncPace',
                      style: TextStyle(
                        color: _authForestText,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 42),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            signUp ? 'Create your account' : 'Welcome back!',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _authForestText,
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            signUp
                                ? 'Start building a healthier study-life balance.'
                                : 'Log in to continue your SyncPace journey.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _authForestSubtle,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Form card
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  context.syncCard,
                                  Color.lerp(
                                    context.syncCard,
                                    context.syncCard2,
                                    context.isSyncDark ? 0.18 : 0.10,
                                  )!,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(
                                color: context.syncPalette.accent.withValues(
                                  alpha: context.isSyncDark ? 0.30 : 0.22,
                                ),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: context.isSyncDark ? 0.20 : 0.07,
                                  ),
                                  blurRadius: 28,
                                  offset: const Offset(0, 12),
                                ),
                                BoxShadow(
                                  color: context.syncPalette.accent.withValues(
                                    alpha: context.isSyncDark ? 0.045 : 0.025,
                                  ),
                                  blurRadius: 18,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Form(
                              key: _form,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    signUp ? 'Sign Up' : 'Log In',
                                    style: TextStyle(
                                      color: _authInk(context),
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 20),

                                  // Email

// Username (required for both login and sign-up)
                                  TextFormField(
                                    controller: _username,
                                    autocorrect: false,
                                    textCapitalization: TextCapitalization.none,
                                    style: TextStyle(color: _authInk(context)),
                                    decoration: _fieldDecoration(
                                      label: signUp
                                          ? 'Username'
                                          : 'Username or email',
                                      icon: Icons.person_outline_rounded,
                                    ),
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().length < 3) {
                                        return 'At least 3 characters';
                                      }
                                      return null;
                                    },
                                  ),

// Email (sign-up only)
                                  if (signUp) ...[
                                    const SizedBox(height: 15),
                                    TextFormField(
                                      controller: _email,
                                      keyboardType: TextInputType.emailAddress,
                                      autocorrect: false,
                                      style:
                                          TextStyle(color: _authInk(context)),
                                      decoration: _fieldDecoration(
                                        label: 'Gmail / Email address',
                                        icon: Icons.email_outlined,
                                      ),
                                      validator: (value) {
                                        final email = value?.trim() ?? '';

                                        if (email.isEmpty ||
                                            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                                .hasMatch(email)) {
                                          return 'Enter a valid email address';
                                        }

                                        return null;
                                      },
                                    ),
                                  ],

                                  // Password
                                  const SizedBox(height: 18),
                                  TextFormField(
                                    controller: _password,
                                    obscureText: _hidePassword,
                                    autocorrect: false,
                                    style: TextStyle(
                                      color: _authInk(context),
                                    ),
                                    decoration: _fieldDecoration(
                                      label: 'Password',
                                      icon: Icons.lock_outline_rounded,
                                      suffixIcon: IconButton(
                                        onPressed: () {
                                          setState(() {
                                            _hidePassword = !_hidePassword;
                                          });
                                        },
                                        icon: Icon(
                                          _hidePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Please enter your password';
                                      }
                                      if (value.length < 6) {
                                        return 'Password must be at least 6 characters';
                                      }
                                      return null;
                                    },
                                  ),

                                  // Forgot Password (login only)
                                  if (!signUp) ...[
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed:
                                            _busy ? null : _forgotPassword,
                                        child: Text(
                                          'Forgot Password?',
                                          style: TextStyle(
                                            color: _authAccent(context),
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],

                                  const SizedBox(height: 8),

                                  // Submit button
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed: _busy ? null : _submit,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: _authPrimary(context),
                                        foregroundColor:
                                            _authOnPrimary(context),
                                        disabledBackgroundColor:
                                            _authPrimary(context).withValues(
                                          alpha: 0.5,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 17,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(15),
                                        ),
                                        elevation: 1,
                                      ),
                                      child: _busy
                                          ? SizedBox(
                                              height: 20,
                                              width: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: _authOnPrimary(context),
                                              ),
                                            )
                                          : Text(
                                              signUp
                                                  ? 'Create Account'
                                                  : 'Log In',
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                    ),
                                  ),

                                  const SizedBox(height: 17),

                                  // Switch between login and signup
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          signUp
                                              ? 'Already have an account?'
                                              : 'New to SyncPace?',
                                          style: TextStyle(
                                            color: _authSubtle(context),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: _busy
                                            ? null
                                            : () {
                                                Navigator.pushReplacement(
                                                  context,
                                                  PageRouteBuilder<void>(
                                                    transitionDuration:
                                                        Duration.zero,
                                                    reverseTransitionDuration:
                                                        Duration.zero,
                                                    pageBuilder: (
                                                      context,
                                                      animation,
                                                      secondaryAnimation,
                                                    ) =>
                                                        AuthScreen(
                                                      signUp: !signUp,
                                                    ),
                                                    transitionsBuilder: (
                                                      context,
                                                      animation,
                                                      secondaryAnimation,
                                                      child,
                                                    ) =>
                                                        child,
                                                  ),
                                                );
                                              },
                                        child: Text(
                                          signUp ? 'Log In' : 'Sign Up',
                                          style: TextStyle(
                                            color: _authAccent(context),
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Study smart. Live balanced.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _authForestSubtle,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

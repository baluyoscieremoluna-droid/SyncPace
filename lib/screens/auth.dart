import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../app_state.dart';
import '../db/db_service.dart';

// ----------------------------------------------------------
// SYNCPACE AUTH COLORS
// ----------------------------------------------------------

const Color _mint = Color(0xFFA8DCC5);
const Color _mintDark = Color(0xFF65B99A);
const Color _cream = Color(0xFFFFF9F0);
const Color _coral = Color(0xFFED806B);
const Color _text = Color(0xFF373936);
const Color _muted = Color(0xFF898B85);

// ----------------------------------------------------------
// SHARED AUTH BACKGROUND
// Used by Welcome, Login, and Sign Up.
// ----------------------------------------------------------

class _AuthBackground extends StatelessWidget {
  const _AuthBackground({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_mint, _cream],
        ),
      ),
      child: child,
    );
  }
}

// ----------------------------------------------------------
// WELCOME SCREEN
// ----------------------------------------------------------

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _openAuth(BuildContext context, {required bool signUp}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AuthScreen(signUp: signUp),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _AuthBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    height: 150,
                    width: 150,
                    decoration: BoxDecoration(
                      color: _cream.withValues(alpha: 0.85),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _mintDark.withValues(alpha: 0.18),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.pets_rounded,
                      size: 78,
                      color: _mintDark,
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'SyncPace',
                    style: TextStyle(
                      color: _text,
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Study smart. Live balanced.',
                    style: TextStyle(
                      color: _text,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Your little companion for a healthier '
                    'study-life balance.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _muted,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 42),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _openAuth(
                        context,
                        signUp: true,
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _coral,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 17),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        elevation: 2,
                      ),
                      child: const Text(
                        'Get Started',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => _openAuth(
                      context,
                      signUp: false,
                    ),
                    child: const Text(
                      'Already have an account? Log in',
                      style: TextStyle(
                        color: _text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------
// LOGIN AND SIGN-UP SCREEN
// ----------------------------------------------------------

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.signUp});

  final bool signUp;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();

  final _email = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();

  String _avatar = 'male';

  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  // --------------------------------------------------------
  // AUTHENTICATION
  // --------------------------------------------------------

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;

    setState(() => _busy = true);

    try {
      final email = _email.text.trim().toLowerCase();
      final password = _password.text;

      UserCredential credential;

      if (widget.signUp) {
        credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        await credential.user?.updateDisplayName(
          _username.text.trim(),
        );
      } else {
        credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }

      final firebaseUser = credential.user;

      if (firebaseUser == null) {
        throw Exception('Firebase could not identify your account.');
      }

      final user = await DbService.instance.getOrCreateFirebaseUser(
        firebaseUid: firebaseUser.uid,
        email: firebaseUser.email ?? email,
        username: widget.signUp ? _username.text.trim() : null,
        avatar: _avatar,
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
        case 'weak-password':
          message = 'Your password is too weak.';
          break;
        case 'user-not-found':
        case 'invalid-credential':
        case 'wrong-password':
          message = 'Incorrect email or password.';
          break;
        case 'network-request-failed':
          message = 'Please check your internet connection.';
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
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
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
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: _mintDark),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: _mintDark.withValues(alpha: 0.25),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: _mintDark,
          width: 1.7,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: _coral),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: _coral,
          width: 1.5,
        ),
      ),
    );
  }

  // --------------------------------------------------------
  // AVATAR SELECTOR
  // Keeps the existing male/female database values.
  // --------------------------------------------------------

  Widget _avatarOption({
    required String value,
    required String label,
    required IconData icon,
  }) {
    final selected = _avatar == value;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _avatar = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: selected ? _mint.withValues(alpha: 0.35) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? _mintDark : const Color(0xFFE9E9E3),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 29,
                backgroundColor: selected ? _mint : _cream,
                child: Icon(
                  icon,
                  size: 34,
                  color: _text,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                label,
                style: TextStyle(
                  color: _text,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
              if (selected) ...[
                const SizedBox(height: 5),
                const Icon(
                  Icons.check_circle_rounded,
                  color: _mintDark,
                  size: 18,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------
  // BUILD
  // --------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final signUp = widget.signUp;

    return Scaffold(
      backgroundColor: Colors.transparent,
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
                        color: _text,
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'SyncPace',
                      style: TextStyle(
                        color: _text,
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
                          const Icon(
                            Icons.pets_rounded,
                            color: _mintDark,
                            size: 48,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            signUp ? 'Create your account' : 'Welcome back!',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _text,
                              fontSize: 27,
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
                              color: _muted,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Form card
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: _cream,
                              borderRadius: BorderRadius.circular(25),
                              boxShadow: [
                                BoxShadow(
                                  color: _text.withValues(alpha: 0.09),
                                  blurRadius: 22,
                                  offset: const Offset(0, 9),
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
                                    style: const TextStyle(
                                      color: _text,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 20),

                                  // Email
                                  TextFormField(
                                    controller: _email,
                                    keyboardType: TextInputType.emailAddress,
                                    autocorrect: false,
                                    decoration: _fieldDecoration(
                                      label: 'Email address',
                                      icon: Icons.email_outlined,
                                    ),
                                    validator: (value) {
                                      final email = value?.trim() ?? '';

                                      if (email.isEmpty ||
                                          !RegExp(
                                            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                          ).hasMatch(email)) {
                                        return 'Enter a valid email address';
                                      }

                                      return null;
                                    },
                                  ),

                                  // Username
                                  if (signUp) ...[
                                    const SizedBox(height: 15),
                                    TextFormField(
                                      controller: _username,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      decoration: _fieldDecoration(
                                        label: 'Username',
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
                                  ],

                                  // Password
                                  const SizedBox(height: 15),
                                  TextFormField(
                                    controller: _password,
                                    obscureText: _hidePassword,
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
                                          color: _muted,
                                        ),
                                      ),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.length < 6) {
                                        return 'At least 6 characters';
                                      }

                                      return null;
                                    },
                                  ),

                                  // Avatar selection
                                  if (signUp) ...[
                                    const SizedBox(height: 22),
                                    const Text(
                                      'Choose your avatar',
                                      style: TextStyle(
                                        color: _text,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 11),
                                    Row(
                                      children: [
                                        _avatarOption(
                                          value: 'male',
                                          label: 'Male',
                                          icon: Icons.face_rounded,
                                        ),
                                        const SizedBox(width: 12),
                                        _avatarOption(
                                          value: 'female',
                                          label: 'Female',
                                          icon: Icons.face_3_rounded,
                                        ),
                                      ],
                                    ),
                                  ],

                                  const SizedBox(height: 25),

                                  // Submit button
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed: _busy ? null : _submit,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: _coral,
                                        foregroundColor: Colors.white,
                                        disabledBackgroundColor:
                                            _coral.withValues(alpha: 0.5),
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
                                          ? const SizedBox(
                                              height: 20,
                                              width: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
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
                                          style: const TextStyle(
                                            color: _muted,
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
                                                  MaterialPageRoute(
                                                    builder: (_) => AuthScreen(
                                                      signUp: !signUp,
                                                    ),
                                                  ),
                                                );
                                              },
                                        child: Text(
                                          signUp ? 'Log In' : 'Sign Up',
                                          style: const TextStyle(
                                            color: _mintDark,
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
                              color: _text,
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

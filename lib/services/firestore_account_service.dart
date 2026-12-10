import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreAccountService {
  FirestoreAccountService._();

  static final FirestoreAccountService instance =
      FirestoreAccountService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Creates a default Client profile for a newly verified account.
  /// Existing profiles are preserved. Admin access remains controlled
  /// exclusively by Firebase Custom Claims.
  Future<void> ensureVerifiedAccount({
    required User firebaseUser,
    required String username,
  }) async {
    if (!firebaseUser.emailVerified) {
      throw StateError('Please verify your email before continuing.');
    }

    final email = (firebaseUser.email ?? '').trim().toLowerCase();
    if (email.isEmpty) {
      throw StateError('Your verified account has no email address.');
    }

    final tokenResult = await firebaseUser.getIdTokenResult(true);
    final claims = tokenResult.claims ?? const <String, dynamic>{};
    final isAdmin =
        claims['role']?.toString().toLowerCase() == 'admin';

    // Admin access is based on the verified Firebase Custom Claim.
    // Admins do not need a Firestore account profile to sign in.
    if (isAdmin) {
      return;
    }

    final accountRef =
        _firestore.collection('users').doc(firebaseUser.uid);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(accountRef);

      if (snapshot.exists) {
        final data = snapshot.data() ?? <String, dynamic>{};
        final savedEmail =
            (data['email'] as String? ?? '').trim().toLowerCase();

        if (savedEmail != email) {
          throw StateError(
            'Your account profile does not match your verified email. '
            'Please contact the administrator.',
          );
        }

        if (data['accountStatus'] != 'active') {
          throw StateError(
            'Your account is not active. Please contact the administrator.',
          );
        }

        // Never overwrite an existing role or account profile here.
        return;
      }


      transaction.set(accountRef, {
        'firebaseUid': firebaseUser.uid,
        'email': email,
        'username': username.trim(),
        'role': 'client',
        'accountStatus': 'active',
        'emailVerified': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}

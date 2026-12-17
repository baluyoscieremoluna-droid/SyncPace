import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreSecurityAlertService {
  FirestoreSecurityAlertService._();

  static final FirestoreSecurityAlertService instance =
      FirestoreSecurityAlertService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _collection = 'security_alerts';

  static const List<String> categories = [
    'Someone used my account',
    'Lost or stolen device',
    'Suspicious message or link',
    'Unexpected account or data change',
    'Other security concern',
  ];

  Future<User> _requireVerifiedUser() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || !user.emailVerified) {
      throw StateError('Verified account required.');
    }

    return user;
  }

  Future<void> _requireVerifiedAdmin() async {
    final user = await _requireVerifiedUser();
    final token = await user.getIdTokenResult(true);
    final claims = token.claims ?? const <String, dynamic>{};

    if (claims['role'] != 'admin') {
      throw StateError('Administrator permission required.');
    }
  }

  /// Sends a security report to Firestore.
  /// The server timestamp is validated by Firestore Security Rules.
  Future<String> submitIncident({
    required String localIncidentId,
    required String category,
    required String description,
  }) async {
    final user = await _requireVerifiedUser();

    if (!categories.contains(category)) {
      throw ArgumentError('Invalid incident category.');
    }

    final cleanDescription = description
        .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '')
        .trim();

    if (cleanDescription.isEmpty || cleanDescription.length > 1000) {
      throw ArgumentError('Invalid incident description.');
    }

    final cleanLocalId = localIncidentId.trim();

    if (cleanLocalId.isEmpty ||
        cleanLocalId.length > 256 ||
        !cleanLocalId.startsWith('security_incident::') ||
        cleanLocalId.contains('/')) {
      throw ArgumentError('Invalid local incident reference.');
    }

    final document = await _firestore.collection(_collection).add({
      'firebaseUid': user.uid,
      'category': category,
      'description': cleanDescription,
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
      'localIncidentId': cleanLocalId,
    });

    return document.id;
  }

  /// A client can retrieve only reports belonging to their Firebase UID.
  Future<List<Map<String, Object?>>> getMyIncidents() async {
    final user = await _requireVerifiedUser();

    final snapshot = await _firestore
        .collection(_collection)
        .where('firebaseUid', isEqualTo: user.uid)
        .get();

    return _convertAndSort(snapshot.docs);
  }

  /// Only a verified administrator can retrieve all security reports.
  Future<List<Map<String, Object?>>> getAdminIncidents() async {
    await _requireVerifiedAdmin();

    final snapshot = await _firestore.collection(_collection).get();

    return _convertAndSort(snapshot.docs);
  }

  /// Only a verified administrator can change report status.
  Future<void> updateIncidentStatus({
    required String incidentId,
    required String status,
  }) async {
    await _requireVerifiedAdmin();

    if (!{'open', 'investigating', 'closed'}.contains(status)) {
      throw ArgumentError('Invalid incident status.');
    }

    final user = FirebaseAuth.instance.currentUser!;

    await _firestore.collection(_collection).doc(incidentId).update({
      'status': status,
      'reviewedByFirebaseUid': user.uid,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }

  List<Map<String, Object?>> _convertAndSort(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    final reports = documents.map((document) {
      final data = Map<String, Object?>.from(document.data());
      final createdAt = data['createdAt'];

      data['id'] = document.id;

      if (createdAt is Timestamp) {
        data['createdAt'] = createdAt.millisecondsSinceEpoch;
      }

      final reviewedAt = data['reviewedAt'];

      if (reviewedAt is Timestamp) {
        data['reviewedAt'] = reviewedAt.millisecondsSinceEpoch;
      }

      return data;
    }).toList();

    reports.sort((a, b) {
      final first = a['createdAt'] is int ? a['createdAt'] as int : 0;
      final second = b['createdAt'] is int ? b['createdAt'] as int : 0;
      return second.compareTo(first);
    });

    return reports;
  }
}

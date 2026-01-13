import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseService {
  FirebaseService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseAuth get auth => _auth;
  FirebaseFirestore get firestore => _firestore;

  CollectionReference<Map<String, dynamic>> companyCollection(
    String companyId,
    String collection,
  ) {
    return _firestore.collection('companies').doc(companyId).collection(collection);
  }

  Future<void> signOut() => _auth.signOut();

  // TODO: Add auth helpers (owner sign-in, staff session creation) once flows are centralized.
  // TODO: Add a dev-only seed routine for TestCo + test users (owner@test.com, manager@test.com).
  // TODO: Ensure dev seeding is gated to debug builds and never runs in production.
}

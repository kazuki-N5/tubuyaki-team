import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'credit_service.g.dart';

@riverpod
class CreditService extends _$CreditService {
  @override
  Stream<int> build() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(0);
    
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .map((doc) => (doc.data()?['credits'] as num?)?.toInt() ?? 0);
  }
}

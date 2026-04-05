import 'dart:developer' as dev;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

part 'auth_notifier.g.dart';

@riverpod
class AuthNotifier extends _$AuthNotifier {
  @override
  Stream<User?> build() {
    return FirebaseAuth.instance.authStateChanges();
  }

  Future<void> signInWithEmail(String email, String password) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      dev.log('Email Sign-In Success: $email', name: 'Auth');
    } catch (e) {
      dev.log('Email Sign-In Failed: $e', name: 'Auth', error: e);
      rethrow;
    }
  }

  Future<void> signUpWithEmail(String email, String password) async {
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      dev.log('Email Sign-Up Success: $email', name: 'Auth');
    } catch (e) {
      dev.log('Email Sign-Up Failed: $e', name: 'Auth', error: e);
      rethrow;
    }
  }

  Future<void> signInWithGoogle() async {
    try {
      // 最新の 7.x 仕様に基づいたサインインフロー
      final GoogleSignInAccount? googleUser = await GoogleSignIn.instance.authenticate();
      
      // キャンセル時は null が返るので処理を中断
      if (googleUser == null) {
        dev.log('Google Sign-In Canceled by user', name: 'Auth');
        return;
      }

      // 7.x では authentication は Future ではなく同期的なプロパティ（getter）です
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      
      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);
      dev.log('Google Sign-In Success: ${googleUser.email}', name: 'Auth');
    } catch (e) {
      dev.log('Google Sign-In Failed: $e', name: 'Auth', error: e);
      rethrow;
    }
  }

  Future<void> signInWithApple() async {
    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final OAuthCredential credential = OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);
      dev.log('Apple Sign-In Success', name: 'Auth');
    } catch (e) {
      dev.log('Apple Sign-In Failed: $e', name: 'Auth', error: e);
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
      await FirebaseAuth.instance.signOut();
      dev.log('Sign-Out Success', name: 'Auth');
    } catch (e) {
      dev.log('Sign-Out Failed: $e', name: 'Auth', error: e);
      rethrow;
    }
  }
}

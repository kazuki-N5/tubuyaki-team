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

  /// ログインと新規登録を統合したメソッド
  Future<void> signInOrSignUpWithEmail(String email, String password) async {
    try {
      // 1. まずはログインを試みる
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      dev.log('Unified Email Auth: Sign-In Success ($email)', name: 'Auth');
    } on FirebaseAuthException catch (e) {
      // 2. ログインに失敗した際、もし「認証情報が正しくない（未登録の可能性）」なら新規登録を試す
      // ※ 最近のFirebaseではセキュリティ上の理由でエラーコードが `invalid-credential` に統合されるため
      // 登録済みかどうかを「新規登録を試みる」ことで判別します
      if (e.code == 'invalid-credential' || e.code == 'user-not-found') {
        try {
          dev.log('Unified Email Auth: Attempting Sign-Up for new user ($email)', name: 'Auth');
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
          dev.log('Unified Email Auth: Sign-Up Success ($email)', name: 'Auth');
        } on FirebaseAuthException catch (signUpError) {
          // もし「既に登録済み」と出た場合は、最初のログイン失敗の原因は「パスワード間違い」だったことが確定する
          if (signUpError.code == 'email-already-in-use') {
            dev.log('Unified Email Auth: Password Incorrect for existing user ($email)', name: 'Auth');
            throw 'パスワードが間違っています。';
          }
          dev.log('Unified Email Auth: Sign-Up Failed (${signUpError.code})', name: 'Auth');
          rethrow;
        }
      } else {
        dev.log('Unified Email Auth: Sign-In Error (${e.code})', name: 'Auth');
        rethrow;
      }
    } catch (e) {
      dev.log('Unified Email Auth: Unknown Error', name: 'Auth', error: e);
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

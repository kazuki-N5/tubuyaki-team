import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../application/auth_notifier.dart';

class LoginPage extends HookConsumerWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emailController = useTextEditingController();
    final passwordController = useTextEditingController();
    final isLoading = useState(false);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 認証処理を共通化
    Future<void> performAuth(Future<void> Function() authTask) async {
      if (isLoading.value) return;

      isLoading.value = true;

      try {
        await authTask();

        if (context.mounted) {
          // 成功時の1秒間の成功通知
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  const Text('ログインに成功しました'),
                ],
              ),
              backgroundColor: Colors.green.shade600,
              duration: const Duration(seconds: 1), // 1秒間
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          // 失敗時のエラー表示
          String message = 'エラーが発生しました';
          if (e.toString().contains('user-not-found')) {
            message = 'ユーザーが見つかりません';
          }
          if (e.toString().contains('wrong-password')) {
            message = 'パスワードが間違っています';
          }
          if (e.toString().contains('email-already-in-use')) {
            message = 'このメールアドレスは既に使用されています';
          }
          if (e.toString().contains('invalid-email')) {
            message = 'メールアドレスの形式が正しくありません';
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: Colors.red.shade600,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      } finally {
        isLoading.value = false;
      }
    }

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF121212) : const Color(0xFFF8F8F8),
      appBar: AppBar(
        title: const Text(
          'ログイン',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                Text(
                  'tubuyaki',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'いつも隣に、あなただけの場所を。',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white54 : Colors.black54,
                  ),
                ),
                const SizedBox(height: 48),

                // Google Login
                _buildSocialButton(
                  context,
                  onPressed: isLoading.value
                      ? null
                      : () {
                          performAuth(() => ref
                              .read(authNotifierProvider.notifier)
                              .signInWithGoogle());
                        },
                  logo: SvgPicture.asset(
                    'assets/google_logo.svg',
                    height: 22,
                    placeholderBuilder: (context) =>
                        const Icon(Icons.login, size: 22),
                  ),
                  label: 'Googleで続ける',
                  isDark: isDark,
                ),

                const SizedBox(height: 12),

                // Apple Login
                _buildSocialButton(
                  context,
                  onPressed: isLoading.value
                      ? null
                      : () {
                          performAuth(() => ref
                              .read(authNotifierProvider.notifier)
                              .signInWithApple());
                        },
                  logo: Icon(
                    Icons.apple,
                    color: isDark ? Colors.white : Colors.black,
                    size: 24,
                  ),
                  label: 'Appleで続ける',
                  isDark: isDark,
                ),

                const SizedBox(height: 32),

                // Divider
                Row(
                  children: [
                    Expanded(
                      child: Divider(
                        color: isDark ? Colors.white10 : Colors.black12,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'またはメールアドレスで',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white24 : Colors.black38,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        color: isDark ? Colors.white10 : Colors.black12,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Email Form
                _buildTextField(
                  context,
                  controller: emailController,
                  hint: 'メールアドレス',
                  icon: Icons.email_outlined,
                  isDark: isDark,
                  enabled: !isLoading.value,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  context,
                  controller: passwordController,
                  hint: 'パスワード',
                  icon: Icons.lock_outline,
                  isDark: isDark,
                  isObscure: true,
                  enabled: !isLoading.value,
                ),

                const SizedBox(height: 32),

                // Action Button
                ElevatedButton(
                  onPressed: isLoading.value
                      ? null
                      : () {
                          final email = emailController.text.trim();
                          final password = passwordController.text.trim();
                          if (email.isEmpty || password.isEmpty) return;

                          final notifier =
                              ref.read(authNotifierProvider.notifier);
                          performAuth(() => notifier.signInOrSignUpWithEmail(
                                email,
                                password,
                              ));
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? Colors.white : Colors.black,
                    foregroundColor: isDark ? Colors.black : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'はじめる',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),

                const SizedBox(height: 16),

                // Guide Text
                Center(
                  child: Text(
                    '入力したアドレスでログインまたは新規登録を行います',
                    style: TextStyle(
                      color: isDark ? Colors.white30 : Colors.black26,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isLoading.value)
            Container(
              color: Colors.black26,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSocialButton(
    BuildContext context, {
    required VoidCallback? onPressed,
    required Widget logo,
    required String label,
    required bool isDark,
  }) {
    return Container(
      height: 45,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          disabledBackgroundColor: isDark
              ? const Color(0xFF1E1E1E).withOpacity(0.5)
              : Colors.white.withOpacity(0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: isDark ? Colors.white10 : Colors.black.withOpacity(0.1),
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            logo,
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    BuildContext context, {
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required bool isDark,
    bool isObscure = false,
    bool enabled = true,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.black : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
        ),
      ),
      child: TextField(
        controller: controller,
        obscureText: isObscure,
        enabled: enabled,
        style: TextStyle(
          color: (isDark ? Colors.white : Colors.black87)
              .withOpacity(enabled ? 1.0 : 0.5),
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: isDark ? Colors.white24 : Colors.black26),
          prefixIcon: Icon(
            icon,
            size: 20,
            color: isDark ? Colors.white38 : Colors.black38,
          ),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }
}

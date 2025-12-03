// 📂 lib/pages/auth/login_page.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart' as kakao;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../home/cube_home_page.dart';
import '../mypage/mypage_page.dart';
import 'signup_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  /// ✅ 로그인 성공 후 공통 처리
  Future<void> _onLoginSuccess() async {
    final user = fb_auth.FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('uid', user.uid);
    await prefs.setString('email', user.email ?? '');
    await prefs.setString('displayName', user.displayName ?? '');

    final isProfileComplete = prefs.getBool('isProfileComplete') ?? false;

    // 최초 로그인 시 → 마이페이지, 완료된 유저 → 홈으로 이동
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              isProfileComplete ? const CubeHomePage() : const MypagePage(),
        ),
      );
    }
  }

  /// ✅ 이메일 로그인
  Future<void> _signInWithEmail() async {
    try {
      await fb_auth.FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      await _onLoginSuccess();
    } catch (e) {
      _showError("이메일 로그인 실패\n${e.toString()}");
    }
  }

  /// ✅ 구글 로그인
  Future<void> _signInWithGoogle() async {
    try {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return;

      final googleAuth = await googleUser.authentication;
      final credential = fb_auth.GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: googleAuth.accessToken,
      );

      await fb_auth.FirebaseAuth.instance.signInWithCredential(credential);
      await _onLoginSuccess();
    } catch (e) {
      _showError("구글 로그인 실패\n${e.toString()}");
    }
  }

  /// ✅ 카카오 로그인 (로컬 전용)
  Future<void> _signInWithKakao() async {
    try {
      print("🟡 카카오 로그인 시도 중...");

      // 1️⃣ 카카오톡 → 계정 순으로 로그인 시도
      final kakao.OAuthToken token = await (await kakao.isKakaoTalkInstalled()
          ? kakao.UserApi.instance.loginWithKakaoTalk()
          : kakao.UserApi.instance.loginWithKakaoAccount());

      print(
          "🟢 카카오 로그인 성공 (AccessToken 앞 10자): ${token.accessToken.substring(0, 10)}...");

      // 2️⃣ SharedPreferences에 로그인 상태 저장
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);
      await prefs.setBool('isProfileComplete', false); // 프로필 미완료 상태로 초기화

      // 3️⃣ 마이페이지로 이동 (프로필 작성 유도)
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MypagePage()),
        );
      }

      print("✅ 카카오 로그인 후 마이페이지 이동 완료");
    } catch (e) {
      _showError("카카오 로그인 실패\n${e.toString()}");
      print("❌ 카카오 로그인 예외 발생: $e");
    }
  }

  /// 에러 메시지 표시
  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 14)),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("로그인"), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 10),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "플랜트건설노동자\n전용 공수앱",
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),

                // 이메일 입력
                TextField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: '이메일',
                    prefixIcon: Icon(Icons.email),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // 비밀번호 입력
                TextField(
                  controller: _passwordController,
                  decoration: const InputDecoration(
                    labelText: '비밀번호',
                    prefixIcon: Icon(Icons.lock),
                    border: OutlineInputBorder(),
                  ),
                  obscureText: true,
                ),
                const SizedBox(height: 24),

                // 이메일 로그인 버튼
                ElevatedButton.icon(
                  icon: const Icon(Icons.login),
                  label: const Text("이메일 로그인"),
                  onPressed: _signInWithEmail,
                ),
                const SizedBox(height: 12),

                // 회원가입 이동
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SignupPage()),
                    );
                  },
                  child: const Text("👉 아직 회원이 아니신가요? 회원가입"),
                ),
                const Divider(height: 40),

                // 구글 로그인 버튼
                ElevatedButton.icon(
                  icon: const Icon(Icons.g_mobiledata),
                  label: const Text("구글 로그인"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _signInWithGoogle,
                ),
                const SizedBox(height: 16),

                // 카카오 로그인 버튼
                ElevatedButton.icon(
                  icon: const Icon(Icons.chat),
                  label: const Text("카카오 로그인"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: _signInWithKakao,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

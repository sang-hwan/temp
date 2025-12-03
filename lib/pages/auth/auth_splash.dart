// 📂 lib/pages/auth/auth_splash.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:shared_preferences/shared_preferences.dart';

import '../home/cube_home_page.dart';
import '../mypage/mypage_page.dart';
import 'login_page.dart';

/// ✅ 앱 실행 시 가장 먼저 뜨는 스플래시 페이지
/// - 흰색 배경 + 중앙 로고 표시
/// - 2초간 유지 후 로그인 상태 및 프로필 여부에 따라 자동 이동
class AuthSplashPage extends StatefulWidget {
  const AuthSplashPage({super.key});

  @override
  State<AuthSplashPage> createState() => _AuthSplashPageState();
}

class _AuthSplashPageState extends State<AuthSplashPage> {
  @override
  void initState() {
    super.initState();
    _checkLoginStatus(); // ✅ 실행 시 로그인 상태 점검
  }

  Future<void> _checkLoginStatus() async {
    await Future.delayed(const Duration(seconds: 2)); // 🔹 스플래시 유지 시간

    final prefs = await SharedPreferences.getInstance();
    final bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    final bool isProfileComplete = prefs.getBool('isProfileComplete') ?? false;

    // 🔹 Firebase Auth 상태 동기화
    final fb_auth.User? user = fb_auth.FirebaseAuth.instance.currentUser;

    if (isLoggedIn && user != null) {
      // ✅ 로그인된 경우
      if (mounted) {
        // 프로필 완료 여부에 따라 분기
        if (isProfileComplete) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const CubeHomePage()),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const MypagePage()),
          );
        }
      }
    } else {
      // ❌ 로그인 안 되어 있으면 로그인 페이지로 이동
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // ✅ 흰색 배경
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 🔹 로고 이미지 (assets/logo.png 사용)
            Image.asset('assets/logo.png', width: 140, height: 140),
            const SizedBox(height: 24),

            // 🔹 로딩 인디케이터
            const CircularProgressIndicator(color: Colors.grey, strokeWidth: 2),
          ],
        ),
      ),
    );
  }
}

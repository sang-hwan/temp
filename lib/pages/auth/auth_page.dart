import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart' as kakao;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool _isLoading = false;

  /// ✅ 사용자 정보 저장
  Future<void> _saveUserInfo(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('uid', user.uid);
    await prefs.setString('email', user.email ?? '');
    await prefs.setString('displayName', user.displayName ?? '');
    await prefs.setBool('isLoggedIn', true);
    debugPrint("✅ 사용자 정보 저장 완료");
  }

  /// ✅ 로그인 성공 시 처리 (Firestore 기본 문서 자동 생성 포함)
  Future<void> _onLoginSuccess() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await _saveUserInfo(user);

    final prefs = await SharedPreferences.getInstance();
    final firestore = FirebaseFirestore.instance;

    bool isProfileComplete = false;

    // ✅ Firestore에 사용자 문서가 없으면 기본 생성
    final userRef = firestore.collection('users').doc(user.uid);
    final doc = await userRef.get();
    if (!doc.exists) {
      await userRef.set({
        'email': user.email ?? '',
        'name': null,
        'phone': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
      debugPrint("✅ Firestore 사용자 문서 자동 생성 완료");
    }

    // 🔍 프로필 완성 여부 확인
    final snapshot = await userRef.get();
    if (snapshot.exists) {
      final data = snapshot.data();
      if (data != null && (data['name'] != null && data['phone'] != null)) {
        isProfileComplete = true;
      }
    }

    // 🔹 SharedPreferences 저장
    await prefs.setBool('isProfileComplete', isProfileComplete);

    // ✅ 화면 이동
    if (context.mounted) {
      if (isProfileComplete) {
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        Navigator.pushReplacementNamed(context, '/mypage');
      }
    }
  }

  /// ✅ 구글 로그인
  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("로그인이 취소되었습니다.")),
        );
        return;
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);
      debugPrint("✅ 구글 로그인 성공");

      await _onLoginSuccess();
    } catch (e) {
      debugPrint("❌ 구글 로그인 실패: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("구글 로그인에 실패했습니다.")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// ✅ 카카오 로그인
  Future<void> _signInWithKakao() async {
    setState(() => _isLoading = true);
    try {
      kakao.OAuthToken token;
      if (await kakao.isKakaoTalkInstalled()) {
        token = await kakao.UserApi.instance.loginWithKakaoTalk();
      } else {
        token = await kakao.UserApi.instance.loginWithKakaoAccount();
      }

      final kakaoUser = await kakao.UserApi.instance.me();
      debugPrint("✅ 카카오 로그인 성공: ${kakaoUser.kakaoAccount?.email}");

      // 🔸 로그인 상태 저장
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);
      await prefs.setBool('isProfileComplete', false);

      if (context.mounted) {
        // ✅ 프로필 등록 유도
        Navigator.pushReplacementNamed(context, '/mypage');
      }
    } catch (e) {
      debugPrint("❌ 카카오 로그인 실패: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("카카오 로그인에 실패했습니다.")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// ✅ 이메일 로그인 (테스트용)
  Future<void> _signInWithEmail() async {
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: "test@plantlife.com",
        password: "123456",
      );
      debugPrint("✅ 이메일 로그인 성공");
      await _onLoginSuccess();
    } catch (e) {
      debugPrint("❌ 이메일 로그인 실패: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("이메일 로그인에 실패했습니다.")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: _isLoading
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("PlantLife 로그인",
                        style: TextStyle(
                            fontSize: 26, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 40),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.login, color: Colors.white),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      label: const Text("Google로 로그인"),
                      onPressed: _signInWithGoogle,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.chat_bubble, color: Colors.black),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFEE500),
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      label: const Text("Kakao로 로그인",
                          style: TextStyle(color: Colors.black)),
                      onPressed: _signInWithKakao,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueGrey,
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      onPressed: _signInWithEmail,
                      child: const Text("이메일 테스트 로그인"),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

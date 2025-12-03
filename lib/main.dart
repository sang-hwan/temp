import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'pages/job_board/job_board_page.dart';
import 'pages/news_board/news_board.dart';
import 'pages/work_calendar/work_calendar_page.dart';
import 'pages/mypage/mypage_page.dart';
import 'pages/home/cube_home_page.dart';
import 'pages/auth/login_page.dart';
import 'package:intl/intl.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart' as kakao;

/// ---------------------------------------------------------------------------
/// 앱 시작점
///  - Firebase 초기화
///  - (선택) Firebase AppCheck
///  - Kakao SDK 초기화
///  - CubeApp 실행
///  * 기능/흐름은 기존과 동일하게 유지합니다.
/// ---------------------------------------------------------------------------
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Firebase 초기화 (단 1회)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // ✅ AppCheck는 Firebase 초기화 이후에만 활성화 (선택사항)
  // await FirebaseAppCheck.instance.activate(
  //   androidProvider: AndroidProvider.playIntegrity,
  //   appleProvider: AppleProvider.deviceCheck,
  // );

  // ✅ 카카오 SDK 초기화
  //    - 네트워크/환경 이슈로 인한 예외에 대비해 try-catch 권장 (기능 변경 없이 안전성 주석만 추가)
  try {
    kakao.KakaoSdk.init(nativeAppKey: '5dba24d53abfe2b8b77877543418f81a');
  } catch (e) {
    // 초기화 실패해도 앱 구동은 계속되도록 함
    // debugPrint('Kakao init failed: $e');
  }

  runApp(const CubeApp());
}

/// ---------------------------------------------------------------------------
/// CubeApp
///  - MaterialApp 전역 테마/로케일 설정
///  - home: StartupRouter (초기 라우팅 전담)
/// ---------------------------------------------------------------------------
class CubeApp extends StatelessWidget {
  const CubeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Plantlife',
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        primaryColor: const Color(0xFF002C5F),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF002C5F),
          primary: const Color(0xFF002C5F),
          secondary: const Color(0xFFFFC107),
        ),
        useMaterial3: true,
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Color(0xFF1A1A1A)),
        ),
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ko', 'KR'),
        Locale('en', 'US'),
      ],
      home: const StartupRouter(),
    );
  }
}

/// ---------------------------------------------------------------------------
/// StartupRouter
///  - SharedPreferences의 isLoggedIn / isProfileComplete 플래그로 초기 진입 결정
///    * isLoggedIn        : 로그인 여부 (LoginPage에서 true, 로그아웃 시 false로 갱신 필요)
///    * isProfileComplete : 마이페이지 필수정보(이름/전화) 저장 완료 여부
///                          (MypagePage의 저장 시 true로 설정됨)
///  - 기존 기능/흐름 그대로 유지하되, 안전성 보완(try-catch, mounted 체크)만 추가
/// ---------------------------------------------------------------------------
class StartupRouter extends StatefulWidget {
  const StartupRouter({super.key});

  @override
  State<StartupRouter> createState() => _StartupRouterState();
}

class _StartupRouterState extends State<StartupRouter> {
  bool _initialized = false; // 초기 라우팅 결정 완료 여부
  Widget? _startPage; // 결정된 시작 페이지 (Login / MyPage / Home)

  @override
  void initState() {
    super.initState();
    _checkLoginState();
  }

  /// 로그인 상태 및 프로필 완성도에 따라 시작 페이지 결정
  Future<void> _checkLoginState() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // ✅ SharedPreferences 플래그 읽기
      //    - isLoggedIn: 로그인 성공 시 LoginPage에서 true로 저장되어야 함
      //    - isProfileComplete: MypagePage에서 이름/전화 저장 시 true로 저장
      final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
      final isProfileComplete = prefs.getBool('isProfileComplete') ?? false;

      // ⚠️ 참고: currentUser는 현 구조에선 직접 사용하지 않지만
      //         추후 Firebase 인증 신호로 전환 시 활용 가능하므로 남겨둡니다.
      final currentUser = fb_auth.FirebaseAuth.instance.currentUser;
      // debugPrint('currentUser: ${currentUser?.uid}');

      // ✅ 기존 로직 유지: 로그인 → (프로필완료? 홈 : 마이페이지), 비로그인 → 로그인
      if (isLoggedIn) {
        _startPage =
            isProfileComplete ? const CubeHomePage() : const MypagePage();
      } else {
        _startPage = const LoginPage();
      }
    } catch (e) {
      // 예외 발생 시 최소한 로그인 화면으로 진입 (기능 유지 + 안전성)
      // debugPrint('StartupRouter init error: $e');
      _startPage = const LoginPage();
    } finally {
      if (!mounted) return;
      setState(() => _initialized = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 초기 상태: 스피너
    if (!_initialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // 방어적 가드: _startPage가 null일 가능성 대비 (로직 변경 없이 안전성만 추가)
    return _startPage ?? const LoginPage();
  }
}

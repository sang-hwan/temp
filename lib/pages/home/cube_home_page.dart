import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../job_board/job_board_page.dart';
import '../news_board/news_board.dart';
import '../work_calendar/work_calendar_page.dart';
import '../mypage/mypage_page.dart';
import '../market/market_board_page.dart';
import 'dart:async';
import 'package:google_fonts/google_fonts.dart';

// 🎨 전역 팔레트
const Color kSystemBarColor = Color(0xFF1E2A45);
const Color kAppBarColor = Color(0xFF3C486B);
const Color kBodyBackground = Color(0xFFF0F0F0);
const Color kSaveButtonColor = Color(0xFFF9D949);
const Color kDeleteButtonColor = Color(0xFFF45050);

class CubeHomePage extends StatefulWidget {
  const CubeHomePage({super.key});
  @override
  State<CubeHomePage> createState() => _CubeHomePageState();
}

class _CubeHomePageState extends State<CubeHomePage> {
  int _selectedIndex = 0;
  final PageController _cardController = PageController(initialPage: 1000);
  Timer? _timer;

  List<String> jobPosts = [];
  List<String> newsPosts = [];
  List<String> marketPosts = [];

  StreamSubscription? _jobSub;
  StreamSubscription? _marketSub;
  StreamSubscription? _newsSub;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: kSystemBarColor,
      statusBarIconBrightness: Brightness.light,
    ));

    _loadLatestPosts(); // 🟢 초기 로드 먼저
    _initRealtimeListeners(); // 🟢 그 다음 구독 연결

    // 🔄 자동 배너 슬라이드
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_cardController.hasClients) {
        final nextPage = (_cardController.page ?? 0) + 1;
        _cardController.animateToPage(
          nextPage.toInt(),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _jobSub?.cancel();
    _marketSub?.cancel();
    _newsSub?.cancel();
    _cardController.dispose();
    super.dispose();
  }

  /// ✅ 실시간 리스너: 일자리 / 장터 / 소식지
  void _initRealtimeListeners() {
    debugPrint('🟢 실시간 리스너 초기화 시작');

    // 🔹 일자리 나눔
    _jobSub = FirebaseFirestore.instance
        .collection('jobs')
        .orderBy('createdAt', descending: true)
        .limit(6)
        .snapshots()
        .listen((snapshot) {
      final titles = snapshot.docs
          .map((d) => (d.data()['title'] ?? '') as String)
          .toList();
      debugPrint('✅ jobs 업데이트됨 (${titles.length}개)');
      if (mounted) setState(() => jobPosts = titles);
    }, onError: (e) {
      debugPrint('❌ jobs 실시간 오류: $e');
    });

    // 🔹 장터
    _marketSub = FirebaseFirestore.instance
        .collection('market_posts')
        .orderBy('createdAt', descending: true)
        .limit(6)
        .snapshots()
        .listen((snapshot) {
      final titles = snapshot.docs
          .map((d) => (d.data()['title'] ?? '') as String)
          .toList();
      debugPrint('✅ market_posts 업데이트됨 (${titles.length}개)');
      if (mounted) setState(() => marketPosts = titles);
    }, onError: (e) {
      debugPrint('❌ market_posts 실시간 오류: $e');
    });

    // 🔹 소식지
    _newsSub = FirebaseFirestore.instance
        .collection('news')
        .orderBy('createdAt', descending: true)
        .limit(6)
        .snapshots()
        .listen((snapshot) {
      final titles = snapshot.docs
          .map((d) => (d.data()['title'] ?? '') as String)
          .toList();
      debugPrint('✅ news 업데이트됨 (${titles.length}개)');
      if (mounted) setState(() => newsPosts = titles);
    }, onError: (e) {
      debugPrint('❌ news 실시간 오류: $e');
    });

    debugPrint('🟢 실시간 리스너 등록 완료');
  }

  /// 🕓 (보조용) 4시간마다 수동 로드 - 백업용
  Future<void> _loadLatestPosts({bool force = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastFetch = prefs.getInt('lastNewsFetchTime') ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      const fourHours = 4 * 60 * 60 * 1000;

      if (!force && now - lastFetch < fourHours && newsPosts.isNotEmpty) return;

      final newsSnap = await FirebaseFirestore.instance
          .collection('news')
          .orderBy('createdAt', descending: true)
          .limit(6)
          .get();

      prefs.setInt('lastNewsFetchTime', now);

      if (mounted) {
        setState(() {
          newsPosts = newsSnap.docs
              .map((d) => (d.data()['title'] as String?) ?? '')
              .toList();
        });
      }
    } catch (e) {
      debugPrint('❌ Firestore 뉴스 불러오기 오류: $e');
    }
  }

  void _onItemTapped(int index) => setState(() => _selectedIndex = index);

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      buildHomeContent(),
      const NewsBoard(),
      const JobBoardPage(),
      const MypagePage(),
    ];

    return Scaffold(
      backgroundColor: kBodyBackground,
      body: pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        selectedItemColor: kSaveButtonColor,
        unselectedItemColor: Colors.white.withOpacity(0.6),
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: kAppBarColor,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: '홈'),
          BottomNavigationBarItem(
              icon: Icon(Icons.announcement), label: '현장 이슈'),
          BottomNavigationBarItem(icon: Icon(Icons.work), label: '일자리'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: '마이페이지'),
        ],
      ),
    );
  }

  Widget buildHomeContent() {
    return SingleChildScrollView(
      child: Column(
        children: [
          // 🔹 상단 헤더
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: kAppBarColor),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: RichText(
                      text: TextSpan(children: [
                        TextSpan(
                          text: "Plant ",
                          style: GoogleFonts.caprasimo(
                              fontSize: 32, color: Colors.white),
                        ),
                        TextSpan(
                          text: "life",
                          style: GoogleFonts.caprasimo(
                              fontSize: 10, color: Colors.white),
                        ),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Center(
                  child: Column(
                    children: [
                      Text("전국플랜트건설",
                          style: TextStyle(color: Colors.white, fontSize: 32)),
                      SizedBox(height: 3),
                      Text("전용 공수앱",
                          style: TextStyle(color: Colors.yellow, fontSize: 26)),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
                Row(
                  children: [
                    Expanded(
                      child: buildBigButton(
                        icon: Icons.work,
                        label: "일자리 나눔",
                        onTap: () {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const JobBoardPage()));
                        },
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: buildBigButton(
                        icon: Icons.campaign,
                        label: "현장 이슈",
                        onTap: () {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const NewsBoard()));
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 🔹 하단 버튼 3개
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                buildSmallButton(
                  icon: Icons.calendar_month,
                  label: "공수 달력",
                  color: const Color.fromARGB(255, 255, 65, 65),
                  onTap: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const WorkCalendarPage()));
                  },
                ),
                buildSmallButton(
                  icon: Icons.store,
                  label: "장터",
                  onTap: () {
                    Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const MarketPage()));
                  },
                ),
                buildSmallButton(
                  icon: Icons.person,
                  label: "MY",
                  onTap: () {
                    Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const MypagePage()));
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 🔹 최신글 카드 섹션
          SizedBox(
            height: 226,
            child: PageView.builder(
              controller: _cardController,
              itemBuilder: (context, index) {
                final actualIndex = index % 3;
                if (actualIndex == 0) {
                  return buildLatestPostsCard(
                      "일자리 나눔 최신글", jobPosts, const JobBoardPage());
                } else if (actualIndex == 1) {
                  return buildLatestPostsCard(
                      "현장 이슈 최신글", newsPosts, const NewsBoard());
                } else {
                  return buildLatestPostsCard(
                      "장터 최신글", marketPosts, const MarketPage());
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildBigButton(
      {required IconData icon,
      required String label,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 104,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: kAppBarColor),
            const SizedBox(height: 10),
            Text(label,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget buildSmallButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            backgroundColor: Colors.white,
            radius: 28,
            child: Icon(icon, color: color ?? kAppBarColor, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  /// ✅ 최신글 카드 수정: 점(·) 표시 + 균등 5행 + 전체 클릭 이동
  Widget buildLatestPostsCard(
      String title, List<String> posts, Widget targetPage) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => targetPage))
            .then((_) => _loadLatestPosts(force: true)); // 🔁 새글 즉시 반영
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Card(
          color: Colors.white,
          elevation: 3,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.only(
              left: 10,
              right: 12,
              top: 10,
              bottom: 10, // ⬅️ 하단 여백 줄임 (기존 12 → 4)
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 23, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Divider(height: 0, thickness: 1.5),
                const SizedBox(height: 7),
                ...List.generate(5, (index) {
                  final hasPost = index < posts.length;
                  return Column(
                    children: [
                      if (index > 0) const Divider(height: 0, thickness: 1),
                      SizedBox(
                        height: 30,
                        child: Row(
                          children: [
                            Text("·",
                                style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: index == 0
                                        ? Colors.red
                                        : Colors.black)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                hasPost ? posts[index] : "게시글 없음",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

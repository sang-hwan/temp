import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../job_board/job_board_page.dart';
import '../news_board/news_board.dart';
import '../work_calendar/work_calendar_page.dart';
import '../mypage/mypage_page.dart';
import '../market/market_board_page.dart';
import 'dart:async';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // 📍 Firestore 추가

// 🎨 전역 팔레트 색상 상수 정의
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

  // 📍 Firestore 데이터 저장 리스트
  List<String> jobs = [];
  List<String> newsPosts = [];
  List<String> marketPosts = [];

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: kSystemBarColor,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    _loadLatestPosts(); // 📍 Firestore 데이터 불러오기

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
    _cardController.dispose();
    super.dispose();
  }

  /// 📍 Firestore에서 각 게시판 최신글 3개씩 불러오기
  Future<void> _loadLatestPosts() async {
    try {
      final jobSnap = await FirebaseFirestore.instance
          .collection('jobs')
          .orderBy('createdAt', descending: true)
          .limit(3)
          .get();
      final newsSnap = await FirebaseFirestore.instance
          .collection('news_posts')
          .orderBy('createdAt', descending: true)
          .limit(3)
          .get();
      final marketSnap = await FirebaseFirestore.instance
          .collection('market_posts')
          .orderBy('createdAt', descending: true)
          .limit(3)
          .get();

      setState(() {
        jobs = jobSnap.docs
            .map((d) => (d.data())['title'] ?? '')
            .cast<String>()
            .toList();

        newsPosts = newsSnap.docs
            .map((d) => (d.data())['title'] ?? '')
            .cast<String>()
            .toList();

        marketPosts = marketSnap.docs
            .map((d) => (d.data())['title'] ?? '')
            .cast<String>()
            .toList();
      });
    } catch (e) {
      debugPrint('❌ Firestore 불러오기 오류: $e');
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
              icon: Icon(Icons.announcement), label: '현장이슈'),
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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: kAppBarColor,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(0.0),
                bottomRight: Radius.circular(0.0),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: "Plant ",
                            style: GoogleFonts.caprasimo(
                              fontSize: 32,
                              color: Colors.white,
                            ),
                          ),
                          TextSpan(
                            text: "라이프",
                            style: GoogleFonts.caprasimo(
                              fontSize: 17,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Center(
                  child: Column(
                    children: [
                      Text("전국플랜트건설",
                          style:
                              TextStyle(color: Colors.white, fontSize: 32.0)),
                      SizedBox(height: 3.0),
                      Text("전용 공수앱",
                          style:
                              TextStyle(color: Colors.yellow, fontSize: 26.0)),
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
                                builder: (context) => const JobBoardPage()),
                          );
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
                                builder: (context) => const NewsBoard()),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15.0),
              ],
            ),
          ),
          const SizedBox(height: 16.0),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                buildSmallButton(
                  icon: Icons.calendar_month,
                  label: "공수 달력",
                  color: const Color.fromARGB(255, 170, 3, 3),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const WorkCalendarPage()),
                    );
                  },
                ),
                buildSmallButton(
                  icon: Icons.store,
                  label: "장터",
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const MarketPage()),
                    );
                  },
                ),
                buildSmallButton(
                  icon: Icons.person,
                  label: "MY",
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const MypagePage()),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16.0),

          // 📍 Firestore에서 불러온 최신글 표시
          SizedBox(
            height: 200,
            child: PageView.builder(
              controller: _cardController,
              itemBuilder: (context, index) {
                final actualIndex = index % 3;
                if (actualIndex == 0) {
                  return buildLatestPostsCard("일자리 나눔 최신글", jobs);
                } else if (actualIndex == 1) {
                  return buildLatestPostsCard("현장 이슈 최신글", newsPosts);
                } else {
                  return buildLatestPostsCard("장터 최신글", marketPosts);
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
        height: 140,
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
          const SizedBox(height: 6),
          Text(label,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  /// 📍 Firestore 데이터 반영된 최신글 카드
  Widget buildLatestPostsCard(String title, List<String> posts) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        color: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const Divider(),
              Expanded(
                child: ListView.separated(
                  itemCount: 3,
                  physics: const NeverScrollableScrollPhysics(),
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1, color: Colors.grey),
                  itemBuilder: (context, index) {
                    if (index < posts.length) {
                      return ListTile(
                        dense: true,
                        title: Text(
                          posts[index],
                          style: const TextStyle(fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    } else {
                      return const ListTile(
                        dense: true,
                        title: Text("게시글 없음",
                            style: TextStyle(color: Colors.grey)),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

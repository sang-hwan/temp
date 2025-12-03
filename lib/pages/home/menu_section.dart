import 'package:flutter/material.dart';
import '../work_calendar/work_calendar_page.dart';
import '../market/market_board_page.dart';
import '../mypage/mypage_page.dart';

/// 🧭 홈 화면 중단 작은 버튼 (공수달력, 장터, MyPage)
/// - CubeHomeContent의 "중간 흰색 블럭"에 들어가는 영역
class MenuSection extends StatelessWidget {
  const MenuSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly, // 버튼 간격 균등
      children: [
        _buildSmallButton(
          context,
          icon: Icons.calendar_today,
          title: '공수 달력',
          page: const WorkCalendarPage(),
        ),
        _buildSmallButton(
          context,
          icon: Icons.store,
          title: '장터',
          page: const MarketPage(),
        ),
        _buildSmallButton(
          context,
          icon: Icons.person,
          title: 'MY',
          page: const MypagePage(),
        ),
      ],
    );
  }

  /// 📌 작은 버튼 UI
  Widget _buildSmallButton(BuildContext context,
      {required IconData icon, required String title, required Widget page}) {
    return Expanded(
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => page),
        ),
        child: Container(
          height: 80,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 28, color: Colors.blueAccent),
              const SizedBox(height: 6),
              Text(
                title,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// 전역 팔레트
// ---------------------------------------------------------------------------
const Color kSystemBarColor = Color(0xFF1E2A45); // 시스템바
const Color kAppBarColor = Color(0xFF3C486B); // AppBar 메인 네이비
const Color kBodyBackground = Color(0xFFF0F0F0); // 화면 배경
const Color kSaveButtonColor = Color(0xFFF9D949); // 저장/등록 포인트 옐로우
const Color kDeleteButtonColor = Color(0xFFF45050); // 삭제 레드

/// 💎 프리미엄 안내 페이지
class PremiumInfoPage extends StatelessWidget {
  const PremiumInfoPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBodyBackground, // ✅ 배경색 적용
      appBar: AppBar(
        backgroundColor: kAppBarColor, // ✅ AppBar 배경 적용
        iconTheme: const IconThemeData(
          color: Colors.white, // 뒤로가기 버튼 흰색
        ),
        title: const Text(
          '프리미엄',
          style: TextStyle(
            color: Colors.white, // 제목 텍스트 흰색
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '프리미엄 혜택[서비스 예정]',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const _BenefitItem(
              icon: Icons.cloud_done,
              text: '공수 데이터 백업 (언제 어디서든 복원 가능)',
            ),
            const _BenefitItem(
              icon: Icons.bar_chart,
              text: '월간 / 연간 정산 통계 제공',
            ),
            const _BenefitItem(
              icon: Icons.sync,
              text: '여러 기기에서 정보 동기화',
            ),
            const SizedBox(height: 32),
            const Text(
              '💡 유의사항',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              '• 1회 결제로 평생 이용 가능합니다.\n'
              '• 결제 후 UID 등록을 통해 프리미엄이 적용됩니다.',
              style: TextStyle(fontSize: 15),
            ),
            const Spacer(),
            Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // 돌아가기
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: kSaveButtonColor, // ✅ 버튼 색상 적용
                  foregroundColor: Colors.black87,
                ),
                child: const Text('확인'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 🎁 혜택 아이템 위젯
class _BenefitItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _BenefitItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 26, color: Colors.green[700]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

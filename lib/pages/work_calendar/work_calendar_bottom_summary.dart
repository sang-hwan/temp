// ✅ WorkCalendarBottomSummary 확장 버전 (1~5 수정 반영)
// - (1) 주차/월차의 Expanded 중복 제거: _buildStatBox에 onTap 추가해 내부에서 처리
// - (2) SharedPreferences 저장 시 await 적용
// - (3) 금액 계산 반올림: .toInt() → .round()
// - (4) 정시/초과 합산 로직 수정: 정시 1일 + 초과 (workDay-1)
// - (5) _buildDateBox 콜백 시그니처를 Future<void> Function() 으로 변경

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bonus_setting_dialog.dart';

class WorkCalendarBottomSummary extends StatefulWidget {
  final Map<String, Map<String, dynamic>> workData;
  final DateTime focusedMonth;
  final bool isPremium;

  const WorkCalendarBottomSummary({
    super.key,
    required this.workData,
    required this.focusedMonth,
    required this.isPremium,
  });

  @override
  State<WorkCalendarBottomSummary> createState() =>
      _WorkCalendarBottomSummaryState();
}

class _WorkCalendarBottomSummaryState extends State<WorkCalendarBottomSummary> {
  // 📌 월별 보너스 관련 변수 (SharedPreferences 연동)
  num basePay = 0;
  double weeklyDays = 0.0;
  double monthlyDays = 0.0;
  int efficiency = 0;

  // 📆 사용자 지정 기간: 시작일과 종료일
  DateTime? startDate;
  DateTime? endDate;

  @override
  void initState() {
    super.initState();
    // 앱 실행 또는 월 변경 초기 설정: 현재 월의 1일~말일로 설정
    startDate =
        DateTime(widget.focusedMonth.year, widget.focusedMonth.month, 1);
    endDate =
        DateTime(widget.focusedMonth.year, widget.focusedMonth.month + 1, 0);
    _loadBonusValuesForDate(startDate!);
  }

  @override
  void didUpdateWidget(covariant WorkCalendarBottomSummary oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 📅 메인 캘린더 월이 변경되면 기간도 초기화됨 (자동 리셋)
    if (oldWidget.focusedMonth != widget.focusedMonth) {
      setState(() {
        startDate =
            DateTime(widget.focusedMonth.year, widget.focusedMonth.month, 1);
        endDate = DateTime(
            widget.focusedMonth.year, widget.focusedMonth.month + 1, 0);
      });
      _loadBonusValuesForDate(startDate!);
    }
  }

  // 💾 월별 보너스 항목 저장 (await로 저장 보장)
  Future<void> _saveBonusValuesForDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'bonus_${date.year}_${date.month}';
    await prefs.setInt('${key}_basePay', basePay.toInt());
    await prefs.setDouble('${key}_weeklyDays', weeklyDays);
    await prefs.setDouble('${key}_monthlyDays', monthlyDays);
    await prefs.setInt('${key}_efficiency', efficiency);
  }

  // 💾 월별 보너스 항목 불러오기
  Future<void> _loadBonusValuesForDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'bonus_${date.year}_${date.month}';
    setState(() {
      basePay = prefs.getInt('${key}_basePay') ?? 0;
      weeklyDays = prefs.getDouble('${key}_weeklyDays') ?? 0.0;
      monthlyDays = prefs.getDouble('${key}_monthlyDays') ?? 0.0;
      efficiency = prefs.getInt('${key}_efficiency') ?? 0;
    });
  }

  // 🛠️ 능률 설정 다이얼로그 열기
  Future<void> _openBonusDialog() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => BonusSettingDialog(
        initialBasePay: basePay.toInt(),
        initialWeeklyDays: weeklyDays,
        initialMonthlyDays: monthlyDays,
        initialEfficiency: efficiency,
      ),
    );

    if (result != null) {
      setState(() {
        basePay = result['basePay'] ?? basePay;
        weeklyDays = result['weeklyDays'] ?? weeklyDays;
        monthlyDays = result['monthlyDays'] ?? monthlyDays;
        efficiency = result['efficiency'] ?? efficiency;
      });
      if (startDate != null) {
        await _saveBonusValuesForDate(startDate!);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // 📊 누적 계산용 변수 초기화
    double workDaySum = 0;
    double regularSum = 0; // (4) 정시: 최소 1일 단위로 합산
    double overtimeSum = 0; // (4) 초과: 1일 초과분만 합산
    double earlyLeaveSum = 0; // (4) 조퇴: 0<workDay<1인 시간
    int amountSum = 0;

    // 📌 사용자 지정 기간 기준으로 데이터 집계
    widget.workData.forEach((key, value) {
      final date = DateTime.tryParse(key);
      if (date == null || startDate == null || endDate == null) return;
      if (date.isBefore(startDate!) || date.isAfter(endDate!)) return;

      final workDay = (value['workDay'] as num?)?.toDouble() ?? 0.0;
      final dayPay = (value['dayPay'] as num?)?.toInt() ?? 0;

      workDaySum += workDay;

      // (3) 금액 계산 반올림 적용
      amountSum += (dayPay * workDay).round();

      // (4) 정시/초과/조퇴 분해
      if (workDay >= 1) {
        regularSum += 1; // 정시는 1일
        if (workDay > 1) {
          overtimeSum += (workDay - 1); // 초과는 1일을 초과하는 부분
        }
      } else if (workDay > 0 && workDay < 1) {
        earlyLeaveSum += workDay; // 조퇴 구간
      }
    });

    // 💰 총합 계산: 일당합 + 보너스합
    final bonusSum = ((weeklyDays + monthlyDays) * basePay).toInt() +
        (efficiency * basePay).toInt();
    final totalAmount = amountSum + bonusSum;

    return Container(
      padding: const EdgeInsets.all(12),
      color: theme.colorScheme.surface,
      child: Column(
        children: [
          // 📆 기간 선택 및 능률 입력
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("기간",
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(width: 18),
              _buildDateBox(startDate!, () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: startDate!,
                  firstDate: DateTime(2020),
                  lastDate: endDate ?? DateTime(2030),
                  locale: const Locale("ko", "KR"),
                );
                if (picked != null) {
                  setState(() => startDate = picked);
                  await _loadBonusValuesForDate(picked);
                  if (endDate != null && endDate!.isBefore(picked)) {
                    setState(() => endDate = picked);
                  }
                }
              }),
              const SizedBox(width: 7),
              const Text("~"),
              const SizedBox(width: 7),
              _buildDateBox(endDate!, () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: endDate!,
                  firstDate: startDate ?? DateTime(2020),
                  lastDate: DateTime(2030),
                  locale: const Locale("ko", "KR"),
                );
                if (picked != null) {
                  setState(() => endDate = picked);
                }
              }),
              GestureDetector(
                onTap: _openBonusDialog,
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    Text("능률",
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Text("$efficiency일",
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(fontWeight: FontWeight.bold)),
                  ],
                ),
              )
            ],
          ),

          const SizedBox(height: 12),

          // 📊 정시/초과/조퇴/보너스 요약
          Row(
            children: [
              _buildStatBox("정시", Colors.black, regularSum.toStringAsFixed(1)),
              _buildStatBox(
                  "초과", Colors.red.shade900, overtimeSum.toStringAsFixed(1)),
              _buildStatBox(
                  "조퇴", Colors.indigo, earlyLeaveSum.toStringAsFixed(1)),
              // (1) 바깥 Expanded 제거하고, onTap을 내부에서 처리
              _buildStatBox(
                "주차",
                const Color.fromARGB(255, 167, 76, 175),
                weeklyDays.toStringAsFixed(2),
                onTap: _openBonusDialog,
              ),
              _buildStatBox(
                "월차",
                Colors.red,
                monthlyDays.toStringAsFixed(2),
                onTap: _openBonusDialog,
              ),
            ],
          ),

          const SizedBox(height: 12),

          // 💰 총 공수/합계 금액 출력
          Text.rich(
            TextSpan(
              text: "총 공수는 ",
              style: theme.textTheme.bodyLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
              children: [
                TextSpan(
                    text: (workDaySum + weeklyDays + monthlyDays + efficiency)
                        .toStringAsFixed(2),
                    style: const TextStyle(
                        color: Color.fromARGB(255, 2, 19, 247))),
                const TextSpan(text: "일, 합계는 "),
                TextSpan(
                    text: NumberFormat('#,###').format(totalAmount),
                    style:
                        const TextStyle(color: Color.fromARGB(255, 249, 1, 1))),
                const TextSpan(text: "원"),
              ],
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 12),

          // 📢 광고 자리 (기본 숨김)
          Container(
            height: 0,
            alignment: Alignment.center,
            child: const Text("광고 자리",
                style: TextStyle(fontSize: 16, color: Colors.black54)),
          ),
        ],
      ),
    );
  }

  // 📦 날짜 선택 박스 — (5) onTap: Future<void> Function() 시그니처
  Widget _buildDateBox(DateTime date, Future<void> Function() onTap) {
    return GestureDetector(
      onTap: () {
        // async 콜백을 명시적으로 호출 (await 불필요)
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.grey.shade300,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          DateFormat("MM.dd").format(date),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  // 📦 통계 출력 박스 — (1) onTap 옵션 추가, 내부에서 GestureDetector 처리
  Widget _buildStatBox(String title, Color color, String value,
      {Future<void> Function()? onTap}) {
    final content = Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(8)),
          child: Center(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          child: Center(
            child: Text("$value일",
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
          ),
        ),
      ],
    );

    return Expanded(
      child: onTap == null
          ? Container(
              margin: const EdgeInsets.symmetric(horizontal: 4), child: content)
          : GestureDetector(
              onTap: () {
                onTap();
              },
              child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  child: content),
            ),
    );
  }
}

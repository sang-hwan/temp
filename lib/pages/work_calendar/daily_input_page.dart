import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 시스템바 색상 변경용
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart'; // ✅ 로컬 저장용 추가

// ----------------------------
// 전역 팔레트 색상 상수 정의
// ----------------------------
const Color kSystemBarColor = Color(0xFF1E2A45); // 시스템바 (어두운 네이비)
const Color kAppBarColor = Color(0xFF3C486B); // AppBar (메인 네이비)
const Color kBodyBackground = Color(0xFFF0F0F0); // 바디 배경 (연그레이)
const Color kSaveButtonColor = Color(0xFFF9D949); // 저장 버튼 (포인트 옐로우)
const Color kDeleteButtonColor = Color(0xFFF45050); // 삭제 버튼 (포인트 레드)

// ----------------------------
// 시스템바 스타일 적용 함수
// ----------------------------
void setCustomSystemBar() {
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: kSystemBarColor, // 상태바 배경색 (어두운 네이비)
      statusBarIconBrightness: Brightness.light, // 상태바 아이콘(흰색)
    ),
  );
}

class DailyInputPage extends StatefulWidget {
  final DateTime selectedDate;
  final Map<String, dynamic>? initialData; // 캘린더에서 전달(있으면 프리필)

  const DailyInputPage({
    super.key,
    required this.selectedDate,
    this.initialData,
  });

  @override
  State<DailyInputPage> createState() => _DailyInputPageState();
}

class _DailyInputPageState extends State<DailyInputPage> {
  final _workDayCtrl = TextEditingController();
  final _dayPayCtrl = TextEditingController();
  final _siteNameCtrl = TextEditingController();
  final _memoCtrl = TextEditingController();

  static const _weekdayKo = ['월', '화', '수', '목', '금', '토', '일'];

  @override
  void initState() {
    super.initState();
    setCustomSystemBar(); // 페이지 진입 시 시스템바 색상 적용
    final d = widget.initialData ?? {};
    _workDayCtrl.text = (d['workDay']?.toString() ?? '');
    _dayPayCtrl.text = (d['dayPay'] ?? d['unitPrice'])?.toString() ?? '';
    _siteNameCtrl.text = d['siteName']?.toString() ?? '';
    _memoCtrl.text = d['memo']?.toString() ?? '';
    _loadLastInputs(); // ✅ 저장된 최근값 불러오기
  }

  Future<void> _loadLastInputs() async {
    final prefs = await SharedPreferences.getInstance();
    final lastSite = prefs.getString('lastSiteName');
    final lastPay = prefs.getString('lastDayPay');
    if (lastSite != null && lastSite.isNotEmpty && _siteNameCtrl.text.isEmpty) {
      _siteNameCtrl.text = lastSite;
    }
    if (lastPay != null && lastPay.isNotEmpty && _dayPayCtrl.text.isEmpty) {
      final formatted = NumberFormat('#,###').format(int.parse(lastPay));
      _dayPayCtrl.text = formatted;
    }
  }

  Future<void> _saveLastInputs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lastSiteName', _siteNameCtrl.text.trim());
    await prefs.setString('lastDayPay', _dayPayCtrl.text.replaceAll(',', ''));
  }

  @override
  void dispose() {
    _workDayCtrl.dispose();
    _dayPayCtrl.dispose();
    _siteNameCtrl.dispose();
    _memoCtrl.dispose();
    super.dispose();
  }

  double _parseWorkDay(String s) {
    final v = double.tryParse(s.trim()) ?? 0.0;
    if (v < 0.0) return 0.0;
    if (v > 10.0) return 10.0;
    return v;
  }

  int _parseInt(String s) {
    final t = s.replaceAll(',', '').trim();
    return int.tryParse(t) ?? 0;
  }

  bool _validate() {
    final workDay = _parseWorkDay(_workDayCtrl.text);
    final dayPay = _parseInt(_dayPayCtrl.text);
    final site = _siteNameCtrl.text.trim();
    return workDay > 0 && dayPay > 0 && site.isNotEmpty;
  }

  void _save() async {
    if (!_validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('공수·단가·현장명을 정확히 입력하세요')),
      );
      return;
    }
    await _saveLastInputs(); // ✅ 최근값 저장
    Navigator.pop<Map<String, dynamic>>(context, {
      'workDay': _parseWorkDay(_workDayCtrl.text),
      'dayPay': _parseInt(_dayPayCtrl.text),
      'siteName': _siteNameCtrl.text.trim(),
      'memo': _memoCtrl.text.trim(),
      'adjustment': 0.0,
      'leave': 0,
    });
  }

  void _stepWorkDay(double delta) {
    final cur = _parseWorkDay(_workDayCtrl.text);
    final next = (cur + delta).clamp(0.0, 10.0);
    setState(() => _workDayCtrl.text = next.toStringAsFixed(1));
  }

  @override
  Widget build(BuildContext context) {
    final y = widget.selectedDate.year.toString().padLeft(4, '0');
    final m = widget.selectedDate.month.toString().padLeft(2, '0');
    final d = widget.selectedDate.day.toString().padLeft(2, '0');
    final dateStr = "$y-$m-$d";
    final dow = _weekdayKo[widget.selectedDate.weekday - 1];

    return Scaffold(
      backgroundColor: kBodyBackground, // 바디 배경색 적용
      appBar: AppBar(
        backgroundColor: kAppBarColor, // AppBar 색상 적용
        foregroundColor: Colors.white, // 글자, 아이콘(뒤로가기 화살표) 색상 적용
        title: const Text("공수입력"),
        actions: [
          if (widget.initialData != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: kDeleteButtonColor, // 삭제 버튼 색상
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('삭제'),
                      content: const Text('해당 날짜의 공수를 삭제할까요?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('취소'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('삭제'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    Navigator.pop(context, {'__delete__': true});
                  }
                },
                child: const Text('삭제'),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Text(
                '$dateStr ($dow)',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: kAppBarColor, // 날짜 라벨 색상
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

// 현장명 라벨
          const Text(
            '현장',
            style: TextStyle(
              fontSize: 16, // 📌 라벨 글자 크기
              fontWeight: FontWeight.normal, // 📌 라벨 글자 굵기
              color: Colors.black, // 📌 팔레트 메인 글자 색상
            ),
          ),

          const SizedBox(height: 6),

// 현장명 입력창
          TextField(
            controller: _siteNameCtrl,
            onChanged: (_) async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('lastSiteName', _siteNameCtrl.text.trim());
            },
            decoration: InputDecoration(
              hintText: "예) 현장 이름",
              hintStyle: TextStyle(color: Colors.grey.shade400), // 📌 힌트 더 옅은 색
              border: const OutlineInputBorder(
                borderSide: BorderSide(color: kAppBarColor), // 📌 기본 테두리 색상
              ),
              focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(
                  color: kAppBarColor, // 📌 포커스 시 테두리 색상
                  width: 2, // 📌 포커스 시 테두리 두께
                ),
              ),
            ),
          ),

          const SizedBox(height: 6),
          // 공수 단가 라벨
          const Text(
            '공수 단가',
            style: TextStyle(
              fontSize: 16, // 📌 라벨 글자 크기
              fontWeight: FontWeight.normal, // 📌 라벨 글자 굵기
              color: Colors.black, // 📌 팔레트 메인 글자 색상
            ),
          ),
          const SizedBox(height: 6),
          // ↓↓↓ 공수 단가 입력창: 입력 즉시 1,000 단위 쉼표 적용 + 팔레트/주석 유지 ↓↓↓
          TextField(
            controller: _dayPayCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly, // 음수/소수 불가, 숫자만
            ],
            onChanged: (raw) async {
              if (raw.isEmpty) return;
              final digitsOnly = raw.replaceAll(',', '');
              final num = int.tryParse(digitsOnly);
              if (num == null) return;
              final formatted =
                  NumberFormat('#,###').format(num); // 15000 -> 15,000
              if (formatted == _dayPayCtrl.text) return;
              _dayPayCtrl.value = TextEditingValue(
                text: formatted,
                selection: TextSelection.collapsed(offset: formatted.length),
              );
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('lastDayPay', digitsOnly); // ✅ 입력마다 저장
            },
            decoration: InputDecoration(
              hintText: "금액을 입력하세요",
              hintStyle: TextStyle(color: Colors.grey.shade400), // 📌 힌트 더 옅은 색
              suffixText: "원",
              border: const OutlineInputBorder(
                borderSide: BorderSide(color: kAppBarColor), // 📌 기본 테두리 색상
              ),
              focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(
                  color: kAppBarColor, // 📌 포커스 시 테두리 색상
                  width: 2, // 📌 포커스 시 테두리 두께
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),
          Row(
            children: [
              _pillButton(
                icon: Icons.remove,
                onTap: () => _stepWorkDay(-0.5),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(255, 247, 185, 1),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: const Color.fromARGB(255, 189, 189, 189)),
                  ),
                  child: Text(
                    (_workDayCtrl.text.isEmpty
                        ? '0.0'
                        : _parseWorkDay(_workDayCtrl.text).toStringAsFixed(1)),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _pillButton(icon: Icons.add, onTap: () => _stepWorkDay(0.5)),
            ],
          ),
          const SizedBox(height: 16),
          // 공수 단가 라벨
          const Text(
            '공수 직접 입력',
            style: TextStyle(
              fontSize: 16, // 📌 라벨 글자 크기
              fontWeight: FontWeight.normal, // 📌 라벨 글자 굵기
              color: Colors.black, // 📌 팔레트 메인 글자 색상
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _workDayCtrl,
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: "0.0 ~ 100.0",
              hintStyle: TextStyle(color: Colors.grey.shade400), // 📌 힌트 더 옅은 색
              border: const OutlineInputBorder(
                borderSide: BorderSide(color: kAppBarColor),
              ),
              focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: kAppBarColor, width: 2),
              ),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          // 공수 단가 라벨
          const Text(
            '메모 (선택)',
            style: TextStyle(
              fontSize: 16, // 📌 라벨 글자 크기
              fontWeight: FontWeight.normal, // 📌 라벨 글자 굵기
              color: Colors.black, // 📌 팔레트 메인 글자 색상
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _memoCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: "오늘 하루는.....",
              hintStyle: TextStyle(color: Colors.grey.shade400), // 📌 힌트 더 옅은 색
              border: const OutlineInputBorder(
                borderSide: BorderSide(color: kAppBarColor),
              ),
              focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: kAppBarColor, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kSaveButtonColor, // 저장 버튼 색상
                foregroundColor: Colors.black, // 저장 버튼 텍스트 색상
              ),
              onPressed: _save,
              child: const Text(
                '저장',
                style: TextStyle(
                  fontSize: 18, // 📌 라벨 글자 크기
                  fontWeight: FontWeight.bold, // 📌 라벨 글자 굵기
                  color: Colors.black, // 📌 팔레트 메인 글자 색상
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pillButton({required IconData icon, required VoidCallback onTap}) {
    return SizedBox(
      width: 56,
      height: 44,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
          side: BorderSide(color: Colors.grey.shade400),
          backgroundColor: Colors.white,
        ),
        child: Icon(icon, color: Colors.black),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import 'daily_input_page.dart';
import 'work_calendar_bottom_summary.dart';

Future<void> saveWorkData(Map<String, Map<String, dynamic>> data) async {
  final prefs = await SharedPreferences.getInstance();
  final jsonString = jsonEncode(data);
  await prefs.setString('workData', jsonString);
}

Future<Map<String, Map<String, dynamic>>> loadWorkData() async {
  final prefs = await SharedPreferences.getInstance();
  final jsonString = prefs.getString('workData');
  if (jsonString == null) return {};
  final decoded = jsonDecode(jsonString);
  return Map<String, Map<String, dynamic>>.from(
    (decoded as Map).map((k, v) => MapEntry(
          k.toString(),
          Map<String, dynamic>.from(v as Map),
        )),
  );
}

const Color kSystemBarColor = Color(0xFF1E2A45);
const Color kAppBarColor = Color(0xFF3C486B);
const Color kBodyBackground = Color(0xFFF0F0F0);
const Color kSaveButtonColor = Color(0xFFF9D949);
const Color kDeleteButtonColor = Color(0xFFF45050);

class WorkCalendarPage extends StatefulWidget {
  const WorkCalendarPage({super.key});

  @override
  State<WorkCalendarPage> createState() => _WorkCalendarPageState();
}

class _WorkCalendarPageState extends State<WorkCalendarPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  bool userIsPremium = false;
  final double _adjacentMonthOpacity = 0.3;

  final Map<String, Map<String, dynamic>> workData = {};

  num? _getDayPay(Map<String, dynamic>? data) {
    if (data == null) return null;
    final v = data['dayPay'] ?? data['unitPrice'];
    if (v == null) return null;
    if (v is num) return v;
    return num.tryParse(v.toString());
  }

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _loadPremiumFlag();
  }

  Future<void> _loadInitial() async {
    final loaded = await loadWorkData();
    if (!mounted) return;
    if (loaded.isNotEmpty) {
      setState(() {
        workData
          ..clear()
          ..addAll(loaded);
      });
    }
  }

  Future<void> _loadPremiumFlag() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => userIsPremium = prefs.getBool('isPremium') ?? false);
  }

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(_focusedDay.year, _focusedDay.month, 1);
    final lastDay = DateTime(_focusedDay.year, _focusedDay.month + 1, 0);
    final daysInMonth = lastDay.day;

    final today = DateTime.now();
    final todayKey = DateFormat('yyyy-MM-dd').format(today);

    int emptyBefore = firstDay.weekday % 7;
    final filledCells = emptyBefore + daysInMonth;

    final prevYear =
        _focusedDay.month == 1 ? _focusedDay.year - 1 : _focusedDay.year;
    final prevMonth = _focusedDay.month == 1 ? 12 : _focusedDay.month - 1;
    final prevMonthLastDay = DateTime(prevYear, prevMonth + 1, 0).day;
    List<int> prevMonthDates = List.generate(
      emptyBefore,
      (i) => prevMonthLastDay - (emptyBefore - 1) + i,
    );

    // ✅ 항상 6주(42칸) 고정
    const int totalCells = 42;

    return Scaffold(
      backgroundColor: kBodyBackground,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: kAppBarColor,
        foregroundColor: Colors.white,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: kSystemBarColor,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onPressed: () {
                setState(() {
                  _focusedDay =
                      DateTime(_focusedDay.year, _focusedDay.month - 1, 1);
                  _selectedDay = null;
                });
              },
            ),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${_focusedDay.year}년 ${_focusedDay.month}월',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios, color: Colors.white),
              onPressed: () {
                setState(() {
                  _focusedDay =
                      DateTime(_focusedDay.year, _focusedDay.month + 1, 1);
                  _selectedDay = null;
                });
              },
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildWeekDaysRow(context),
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.542,
            child: GestureDetector(
              onHorizontalDragEnd: (details) {
                setState(() {
                  if (details.primaryVelocity! < 0) {
                    _focusedDay =
                        DateTime(_focusedDay.year, _focusedDay.month + 1, 1);
                  } else if (details.primaryVelocity! > 0) {
                    _focusedDay =
                        DateTime(_focusedDay.year, _focusedDay.month - 1, 1);
                  }
                  _selectedDay = null;
                });
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final totalHeight = constraints.maxHeight;
                  final weekCount = (filledCells / 7).ceil(); // 5 or 6
                  final childAspectRatio =
                      (constraints.maxWidth / 7) / (totalHeight / weekCount);

                  return GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      childAspectRatio: childAspectRatio,
                    ),
                    itemCount: totalCells,
                    itemBuilder: (context, index) {
                      if (index < emptyBefore) {
                        final day = prevMonthDates[index];
                        final date = DateTime(prevYear, prevMonth, day);
                        final dateKey = DateFormat('yyyy-MM-dd').format(date);
                        final data = workData[dateKey];
                        final weekday = date.weekday % 7;

                        Color dayColor = Colors.grey.shade400;
                        if (weekday == 6)
                          dayColor = Colors.blue.shade300;
                        else if (weekday == 0) dayColor = Colors.red.shade300;
                        final isToday = dateKey == todayKey;

                        return _buildIldaoCell(
                          date: date,
                          dayTextColor: dayColor,
                          data: data,
                          isToday: isToday,
                          isAdjacentMonth: true,
                          isSixWeeks: true,
                        );
                      }

                      if (index >= emptyBefore + daysInMonth) {
                        final day = index - (emptyBefore + daysInMonth) + 1;
                        final date = DateTime(
                            _focusedDay.year, _focusedDay.month + 1, day);
                        final dateKey = DateFormat('yyyy-MM-dd').format(date);
                        final data = workData[dateKey];
                        final weekday = date.weekday % 7;

                        Color dayColor = Colors.grey.shade400;
                        if (weekday == 6)
                          dayColor = Colors.blue.shade300;
                        else if (weekday == 0) dayColor = Colors.red.shade300;
                        final isToday = dateKey == todayKey;

                        return _buildIldaoCell(
                          date: date,
                          dayTextColor: dayColor,
                          data: data,
                          isToday: isToday,
                          isAdjacentMonth: true,
                          isSixWeeks: true,
                        );
                      }

                      final day = index - emptyBefore + 1;
                      final date =
                          DateTime(_focusedDay.year, _focusedDay.month, day);
                      final dateKey = DateFormat('yyyy-MM-dd').format(date);
                      final data = workData[dateKey];
                      final weekday = date.weekday % 7;

                      Color dayColor = Colors.black;
                      if (weekday == 6)
                        dayColor = const Color.fromARGB(255, 0, 47, 255);
                      else if (weekday == 0)
                        dayColor = const Color.fromARGB(255, 255, 17, 0);
                      final isToday = dateKey == todayKey;

                      return _buildIldaoCell(
                        date: date,
                        dayTextColor: dayColor,
                        data: data,
                        isToday: isToday,
                        isAdjacentMonth: false,
                        isSixWeeks: true,
                      );
                    },
                  );
                },
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 35,
            child: Container(
              color: Colors.black,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 16),
              child: const Text(
                '공수',
                style: TextStyle(
                  color: Colors.yellow,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 0.0),
          Expanded(
            flex: 3,
            child: WorkCalendarBottomSummary(
              workData: workData,
              focusedMonth: _focusedDay,
              isPremium: userIsPremium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIldaoCell({
    required DateTime date,
    required Color dayTextColor,
    required Map<String, dynamic>? data,
    required bool isToday,
    required bool isAdjacentMonth,
    required bool isSixWeeks,
  }) {
    final dateKey = DateFormat('yyyy-MM-dd').format(date);
    final day = date.day;
    final opacity = isAdjacentMonth ? _adjacentMonthOpacity : 1.0;
    final isSelected = _selectedDay != null &&
        DateFormat('yyyy-MM-dd').format(_selectedDay!) == dateKey;

    final dayPay = _getDayPay(data);
    final workDay = (data?['workDay'] ?? 0);
    final siteName = (data?['siteName'] ?? '').toString();

    return LayoutBuilder(
      builder: (context, constraints) {
        final cellHeight = constraints.maxHeight;
        const scaleFactor = 0.85;

        final badgeFont = (cellHeight * 0.20 * scaleFactor).clamp(10.0, 15.0);
        final bottomFont = (cellHeight * 0.11 * scaleFactor).clamp(9.0, 13.0);

        return GestureDetector(
          onTap: () async {
            setState(() => _selectedDay = date);

            final result = await Navigator.push<Map<String, dynamic>?>(
              context,
              MaterialPageRoute(
                builder: (_) => DailyInputPage(
                  selectedDate: date,
                  initialData: data,
                ),
              ),
            );

            if (result == null) return;

            // ✅ 오버플로 방지: Navigator.pop() 직후 setState를 한 프레임 지연
            Future.delayed(Duration.zero, () async {
              if (result['__delete__'] == true) {
                setState(() => workData.remove(dateKey));
                await saveWorkData(workData);
                return;
              }

              setState(() {
                workData[dateKey] = {
                  'workDay': (result['workDay'] ?? 0).toDouble(),
                  'dayPay': result['dayPay'] ?? 0,
                  'siteName': result['siteName'] ?? '',
                  'memo': result['memo'] ?? '',
                  'adjustment': (result['adjustment'] ?? 0).toDouble(),
                  'leave': (result['leave'] ?? 0).toInt(),
                };
              });
              await saveWorkData(workData);
            });
          },
          child: Opacity(
            opacity: opacity,
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
              decoration: BoxDecoration(
                color: isSelected ? kAppBarColor.withOpacity(0.10) : null,
                border: Border.all(
                  color: isSelected
                      ? kAppBarColor
                      : (isToday ? kSaveButtonColor : Colors.grey.shade300),
                  width: (isToday || isSelected) ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w500,
                      color: isSelected ? kAppBarColor : dayTextColor,
                    ),
                  ),
                  const SizedBox(height: 0.0),
                  Expanded(
                    child: Center(
                      child: (workDay != 0)
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 0.4),
                              decoration: BoxDecoration(
                                color: _colorForWorkDay(workDay),
                                borderRadius: BorderRadius.circular(3.0),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '$workDay',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: badgeFont.toDouble(),
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                  if (dayPay != null && dayPay > 0)
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          NumberFormat('#,###').format(dayPay),
                          style: TextStyle(
                            fontSize: bottomFont + 4,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  if (siteName.isNotEmpty)
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          siteName,
                          style: TextStyle(
                            fontSize: bottomFont + 2,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Color _colorForWorkDay(dynamic workDay) {
    if (workDay is num) {
      if (workDay <= 0.5) return const Color.fromARGB(255, 0, 4, 254);
      if (workDay == 1) return Colors.black;
      if (workDay > 1 && workDay < 2)
        return const Color.fromARGB(255, 126, 125, 125);
      if (workDay >= 2) return const Color.fromARGB(255, 255, 17, 0);
    }
    return Colors.grey.shade300;
  }

  Widget _buildWeekDaysRow(BuildContext context) {
    const weekDays = ['일', '월', '화', '수', '목', '금', '토'];
    return Container(
      color: Theme.of(context).primaryColor,
      child: Row(
        children: weekDays.map((d) {
          Color textColor = Colors.white;
          if (d == '토') {
            textColor = const Color.fromARGB(255, 1, 14, 254);
          } else if (d == '일') {
            textColor = const Color.fromARGB(255, 255, 1, 1);
          }
          return Expanded(
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 1, horizontal: 1),
              child: Text(
                d,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

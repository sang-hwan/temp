import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../home/cube_home_page.dart';
import '../auth/login_page.dart';
import 'premium_info_page.dart';

/// 🎨 색상 상수 정의
const Color kSystemBarColor = Color(0xFF1E2A45);
const Color kAppBarColor = Color(0xFF3C486B);
const Color kBodyBackground = Color(0xFFF0F0F0);
const Color kSaveButtonColor = Color(0xFFF9D949);
const Color kDeleteButtonColor = Color(0xFFF45050);

class MypagePage extends StatefulWidget {
  const MypagePage({super.key});

  @override
  State<MypagePage> createState() => _MypagePageState();
}

class _MypagePageState extends State<MypagePage> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  String userName = "";
  String phoneNumber = "";
  String? profileImageUrl;
  File? profileImageFile;

  bool _showCompleteButton = false;

  final TextStyle labelStyle =
      const TextStyle(fontSize: 16, fontWeight: FontWeight.w500);
  final TextStyle valueStyle =
      const TextStyle(fontSize: 16, fontWeight: FontWeight.w400);

  @override
  void initState() {
    super.initState();

    // ✅ 로컬(SharedPreferences) 우선 로드, 없으면 Firestore에서 불러오기
    _loadUserData();

    // ✅ 프로필 완성 상태 확인 (SharedPreferences 기준)
    _checkProfileCompleteStatus();

    // ✅ 상태바/네비게이션바 색상 설정
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: kSystemBarColor,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: kSystemBarColor,
      systemNavigationBarIconBrightness: Brightness.light,
    ));
  }

  /// ✅ 로컬 데이터 우선 불러오기, 없으면 Firestore에서 가져와 캐싱
  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final localName = prefs.getString('userName');
    final localPhone = prefs.getString('phoneNumber');
    final localImage = prefs.getString('profileImageUrl');

    if (localName != null && localPhone != null) {
      // 🔹 로컬 데이터가 있을 경우 즉시 표시
      setState(() {
        userName = localName;
        phoneNumber = localPhone;
        profileImageUrl = localImage;
      });
    } else {
      // 🔹 로컬 데이터가 없으면 Firestore에서 불러와 로컬에 저장
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;
      try {
        final doc = await _firestore.collection('users').doc(uid).get();
        if (doc.exists) {
          final data = doc.data();
          userName = (data?['name'] ?? '').trim();
          phoneNumber = (data?['phone'] ?? '').trim();
          profileImageUrl = data?['profileImageUrl'] as String?;
          // 로컬 캐싱
          await prefs.setString('userName', userName);
          await prefs.setString('phoneNumber', phoneNumber);
          if (profileImageUrl != null) {
            await prefs.setString('profileImageUrl', profileImageUrl!);
          }
          setState(() {});
        }
      } catch (e) {
        debugPrint('❌ 사용자 데이터 불러오기 실패: $e');
      }
    }
  }

  /// ✅ 프로필 완성 상태 SharedPreferences 확인
  Future<void> _checkProfileCompleteStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final isComplete = prefs.getBool('isProfileComplete') ?? false;
    setState(() => _showCompleteButton = !isComplete);
  }

  /// ✅ Firestore + 로컬 동시 저장
  Future<void> _saveUserData() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final prefs = await SharedPreferences.getInstance();

    // 🔹 Firestore 저장
    await _firestore.collection('users').doc(uid).set({
      'name': userName,
      'phone': phoneNumber,
      'profileImageUrl': profileImageUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // 🔹 로컬 캐싱
    await prefs.setString('userName', userName);
    await prefs.setString('phoneNumber', phoneNumber);
    if (profileImageUrl != null) {
      await prefs.setString('profileImageUrl', profileImageUrl!);
    }
  }

  /// ✅ 이름/전화번호 필수 검증 + Firestore+로컬 저장 + 홈 이동
  Future<void> _validateAndSaveProfile() async {
    if (userName.trim().isEmpty || phoneNumber.trim().isEmpty) {
      _showMissingInfoDialog();
      return;
    }

    await _saveUserData();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isProfileComplete', true);

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const CubeHomePage()),
      );
    }
  }

  /// ⚠️ 필수 항목 누락 알림
  void _showMissingInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('입력 필요'),
        content: const Text('이름과 전화번호를 모두 입력해야 합니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  /// ✅ 프로필 이미지 선택 및 업로드 + Firestore/로컬 반영
  Future<void> _pickProfileImage() async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final file = File(picked.path);
    setState(() => profileImageFile = file);

    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    try {
      final ref = _storage.ref().child('profileImages/$uid.jpg');
      await ref.putFile(file);
      final url = await ref.getDownloadURL();
      setState(() => profileImageUrl = url);
      await _saveUserData();
    } catch (e) {
      debugPrint('❌ 프로필 이미지 업로드 실패: $e');
    }
  }

  /// ✅ 이름 수정
  void _editName() async {
    final result = await _showEditDialog('이름', userName);
    if (result != null && result.trim().isNotEmpty) {
      setState(() => userName = result.trim());
      _saveUserData();
    }
  }

  /// ✅ 전화번호 수정
  void _editPhoneNumber() async {
    final result = await _showEditDialog('전화번호', phoneNumber);
    if (result != null && result.trim().isNotEmpty) {
      setState(() => phoneNumber = result.trim());
      _saveUserData();
    }
  }

  /// ✅ 이름/전화번호 공용 입력 다이얼로그
  Future<String?> _showEditDialog(String title, String currentValue) async {
    final controller = TextEditingController(text: currentValue);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$title 수정'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textAlign: TextAlign.left,
          style: const TextStyle(fontSize: 16),
          decoration: InputDecoration(
            hintText: '$title 입력',
            focusedBorder: const OutlineInputBorder(
              borderSide: BorderSide(color: Colors.red),
            ),
            enabledBorder: const OutlineInputBorder(
              borderSide: BorderSide(color: Colors.grey),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('취소')),
          TextButton(
            style: TextButton.styleFrom(
                foregroundColor: const Color.fromARGB(255, 247, 58, 0)),
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  /// ✅ 비밀번호 변경
  void _changePassword() {
    showDialog(
      context: context,
      builder: (context) {
        final current = TextEditingController();
        final new1 = TextEditingController();
        final new2 = TextEditingController();
        return AlertDialog(
          title: const Text('비밀번호 변경'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: current,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: '현재 비밀번호')),
              TextField(
                  controller: new1,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: '새 비밀번호')),
              TextField(
                  controller: new2,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: '새 비밀번호 확인')),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('취소')),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: kSaveButtonColor),
              onPressed: () async {
                if (new1.text == new2.text && new1.text.isNotEmpty) {
                  try {
                    await _auth.currentUser?.updatePassword(new1.text);
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("비밀번호가 변경되었습니다.")));
                  } catch (e) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text("오류: $e")));
                  }
                }
                Navigator.pop(context);
              },
              child: const Text('저장'),
            ),
          ],
        );
      },
    );
  }

  /// ✅ 문의하기
  void _showInquiryPopup() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('문의하기'),
        content: const Text('관련 문의\n010-3235-7368.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('닫기'))
        ],
      ),
    );
  }

  /// ✅ 앱 정보
  void _showAppInfoPopup() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('앱 정보'),
        content: const Text('전국플랜트건설노동조합 조합원들의 편익을 위해 제작되었습니다.\n7소대 화이팅!!'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('확인'))
        ],
      ),
    );
  }

  /// ✅ 로그아웃
  void _logout() async {
    await _auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear(); // 🔹 로컬 캐시 초기화
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  /// ✅ 프리미엄 안내 페이지 이동
  void _goToPremiumPage() {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => const PremiumInfoPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBodyBackground,
      appBar: AppBar(
        backgroundColor: kAppBarColor,
        title: const Text('마이페이지'),
        elevation: 0,
        foregroundColor: Colors.white,
        actions: [
          if (_showCompleteButton)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: ElevatedButton(
                onPressed: _validateAndSaveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kSaveButtonColor,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text('완료', style: TextStyle(color: Colors.black)),
              ),
            )
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          /// 프로필 이미지
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundImage: profileImageFile != null
                      ? FileImage(profileImageFile!)
                      : (profileImageUrl != null
                              ? NetworkImage(profileImageUrl!)
                              : const AssetImage('assets/sample_profile.png'))
                          as ImageProvider,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onTap: _pickProfileImage,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: Colors.grey),
                      ),
                      padding: const EdgeInsets.all(6),
                      child:
                          const Icon(Icons.add, size: 20, color: Colors.black),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          ListTile(
            title: const Text('프리미엄 전환'),
            trailing: const Icon(Icons.diamond, size: 20, color: Colors.orange),
            onTap: _goToPremiumPage,
          ),

          /// 필수 항목 (이름, 전화번호)
          ListTile(
            leading: Text('이름', style: labelStyle),
            title: Text(
              userName.isEmpty ? '* 필수 입력 항목입니다.' : userName,
              style: TextStyle(
                fontSize: 16,
                color: userName.isEmpty ? Colors.red : Colors.black,
              ),
            ),
            trailing: const Icon(Icons.edit),
            onTap: _editName,
          ),
          ListTile(
            leading: Text('전화번호', style: labelStyle),
            title: Text(
              phoneNumber.isEmpty ? '* 필수 입력 항목입니다.' : phoneNumber,
              style: TextStyle(
                fontSize: 16,
                color: phoneNumber.isEmpty ? Colors.red : Colors.black,
              ),
            ),
            trailing: const Icon(Icons.edit),
            onTap: _editPhoneNumber,
          ),

          const Divider(),
          ListTile(
              title: const Text('비밀번호 변경'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: _changePassword),
          ListTile(
              title: const Text('문의하기'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: _showInquiryPopup),
          ListTile(
              title: const Text('앱 정보'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: _showAppInfoPopup),
          ListTile(
              title: const Text('로그아웃'),
              trailing: const Icon(Icons.logout),
              onTap: _logout),

          const SizedBox(height: 20),

          /// ✅ 하단 저장 버튼
          ElevatedButton(
            onPressed: _validateAndSaveProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: kSaveButtonColor,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: const Text('저장',
                style: TextStyle(color: Colors.black, fontSize: 16)),
          ),
        ],
      ),
    );
  }
}

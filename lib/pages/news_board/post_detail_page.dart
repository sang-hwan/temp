import 'package:flutter/material.dart';
import 'news_post_model.dart'; // 게시글, 댓글 모델
import 'write_news_page.dart'; // 글쓰기 페이지
import 'package:firebase_storage/firebase_storage.dart';

// ✅ Firestore 추가 (UI/기능은 그대로 유지하고, 원격 쓰기/읽기만 연결)
import 'package:cloud_firestore/cloud_firestore.dart';

// ---------------------------------------------------------------------------
// 전역 팔레트 (colors.dart 없음 → 이 파일 상단에 정의)
//  - 기능/구조 변경 없이 "색상만" 주입
// ---------------------------------------------------------------------------
const Color kSystemBarColor = Color(0xFF1E2A45); // 시스템바(여기선 직접 사용 X)
const Color kAppBarColor = Color(0xFF3C486B); // AppBar 메인 네이비
const Color kBodyBackground = Color(0xFFF0F0F0); // 화면 배경 연그레이
const Color kSaveButtonColor = Color(0xFFF9D949); // 저장/등록 포인트 옐로우
const Color kDeleteButtonColor = Color(0xFFF45050); // 삭제 레드

/// 게시글 상세 페이지
/// - 이미지 슬라이더 포함
/// - 댓글 UI는 비활성화(숨김)
/// - 글삭제 기능 추가
class PostDetailPage extends StatefulWidget {
  final Post post;

  const PostDetailPage({super.key, required this.post});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  // ✅ 원본 UI/로직은 유지하되, 화면 표시값은 이 _post를 통해 관리
  late Post _post;

  // ✅ 로컬 더미(post.id가 'local-'로 시작)인지 판단 → 로컬일 땐 Firestore 작업 생략
  bool get _isRemote => !_post.id.toLowerCase().startsWith('local-');

  // ✅ Firestore 문서 참조 (컬렉션명: 'news' — 보안규칙에 맞춤)
  DocumentReference<Map<String, dynamic>> get _docRef =>
      FirebaseFirestore.instance.collection('news').doc(_post.id);

  @override
  void initState() {
    super.initState();
    _post = widget.post;

    // ✅ (선택) 원격 문서를 실시간 반영하고 싶다면 단일 문서 스트림을 구독
    if (_isRemote) {
      _docRef.snapshots().listen((snap) {
        if (!snap.exists) return;
        final data = snap.data();
        if (data == null) return;
        setState(() {
          _post = Post.fromMap(data, snap.id);
        });
      });
    }
  }

  /// ✅ 글삭제 처리 함수 (이미지 포함)
  Future<void> _deletePost() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('게시글 삭제'),
        content: const Text('정말 이 게시글과 첨부된 사진을 모두 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: kDeleteButtonColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        // ✅ Firestore 문서 삭제
        await FirebaseFirestore.instance
            .collection('news_posts')
            .doc(widget.post.id)
            .delete();

        // ✅ 첨부 이미지 삭제 (Storage)
        if (widget.post.imageUrls.isNotEmpty) {
          for (final url in widget.post.imageUrls) {
            try {
              await FirebaseStorage.instance.refFromURL(url).delete();
              debugPrint('🗑️ 이미지 삭제 완료: $url');
            } catch (e) {
              debugPrint('⚠️ 이미지 삭제 실패: $e');
            }
          }
        }

        // ✅ 삭제 완료 로그 + 화면 닫기
        debugPrint('✅ 게시글 및 첨부 이미지 삭제 완료: ${widget.post.id}');
        if (mounted) Navigator.pop(context, '__delete__');
      } catch (e) {
        debugPrint('❌ 게시글 삭제 실패: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('삭제 실패: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime safeCreatedAt = _post.createdAt ?? DateTime.now();

    return Scaffold(
      backgroundColor: kBodyBackground,
      appBar: AppBar(
        backgroundColor: kAppBarColor,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
        title: Text(
          _post.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          // 글수정 버튼
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextButton(
              onPressed: () async {
                final editedPost = await Navigator.push<Post>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => WriteNewsPage(post: _post),
                  ),
                );

                if (editedPost != null) {
                  setState(() {
                    _post.title = editedPost.title;
                    _post.content = editedPost.content;
                    _post.imageUrls = editedPost.imageUrls;
                  });

                  if (_isRemote) {
                    try {
                      await _docRef.update(
                        editedPost.toMap(), // ✅ 불필요한 forUpdate 제거
                      );
                    } catch (e) {
                      debugPrint('Update failed: $e');
                    }
                  }
                }
              },
              style: TextButton.styleFrom(
                backgroundColor: kSaveButtonColor,
                foregroundColor: Colors.black87,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('수정'),
            ),
          ),

          // 글삭제 버튼
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextButton(
              onPressed: _deletePost,
              style: TextButton.styleFrom(
                backgroundColor: kDeleteButtonColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('삭제'),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16), // ✅ required 수정
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_post.imageUrls.isNotEmpty)
              SizedBox(
                height: 200,
                child: PageView.builder(
                  itemCount: _post.imageUrls.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          _post.imageUrls[index],
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  _post.content,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '작성일: ${safeCreatedAt.year}-${safeCreatedAt.month.toString().padLeft(2, '0')}-${safeCreatedAt.day.toString().padLeft(2, '0')}',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}

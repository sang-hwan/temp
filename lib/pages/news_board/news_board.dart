import 'package:flutter/material.dart';
import 'news_post_model.dart'; // 게시글, 댓글 모델 (⚠️ Post.fromMap/ id 포함된 최신본이어야 함)
import 'package:cloud_firestore/cloud_firestore.dart'; // ✅ Firestore 추가
import 'post_detail_page.dart'; // 게시글 상세 페이지
import 'write_news_page.dart'; // 글쓰기/수정 페이지
import 'news_card.dart';

// ---------------------------------------------------------------------------
// 전역 팔레트 (colors.dart 없음 → 본 파일 상단에 정의)
//   - 기능/구조 변경 없이 "색상만" 주입
//   - kSystemBarColor는 이 파일에선 직접 사용하지 않음(필요시 상단 SystemUiOverlay에서 활용)
// ---------------------------------------------------------------------------
const Color kSystemBarColor = Color(0xFF1E2A45); // 시스템바(여기선 직접 사용 X)
const Color kAppBarColor = Color(0xFF3C486B); // AppBar 메인 네이비
const Color kBodyBackground = Color(0xFFF0F0F0); // 화면 배경 연그레이
const Color kSaveButtonColor = Color(0xFFF9D949); // 저장/등록 포인트 옐로우
const Color kDeleteButtonColor = Color(0xFFF45050); // 삭제 레드(본 파일에선 사용 X)

/// 📢 현장이슈 메인 페이지
class NewsBoard extends StatefulWidget {
  const NewsBoard({super.key});

  @override
  State<NewsBoard> createState() => _NewsBoardState();
}

class _NewsBoardState extends State<NewsBoard> {
  // ✅ Firestore 컬렉션 참조 (보안 규칙에 맞춰 'news' 사용)
  final _newsRef = FirebaseFirestore.instance
      .collection('news')
      .orderBy('createdAt', descending: true);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ✅ 화면 배경색 팔레트 적용
      backgroundColor: kBodyBackground,
      appBar: AppBar(
        backgroundColor: kAppBarColor,
        iconTheme: const IconThemeData(
          color: Colors.white, // 뒤로가기 버튼 색상 흰색
        ),
        title: const Text(
          '소식지',
          style: TextStyle(
            color: Colors.white, // 제목 텍스트 색상 흰색
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextButton(
              onPressed: () async {
                // ✅ 글쓰기 페이지로 이동만 (저장은 해당 페이지에서 Firestore로 처리)
                await Navigator.push<Post?>(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const WriteNewsPage()),
                );
                // 👉 스트림이므로 setState 불필요(자동 갱신)
              },
              // ✅ "글쓰기" 버튼에 저장/등록 포인트 컬러 적용
              style: TextButton.styleFrom(
                backgroundColor: kSaveButtonColor,
                // 옐로우 대비를 위해 글자색은 진한 톤으로 지정 (색상 변경만)
                foregroundColor: Colors.black87,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('글쓰기'),
            ),
          ),
        ],
      ),
      // ✅ 로컬 리스트 대신 Firestore 스트림으로 목록 렌더링
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _newsRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            // 간단 로딩 (UI 구조 유지)
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('오류가 발생했습니다: ${snapshot.error}'));
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('게시글이 없습니다.'));
          }

          // ✅ 문서 → Post 변환 (createdAt null 가드 포함)
          final posts = docs.map((d) {
            final post = Post.fromMap(d.data(), d.id);
            // UI가 DateTime을 기대하므로, 서버시간 미반영(null)일 때 임시값 가드
            post.createdAt ??= DateTime.now();
            return post;
          }).toList();

          return ListView.builder(
            itemCount: posts.length,
            itemBuilder: (context, index) {
              final post = posts[index];
              return NewsCard(
                post: post,
                onTap: () async {
                  // ✅ 상세 페이지로 이동(원래 흐름 유지)
                  final editedPost = await Navigator.push<Post?>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PostDetailPage(post: post),
                    ),
                  );
                  // ✅ Firestore 스트림이므로 수동 setState 필요 없음
                  if (editedPost == null) {
                    // 삭제된 경우에도 스트림이 목록을 자동 반영
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}

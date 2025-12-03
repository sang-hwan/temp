import 'package:flutter/material.dart';
import 'market_post_model.dart' hide MarketWritePostPage;
import 'market_post_detail_page.dart';
import 'market_write_post_page.dart';
import 'market_card.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// ---------------------------------------------------------------------------
/// 🎨 전역 팔레트 색상
/// ---------------------------------------------------------------------------
const Color kSystemBarColor = Color(0xFF1E2A45);
const Color kAppBarColor = Color(0xFF3C486B);
const Color kBodyBackground = Color(0xFFF0F0F0);
const Color kSaveButtonColor = Color(0xFFF9D949);
const Color kDeleteButtonColor = Color(0xFFF45050);

/// 🛒 장터 게시판 페이지
class MarketPage extends StatefulWidget {
  const MarketPage({super.key});

  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage> {
  final _marketCol = FirebaseFirestore.instance.collection('market_posts');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBodyBackground,
      appBar: AppBar(
        backgroundColor: kAppBarColor,
        foregroundColor: Colors.white,
        title: const Text('장터'),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextButton(
              onPressed: () async {
                // ✅ 글쓰기 페이지 이동 (저장은 Firestore 내부에서 처리)
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MarketWritePostPage(),
                  ),
                );
              },
              style: TextButton.styleFrom(
                backgroundColor: kSaveButtonColor,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('글쓰기'),
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _marketCol.orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('에러가 발생했습니다.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('아직 게시글이 없습니다.'));
          }

          final posts = docs
              .map((doc) => MarketPost.fromJson(
                    doc.data() as Map<String, dynamic>,
                    doc.id,
                  ))
              .toList();

          return ListView.builder(
            itemCount: posts.length,
            itemBuilder: (context, index) {
              final post = posts[index];

              return MarketCard(
                post: post,
                onTap: () async {
                  // ✅ 디테일 페이지로 이동
                  final result = await Navigator.push<MarketPost?>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MarketPostDetailPage(post: post),
                    ),
                  );

                  // ✅ 뒤로가기(null 반환) → 아무 동작 없음
                  if (result == null) return;

                  // ✅ 삭제 신호: 빈 객체로 반환된 경우
                  if (result.toJson().isEmpty) {
                    await _marketCol.doc(post.id).delete();
                    return;
                  }

                  // ✅ 수정 신호: 정상 데이터 반환된 경우
                  await _marketCol.doc(post.id).update(result.toJson());
                },
              );
            },
          );
        },
      ),
    );
  }
}

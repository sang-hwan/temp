import 'package:flutter/material.dart';
import 'job_post_model.dart';
import 'job_post_detail_page.dart';
import 'job_write_post_page.dart';
import 'job_card.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// ---------------------------------------------------------------------------
/// 전역 팔레트 색상
/// ---------------------------------------------------------------------------
const Color kSystemBarColor = Color(0xFF1E2A45);
const Color kAppBarColor = Color(0xFF3C486B);
const Color kBodyBackground = Color(0xFFF0F0F0);
const Color kSaveButtonColor = Color(0xFFF9D949);
const Color kDeleteButtonColor = Color(0xFFF45050);

/// 👷 일자리 나눔 게시판 페이지
class JobBoardPage extends StatefulWidget {
  const JobBoardPage({super.key});

  @override
  State<JobBoardPage> createState() => _JobBoardPageState();
}

class _JobBoardPageState extends State<JobBoardPage> {
  final _jobCol = FirebaseFirestore.instance.collection('jobs');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBodyBackground,
      appBar: AppBar(
        backgroundColor: kAppBarColor,
        foregroundColor: Colors.white,
        title: const Text('일자리 나눔'),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextButton(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const WritePostPage()),
                );
                if (mounted && result == true) setState(() {});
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
        stream: _jobCol.orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('오류가 발생했습니다.'));
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('게시글이 없습니다.'));
          }

          final posts = docs
              .map((doc) =>
                  Post.fromJson(doc.data() as Map<String, dynamic>, doc.id))
              .toList();

          return ListView.builder(
            itemCount: posts.length,
            itemBuilder: (context, index) {
              final post = posts[index];
              return JobCard(
                post: post,
                onTap: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PostDetailPage(post: post),
                    ),
                  );

                  if (!mounted) return;

                  // ✅ 삭제 요청 시: 상세 페이지에서 이미 다이얼로그 처리됨 → Firestore에서만 삭제
                  if (result == '__delete__') {
                    try {
                      await _jobCol.doc(post.id).delete();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('게시글이 삭제되었습니다.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('삭제 실패: $e')),
                        );
                      }
                    }
                    return;
                  }

                  // ✅ 수정된 게시글이면 Firestore 갱신
                  if (result is Post) {
                    await _jobCol.doc(post.id).update(result.toJson());
                  }

                  // ✅ 게시글이 삭제된 경우 새로고침만
                  if (result == 'deleted') {
                    setState(() {}); // 리스트 새로고침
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

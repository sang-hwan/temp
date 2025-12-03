import 'package:flutter/material.dart';
import 'market_post_model.dart';
import 'market_write_post_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ---------------------------------------------------------------------------
/// 🎨 전역 색상 팔레트
/// ---------------------------------------------------------------------------
const Color kSystemBarColor = Color(0xFF1E2A45);
const Color kAppBarColor = Color(0xFF3C486B);
const Color kBodyBackground = Color(0xFFF0F0F0);
const Color kSaveButtonColor = Color(0xFFF9D949);
const Color kDeleteButtonColor = Color(0xFFF45050);

/// 🛒 마켓 게시글 상세 페이지
class MarketPostDetailPage extends StatefulWidget {
  final MarketPost post;
  const MarketPostDetailPage({super.key, required this.post});

  @override
  State<MarketPostDetailPage> createState() => _MarketPostDetailPageState();
}

class _MarketPostDetailPageState extends State<MarketPostDetailPage> {
  final TextEditingController _commentController = TextEditingController();
  final _marketCol = FirebaseFirestore.instance.collection('market_posts');

  /// ✅ 댓글 추가
  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final writerName = prefs.getString('userName') ?? '익명';
    final writerImage = prefs.getString('userProfileImage') ?? '';
    final writerEmail = prefs.getString('userEmail') ?? '';

    final newComment = MarketComment(
      content: text,
      createdAt: DateTime.now(),
      writerName: writerName,
      writerImage: writerImage,
      writerEmail: writerEmail,
    );

    await _marketCol.doc(widget.post.id).update({
      'comments': FieldValue.arrayUnion([newComment.toJson()])
    });

    _commentController.clear();
    if (mounted) setState(() {}); // 🔄 댓글 UI 즉시 반영
  }

  /// ✅ 댓글 삭제
  Future<void> _deleteComment(MarketComment comment) async {
    await _marketCol.doc(widget.post.id).update({
      'comments': FieldValue.arrayRemove([comment.toJson()])
    });
    if (mounted) setState(() {}); // 🔄 반영
  }

  /// ✅ 댓글 수정
  Future<void> _editComment(MarketComment oldComment) async {
    final controller = TextEditingController(text: oldComment.content);

    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('댓글 수정'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: '댓글 내용 입력'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kSaveButtonColor,
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              final updated = controller.text.trim();
              if (updated.isNotEmpty) Navigator.pop(context, updated);
            },
            child: const Text('저장'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (result != null && result.isNotEmpty) {
      final updatedComment = oldComment.copyWith(
        content: result,
        createdAt: DateTime.now(),
      );

      await _marketCol.doc(widget.post.id).update({
        'comments': FieldValue.arrayRemove([oldComment.toJson()])
      });
      await _marketCol.doc(widget.post.id).update({
        'comments': FieldValue.arrayUnion([updatedComment.toJson()])
      });
      if (mounted) setState(() {});
    }
  }

  /// ✅ 게시글 삭제 확인 및 처리
  Future<void> _deletePost() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('게시글 삭제'),
        content: const Text('정말 삭제하시겠습니까?'),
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
    if (confirm == true) {
      await _marketCol.doc(widget.post.id).delete();
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBodyBackground,
      appBar: AppBar(
        backgroundColor: kAppBarColor,
        foregroundColor: Colors.white,
        title: Text(widget.post.title),
        actions: [
          ElevatedButton(
            onPressed: () async {
              final editedPost = await Navigator.push<MarketPost>(
                context,
                MaterialPageRoute(
                  builder: (_) => MarketWritePostPage(post: widget.post),
                ),
              );
              if (editedPost != null) {
                final updated = editedPost.copyWith(
                  updatedAt: DateTime.now(), // 🔒 null 안전 처리
                );
                await _marketCol.doc(widget.post.id).update(updated.toJson());
                if (mounted) {
                  setState(() {
                    widget.post.title = updated.title;
                    widget.post.content = updated.content;
                    widget.post.updatedAt = updated.updatedAt;
                  });
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: kSaveButtonColor,
              foregroundColor: Colors.black,
            ),
            child: const Text('수정'),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: _deletePost,
            style: ElevatedButton.styleFrom(
              backgroundColor: kDeleteButtonColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('삭제'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _marketCol.doc(widget.post.id).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data == null || snapshot.data!.data() == null) {
            Future.microtask(() {
              if (mounted) Navigator.pop(context);
            });
            return const SizedBox();
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final post = MarketPost.fromJson(data, widget.post.id);

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 🏷️ 제목
                        Text(post.content,
                            style: const TextStyle(fontSize: 16)),
                        const SizedBox(height: 8),

                        // 🗓️ 작성일
                        Text(
                          '작성일: ${post.createdAt.year}-${post.createdAt.month.toString().padLeft(2, '0')}-${post.createdAt.day.toString().padLeft(2, '0')}'
                          '${post.updatedAt != null ? '  ·  수정일: ${post.updatedAt!.year}-${post.updatedAt!.month.toString().padLeft(2, '0')}-${post.updatedAt!.day.toString().padLeft(2, '0')}' : ''}',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        const SizedBox(height: 8),

                        // 🖼️ 첨부 이미지 표시
                        if (post.imageUrls.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 200,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: post.imageUrls.length,
                              itemBuilder: (context, index) {
                                final url = post.imageUrls[index];
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      url,
                                      width: 200,
                                      height: 200,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(
                                          Icons.broken_image,
                                          size: 48,
                                          color: Colors.grey),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],

                        const SizedBox(height: 24),

                        Text(
                          '댓글 (${post.comments.length})',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (post.comments.isEmpty)
                          const Text('댓글이 없습니다.',
                              style: TextStyle(color: Colors.grey)),
                        ...post.comments.map((comment) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 12,
                                      backgroundImage: comment
                                              .writerImage.isNotEmpty
                                          ? NetworkImage(comment.writerImage)
                                          : const AssetImage(
                                                  'assets/default_profile.png')
                                              as ImageProvider,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      comment.writerName,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      onPressed: () => _editComment(comment),
                                      icon: const Icon(Icons.edit, size: 16),
                                      color: kAppBarColor,
                                    ),
                                    IconButton(
                                      onPressed: () => _deleteComment(comment),
                                      icon: const Icon(Icons.delete, size: 16),
                                      color: kDeleteButtonColor,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(comment.content,
                                    style: const TextStyle(fontSize: 14)),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 40),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 40,
                          child: TextField(
                            controller: _commentController,
                            decoration: const InputDecoration(
                              hintText: '댓글을 입력하세요',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kSaveButtonColor,
                          foregroundColor: Colors.black,
                        ),
                        onPressed: _addComment,
                        child: const Text('등록'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// lib/pages/job_board/job_card.dart
library;

import 'package:flutter/material.dart';
import 'job_post_model.dart';
import 'package:intl/intl.dart';

/// ---------------------------------------------------------------------------
/// 전역 팔레트
/// ---------------------------------------------------------------------------
const Color kSystemBarColor = Color(0xFF1E2A45);
const Color kAppBarColor = Color(0xFF3C486B);
const Color kBodyBackground = Color(0xFFF0F0F0);
const Color kSaveButtonColor = Color(0xFFF9D949);
const Color kDeleteButtonColor = Color(0xFFF45050);

/// 👷 잡보드 카드 위젯
/// - Firestore에서 불러온 Post를 카드 형태로 표시
/// - 최신 댓글 1개 미리보기, 작성시간 표시
class JobCard extends StatelessWidget {
  final Post post;
  final VoidCallback? onTap;

  const JobCard({super.key, required this.post, this.onTap});

  @override
  Widget build(BuildContext context) {
    // ✅ createdAt 널 가드
    final safeCreatedAt = post.createdAt ?? DateTime.now();

    // ✅ 최신 댓글
    final latestComment = post.comments.isNotEmpty ? post.comments.last : null;

    return Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 3,
        child: Material(
          color: Colors.transparent, // ✅ Card 색 유지
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// 👤 작성자 프로필 + 이름
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundImage: post.writerImage.isNotEmpty
                            ? NetworkImage(post.writerImage)
                            : null,
                        child: post.writerImage.isEmpty
                            ? const Icon(Icons.person, size: 16)
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        post.writerName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  /// 📝 제목 + 작성일
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          post.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat('yyyy-MM-dd HH:mm').format(safeCreatedAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  /// 📄 본문 일부
                  Text(
                    post.content,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 10),

                  /// 💬 최신 댓글
                  if (latestComment != null)
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 10,
                          backgroundImage: latestComment.writerImage.isNotEmpty
                              ? NetworkImage(latestComment.writerImage)
                              : const AssetImage('assets/default_profile.png')
                                  as ImageProvider,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${latestComment.writerName}: ${latestComment.content}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    const Text(
                      '댓글이 없습니다',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                ],
              ),
            ),
          ),
        ));
  }
}

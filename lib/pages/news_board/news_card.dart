/// lib/pages/news_board/news_card.dart
library;

import 'package:flutter/material.dart';
import 'news_post_model.dart';

/// 🧱 현장이슈/소식지 카드 위젯
/// -------------------------------------------------------------------------
/// 이 위젯은 게시판 목록(NewsBoard)에서 각 게시글을 ‘썸네일 중심 카드’로 표시.
///   - 이미지가 있을 경우 → 대표 이미지가 카드 상단 전체를 차지
///   - 제목, 작성자, 날짜 등은 하단에 간결하게 표시
///   - 카드 전체를 터치하면 상세 페이지(PostDetailPage)로 이동
///
/// ⚙️ 주요 변경점 (기존 대비)
///   1. 이미지가 “있을 때만” 보여주던 방식 → 항상 공간 확보 (비주얼 강조)
///   2. 제목/날짜 표시를 카드 하단에 단순하게 재배치
///   3. BoxFit.cover + ClipRRect 로 썸네일 느낌 강화
///   4. 카드 자체 margin/padding 조정 → 이미지 중심 구조
/// -------------------------------------------------------------------------
class NewsCard extends StatelessWidget {
  final Post post;
  final VoidCallback? onTap;

  const NewsCard({
    super.key,
    required this.post,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final safeCreatedAt = post.createdAt ?? DateTime.now();

    // 🔹 대표 이미지 URL 선택 (없으면 기본 placeholder)
    final String? thumbnailUrl =
        post.imageUrls.isNotEmpty ? post.imageUrls.first : null;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias, // 🔹 둥근 모서리 안쪽까지 잘리도록
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // -----------------------------------------------------------------
            // 🔸 썸네일 영역
            //   - 이미지가 있으면 대표 이미지 표시
            //   - 없으면 기본 배경색 + 아이콘으로 대체
            // -----------------------------------------------------------------

            // -----------------------------------------------------------------
            // 🔸 텍스트 정보 영역
            //   - 제목, 작성자, 날짜 등 간결 표시
            // -----------------------------------------------------------------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🔹 제목
                  Text(
                    post.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 6),

                  // 🔹 작성자 & 날짜
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          "아빠딸김예원사랑행",
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[700],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        // yyyy-MM-dd 형식
                        '${safeCreatedAt.year}-${safeCreatedAt.month.toString().padLeft(2, '0')}-${safeCreatedAt.day.toString().padLeft(2, '0')}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            AspectRatio(
              aspectRatio: 16 / 9, // 📏 일정한 비율 유지 (비율이 일정해 깔끔함)
              child: thumbnailUrl != null
                  ? Image.network(
                      thumbnailUrl,
                      fit: BoxFit.cover, // 사진 꽉 채우기
                      width: double.infinity,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const Center(child: CircularProgressIndicator());
                      },
                      errorBuilder: (context, error, stack) => Container(
                        color: Colors.grey[300],
                        child: const Center(
                          child: Icon(Icons.broken_image, size: 48),
                        ),
                      ),
                    )
                  : Container(
                      color: Colors.grey[200],
                      child: const Center(
                        child: Icon(
                          Icons.photo,
                          color: Colors.grey,
                          size: 48,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

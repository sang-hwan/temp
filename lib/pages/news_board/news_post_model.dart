/// lib/pages/news_board/news_post_model.dart
library;

import 'package:cloud_firestore/cloud_firestore.dart'
    show Timestamp, FieldValue;

/// 게시글과 댓글 데이터 모델 정의 파일
class Post {
  String id; // Firestore 문서 ID
  String title;
  String content;
  DateTime? createdAt; // ✅ DateTime → DateTime?
  DateTime? updatedAt; // ✅ DateTime → DateTime?

  List<String> imageUrls; // 이미지 URL 리스트 추가
  List<Comment> comments;
  String authorId; // 작성자 UID
  String authorName; // 작성자 이름
  String? phone; // 작성자 전화번호 (선택)

  Post({
    required this.id,
    required this.title,
    required this.content,
    this.createdAt, // ✅ 널 허용
    this.updatedAt, // ✅ 널 허용
    this.imageUrls = const [],
    List<Comment>? comments,
    required this.authorId,
    required this.authorName,
    this.phone,
  }) : comments = comments ?? [];

  /// Firestore → Post 변환
  static Post fromMap(Map<String, dynamic>? map, String id) {
    if (map == null) {
      throw ArgumentError('map is null');
    }
    return Post(
      id: id,
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      createdAt: (map['createdAt'] is Timestamp)
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(), // ✅ 항상 값 보장
      updatedAt: (map['updatedAt'] is Timestamp)
          ? (map['updatedAt'] as Timestamp).toDate()
          : DateTime.now(), // ✅ 항상 값 보장
      imageUrls: (map['imageUrls'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      comments: (map['comments'] as List<dynamic>?)
              ?.map((c) => Comment.fromMap(Map<String, dynamic>.from(c)))
              .toList() ??
          [],
      authorId: map['authorId'] ?? '',
      authorName: map['authorName'] ?? '',
      phone: map['phone'],
    );
  }

  /// Post → Firestore 변환
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'content': content,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(), // ✅ null 방지
      'updatedAt': FieldValue.serverTimestamp(),
      'imageUrls': imageUrls, // ✅ 배열 그대로 유지
      'comments': comments.map((c) => c.toMap()).toList(),
      'authorId': authorId,
      'authorName': authorName,
      'phone': phone,
    };
  }
}

/// 댓글 모델
class Comment {
  final String content;
  final DateTime createdAt;

  Comment({
    required this.content,
    required this.createdAt,
  });

  static Comment fromMap(Map<String, dynamic> map) {
    return Comment(
      content: map['content'] ?? '',
      createdAt: (map['createdAt'] is Timestamp)
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'content': content,
      'createdAt': createdAt,
    };
  }
}

/// -------------------------------
/// 📌 일자리나눔 게시판 모델 정의 (안정버전)
/// ------------------------------
library;

import 'package:cloud_firestore/cloud_firestore.dart'; // ✅ Firestore Timestamp 변환용

/// 📌 댓글 모델 클래스
class Comment {
  final String content; // 댓글 내용
  final DateTime createdAt; // 댓글 작성 시간
  final String writerName; // 댓글 작성자 이름
  final String writerImage; // 댓글 작성자 프로필 이미지 (URL 또는 로컬 경로)
  final String writerEmail; // 댓글 작성자 이메일 (삭제 권한 확인용)

  Comment({
    required this.content,
    required this.createdAt,
    required this.writerName,
    required this.writerImage,
    required this.writerEmail,
  });

  /// Firestore 문서에서 불러오기
  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      content: json['content'] ?? '',
      createdAt: json['createdAt'] is Timestamp
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      writerName: json['writerName'] ?? '익명',
      writerImage: json['writerImage'] ?? '',
      writerEmail: json['writerEmail'] ?? '',
    );
  }

  /// Firestore에 저장할 때 JSON 변환
  Map<String, dynamic> toJson() {
    return {
      'content': content,
      'createdAt': Timestamp.fromDate(createdAt),
      'writerName': writerName,
      'writerImage': writerImage,
      'writerEmail': writerEmail,
    };
  }

  /// ✅ 댓글 복사본 생성 (수정 시 사용)
  Comment copyWith({
    String? content,
    DateTime? createdAt,
    String? writerName,
    String? writerImage,
    String? writerEmail,
  }) {
    return Comment(
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      writerName: writerName ?? this.writerName,
      writerImage: writerImage ?? this.writerImage,
      writerEmail: writerEmail ?? this.writerEmail,
    );
  }
}

/// 📌 게시글 모델 클래스
class Post {
  final String id; // Firestore 문서 ID
  String title; // 제목
  String content; // 본문
  final DateTime createdAt; // 최초 작성일
  DateTime? updatedAt; // 🔑 최종 수정일 (없으면 null)
  List<Comment> comments; // 댓글 리스트
  final String? authorId;
  final String? authorName;
  final List<String> imageUrls;
  final String writerName; // 작성자 이름
  final String writerImage; // 작성자 프로필 이미지
  final String writerEmail; // 작성자 이메일 (삭제 권한 확인용)

  Post({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    this.updatedAt,
    this.authorId,
    this.authorName,
    List<Comment>? comments,
    required this.writerName,
    required this.writerImage,
    required this.writerEmail,
    this.imageUrls = const [],
  }) : comments = comments ?? [];

  /// Firestore 문서에서 불러오기
  factory Post.fromJson(Map<String, dynamic> json, String id) {
    final rawComments = json['comments'];
    List<Comment> parsedComments = [];

    if (rawComments is List) {
      parsedComments = rawComments
          .whereType<Map<String, dynamic>>()
          .map((e) => Comment.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return Post(
      id: id,
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      createdAt: json['createdAt'] is Timestamp
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: json['updatedAt'] is Timestamp
          ? (json['updatedAt'] as Timestamp).toDate()
          : DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now(),
      writerName: json['writerName'] ?? '익명',
      writerImage: json['writerImage'] ?? '',
      writerEmail: json['writerEmail'] ?? '',
      comments: parsedComments,
    );
  }

  /// Firestore에 저장할 때 JSON 변환
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'content': content,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null
          ? Timestamp.fromDate(updatedAt!)
          : FieldValue.serverTimestamp(),
      'writerName': writerName,
      'writerImage': writerImage,
      'writerEmail': writerEmail,
      'comments': comments.map((c) => c.toJson()).toList(),
    };
  }

  /// ✅ 게시글 복사본 생성 (수정 시 사용)
  Post copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<Comment>? comments,
    String? writerName,
    String? writerImage,
    String? writerEmail,
  }) {
    return Post(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      comments: comments ?? this.comments,
      writerName: writerName ?? this.writerName,
      writerImage: writerImage ?? this.writerImage,
      writerEmail: writerEmail ?? this.writerEmail,
    );
  }

  /// ✅ Firestore 저장용 별칭
  Map<String, dynamic> toMap() => toJson();
}

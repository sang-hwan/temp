library;

import 'package:cloud_firestore/cloud_firestore.dart';

/// 📌 마켓 댓글 모델
class MarketComment {
  final String content;
  final DateTime createdAt;
  final String writerName;
  final String writerImage;
  final String writerEmail;

  MarketComment({
    required this.content,
    required this.createdAt,
    required this.writerName,
    required this.writerImage,
    required this.writerEmail,
  });

  factory MarketComment.fromJson(Map<String, dynamic> json) {
    return MarketComment(
      content: json['content'] ?? '',
      createdAt: json['createdAt'] is Timestamp
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      writerName: json['writerName'] ?? '익명',
      writerImage: json['writerImage'] ?? '',
      writerEmail: json['writerEmail'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'content': content,
      'createdAt': Timestamp.fromDate(createdAt),
      'writerName': writerName,
      'writerImage': writerImage,
      'writerEmail': writerEmail,
    };
  }

  MarketComment copyWith({
    String? content,
    DateTime? createdAt,
    String? writerName,
    String? writerImage,
    String? writerEmail,
  }) {
    return MarketComment(
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      writerName: writerName ?? this.writerName,
      writerImage: writerImage ?? this.writerImage,
      writerEmail: writerEmail ?? this.writerEmail,
    );
  }
}

/// 📌 마켓 게시글 모델
class MarketPost {
  final String id;
  String title;
  String content;
  final DateTime createdAt;
  DateTime? updatedAt;
  List<MarketComment> comments;
  final String writerName;
  final String writerImage;
  final String writerEmail;
  List<String> imageUrls;

  MarketPost({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    this.updatedAt,
    List<MarketComment>? comments,
    required this.writerName,
    required this.writerImage,
    required this.writerEmail,
    List<String>? imageUrls,
  })  : comments = comments ?? [],
        imageUrls = imageUrls ?? [];

  factory MarketPost.fromJson(Map<String, dynamic> json, String id) {
    final rawComments = json['comments'];
    List<MarketComment> parsedComments = [];

    if (rawComments is List) {
      parsedComments = rawComments
          .whereType<Map<String, dynamic>>()
          .map((e) => MarketComment.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return MarketPost(
      id: id,
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      createdAt: json['createdAt'] is Timestamp
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: json['updatedAt'] is Timestamp
          ? (json['updatedAt'] as Timestamp).toDate()
          : DateTime.tryParse(json['updatedAt'] ?? ''),
      writerName: json['writerName'] ?? '익명',
      writerImage: json['writerImage'] ?? '',
      writerEmail: json['writerEmail'] ?? '',
      comments: parsedComments,
      imageUrls: (json['imageUrls'] as List?)?.cast<String>() ?? [],
    );
  }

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
      'imageUrls': imageUrls,
    };
  }

  MarketPost copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<MarketComment>? comments,
    String? writerName,
    String? writerImage,
    String? writerEmail,
    List<String>? imageUrls,
  }) {
    return MarketPost(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      comments: comments ?? this.comments,
      writerName: writerName ?? this.writerName,
      writerImage: writerImage ?? this.writerImage,
      writerEmail: writerEmail ?? this.writerEmail,
      imageUrls: imageUrls ?? this.imageUrls,
    );
  }
}

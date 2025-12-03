import 'dart:io';
import 'package:flutter/material.dart';
// import 'package:image_picker/image_picker.dart'; // ❌ 사진첨부 비활성화로 주석처리
import 'job_post_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

// ---------------------------------------------------------------------------
// 🎨 전역 색상 팔레트 (디자인/기능은 유지, 색상만 수정 가능)
// ---------------------------------------------------------------------------
const Color kSystemBarColor = Color(0xFF1E2A45);
const Color kAppBarColor = Color(0xFF3C486B);
const Color kBodyBackground = Color(0xFFF0F0F0);
const Color kSaveButtonColor = Color(0xFFF9D949);
const Color kDeleteButtonColor = Color(0xFFF45050);

class WritePostPage extends StatefulWidget {
  final Post? post;
  const WritePostPage({super.key, this.post});

  @override
  State<WritePostPage> createState() => _WritePostPageState();
}

class _WritePostPageState extends State<WritePostPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _contentController;

  // final ImagePicker _picker = ImagePicker(); // ❌ 비활성화
  // final List<XFile> _selectedImages = []; // ❌ 비활성화

  static const int maxContentLength = 1000;
  final _jobCol = FirebaseFirestore.instance.collection('jobs');

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.post?.title ?? '');
    _contentController =
        TextEditingController(text: widget.post?.content ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------
  // 🖼️ (비활성화) 이미지 업로드 관련 로직
  // ----------------------------------------------------------
  // Future<void> _pickImages() async {
  //   final List<XFile> pickedFiles = await _picker.pickMultiImage();
  //   if (pickedFiles.isNotEmpty) {
  //     setState(() {
  //       _selectedImages.addAll(pickedFiles);
  //     });
  //   }
  // }

  // void _removeImage(int index) {
  //   setState(() {
  //     _selectedImages.removeAt(index);
  //   });
  // }

  User? get _me => FirebaseAuth.instance.currentUser;

  // ----------------------------------------------------------
  // ✅ 게시글 등록/수정
  // ----------------------------------------------------------
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    final uid = _me?.uid ?? '';
    final fallbackName = _me?.displayName?.isNotEmpty == true
        ? _me!.displayName!
        : (_me?.email?.split('@').first ?? '익명');

    try {
      // ✅ 사진첨부 기능 제거 → 빈 리스트 반환
      final List<String> imageUrls = [];

      if (widget.post == null) {
        // 신규 등록
        final newPost = Post(
          id: 'local-temp',
          title: title,
          content: content,
          createdAt: DateTime.now(),
          authorId: uid,
          authorName: fallbackName,
          writerName: fallbackName,
          writerImage: _me?.photoURL ?? '',
          writerEmail: _me?.email ?? '',
          imageUrls: imageUrls,
        );

        await _jobCol.add({
          ...newPost.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('게시글이 등록되었습니다.')),
        );
        Navigator.pop(context);
      } else {
        // 수정
        final targetId = widget.post!.id;

        final updatedPost = Post(
          id: targetId,
          title: title,
          content: content,
          createdAt: widget.post!.createdAt,
          authorId: uid,
          authorName: fallbackName,
          writerName: widget.post!.writerName,
          writerImage: widget.post!.writerImage,
          writerEmail: widget.post!.writerEmail,
          imageUrls: widget.post!.imageUrls, // 기존 이미지 유지
        );

        await _jobCol.doc(targetId).update(updatedPost.toMap());

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('게시글이 수정되었습니다.')),
        );
        Navigator.pop(context, updatedPost);
      }
    } on FirebaseException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('저장 실패: ${e.message ?? e.code}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('저장 중 오류 발생: $e')),
      );
      debugPrint('❌ 저장 중 오류: $e');
    }
  }

  // ----------------------------------------------------------
  // 🧱 UI 영역
  // ----------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final isEditing = widget.post != null;

    return Scaffold(
      backgroundColor: kBodyBackground,
      appBar: AppBar(
        backgroundColor: kAppBarColor,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          isEditing ? '글 수정' : '글 작성',
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                // ----------------------------------------------------------
                // 🏷 제목 입력
                // ----------------------------------------------------------
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: '제목',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '제목을 입력하세요.' : null,
                ),
                const SizedBox(height: 16),

                // ----------------------------------------------------------
                // ✏️ 내용 입력
                // ----------------------------------------------------------
                TextFormField(
                  controller: _contentController,
                  maxLines: null,
                  minLines: 10,
                  maxLength: maxContentLength,
                  decoration: const InputDecoration(
                    labelText: '내용 (최대 1000자)',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return '내용을 입력하세요.';
                    if (v.trim().length > maxContentLength) {
                      return '내용은 $maxContentLength자 이내로 작성해주세요.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // ----------------------------------------------------------
                // 🖼️ (비활성화) 사진 첨부 버튼 / 미리보기
                // ----------------------------------------------------------
                // Row(
                //   children: [
                //     ElevatedButton.icon(
                //       onPressed: _pickImages,
                //       icon: const Icon(Icons.photo_library),
                //       label: const Text('사진 첨부'),
                //       style: ElevatedButton.styleFrom(
                //         backgroundColor: kAppBarColor,
                //         foregroundColor: Colors.white,
                //       ),
                //     ),
                //   ],
                // ),
                // const SizedBox(height: 8),
                // SizedBox(
                //   height: 100,
                //   child: ListView.builder(
                //     scrollDirection: Axis.horizontal,
                //     itemCount: _selectedImages.length,
                //     itemBuilder: (context, index) {
                //       final img = _selectedImages[index];
                //       return Stack(
                //         children: [
                //           Padding(
                //             padding: const EdgeInsets.only(right: 8),
                //             child: img.path.startsWith('http')
                //                 ? Image.network(img.path,
                //                     width: 100, height: 100, fit: BoxFit.cover)
                //                 : Image.file(File(img.path),
                //                     width: 100, height: 100, fit: BoxFit.cover),
                //           ),
                //           Positioned(
                //             top: 0,
                //             right: 8,
                //             child: GestureDetector(
                //               onTap: () => _removeImage(index),
                //               child: Container(
                //                 decoration: const BoxDecoration(
                //                   color: Colors.black54,
                //                   shape: BoxShape.circle,
                //                 ),
                //                 child: const Icon(Icons.close,
                //                     color: Colors.white, size: 18),
                //               ),
                //             ),
                //           ),
                //         ],
                //       );
                //     },
                //   ),
                // ),
                // const SizedBox(height: 16),

                // ----------------------------------------------------------
                // ✅ 등록 / 취소 버튼
                // ----------------------------------------------------------
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: kAppBarColor,
                        side: const BorderSide(color: kAppBarColor, width: 1.2),
                      ),
                      child: const Text('취소'),
                    ),
                    ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kSaveButtonColor,
                        foregroundColor: Colors.black87,
                      ),
                      child: Text(isEditing ? '수정 완료' : '등록'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

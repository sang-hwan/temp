import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'news_post_model.dart'; // 게시글 모델
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart'; // ✅ 수정: 파일명 중복 방지용 uuid 추가

// ---------------------------------------------------------------------------
// 전역 팔레트 (colors.dart 없음 → 이 파일 상단에 정의, 기능/구조/주석 유지, "색상만" 적용)
// ---------------------------------------------------------------------------
const Color kSystemBarColor = Color(0xFF1E2A45);
const Color kAppBarColor = Color(0xFF3C486B);
const Color kBodyBackground = Color(0xFFF0F0F0);
const Color kSaveButtonColor = Color(0xFFF9D949);
const Color kDeleteButtonColor = Color(0xFFF45050);

class WriteNewsPage extends StatefulWidget {
  final Post? post;
  const WriteNewsPage({super.key, this.post});

  @override
  State<WriteNewsPage> createState() => _WriteNewsPageState();
}

class _WriteNewsPageState extends State<WriteNewsPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _contentController;

  final ImagePicker _picker = ImagePicker();
  final List<XFile> _selectedImages = [];

  static const int maxContentLength = 1000;

  final _newsCol = FirebaseFirestore.instance.collection('news');

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.post?.title ?? '');
    _contentController =
        TextEditingController(text: widget.post?.content ?? '');

    // ✅ 기존 이미지 유지 (URL을 placeholder로 추가)
    if (widget.post?.imageUrls.isNotEmpty == true) {
      for (final url in widget.post!.imageUrls) {
        _selectedImages.add(XFile(url));
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final List<XFile> pickedFiles = await _picker.pickMultiImage();
    if (pickedFiles.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(pickedFiles);
      });
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  User? get _me => FirebaseAuth.instance.currentUser;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    final uid = _me?.uid ?? '';
    final fallbackName = _me?.displayName?.isNotEmpty == true
        ? _me!.displayName!
        : (_me?.email?.split('@').first ?? '익명');

    try {
      // ✅ 이미지 업로드 먼저 실행
      final imageUrls = await _uploadImages();

      if (widget.post == null) {
        final newPost = Post(
          id: 'local-temp',
          title: title,
          content: content,
          authorId: uid,
          authorName: fallbackName,
          imageUrls: imageUrls,
        );

        await _newsCol.add({
          ...newPost.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('게시글이 등록되었습니다.')),
        );
        Navigator.pop(context);
      } else {
        final targetId = widget.post!.id;

        final updatedPost = Post(
          id: targetId,
          title: title,
          content: content,
          authorId: uid,
          authorName: fallbackName,
          imageUrls: imageUrls.isNotEmpty ? imageUrls : widget.post!.imageUrls,
          createdAt: widget.post!.createdAt,
        );

        await _newsCol.doc(targetId).update(updatedPost.toMap());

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
        SnackBar(content: Text('저장 중 오류가 발생했습니다: $e')),
      );
    }
  }

  Future<List<String>> _uploadImages() async {
    final storage = FirebaseStorage.instance;
    List<String> urls = [];
    const uuid = Uuid();

    for (final img in _selectedImages) {
      try {
        if (img.path.startsWith('http')) {
          urls.add(img.path);
          continue;
        }

        final file = File(img.path);
        final uniqueName =
            '${DateTime.now().millisecondsSinceEpoch}_${uuid.v4()}_${img.name}';
        final ref = storage.ref().child('news_images').child(uniqueName);

        await ref.putFile(file);
        final url = await ref.getDownloadURL();
        urls.add(url);
      } catch (e) {
        debugPrint('Image upload failed: $e');
        continue;
      }
    }
    return urls;
  }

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
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      // ✅ SafeArea + ScrollView → 드래그 가능 + 키보드 대응
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: '제목',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? '제목을 입력하세요.'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _contentController,
                  maxLines: null,
                  minLines: 10, // ✅ 소식지처럼 기본 높이 확보
                  maxLength: maxContentLength,
                  decoration: const InputDecoration(
                    labelText: '내용 (최대 $maxContentLength자)',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return '내용을 입력하세요.';
                    }
                    if (value.trim().length > maxContentLength) {
                      return '내용은 $maxContentLength자 이내로 작성해주세요.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _pickImages,
                      icon: const Icon(Icons.photo_library),
                      label: const Text('사진 첨부'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kAppBarColor,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 100,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _selectedImages.length,
                    itemBuilder: (context, index) {
                      final img = _selectedImages[index];
                      return Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: img.path.startsWith('http')
                                ? Image.network(
                                    img.path,
                                    width: 100,
                                    height: 100,
                                    fit: BoxFit.cover,
                                  )
                                : Image.file(
                                    File(img.path),
                                    width: 100,
                                    height: 100,
                                    fit: BoxFit.cover,
                                  ),
                          ),
                          Positioned(
                            top: 0,
                            right: 8,
                            child: GestureDetector(
                              onTap: () => _removeImage(index),
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close,
                                    color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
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

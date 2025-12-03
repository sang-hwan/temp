import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // ✅ for consolidateHttpClientResponseBytes
import 'package:image_picker/image_picker.dart';
import 'market_post_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

/// ---------------------------------------------------------------------------
/// 🎨 전역 색상 팔레트
/// ---------------------------------------------------------------------------
const Color kSystemBarColor = Color(0xFF1E2A45);
const Color kAppBarColor = Color(0xFF3C486B);
const Color kBodyBackground = Color(0xFFF0F0F0);
const Color kSaveButtonColor = Color(0xFFF9D949);
const Color kDeleteButtonColor = Color(0xFFF45050);

/// ---------------------------------------------------------------------------
/// 🛒 마켓 게시판 글쓰기 및 수정 페이지
/// ---------------------------------------------------------------------------
class MarketWritePostPage extends StatefulWidget {
  final MarketPost? post;
  const MarketWritePostPage({super.key, this.post});

  @override
  State<MarketWritePostPage> createState() => _MarketWritePostPageState();
}

class _MarketWritePostPageState extends State<MarketWritePostPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _selectedImages = [];
  bool _isLoading = false;
  static const int maxContentLength = 1000;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.post?.title ?? '');
    _contentController =
        TextEditingController(text: widget.post?.content ?? '');

    // ✅ 수정 모드: 기존 이미지 URL을 XFile 형태로 보관(압축 시 다운로드 후 재업로드)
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

  /// ✅ 이미지 선택
  Future<void> _pickImages() async {
    final pickedFiles = await _picker.pickMultiImage();
    if (pickedFiles.isNotEmpty) {
      setState(() => _selectedImages.addAll(pickedFiles));
    }
  }

  /// ✅ 이미지 제거
  void _removeImage(int index) {
    setState(() => _selectedImages.removeAt(index));
  }

  /// ✅ 기존 URL 이미지를 임시 파일로 다운로드
  Future<File?> _downloadImageToTemp(String url) async {
    try {
      final client = HttpClient();
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode == 200) {
        final bytes = await consolidateHttpClientResponseBytes(response);
        final tempDir = Directory.systemTemp;
        final f = File(
            '${tempDir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg');
        await f.writeAsBytes(bytes);
        return f;
      }
    } catch (e) {
      debugPrint('⚠️ 이미지 다운로드 실패: $e');
    }
    return null;
  }

  /// ✅ 이미지 압축 + Firebase Storage 업로드 (모든 이미지 일괄 처리)
  Future<List<String>> _compressAndUploadImages() async {
    final storage = FirebaseStorage.instance;
    final List<String> urls = [];
    const uuid = Uuid();

    for (final img in _selectedImages) {
      try {
        // 1) 소스 파일 결정: URL이면 다운로드, 로컬이면 그대로
        File? sourceFile;
        if (img.path.startsWith('http')) {
          sourceFile = await _downloadImageToTemp(img.path);
          if (sourceFile == null) continue;
        } else {
          sourceFile = File(img.path);
          if (!sourceFile.existsSync()) continue;
        }

        // 2) 압축 수행 (quality: 75) — 결과가 없으면 원본 사용
        final compressedX = await FlutterImageCompress.compressAndGetFile(
          sourceFile.path,
          // 확장자 안정성 위해 새 파일명 생성
          '${sourceFile.parent.path}/cmp_${DateTime.now().millisecondsSinceEpoch}.jpg',
          quality: 75,
        );
        // ✅ File로 통일 (Object 타입 방지)
        final File fileToUpload =
            compressedX != null ? File(compressedX.path) : sourceFile;

        // 3) 업로드
        final fileName =
            '${DateTime.now().millisecondsSinceEpoch}_${uuid.v4()}.jpg';
        final ref = storage.ref().child('market_images/$fileName');
        await ref.putFile(fileToUpload);
        final downloadUrl = await ref.getDownloadURL();
        urls.add(downloadUrl);
      } catch (e) {
        debugPrint('❌ 이미지 업로드 실패: $e');
      }
    }
    return urls;
  }

  /// ✅ 게시글 등록 / 수정 처리
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('로그인 후 이용해주세요.')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 🔹 모든 이미지(기존+새 첨부) 압축 후 재업로드
      final imageUrls = await _compressAndUploadImages();

      final post = MarketPost(
        id: widget.post?.id ?? '',
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        createdAt: widget.post?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
        writerName: user.displayName?.isNotEmpty == true
            ? user.displayName!
            : (user.email?.split('@').first ?? '익명'),
        writerImage: user.photoURL ?? '',
        writerEmail: user.email ?? '',
        imageUrls: imageUrls,
        comments: widget.post?.comments ?? [],
      );

      final col = FirebaseFirestore.instance.collection('market_posts');

      if (widget.post == null) {
        await col.add({
          ...post.toJson(),
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('게시글이 등록되었습니다.')));
      } else {
        await col.doc(widget.post!.id).update(post.toJson());
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('게시글이 수정되었습니다.')));
      }

      if (mounted) Navigator.pop(context, post);
    } catch (e) {
      debugPrint('❌ 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('오류 발생: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// ✅ UI
  @override
  Widget build(BuildContext context) {
    final isEditing = widget.post != null;

    return Scaffold(
      backgroundColor: kBodyBackground,
      appBar: AppBar(
        backgroundColor: kAppBarColor,
        foregroundColor: Colors.white,
        title: Text(isEditing ? '수정' : '작성'),
      ),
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
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '제목을 입력하세요.' : null,
                ),
                const SizedBox(height: 16),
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
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '내용을 입력하세요.' : null,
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
                      final isUrl = img.path.startsWith('http');
                      return Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: isUrl
                                ? Image.network(img.path,
                                    width: 100, height: 100, fit: BoxFit.cover)
                                : Image.file(File(img.path),
                                    width: 100, height: 100, fit: BoxFit.cover),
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
                const SizedBox(height: 20),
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
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kSaveButtonColor,
                        foregroundColor: Colors.black87,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(isEditing ? '수정 완료' : '등록'),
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

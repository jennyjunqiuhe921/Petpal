import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../services/pet_art_service.dart';

/// 魔法照相馆页面
/// 流程：选图 → 选风格 → 生成 → 展示结果
class PetArtPage extends StatefulWidget {
  const PetArtPage({super.key});

  @override
  State<PetArtPage> createState() => _PetArtPageState();
}

class _PetArtPageState extends State<PetArtPage> {
  final ImagePicker _picker = ImagePicker();

  File? _selectedImage;       // 用户选中的原图
  ArtStyle? _selectedStyle;   // 用户选中的风格
  bool _isGenerating = false; // 正在生成中
  PetArtResult? _result;      // 生成结果
  String? _error;             // 错误信息

  // ---------------------------------------------------------------
  // 图片选取
  // ---------------------------------------------------------------

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        setState(() {
          _selectedImage = File(picked.path);
          _result = null;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '选图失败: $e');
    }
  }

  // ---------------------------------------------------------------
  // 生成艺术照
  // ---------------------------------------------------------------

  Future<void> _generate() async {
    if (_selectedImage == null || _selectedStyle == null) return;

    setState(() {
      _isGenerating = true;
      _error = null;
      _result = null;
    });

    try {
      final result = await PetArtService.generateAndWait(
        imageFile: _selectedImage!,
        style: _selectedStyle!,
      );
      if (mounted) {
        setState(() {
          _result = result;
          _isGenerating = false;
          if (!result.success) _error = result.error ?? '生成失败';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isGenerating = false;
          _error = '生成失败: $e';
        });
      }
    }
  }

  // ---------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0FF),
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. 选图区域
            _buildImageSelector(),
            const SizedBox(height: 24),

            // 2. 风格选择网格
            _buildStyleGrid(),
            const SizedBox(height: 24),

            // 3. 生成按钮
            _buildGenerateButton(),
            const SizedBox(height: 24),

            // 4. 结果展示 / 错误信息
            if (_error != null) _buildErrorCard(),
            if (_result != null && _result!.isCompleted) _buildResultCard(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------
  // AppBar
  // ---------------------------------------------------------------

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: const Text('魔法照相馆'),
      centerTitle: true,
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.deepPurple,
      elevation: 0,
    );
  }

  // ---------------------------------------------------------------
  // 选图区域
  // ---------------------------------------------------------------

  Widget _buildImageSelector() {
    if (_selectedImage != null) {
      // 已选图 → 展示预览 + 更换按钮
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('📸 宠物照片'),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              _selectedImage!,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: () => _showSourceSheet(),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('更换照片'),
              style: TextButton.styleFrom(foregroundColor: Colors.deepPurple),
            ),
          ),
        ],
      );
    }

    // 未选图 → 点击区域
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('📸 宠物照片'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _showSourceSheet(),
          child: Container(
            height: 180,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.deepPurple.withOpacity(0.3),
                style: BorderStyle.solid,
                width: 2,
              ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_outlined,
                      size: 48, color: Colors.deepPurple.withOpacity(0.6)),
                  const SizedBox(height: 12),
                  Text('点击上传宠物照片',
                      style: TextStyle(
                        color: Colors.deepPurple.withOpacity(0.7),
                        fontSize: 15,
                      )),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------
  // 风格选择
  // ---------------------------------------------------------------

  Widget _buildStyleGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('🎨 选择风格'),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 4,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: ArtStyle.values.map(_buildStyleItem).toList(),
        ),
      ],
    );
  }

  Widget _buildStyleItem(ArtStyle style) {
    final isSelected = _selectedStyle == style;
    return GestureDetector(
      onTap: () => setState(() => _selectedStyle = style),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.deepPurple.withOpacity(0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? Colors.deepPurple : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.deepPurple.withOpacity(0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  )
                ]
              : const [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(style.emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              style.displayName,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? Colors.deepPurple : Colors.grey.shade700,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------
  // 生成按钮
  // ---------------------------------------------------------------

  Widget _buildGenerateButton() {
    final canGenerate =
        _selectedImage != null && _selectedStyle != null && !_isGenerating;

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: canGenerate
              ? const LinearGradient(
                  colors: [Color(0xFF7C4DFF), Color(0xFFE040FB)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          color: canGenerate ? null : Colors.grey.shade300,
        ),
        child: ElevatedButton.icon(
          onPressed: canGenerate ? _generate : null,
          icon: _isGenerating
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Icon(Icons.auto_fix_high, color: Colors.white),
          label: Text(
            _isGenerating ? '生成中…' : '✨ 生成艺术照',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26)),
            elevation: 0,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------
  // 结果展示
  // ---------------------------------------------------------------

  Widget _buildResultCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('🎬 生成结果'),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: CachedNetworkImage(
            imageUrl: _result!.imageUrl!,
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(
              height: 200,
              color: Colors.grey.shade200,
              child: const Center(child: CircularProgressIndicator()),
            ),
            errorWidget: (_, __, ___) => Container(
              height: 200,
              color: Colors.grey.shade200,
              child: const Center(
                  child: Icon(Icons.broken_image, color: Colors.grey)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            '风格: ${_selectedStyle?.displayName}  ·  生成完成 ✅',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------
  // 错误提示
  // ---------------------------------------------------------------

  Widget _buildErrorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.red),
            onPressed: _generate,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    );
  }

  /// 弹出相机/相册选择 bottom sheet
  Future<void> _showSourceSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('拍照'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('从相册选择'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }
}

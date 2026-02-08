// lib/screens/mind_reader_page.dart
//
// 读心术页面 - 宠物内心独白生成

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/vision_service.dart';

class MindReaderPage extends StatefulWidget {
  final String? petId;
  final String petName;
  final String species; // "猫", "狗", "鸟" 等

  const MindReaderPage({
    super.key,
    this.petId,
    required this.petName,
    required this.species,
  });

  @override
  State<MindReaderPage> createState() => _MindReaderPageState();
}

class _MindReaderPageState extends State<MindReaderPage> {
  File? _selectedImage;
  String? _thought;
  bool _isAnalyzing = false;
  String? _errorMessage;

  // -----------------------------------------------------------------------
  // 图片选择
  // -----------------------------------------------------------------------

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final result = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (result != null) {
        setState(() {
          _selectedImage = File(result.path);
          _thought = null;
          _errorMessage = null;
        });
        await _analyzeImage();
      }
    } catch (e) {
      setState(() {
        _errorMessage = '图片选择失败：${e.toString()}';
      });
    }
  }

  // -----------------------------------------------------------------------
  // 分析图片
  // -----------------------------------------------------------------------

  Future<void> _analyzeImage() async {
    if (_selectedImage == null) return;

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    try {
      final thought = await VisionService.analyzeMind(
        petId: widget.petId,
        imageFile: _selectedImage!,
        petName: widget.petName,
        species: widget.species,
      );

      setState(() {
        _thought = thought;
        _isAnalyzing = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isAnalyzing = false;
      });
    }
  }

  // -----------------------------------------------------------------------
  // UI
  // -----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('读心术'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.orange.shade50, Colors.white],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 标题说明
                _buildHeader(),
                const SizedBox(height: 32),

                // 图片区域
                _buildImageSection(),
                const SizedBox(height: 24),

                // 操作按钮
                if (_selectedImage == null) _buildActionButtons(),

                // 分析中
                if (_isAnalyzing) _buildAnalyzing(),

                // 结果展示
                if (_thought != null && !_isAnalyzing) _buildResult(),

                // 错误提示
                if (_errorMessage != null) _buildError(),

                // 重新分析按钮
                if (_thought != null && !_isAnalyzing) _buildRetryButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Icon(
          Icons.psychology,
          size: 80,
          color: Colors.orange.shade400,
        ),
        const SizedBox(height: 16),
        Text(
          '读心术',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.orange.shade700,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          '拍张照片，听听 ${widget.petName} 的心里话',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Colors.grey.shade600,
              ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildImageSection() {
    if (_selectedImage == null) {
      return Container(
        height: 300,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade300, width: 2),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.camera_alt, size: 64, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              Text(
                '选择 ${widget.petName} 的照片',
                style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Image.file(
        _selectedImage!,
        height: 300,
        width: double.infinity,
        fit: BoxFit.cover,
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        ElevatedButton.icon(
          onPressed: () => _pickImage(ImageSource.camera),
          icon: const Icon(Icons.camera_alt),
          label: const Text('拍照', style: TextStyle(fontSize: 18)),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _pickImage(ImageSource.gallery),
          icon: const Icon(Icons.photo_library),
          label: const Text('从相册选择', style: TextStyle(fontSize: 16)),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            side: BorderSide(color: Colors.orange.shade300, width: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyzing() {
    final speciesMap = {
      '猫': '正在翻译喵星语...',
      '狗': '正在连接汪星信号...',
      '鸟': '正在接收鸟语信号...',
      '鱼': '正在翻译鱼语...',
      '兔子': '正在连接兔星信号...',
    };

    final message = speciesMap[widget.species] ?? '正在分析宠物语言...';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const CircularProgressIndicator(color: Colors.orange),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.orange.shade100, Colors.pink.shade100],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.shade200,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.format_quote, color: Colors.orange.shade700),
              const SizedBox(width: 8),
              Text(
                '${widget.petName} 的心里话',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            _thought!,
            style: const TextStyle(
              fontSize: 20,
              height: 1.6,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(color: Colors.red.shade700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRetryButton() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: OutlinedButton.icon(
        onPressed: () {
          setState(() {
            _selectedImage = null;
            _thought = null;
            _errorMessage = null;
          });
        },
        icon: const Icon(Icons.refresh),
        label: const Text('重新拍照'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          side: BorderSide(color: Colors.orange.shade300, width: 2),
        ),
      ),
    );
  }
}

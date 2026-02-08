// lib/screens/vision_demo_page.dart
//
// VisionService 使用示例页面

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/vision_service_simple.dart';

class VisionDemoPage extends StatefulWidget {
  const VisionDemoPage({super.key});

  @override
  State<VisionDemoPage> createState() => _VisionDemoPageState();
}

class _VisionDemoPageState extends State<VisionDemoPage> {
  File? _selectedImage;
  String? _mindResult;
  String? _personalityResult;
  bool _isLoadingMind = false;
  bool _isLoadingPersonality = false;
  String? _errorMessage;

  // 选择图片
  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final result = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (result != null) {
        setState(() {
          _selectedImage = File(result.path);
          _mindResult = null;
          _personalityResult = null;
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = '选择图片失败: $e';
      });
    }
  }

  // 调用读心术
  Future<void> _callMindReader() async {
    if (_selectedImage == null) {
      setState(() {
        _errorMessage = '请先选择图片';
      });
      return;
    }

    setState(() {
      _isLoadingMind = true;
      _errorMessage = null;
    });

    try {
      // 调用 VisionService - 使用 File 对象
      final result = await VisionService.analyzePetMind(
        imageUrl: _selectedImage!, // 传入 File
        petContext: '宠物名字:Momo,物种:猫', // 可选的上下文信息
      );

      setState(() {
        if (result != null) {
          _mindResult = result;
        } else {
          _errorMessage = '读心术分析失败，请查看日志';
        }
        _isLoadingMind = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = '读心术异常: $e';
        _isLoadingMind = false;
      });
    }
  }

  // 调用性格分析
  Future<void> _callPersonalityAnalyzer() async {
    if (_selectedImage == null) {
      setState(() {
        _errorMessage = '请先选择图片';
      });
      return;
    }

    setState(() {
      _isLoadingPersonality = true;
      _errorMessage = null;
    });

    try {
      // 调用 VisionService - 使用 File 对象
      final result = await VisionService.analyzePetPersonality(
        imageUrl: _selectedImage!,
        petContext: '宠物名字:Momo,物种:猫,宠物ID:test-uuid',
      );

      setState(() {
        if (result != null) {
          _personalityResult = result;
        } else {
          _errorMessage = '性格分析失败，请查看日志';
        }
        _isLoadingPersonality = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = '性格分析异常: $e';
        _isLoadingPersonality = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('视觉分析示例'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 图片选择
            _buildImageSection(),
            const SizedBox(height: 20),

            // 读心术按钮
            ElevatedButton.icon(
              onPressed: _isLoadingMind ? null : _callMindReader,
              icon: _isLoadingMind
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.psychology),
              label: Text(_isLoadingMind ? '分析中...' : '读心术'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 12),

            // 性格分析按钮
            ElevatedButton.icon(
              onPressed: _isLoadingPersonality ? null : _callPersonalityAnalyzer,
              icon: _isLoadingPersonality
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(_isLoadingPersonality ? '分析中...' : '性格分析'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 20),

            // 错误提示
            if (_errorMessage != null) _buildErrorCard(),

            // 读心术结果
            if (_mindResult != null) _buildMindResultCard(),

            // 性格分析结果
            if (_personalityResult != null) _buildPersonalityResultCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildImageSection() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade400),
        ),
        child: _selectedImage == null
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_photo_alternate, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('点击选择图片', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  _selectedImage!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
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

  Widget _buildMindResultCard() {
    return Card(
      color: Colors.orange.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.psychology, color: Colors.orange.shade700),
                const SizedBox(width: 8),
                const Text(
                  '读心术结果',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _mindResult!,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalityResultCard() {
    return Card(
      color: Colors.purple.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, color: Colors.purple.shade700),
                const SizedBox(width: 8),
                const Text(
                  '性格分析结果',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _personalityResult!,
              style: const TextStyle(fontSize: 14, fontFamily: 'monospace'),
            ),
          ],
        ),
      ),
    );
  }
}

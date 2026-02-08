// lib/screens/personality_analysis_page.dart
//
// 性格分析页面 - MBTI 风格宠物性格档案

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/vision_service.dart';

class PersonalityAnalysisPage extends StatefulWidget {
  final String petId;
  final String petName;
  final String? species;

  const PersonalityAnalysisPage({
    super.key,
    required this.petId,
    required this.petName,
    this.species,
  });

  @override
  State<PersonalityAnalysisPage> createState() => _PersonalityAnalysisPageState();
}

class _PersonalityAnalysisPageState extends State<PersonalityAnalysisPage> {
  File? _selectedImage;
  PersonalityResult? _result;
  bool _isAnalyzing = false;
  String? _errorMessage;

  // -----------------------------------------------------------------------
  // 图片选择
  // -----------------------------------------------------------------------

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
          _result = null;
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = '图片选择失败：${e.toString()}';
      });
    }
  }

  // -----------------------------------------------------------------------
  // 分析性格
  // -----------------------------------------------------------------------

  Future<void> _analyzePersonality() async {
    if (_selectedImage == null) return;

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    try {
      final result = await VisionService.analyzePersonality(
        petId: widget.petId,
        imageFile: _selectedImage!,
        petName: widget.petName,
        species: widget.species,
      );

      setState(() {
        _result = result;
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
        title: const Text('性格分析'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.purple.shade50, Colors.blue.shade50],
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

                // 图片选择
                _buildImageSection(),
                const SizedBox(height: 24),

                // 分析按钮
                if (_selectedImage != null && _result == null)
                  _buildAnalyzeButton(),

                // 分析中
                if (_isAnalyzing) _buildAnalyzing(),

                // 结果展示
                if (_result != null && !_isAnalyzing) ...[
                  _buildPersonalityCard(),
                  const SizedBox(height: 16),
                  _buildTraitsCard(),
                  const SizedBox(height: 16),
                  _buildSpeakingStyleCard(),
                  const SizedBox(height: 16),
                  _buildVibeCard(),
                  const SizedBox(height: 24),
                  _buildRetryButton(),
                ],

                // 错误提示
                if (_errorMessage != null) _buildError(),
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
          Icons.auto_awesome,
          size: 80,
          color: Colors.purple.shade400,
        ),
        const SizedBox(height: 16),
        Text(
          '灵魂注入',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.purple.shade700,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          '为 ${widget.petName} 生成专属性格档案',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Colors.grey.shade600,
              ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildImageSection() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 250,
        decoration: BoxDecoration(
          color: _selectedImage == null ? Colors.grey.shade100 : null,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.grey.shade300,
            width: 2,
            style: _selectedImage == null ? BorderStyle.solid : BorderStyle.none,
          ),
        ),
        child: _selectedImage == null
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_photo_alternate, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    Text(
                      '点击选择 ${widget.petName} 的照片',
                      style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.file(
                  _selectedImage!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
      ),
    );
  }

  Widget _buildAnalyzeButton() {
    return ElevatedButton.icon(
      onPressed: _analyzePersonality,
      icon: const Icon(Icons.psychology),
      label: const Text('开始分析性格', style: TextStyle(fontSize: 18)),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  Widget _buildAnalyzing() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          CircularProgressIndicator(color: Colors.purple.shade400),
          const SizedBox(height: 16),
          const Text(
            'AI 正在分析中...',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalityCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.shade100,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            '性格类型',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _result!.personality,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.purple.shade700,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTraitsCard() {
    final traits = _result!.traits;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.shade100,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '性格特质',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildTraitRow('攻击力', Icons.flash_on, traits.attack, Colors.red),
          _buildTraitRow('贪吃度', Icons.restaurant, traits.foodie, Colors.orange),
          _buildTraitRow('活力值', Icons.bolt, traits.energy, Colors.yellow.shade700),
          _buildTraitRow('粘人度', Icons.favorite, traits.clingy, Colors.pink),
          _buildTraitRow('智商', Icons.lightbulb, traits.smart, Colors.purple),
        ],
      ),
    );
  }

  Widget _buildTraitRow(String label, IconData icon, int value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          SizedBox(
            width: 60,
            child: Text(label, style: const TextStyle(fontSize: 14)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: List.generate(5, (index) {
                return Icon(
                  index < value ? Icons.star : Icons.star_border,
                  color: color,
                  size: 20,
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpeakingStyleCard() {
    final style = _result!.speakingStyle;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.shade100,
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
              Icon(Icons.chat_bubble, color: Colors.purple.shade400),
              const SizedBox(width: 8),
              const Text(
                '说话风格',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            style.tone,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.person, size: 18, color: Colors.grey.shade600),
              const SizedBox(width: 8),
              Text(
                '自称：${style.selfReference}',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.star, size: 18, color: Colors.yellow.shade700),
              const SizedBox(width: 8),
              Text(
                '口头禅：${style.catchphrase}',
                style: const TextStyle(
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVibeCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple.shade100, Colors.blue.shade100],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.purple.shade700),
              const SizedBox(width: 8),
              const Text(
                'AI 评语',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _result!.vibeDescription,
            style: const TextStyle(fontSize: 16, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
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
    return OutlinedButton.icon(
      onPressed: () {
        setState(() {
          _selectedImage = null;
          _result = null;
          _errorMessage = null;
        });
      },
      icon: const Icon(Icons.refresh),
      label: const Text('重新分析'),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        side: BorderSide(color: Colors.purple.shade300, width: 2),
      ),
    );
  }
}

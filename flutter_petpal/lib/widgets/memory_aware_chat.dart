import 'package:flutter/material.dart';
import '../services/memory_service.dart';
import '../models/memory.dart';

/// 带记忆功能的 AI 聊天组件
///
/// 使用示例:
/// ```dart
/// MemoryAwareChat(
///   petId: 'xxx',
///   petName: '大黄',
///   characterPrompt: '你是一只可爱的金毛犬...',
/// )
/// ```
class MemoryAwareChat extends StatefulWidget {
  final String petId;
  final String petName;
  final String? characterPrompt;

  const MemoryAwareChat({
    super.key,
    required this.petId,
    required this.petName,
    this.characterPrompt,
  });

  @override
  State<MemoryAwareChat> createState() => _MemoryAwareChatState();
}

class _MemoryAwareChatState extends State<MemoryAwareChat> {
  final TextEditingController _controller = TextEditingController();
  final List<_ChatMessage> _messages = [];
  bool _isLoading = false;

  // 对话缓冲区（用于记忆提取）
  final List<String> _conversationBuffer = [];
  static const int _bufferThreshold = 5; // 每5轮对话提取一次记忆

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 记忆状态指示器
        _buildMemoryIndicator(),

        // 消息列表
        Expanded(
          child: ListView.builder(
            reverse: true,
            padding: const EdgeInsets.all(16),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final message = _messages[_messages.length - 1 - index];
              return _buildMessageBubble(message);
            },
          ),
        ),

        // 输入框
        _buildInputArea(),
      ],
    );
  }

  Widget _buildMemoryIndicator() {
    return FutureBuilder<Map<String, int>>(
      future: MemoryService.getMemoryStats(petId: widget.petId),
      builder: (context, snapshot) {
        final stats = snapshot.data;
        if (stats == null) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.grey[100],
          child: Row(
            children: [
              const Icon(Icons.memory, size: 16, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                '记忆: ${stats['total']} 条 (事实 ${stats['fact']}, 偏好 ${stats['preference']}, 事件 ${stats['event']})',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.compress, size: 18),
                onPressed: _summarizeMemories,
                tooltip: '压缩记忆',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessageBubble(_ChatMessage message) {
    final isUser = message.role == 'user';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isUser ? Colors.blue : Colors.grey[200],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.content,
              style: TextStyle(
                color: isUser ? Colors.white : Colors.black87,
              ),
            ),
            if (message.usedMemories != null && message.usedMemories!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '💭 使用了 ${message.usedMemories!.length} 条记忆',
                  style: TextStyle(
                    fontSize: 10,
                    color: isUser ? Colors.white70 : Colors.grey,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                decoration: InputDecoration(
                  hintText: '和${widget.petName}聊天...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey[100],
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: 12),
            IconButton(
              onPressed: _isLoading ? null : _sendMessage,
              icon: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send, color: Colors.blue),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    _controller.clear();

    // 添加用户消息
    setState(() {
      _messages.add(_ChatMessage(role: 'user', content: text));
      _isLoading = true;
    });

    try {
      // 1. 构建记忆上下文
      final memoryContext = await MemoryService.buildContextForChat(
        userMessage: text,
        petId: widget.petId,
        petName: widget.petName,
      );

      // 2. 调用 AI 生成回复（这里简化，实际应该调用完整的 AI 服务）
      final response = await _generateResponse(text, memoryContext);

      // 3. 添加 AI 回复
      setState(() {
        _messages.add(_ChatMessage(
          role: 'assistant',
          content: response,
          usedMemories: memoryContext.isNotEmpty ? ['used'] : null,
        ));
      });

      // 4. 更新对话缓冲区
      _conversationBuffer.add('用户: $text');
      _conversationBuffer.add('${widget.petName}: $response');

      // 5. 检查是否需要提取记忆
      if (_conversationBuffer.length >= _bufferThreshold * 2) {
        await _extractMemoriesFromBuffer();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('发送失败: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<String> _generateResponse(String userMessage, String memoryContext) async {
    // 这里应该调用完整的 AI 服务
    // 简化示例，直接返回模拟响应
    final prompt = '''
${widget.characterPrompt ?? '你是${widget.petName}，一只可爱的宠物。用第一人称回复主人。'}

$memoryContext

主人说: $userMessage

请用可爱的语气回复（50字以内）:''';

    // 实际项目中调用 AI 服务
    // return await AIService.chat(prompt);

    // 模拟响应
    await Future.delayed(const Duration(seconds: 1));
    return '汪汪！主人好~ 我是${widget.petName}！';
  }

  Future<void> _extractMemoriesFromBuffer() async {
    if (_conversationBuffer.isEmpty) return;

    final conversation = _conversationBuffer.join('\n');
    _conversationBuffer.clear();

    try {
      final storedIds = await MemoryService.extractAndStoreMemories(
        conversation: conversation,
        petId: widget.petId,
        petName: widget.petName,
      );

      if (storedIds.isNotEmpty) {
        debugPrint('提取并存储了 ${storedIds.length} 条新记忆');
      }
    } catch (e) {
      debugPrint('记忆提取失败: $e');
    }
  }

  Future<void> _summarizeMemories() async {
    try {
      final summary = await MemoryService.summarizeMemories(
        petId: widget.petId,
        daysToSummarize: 7,
      );

      if (summary != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('记忆已压缩: $summary')),
        );
        setState(() {}); // 刷新记忆统计
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('压缩失败: $e')),
      );
    }
  }
}

class _ChatMessage {
  final String role;
  final String content;
  final List<String>? usedMemories;

  _ChatMessage({
    required this.role,
    required this.content,
    this.usedMemories,
  });
}

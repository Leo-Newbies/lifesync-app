import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lifesync/models/schedule_session.dart';
import '../../../../models/ai_insight.dart';
import '../../../core/services/ai_sync_services.dart';
import '../../../core/services/firestore_services.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final List<_ChatMessage> _messages = [
    _ChatMessage(
      sender: _Sender.ai,
      text:
          'Halo! Saya asisten LifeSync. Tanya saya soal jadwal, budget, atau '
          'aktivitas lari kamu — misalnya "jam efektif untuk olahraga?" atau '
          '"bagaimana kondisi budget bulan ini?".',
    ),
  ];

  final TextEditingController _chatController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;

  // UID user yang sedang login — dipakai untuk Hive box & Firestore
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? 'guest';

  @override
  void initState() {
    super.initState();
    // Set UID ke AiSyncService agar box yang dibuka selalu milik user ini
    AiSyncService.setUid(_uid);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ---------------------------------------------------------------
  // SEND MESSAGE — respondTo sekarang async, jadi pakai await
  // ---------------------------------------------------------------
  void _sendMessage() {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(_ChatMessage(sender: _Sender.user, text: text));
      _chatController.clear();
      _isTyping = true;
    });
    _scrollToBottom();

    Future.delayed(const Duration(milliseconds: 600), () async {
      if (!mounted) return;

      // 🟩 respondTo sekarang async — tunggu hasilnya
      final insight = await AiSyncService.respondTo(text);

      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(
          _ChatMessage(
            sender: _Sender.ai,
            text: insight.message,
            insight: insight,
          ),
        );
      });
      _scrollToBottom();
    });
  }

  // ---------------------------------------------------------------
  // REGISTER TASKS — simpan ke Hive (UID-aware) + sync Firestore
  // ---------------------------------------------------------------
  Future<void> _registerSuggestedTasks(AiInsight insight) async {
    if (insight.suggestedTasks.isEmpty) return;

    // Tampilkan loading di tombol
    setState(() {});

    try {
      // Buka box dengan UID yang benar (sama seperti HomeScreen)
      final box = await Hive.openBox<ScheduleSession>('schedule_box_$_uid');

      for (final task in insight.suggestedTasks) {
        final scheduleId = DateTime.now().millisecondsSinceEpoch.toString();
        final newSchedule = ScheduleSession(
          title: task.title,
          dateTime: task.dateTime,
          category: task.category,
          isCompleted: false,
        );

        // 🟩 Simpan ke Hive dengan key (scheduleId) agar bisa diupdate/hapus
        await box.put(scheduleId, newSchedule);

        // 🟩 Sync ke Firestore — sama persis seperti HomeScreen
        await FirestoreService.syncSchedule(_uid, newSchedule, scheduleId);

        // Delay kecil agar timestamp key-nya unik
        await Future.delayed(const Duration(milliseconds: 5));
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF22C55E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${insight.suggestedTasks.length} jadwal berhasil ditambahkan ke Schedules Timeline!',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );

      // Kembali ke HomeScreen agar user langsung lihat jadwal baru di Timeline
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          content: Text(
            'Gagal menyimpan jadwal: ${e.toString()}',
            style: const TextStyle(fontSize: 12),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _chatController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B0C16) : const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFD700), size: 18),
            SizedBox(width: 8),
            Text(
              'LyvraSync AI Planner',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        backgroundColor: isDark ? const Color(0xFF141624) : Colors.white,
        foregroundColor: isDark ? Colors.white : const Color(0xFF1E2022),
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length && _isTyping) {
                  return _buildTypingIndicator(isDark);
                }

                final msg = _messages[index];
                final isAi = msg.sender == _Sender.ai;
                final hasAction = msg.insight?.hasActionableTasks ?? false;

                return Align(
                  alignment: isAi ? Alignment.centerLeft : Alignment.centerRight,
                  child: Column(
                    crossAxisAlignment: isAi
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.end,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(16),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.78,
                        ),
                        decoration: BoxDecoration(
                          color: isAi
                              ? (isDark ? const Color(0xFF141624) : Colors.white)
                              : const Color(0xFF3C5CE8),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(isAi ? 0 : 16),
                            bottomRight: Radius.circular(isAi ? 16 : 0),
                          ),
                          border: isAi
                              ? Border.all(
                                  color: isDark
                                      ? Colors.white10
                                      : Colors.black.withOpacity(0.04),
                                )
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          msg.text,
                          style: TextStyle(
                            color: isAi
                                ? (isDark ? Colors.white : const Color(0xFF1E2022))
                                : Colors.white,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ),

                      // 🟩 Tombol aksi muncul HANYA jika AI punya saran jadwal nyata
                      if (isAi && hasAction)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14, left: 4),
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF22C55E),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10,
                              ),
                              elevation: 2,
                            ),
                            onPressed: () => _registerSuggestedTasks(msg.insight!),
                            icon: const Icon(Icons.calendar_today_rounded, size: 16),
                            label: Text(
                              'Daftarkan ${msg.insight!.suggestedTasks.length} Jadwal',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),

          // -------------------------------------------------------
          // INPUT BAR
          // -------------------------------------------------------
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF141624) : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF0B0C16)
                            : const Color(0xFFF4F6FA),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: isDark ? Colors.white10 : Colors.black12,
                        ),
                      ),
                      child: TextField(
                        controller: _chatController,
                        style: TextStyle(
                          color: isDark ? Colors.white : const Color(0xFF1E2022),
                          fontSize: 13,
                        ),
                        onSubmitted: (_) => _sendMessage(),
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Tanya soal jadwal, budget, atau lari...',
                          hintStyle: TextStyle(color: Colors.grey, fontSize: 12),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF3C5CE8),
                    radius: 22,
                    child: IconButton(
                      icon: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator(bool isDark) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF141624) : Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
          border: Border.all(
            color: isDark ? Colors.white10 : Colors.black12,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DotIndicator(delay: 0, isDark: isDark),
            const SizedBox(width: 4),
            _DotIndicator(delay: 200, isDark: isDark),
            const SizedBox(width: 4),
            _DotIndicator(delay: 400, isDark: isDark),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
// Animated typing dots
// ---------------------------------------------------------------
class _DotIndicator extends StatefulWidget {
  final int delay;
  final bool isDark;
  const _DotIndicator({required this.delay, required this.isDark});

  @override
  State<_DotIndicator> createState() => _DotIndicatorState();
}

class _DotIndicatorState extends State<_DotIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _anim = Tween(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctrl.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: widget.isDark ? Colors.grey[400] : Colors.grey[500],
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

enum _Sender { ai, user }

class _ChatMessage {
  final _Sender sender;
  final String text;
  final AiInsight? insight;
  _ChatMessage({required this.sender, required this.text, this.insight});
}
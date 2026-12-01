import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../data/preferences/user_preferences.dart';
import '../../domain/models/transaction_models.dart';
import '../../providers/ai_insights_provider.dart';
import '../components/feature_tutorial_overlay.dart';
import '../components/top_notif.dart';

class AiChatScreen extends StatefulWidget {
  final VoidCallback onNavigateBack;
  final VoidCallback onNavigateToSettings;

  const AiChatScreen({
    super.key,
    required this.onNavigateBack,
    required this.onNavigateToSettings,
  });

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  int _tutorialStepIndex = 0;
  final _drawerKey = GlobalKey();
  final _promptKey = GlobalKey();
  final _inputKey = GlobalKey();

  static const List<String> _quickPrompts = [
    'Cek total saldo semua dompetku',
    'Evaluasi pengeluaran minggu ini',
    'Catat pengeluaran kopi 25rb',
    'Buatkan tips hemat bulan ini',
  ];

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _send(AiInsightsProvider insights, [String? overrideText]) {
    final text = (overrideText ?? _inputController.text).trim();
    if (text.isEmpty || insights.isAnsweringQuestion) return;
    if (overrideText == null) _inputController.clear();
    insights.sendMessage(text);
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final insights = context.watch<AiInsightsProvider>();
    final userPrefs = context.watch<UserPreferences>();
    final messages = insights.chatMessages;
    final sessions = insights.chatSessions;

    final tutorialSteps = [
      TutorialStep(
        id: 'ai_drawer',
        title: 'Riwayat & Sesi Chat',
        description:
            'Buka menu garis tiga untuk membuat obrolan baru, berpindah sesi chat, atau menghapus riwayat percakapan.',
        category: 'Riwayat',
        icon: Icons.history_rounded,
        targetKey: _drawerKey,
      ),
      TutorialStep(
        id: 'ai_prompts',
        title: 'Saran Pertanyaan Cepat',
        description:
            'Ketuk chip saran untuk langsung bertanya tentang saldo dompet, analisis pengeluaran, atau mencatat transaksi otomatis.',
        category: 'Saran',
        icon: Icons.question_answer_rounded,
        targetKey: _promptKey,
      ),
      TutorialStep(
        id: 'ai_input',
        title: 'Tanya & Perintah Mandiri',
        description:
            'Ketik pertanyaan keuangan atau perintah seperti "Catat pengeluaran 50rb makan siang" agar AI langsung mencatatnya.',
        category: 'Input AI',
        icon: Icons.send_rounded,
        targetKey: _inputKey,
      ),
    ];

    return Stack(
      children: [
        Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.monzoBackground,
          drawer: Drawer(
            backgroundColor: AppColors.monzoSurface,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Riwayat KasKu AI',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                            color: AppColors.monzoTextPrimary,
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            insights.clearAllHistory();
                            Navigator.of(context).pop();
                          },
                          tooltip: 'Hapus Semua',
                          icon: const Icon(
                            Icons.delete_sweep_rounded,
                            color: AppColors.monzoCoral,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          insights.createNewSession();
                          Navigator.of(context).pop();
                        },
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Obrolan Baru'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.monzoTeal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppColors.monzoBorder),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(10),
                      itemCount: sessions.length,
                      itemBuilder: (ctx, idx) {
                        final s = sessions[idx];
                        final isSelected = s.id == insights.currentSessionId;
                        return ListTile(
                          selected: isSelected,
                          selectedTileColor: AppColors.monzoTealLight,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          leading: Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 18,
                            color: isSelected
                                ? AppColors.monzoTeal
                                : AppColors.monzoTextSecondary,
                          ),
                          title: Text(
                            s.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight:
                                  isSelected ? FontWeight.bold : FontWeight.w500,
                              color: AppColors.monzoTextPrimary,
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 17),
                            onPressed: () => insights.deleteSession(s.id),
                          ),
                          onTap: () {
                            insights.selectSession(s.id);
                            Navigator.of(context).pop();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: widget.onNavigateBack,
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.monzoTextPrimary,
                        ),
                      ),
                      IconButton(
                        key: _drawerKey,
                        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                        icon: const Icon(
                          Icons.menu_rounded,
                          color: AppColors.monzoTextPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              color: AppColors.monzoTeal,
                              size: 19,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'KasKu AI',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: AppColors.monzoTextPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: widget.onNavigateToSettings,
                        icon: const Icon(
                          Icons.settings_outlined,
                          color: AppColors.monzoTextSecondary,
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                ),

                // Messages
                Expanded(
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: messages.length + (insights.isAnsweringQuestion ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index >= messages.length) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.monzoTeal,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'KasKu AI sedang berpikir...',
                                  style: TextStyle(
                                    color: AppColors.monzoTextSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final msg = messages[index];
                      final isUser = msg.sender == ChatSender.user;
                      return Align(
                        alignment:
                            isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.82,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 15, vertical: 12),
                            decoration: BoxDecoration(
                              color: isUser
                                  ? AppColors.monzoTeal
                                  : AppColors.monzoSurface,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(18),
                                topRight: const Radius.circular(18),
                                bottomLeft: Radius.circular(isUser ? 18 : 4),
                                bottomRight: Radius.circular(isUser ? 4 : 18),
                              ),
                              border: isUser
                                  ? null
                                  : Border.all(color: AppColors.monzoBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg.text,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.45,
                                    color: isUser
                                        ? Colors.white
                                        : AppColors.monzoTextPrimary,
                                  ),
                                ),
                                if (!isUser) ...[
                                  const SizedBox(height: 6),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: GestureDetector(
                                      onTap: () {
                                        Clipboard.setData(
                                            ClipboardData(text: msg.text));
                                        TopNotif.showInfo(
                                            'Disalin', 'Pesan AI disalin ke clipboard.');
                                      },
                                      child: const Icon(
                                        Icons.content_copy_rounded,
                                        size: 15,
                                        color: AppColors.monzoTextTertiary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Quick Suggestion Chips
                SizedBox(
                  key: _promptKey,
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _quickPrompts.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final p = _quickPrompts[idx];
                      return ActionChip(
                        label: Text(
                          p,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.monzoTealDark,
                          ),
                        ),
                        backgroundColor: AppColors.monzoTealLight,
                        side: const BorderSide(color: AppColors.monzoTealBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(100),
                        ),
                        onPressed: () => _send(insights, p),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),

                // Input Bar
                Padding(
                  key: _inputKey,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _inputController,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(insights),
                          decoration: InputDecoration(
                            hintText: 'Tanya KasKu AI atau beri perintah...',
                            hintStyle: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.monzoTextTertiary,
                            ),
                            filled: true,
                            fillColor: AppColors.monzoSurface,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide:
                                  const BorderSide(color: AppColors.monzoBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide:
                                  const BorderSide(color: AppColors.monzoBorder),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _send(insights),
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: const BoxDecoration(
                            color: AppColors.monzoTeal,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!userPrefs.isTutorialAiChatCompleted)
          FeatureTutorialOverlay(
            steps: tutorialSteps,
            currentStepIndex: _tutorialStepIndex,
            onNext: () => setState(() => _tutorialStepIndex++),
            onBack: () => setState(() => _tutorialStepIndex--),
            onSkip: () => userPrefs.setTutorialAiChatCompleted(true),
            onFinish: () => userPrefs.setTutorialAiChatCompleted(true),
          ),
      ],
    );
  }
}

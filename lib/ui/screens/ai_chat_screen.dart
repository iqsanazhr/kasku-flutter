import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../data/preferences/user_preferences.dart';
import '../../domain/models/transaction_models.dart';
import '../../providers/ai_insights_provider.dart';
import '../components/apple_components.dart';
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
          duration: const Duration(milliseconds: 220),
          curve: EmilCurves.easeOut,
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          Scaffold(
            key: _scaffoldKey,
            backgroundColor: AppColors.monzoBackground,
            drawer: Drawer(
              backgroundColor: AppColors.monzoSurface,
              shape: const ContinuousRectangleBorder(
                borderRadius: BorderRadius.horizontal(right: Radius.circular(56)),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Riwayat KasKu AI',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 17,
                              color: AppColors.monzoTextPrimary,
                            ),
                          ),
                          PressableScale(
                            onTap: () {
                              insights.clearAllHistory();
                              Navigator.of(context).pop();
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                color: AppColors.monzoCoralPillLight,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.delete_sweep_rounded,
                                color: AppColors.monzoExpenseRed,
                                size: 19,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: CopilotSoftButton(
                          label: 'OBROLAN BARU',
                          icon: Icons.add_rounded,
                          onTap: () {
                            insights.createNewSession();
                            Navigator.of(context).pop();
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1, color: AppColors.monzoBorder),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(10),
                        itemCount: sessions.length,
                        itemBuilder: (ctx, idx) {
                          final s = sessions[idx];
                          final isSelected = s.id == insights.currentSessionId;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: PressableScale(
                              pressedScale: 0.98,
                              onTap: () {
                                insights.selectSession(s.id);
                                Navigator.of(context).pop();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.copilotBlueSoft
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      size: 16,
                                      color: isSelected
                                          ? AppColors.copilotBlue
                                          : AppColors.monzoTextTertiary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        s.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          color: AppColors.monzoTextPrimary,
                                        ),
                                      ),
                                    ),
                                    PressableScale(
                                      onTap: () => insights.deleteSession(s.id),
                                      child: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 17,
                                        color: AppColors.monzoTextTertiary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            body: Stack(
              children: [
                const CopilotAtmosphericBackdrop(height: 170),
                SafeArea(
                  child: Column(
                    children: [
                      // Atmospheric Header
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            PressableScale(
                              onTap: widget.onNavigateBack,
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.18),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.arrow_back_rounded,
                                    color: Colors.white, size: 19),
                              ),
                            ),
                            const SizedBox(width: 8),
                            PressableScale(
                              key: _drawerKey,
                              onTap: () => _scaffoldKey.currentState?.openDrawer(),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.18),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.menu_rounded,
                                    color: Colors.white, size: 19),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Row(
                                children: [
                                  Icon(Icons.auto_awesome_rounded,
                                      color: Colors.white, size: 18),
                                  SizedBox(width: 6),
                                  Text(
                                    'KasKu AI',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 17.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PressableScale(
                              onTap: widget.onNavigateToSettings,
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.18),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.settings_outlined,
                                    color: Colors.white, size: 19),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Messages
                      Expanded(
                        child: ListView.separated(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                          itemCount: messages.length +
                              (insights.isAnsweringQuestion ? 1 : 0),
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            if (index >= messages.length) {
                              return const Align(
                                alignment: Alignment.centerLeft,
                                child: AppleCard(
                                  cornerRadius: 20,
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 11),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 15,
                                        height: 15,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.copilotBlue,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      Text(
                                        'KasKu AI sedang menganalisis...',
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
                              alignment: isUser
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: MediaQuery.of(context).size.width * 0.84,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  decoration: ShapeDecoration(
                                    gradient: isUser
                                        ? AppColors.monzoCoralGradient
                                        : null,
                                    color: isUser ? null : AppColors.monzoSurface,
                                    shape: AppColors.squircle(
                                      20,
                                      side: isUser
                                          ? BorderSide.none
                                          : const BorderSide(
                                              color: AppColors.monzoBorder,
                                              width: 0.7),
                                    ),
                                    shadows: isUser
                                        ? const [
                                            BoxShadow(
                                              color: Color(0x28437CEF),
                                              blurRadius: 14,
                                              offset: Offset(0, 5),
                                            ),
                                          ]
                                        : AppColors.copilotCardShadow,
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
                                          child: PressableScale(
                                            onTap: () {
                                              Clipboard.setData(
                                                  ClipboardData(text: msg.text));
                                              TopNotif.showInfo('Disalin',
                                                  'Pesan AI disalin ke clipboard.');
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
                            return PressableScale(
                              onTap: () => _send(insights, p),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 13, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppColors.copilotBlueSoft,
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                      color: AppColors.copilotBlueBorder, width: 0.8),
                                ),
                                child: Text(
                                  p,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.copilotBlueTop,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Floating Input Bar
                      Padding(
                        key: _inputKey,
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.monzoSurface,
                                  borderRadius: BorderRadius.circular(26),
                                  border: Border.all(
                                      color: AppColors.monzoBorder, width: 0.7),
                                  boxShadow: AppColors.copilotCardShadow,
                                ),
                                child: TextField(
                                  controller: _inputController,
                                  textInputAction: TextInputAction.send,
                                  onSubmitted: (_) => _send(insights),
                                  decoration: const InputDecoration(
                                    hintText: 'Tanya KasKu AI atau beri perintah...',
                                    hintStyle: TextStyle(
                                      fontSize: 13.5,
                                      color: AppColors.monzoTextTertiary,
                                    ),
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 18, vertical: 13),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            PressableScale(
                              pressedScale: 0.92,
                              onTap: () => _send(insights),
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: AppColors.monzoCoralGradient,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0x33437CEF),
                                      blurRadius: 12,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.send_rounded,
                                  color: Colors.white,
                                  size: 19,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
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

  String _formatSessionTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return DateFormat('HH:mm', 'id_ID').format(dt);
    }
    return DateFormat('dd MMM', 'id_ID').format(dt);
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
            'Ketuk tombol menu di kiri atas untuk membuat obrolan baru, berpindah sesi, atau membuka pengaturan AI.',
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
              width: MediaQuery.of(context).size.width * 0.82,
              backgroundColor: AppColors.monzoBackground,
              shape: const ContinuousRectangleBorder(
                borderRadius: BorderRadius.horizontal(right: Radius.circular(64)),
              ),
              child: Column(
                children: [
                  // COPILOT ATMOSPHERIC DRAWER HEADER
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      MediaQuery.of(context).padding.top + 18,
                      20,
                      18,
                    ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF2A5BC4),
                          Color(0xFF437CEF),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.20),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white.withOpacity(0.35)),
                                  ),
                                  child: const Icon(
                                    Icons.auto_awesome_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'KasKu AI',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16.5,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Text(
                                      '${sessions.length} sesi tersimpan',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: Colors.white.withOpacity(0.80),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            PressableScale(
                              onTap: () => Navigator.of(context).pop(),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.18),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 17,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        PressableScale(
                          onTap: () {
                            insights.createNewSession();
                            Navigator.of(context).pop();
                          },
                          child: Container(
                            width: double.infinity,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(100),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x240C2036),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_rounded,
                                    color: AppColors.copilotBlueTop, size: 19),
                                SizedBox(width: 6),
                                Text(
                                  'OBROLAN BARU',
                                  style: TextStyle(
                                    color: AppColors.copilotBlueTop,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // SESSION LIST
                  const Padding(
                    padding: EdgeInsets.fromLTRB(18, 16, 18, 8),
                    child: CopilotSectionHeader(title: 'Riwayat Percakapan'),
                  ),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
                      itemCount: sessions.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (ctx, idx) {
                        final s = sessions[idx];
                        final isSelected = s.id == insights.currentSessionId;
                        final lastMsg = s.messages.isNotEmpty
                            ? s.messages.last.text.replaceAll('\n', ' ')
                            : 'Percakapan baru';

                        return PressableScale(
                          pressedScale: 0.98,
                          onTap: () {
                            insights.selectSession(s.id);
                            Navigator.of(context).pop();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: ShapeDecoration(
                              color: isSelected
                                  ? AppColors.monzoSurface
                                  : Colors.white.withOpacity(0.65),
                              shape: AppColors.squircle(
                                18,
                                side: BorderSide(
                                  color: isSelected
                                      ? AppColors.copilotBlueBorder
                                      : AppColors.monzoBorder,
                                  width: isSelected ? 1.1 : 0.6,
                                ),
                              ),
                              shadows: isSelected
                                  ? const [
                                      BoxShadow(
                                        color: Color(0x14437CEF),
                                        blurRadius: 14,
                                        offset: Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.copilotBlue
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              s.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: isSelected
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                                color:
                                                    AppColors.monzoTextPrimary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            _formatSessionTime(s.updatedAt),
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color:
                                                  AppColors.monzoTextTertiary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        lastMsg,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.monzoTextTertiary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                PressableScale(
                                  onTap: () => insights.deleteSession(s.id),
                                  child: const Padding(
                                    padding: EdgeInsets.all(6),
                                    child: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 16,
                                      color: AppColors.monzoTextTertiary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // DRAWER FOOTER (Pengaturan AI + Hapus Semua)
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      12,
                      16,
                      MediaQuery.of(context).padding.bottom + 14,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.monzoSurface,
                      border: Border(
                        top: BorderSide(color: AppColors.monzoBorder, width: 0.7),
                      ),
                    ),
                    child: Column(
                      children: [
                        PressableScale(
                          onTap: () {
                            Navigator.of(context).pop();
                            widget.onNavigateToSettings();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 11),
                            decoration: BoxDecoration(
                              color: AppColors.monzoElevated,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.tune_rounded,
                                    size: 18, color: AppColors.copilotBlue),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Pengaturan Mesin AI',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.monzoTextPrimary,
                                    ),
                                  ),
                                ),
                                Icon(Icons.chevron_right_rounded,
                                    size: 18, color: AppColors.monzoTextTertiary),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: CopilotSoftButton(
                            label: 'HAPUS SEMUA RIWAYAT',
                            icon: Icons.delete_sweep_rounded,
                            customColor: AppColors.monzoExpenseRed,
                            onTap: () {
                              insights.clearAllHistory();
                              Navigator.of(context).pop();
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            body: Stack(
              children: [
                const CopilotAtmosphericBackdrop(height: 170),
                SafeArea(
                  child: Column(
                    children: [
                      // SYMMETRICAL HEADER: ONLY 1 BUTTON ON TOP-LEFT (Menu Drawer)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Single Top-Left Button: Open Sidebar Drawer
                            PressableScale(
                              key: _drawerKey,
                              onTap: () =>
                                  _scaffoldKey.currentState?.openDrawer(),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.20),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white.withOpacity(0.32)),
                                ),
                                child: const Icon(Icons.menu_rounded,
                                    color: Colors.white, size: 20),
                              ),
                            ),

                            // Centered Title
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.auto_awesome_rounded,
                                    color: Colors.white, size: 18),
                                SizedBox(width: 6),
                                Text(
                                  'KasKu AI',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 18,
                                    color: Colors.white,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ],
                            ),

                            // Single Top-Right Button: Close / Return
                            PressableScale(
                              onTap: widget.onNavigateBack,
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.20),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white.withOpacity(0.32)),
                                ),
                                child: const Icon(Icons.close_rounded,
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
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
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
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.84,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  decoration: ShapeDecoration(
                                    gradient: isUser
                                        ? AppColors.monzoCoralGradient
                                        : null,
                                    color: isUser
                                        ? null
                                        : AppColors.monzoSurface,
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (isUser)
                                        Text(
                                          msg.text,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            height: 1.45,
                                            color: Colors.white,
                                          ),
                                        )
                                      else
                                        _MarkdownRichText(
                                          text: msg.text,
                                          baseStyle: const TextStyle(
                                            fontSize: 13.5,
                                            height: 1.48,
                                            color: AppColors.monzoTextPrimary,
                                          ),
                                        ),
                                      if (!isUser) ...[
                                        const SizedBox(height: 6),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: PressableScale(
                                            onTap: () {
                                              Clipboard.setData(ClipboardData(
                                                  text: msg.text));
                                              TopNotif.showInfo('Disalin',
                                                  'Pesan AI disalin ke clipboard.');
                                            },
                                            child: const Icon(
                                              Icons.content_copy_rounded,
                                              size: 15,
                                              color:
                                                  AppColors.monzoTextTertiary,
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
                                      color: AppColors.copilotBlueBorder,
                                      width: 0.8),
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
                                    hintText:
                                        'Tanya KasKu AI atau beri perintah...',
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

/// Clean lightweight Markdown renderer for AI Chat bubbles.
/// Renders **bold**, *italic*, `code`, bullet lists (`* ` / `- `), and `###` headings
/// cleanly without leaking raw markdown asterisks.
class _MarkdownRichText extends StatelessWidget {
  final String text;
  final TextStyle baseStyle;

  const _MarkdownRichText({
    required this.text,
    required this.baseStyle,
  });

  List<InlineSpan> _parseInline(String line, TextStyle style) {
    final spans = <InlineSpan>[];
    final tokenRegex = RegExp(
      r'\*\*(.+?)\*\*|`([^`]+)`|\*([^\s*][^*]*?)\*',
    );
    int lastEnd = 0;

    for (final match in tokenRegex.allMatches(line)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: line.substring(lastEnd, match.start),
          style: style,
        ));
      }
      if (match.group(1) != null) {
        spans.add(TextSpan(
          text: match.group(1),
          style: style.copyWith(fontWeight: FontWeight.w700),
        ));
      } else if (match.group(2) != null) {
        spans.add(TextSpan(
          text: ' ${match.group(2)} ',
          style: style.copyWith(
            fontFamily: 'monospace',
            fontSize: (style.fontSize ?? 13.5) - 1,
            fontWeight: FontWeight.w600,
            color: AppColors.copilotBlueTop,
            backgroundColor: AppColors.copilotBlueSoft,
          ),
        ));
      } else if (match.group(3) != null) {
        spans.add(TextSpan(
          text: match.group(3),
          style: style.copyWith(fontStyle: FontStyle.italic),
        ));
      }
      lastEnd = match.end;
    }

    if (lastEnd < line.length) {
      spans.add(TextSpan(text: line.substring(lastEnd), style: style));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final lines = text.trim().split('\n');
    final children = <Widget>[];

    for (int i = 0; i < lines.length; i++) {
      final rawLine = lines[i];
      final trimmed = rawLine.trim();

      if (trimmed.isEmpty) {
        children.add(const SizedBox(height: 6));
        continue;
      }

      // Headings: ### Title / ## Title
      final headingMatch = RegExp(r'^#{1,3}\s+(.+)$').firstMatch(trimmed);
      if (headingMatch != null) {
        children.add(
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 6, bottom: 2),
            child: RichText(
              text: TextSpan(
                children: _parseInline(
                  headingMatch.group(1)!,
                  baseStyle.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: (baseStyle.fontSize ?? 13.5) + 0.5,
                    color: AppColors.monzoTextPrimary,
                  ),
                ),
              ),
            ),
          ),
        );
        continue;
      }

      // Bullet points: "* item" or "- item"
      final bulletMatch = RegExp(r'^[\*\-]\s+(.+)$').firstMatch(trimmed);
      if (bulletMatch != null) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 2, left: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '•  ',
                  style: baseStyle.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.copilotBlue,
                  ),
                ),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      children: _parseInline(bulletMatch.group(1)!, baseStyle),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      children.add(
        Padding(
          padding: EdgeInsets.only(bottom: i == lines.length - 1 ? 0 : 3),
          child: RichText(
            text: TextSpan(
              children: _parseInline(rawLine, baseStyle),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}

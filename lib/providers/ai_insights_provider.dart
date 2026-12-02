import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../core/utils/currency_config.dart';
import '../data/local/chat_history_manager.dart';
import '../data/preferences/ai_preferences.dart';
import '../data/remote/ai_service.dart';
import '../data/remote/currency_api_service.dart';
import '../data/repository/kasku_repository.dart';
import '../domain/models/transaction_models.dart';
import '../ui/components/top_notif.dart';

enum ChartPeriod {
  weekly('Mingguan'),
  monthly('Bulanan');

  final String label;
  const ChartPeriod(this.label);
}

class CashFlowBarData {
  final String label;
  final double income;
  final double expense;
  final int timestamp;

  const CashFlowBarData({
    required this.label,
    required this.income,
    required this.expense,
    required this.timestamp,
  });
}

class CategorySpending {
  final String categoryName;
  final int categoryColor;
  final double totalAmount;
  final double percentage;

  const CategorySpending({
    required this.categoryName,
    required this.categoryColor,
    required this.totalAmount,
    required this.percentage,
  });
}

class AiInsightsProvider extends ChangeNotifier {
  final KasKuRepository repository;
  final AiService aiService;
  final AiPreferences aiPreferences;
  final ChatHistoryManager _chatHistoryManager = ChatHistoryManager();

  static final ChatMessage _initialGreeting = ChatMessage(
    sender: ChatSender.ai,
    text:
        'Halo! Saya KasKu AI, asisten keuangan pribadimu 👋\n\nKamu bisa bertanya seputar analisis pengeluaran mingguan/bulanan, evaluasi belanja, atau rekomendasi anggaran. Ada yang ingin kamu diskusikan?',
  );

  List<ChatMessage> _chatMessages = [_initialGreeting];
  List<ChatMessage> get chatMessages => List.unmodifiable(_chatMessages);

  List<ChatSessionItem> _chatSessions = [];
  List<ChatSessionItem> get chatSessions => List.unmodifiable(_chatSessions);

  String _currentSessionId = '';
  String get currentSessionId => _currentSessionId;

  bool _isAnsweringQuestion = false;
  bool get isAnsweringQuestion => _isAnsweringQuestion;

  ChartPeriod _selectedPeriod = ChartPeriod.weekly;
  ChartPeriod get selectedPeriod => _selectedPeriod;

  AiInsightsProvider({
    required this.repository,
    required this.aiService,
    required this.aiPreferences,
  }) {
    _initSessions();
  }

  Future<void> _initSessions() async {
    final saved = await _chatHistoryManager.loadSessions();
    if (saved.isNotEmpty) {
      _chatSessions = saved;
      final first = saved.first;
      _currentSessionId = first.id;
      _chatMessages = first.messages.isNotEmpty ? first.messages : [_initialGreeting];
      notifyListeners();
    } else {
      await createNewSession();
    }
  }

  void setChartPeriod(ChartPeriod period) {
    _selectedPeriod = period;
    notifyListeners();
  }

  List<CashFlowBarData> getWeeklyData(List<TransactionModel> txList) {
    final list = <CashFlowBarData>[];
    final dayFormat = DateFormat('EEE', 'id_ID');
    final now = DateTime.now();

    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final start = DateTime(day.year, day.month, day.day, 0, 0, 0, 0);
      final end = DateTime(day.year, day.month, day.day, 23, 59, 59, 999);
      final startMs = start.millisecondsSinceEpoch;
      final endMs = end.millisecondsSinceEpoch;

      final dayTx = txList.where((t) => t.date >= startMs && t.date <= endMs);
      final inc = dayTx
          .where((t) => t.type == TransactionType.income)
          .fold<double>(0.0, (s, t) => s + t.amount);
      final exp = dayTx
          .where((t) => t.type == TransactionType.expense)
          .fold<double>(0.0, (s, t) => s + t.amount);

      list.add(CashFlowBarData(
        label: dayFormat.format(start),
        income: inc,
        expense: exp,
        timestamp: startMs,
      ));
    }
    return list;
  }

  List<CashFlowBarData> getMonthlyData(List<TransactionModel> txList) {
    final list = <CashFlowBarData>[];
    final now = DateTime.now();

    for (int i = 3; i >= 0; i--) {
      final endDay = now.subtract(Duration(days: i * 7));
      final end = DateTime(endDay.year, endDay.month, endDay.day, 23, 59, 59, 999);
      final startDay = endDay.subtract(const Duration(days: 6));
      final start = DateTime(startDay.year, startDay.month, startDay.day, 0, 0, 0, 0);
      final startMs = start.millisecondsSinceEpoch;
      final endMs = end.millisecondsSinceEpoch;

      final weekTx = txList.where((t) => t.date >= startMs && t.date <= endMs);
      final inc = weekTx
          .where((t) => t.type == TransactionType.income)
          .fold<double>(0.0, (s, t) => s + t.amount);
      final exp = weekTx
          .where((t) => t.type == TransactionType.expense)
          .fold<double>(0.0, (s, t) => s + t.amount);

      list.add(CashFlowBarData(
        label: 'Mgg ${4 - i}',
        income: inc,
        expense: exp,
        timestamp: startMs,
      ));
    }
    return list;
  }

  List<CategorySpending> getCategorySpending() {
    final txList = repository.transactions;
    final daysBack = _selectedPeriod == ChartPeriod.weekly ? 6 : 27;
    final now = DateTime.now();
    final startDay = now.subtract(Duration(days: daysBack));
    final startMs = DateTime(startDay.year, startDay.month, startDay.day).millisecondsSinceEpoch;

    final filtered = txList
        .where((t) => t.type == TransactionType.expense && t.date >= startMs)
        .toList();
    final totalExpense = filtered.fold<double>(0.0, (s, t) => s + t.amount);
    if (totalExpense <= 0) return [];

    final grouped = <String, List<TransactionModel>>{};
    for (final tx in filtered) {
      grouped.putIfAbsent(tx.categoryName, () => []).add(tx);
    }

    final result = grouped.entries.map((entry) {
      final sum = entry.value.fold<double>(0.0, (s, t) => s + t.amount);
      final color = entry.value.first.categoryColor;
      return CategorySpending(
        categoryName: entry.key,
        categoryColor: color,
        totalAmount: sum,
        percentage: sum / totalExpense,
      );
    }).toList();

    result.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    return result;
  }

  Future<void> createNewSession() async {
    final newId = const Uuid().v4();
    final newSession = ChatSessionItem(
      id: newId,
      title: 'Obrolan Baru',
      messages: [_initialGreeting],
    );
    _chatSessions = [newSession, ..._chatSessions];
    _currentSessionId = newId;
    _chatMessages = [_initialGreeting];
    notifyListeners();
    await _chatHistoryManager.saveSessions(_chatSessions);
  }

  void selectSession(String sessionId) {
    final found = _chatSessions.where((s) => s.id == sessionId).firstOrNull;
    if (found == null) return;
    _currentSessionId = sessionId;
    _chatMessages = found.messages.isNotEmpty ? found.messages : [_initialGreeting];
    notifyListeners();
  }

  Future<void> deleteSession(String sessionId) async {
    _chatSessions = _chatSessions.where((s) => s.id != sessionId).toList();
    await _chatHistoryManager.saveSessions(_chatSessions);
    if (_currentSessionId == sessionId) {
      if (_chatSessions.isNotEmpty) {
        selectSession(_chatSessions.first.id);
      } else {
        await createNewSession();
      }
    } else {
      notifyListeners();
    }
  }

  Future<void> clearAllHistory() async {
    await _chatHistoryManager.clearAll();
    _chatSessions = [];
    await createNewSession();
  }

  Future<void> _persistCurrentSession([String? customTitle]) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    _chatSessions = _chatSessions.map((s) {
      if (s.id == _currentSessionId) {
        return s.copyWith(
          title: customTitle ?? s.title,
          updatedAt: now,
          messages: List<ChatMessage>.from(_chatMessages),
        );
      }
      return s;
    }).toList();
    notifyListeners();
    await _chatHistoryManager.saveSessions(_chatSessions);
  }

  Future<void> sendMessage(String question) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || _isAnsweringQuestion) return;

    final userMsg = ChatMessage(sender: ChatSender.user, text: trimmed);
    _chatMessages = [..._chatMessages, userMsg];

    final currSession = _chatSessions.where((s) => s.id == _currentSessionId).firstOrNull;
    final sessionTitle = (currSession == null || currSession.title == 'Obrolan Baru')
        ? (trimmed.length > 30 ? trimmed.substring(0, 30) : trimmed)
        : currSession.title;

    await _persistCurrentSession(sessionTitle);

    _isAnsweringQuestion = true;
    notifyListeners();

    try {
      final accList = repository.accounts;
      final totalWalletBalance = accList.fold<double>(0.0, (s, a) => s + a.balance);
      final walletDetails = accList.isNotEmpty
          ? accList.map((acc) {
              final typeLabel = switch (acc.type) {
                'BANK' => 'Rekening Bank',
                'E_WALLET' => 'E-Wallet',
                'CASH' => 'Uang Tunai',
                _ => 'Dompet',
              };
              return '${acc.name} ($typeLabel): ${formatRupiah(acc.balance)}';
            }).join('; ')
          : 'Belum ada akun dompet terdaftar';

      final txList = repository.transactions;
      final totalExp = txList
          .where((t) => t.type == TransactionType.expense)
          .fold<double>(0.0, (s, t) => s + t.amount);
      final totalInc = txList
          .where((t) => t.type == TransactionType.income)
          .fold<double>(0.0, (s, t) => s + t.amount);

      final catTotals = <String, double>{};
      for (final tx in txList.where((t) => t.type == TransactionType.expense)) {
        catTotals[tx.categoryName] = (catTotals[tx.categoryName] ?? 0) + tx.amount;
      }
      final topCatList = catTotals.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topCategories = topCatList
          .take(4)
          .map((e) => '${e.key}: ${formatRupiah(e.value)}')
          .join(', ');

      final dateFmt = DateFormat('dd MMM yyyy', 'id_ID');
      final recentTxSummary = txList.isNotEmpty
          ? txList.take(15).map((tx) {
              final typeSign = tx.type == TransactionType.expense ? 'Pengeluaran (-)' : 'Pemasukan (+)';
              final dStr = dateFmt.format(DateTime.fromMillisecondsSinceEpoch(tx.date));
              return '${tx.title}: $typeSign ${formatRupiah(tx.amount)} [Kategori: ${tx.categoryName}, Dompet: ${tx.accountName}, Tanggal: $dStr]';
            }).join('\n  * ')
          : 'Belum ada transaksi tercatat';

      String currencyExchangeContext =
          '1 USD ≈ Rp 16.200 | 1 SGD ≈ Rp 12.200 | 1 EUR ≈ Rp 17.500 | 1 MYR ≈ Rp 3.650';
      try {
        final res = await CurrencyApiService()
            .getExchangeRates('USD')
            .timeout(const Duration(milliseconds: 2500));
        final idr = res.rates['IDR'] ?? 16200.0;
        final eur = res.rates['EUR'] ?? 0.92;
        final sgd = res.rates['SGD'] ?? 1.34;
        final myr = res.rates['MYR'] ?? 4.45;
        final jpy = res.rates['JPY'] ?? 152.0;
        currencyExchangeContext =
            '1 USD = Rp ${formatRupiah(idr, withPrefix: false)} | 1 EUR = €$eur | 1 SGD = S\$$sgd | 1 MYR = RM$myr | 1 JPY = ¥$jpy';
      } catch (_) {}

      final activeCurr = CurrencyConfig.instance.currentCurrency;
      final categoriesSummary = repository.categories
          .map((c) => '${c.name} (${c.type.toDbString()})')
          .join(', ');

      final buf = StringBuffer()
        ..writeln('DATA KEUANGAN & DOMPET PENGGUNA TERKINI (KASKU):')
        ..writeln('- Mata Uang Aktif Aplikasi: $activeCurr (${CurrencyConfig.instance.getSymbol().trim()})')
        ..writeln('- Total Saldo Seluruh Dompet: ${formatRupiah(totalWalletBalance)}')
        ..writeln('- Daftar Dompet/Akun & Saldo: $walletDetails')
        ..writeln('- Total Pemasukan: ${formatRupiah(totalInc)}')
        ..writeln('- Total Pengeluaran: ${formatRupiah(totalExp)}')
        ..writeln('- Arus Kas Bersih (Pemasukan - Pengeluaran): ${formatRupiah(totalInc - totalExp)}')
        ..writeln('- Jumlah Transaksi Tercatat: ${txList.length}')
        ..writeln('- Daftar Kategori Tersedia: $categoriesSummary');

      if (topCategories.isNotEmpty) {
        buf.writeln('- Kategori Pengeluaran Terbanyak: $topCategories');
      }
      if (txList.isNotEmpty) {
        buf.writeln('- Rincian Riwayat Transaksi Pengguna:');
        buf.writeln('  * $recentTxSummary');
      } else {
        buf.writeln('- Rincian Riwayat Transaksi Pengguna: Belum ada transaksi yang disimpan.');
      }
      buf.writeln(
          '- Kurs Valuta Asing Terkini: $currencyExchangeContext | Acuan: ${CurrencyConfig.instance.getRatesTableSummary()}');

      final rawAnswer = await aiService
          .askFinancialAssistant(
            question: trimmed,
            financialContext: buf.toString(),
            provider: aiPreferences.aiProvider,
            geminiApiKey: aiPreferences.geminiApiKey,
            geminiModel: aiPreferences.geminiModel,
            lmStudioUrl: aiPreferences.lmStudioUrl,
            lmStudioModel: aiPreferences.lmStudioModel,
          )
          .timeout(const Duration(seconds: 40));

      final actionRegex = RegExp(r'<<<ACTION_JSON>>>\s*([\s\S]*?)\s*<<<END_ACTION>>>');
      final match = actionRegex.firstMatch(rawAnswer);
      final cleanAnswer = match != null
          ? rawAnswer.replaceAll(actionRegex, '').trim()
          : rawAnswer.trim();

      _chatMessages = [..._chatMessages, ChatMessage(sender: ChatSender.ai, text: cleanAnswer)];
      await _persistCurrentSession(sessionTitle);

      if (match != null) {
        final jsonContent = match.group(1) ?? '';
        await _executeAutonomousAction(jsonContent);
      }
    } catch (e) {
      _chatMessages = [
        ..._chatMessages,
        ChatMessage(
          sender: ChatSender.ai,
          text:
              'Maaf, gagal memproses pertanyaan (${e.toString().replaceFirst('Exception: ', '')}). Pastikan API Key Gemini atau LM Studio sudah diatur di menu Pengaturan.',
        ),
      ];
      await _persistCurrentSession(sessionTitle);
    } finally {
      _isAnsweringQuestion = false;
      notifyListeners();
    }
  }

  Future<void> _executeAutonomousAction(String jsonContent) async {
    try {
      final obj = jsonDecode(jsonContent) as Map<String, dynamic>;
      final action = obj['action'] as String? ?? '';

      switch (action) {
        case 'CREATE_TRANSACTION':
          final typeStr = (obj['type'] as String? ?? 'EXPENSE').toUpperCase();
          final txType = typeStr == 'INCOME' ? TransactionType.income : TransactionType.expense;
          final rawTitle = obj['title'] as String? ?? '';
          final title = rawTitle.trim().isEmpty ? 'Transaksi AI' : rawTitle.trim();
          final rawAmount = (obj['amount'] as num?)?.toDouble() ?? 0.0;
          final currency = (obj['currency'] as String?) ?? CurrencyConfig.instance.currentCurrency;
          final amountInIdr = currency.toUpperCase() == 'IDR'
              ? rawAmount
              : CurrencyConfig.instance.convertToIdr(rawAmount, currency);

          if (amountInIdr > 0) {
            final catName = (obj['categoryName'] as String? ?? '').toLowerCase();
            final accName = (obj['accountName'] as String? ?? '').toLowerCase();

            final allCats = repository.categories;
            final matchedCat = allCats.where((c) {
                  return c.type == txType &&
                      (c.name.toLowerCase().contains(catName) ||
                          catName.contains(c.name.toLowerCase()));
                }).firstOrNull ??
                allCats.where((c) => c.type == txType).firstOrNull ??
                allCats.firstOrNull;

            final allAccs = repository.accounts;
            final matchedAcc = allAccs.where((a) {
                  return a.name.toLowerCase().contains(accName) ||
                      accName.contains(a.name.toLowerCase());
                }).firstOrNull ??
                allAccs.firstOrNull;

            if (matchedCat != null && matchedAcc != null) {
              await repository.addTransaction(TransactionModel(
                title: title,
                amount: amountInIdr,
                type: txType,
                categoryId: matchedCat.id,
                categoryName: matchedCat.name,
                categoryIcon: matchedCat.iconName,
                categoryColor: matchedCat.colorHex,
                accountId: matchedAcc.id,
                accountName: matchedAcc.name,
                date: DateTime.now().millisecondsSinceEpoch,
              ));
              final typeLabel = txType == TransactionType.income ? 'Pemasukan' : 'Pengeluaran';
              TopNotif.showSuccess(
                'Transaksi Dicatat!',
                "$typeLabel '$title' senilai ${formatRupiah(amountInIdr)} berhasil disimpan ke dompet ${matchedAcc.name}.",
              );
            }
          }
          break;

        case 'REDUCE_TRANSACTION':
          final searchTitle = (obj['searchTitle'] as String? ?? 'last').toLowerCase();
          final reduceAmount = (obj['reduceAmount'] as num?)?.toDouble() ?? 0.0;
          final currency = (obj['currency'] as String?) ?? CurrencyConfig.instance.currentCurrency;
          final reduceInIdr = currency.toUpperCase() == 'IDR'
              ? reduceAmount
              : CurrencyConfig.instance.convertToIdr(reduceAmount, currency);

          final allTx = repository.transactions;
          final targetTx = searchTitle == 'last'
              ? allTx.where((t) => t.type == TransactionType.expense).firstOrNull
              : (allTx
                      .where((t) =>
                          t.type == TransactionType.expense &&
                          t.title.toLowerCase().contains(searchTitle))
                      .firstOrNull ??
                  allTx.where((t) => t.title.toLowerCase().contains(searchTitle)).firstOrNull);

          if (targetTx != null && reduceInIdr > 0) {
            final newAmount = targetTx.amount - reduceInIdr;
            await repository.deleteTransaction(targetTx);
            if (newAmount <= 0) {
              TopNotif.showSuccess(
                'Pengeluaran Dihapus',
                "Transaksi '${targetTx.title}' dihapus karena nominal telah berkurang habis.",
              );
            } else {
              await repository.addTransaction(targetTx.copyWith(id: 0, amount: newAmount));
              TopNotif.showSuccess(
                'Pengeluaran Dikurangi',
                "Pengeluaran '${targetTx.title}' dikurangi ${formatRupiah(reduceInIdr)}. Sisa nominal: ${formatRupiah(newAmount)}.",
              );
            }
          } else {
            TopNotif.showWarning(
              'Tidak Ditemukan',
              'Tidak menemukan transaksi yang cocok untuk dikurangi nominalnya.',
            );
          }
          break;

        case 'DELETE_TRANSACTION':
          final searchTitle = (obj['searchTitle'] as String? ?? 'last').toLowerCase();
          final allTx = repository.transactions;
          final targetTx = searchTitle == 'last'
              ? allTx.firstOrNull
              : allTx.where((t) => t.title.toLowerCase().contains(searchTitle)).firstOrNull;

          if (targetTx != null) {
            await repository.deleteTransaction(targetTx);
            TopNotif.showSuccess(
              'Transaksi Dihapus',
              "Transaksi '${targetTx.title}' senilai ${formatRupiah(targetTx.amount)} berhasil dihapus dari dompet ${targetTx.accountName}.",
            );
          } else {
            TopNotif.showWarning(
              'Tidak Ditemukan',
              'Tidak menemukan transaksi yang cocok untuk dihapus.',
            );
          }
          break;

        case 'CREATE_ACCOUNT':
          final rawName = obj['name'] as String? ?? '';
          final name = rawName.trim().isEmpty ? 'Dompet Baru' : rawName.trim();
          final typeStr = (obj['type'] as String? ?? 'BANK').toUpperCase();
          final accType = switch (typeStr) {
            'E_WALLET' || 'EWALLET' => 'E_WALLET',
            'CASH' || 'TUNAI' => 'CASH',
            _ => 'BANK',
          };
          final rawBal = (obj['initialBalance'] as num?)?.toDouble() ?? 0.0;
          final currency = (obj['currency'] as String?) ?? CurrencyConfig.instance.currentCurrency;
          final balInIdr = currency.toUpperCase() == 'IDR'
              ? rawBal
              : CurrencyConfig.instance.convertToIdr(rawBal, currency);
          final iconName = switch (accType) {
            'BANK' => 'account_balance',
            'E_WALLET' => 'account_balance_wallet',
            _ => 'payments',
          };

          await repository.addAccount(AccountModel(
            name: name,
            type: accType,
            balance: balInIdr,
            iconName: iconName,
          ));
          TopNotif.showSuccess(
            'Dompet Baru Dibuat!',
            "Dompet '$name' ($accType) dengan saldo awal ${formatRupiah(balInIdr)} berhasil ditambahkan.",
          );
          break;
      }
    } catch (e) {
      TopNotif.showError('Gagal Eksekusi Aksi AI', e.toString());
    }
  }
}

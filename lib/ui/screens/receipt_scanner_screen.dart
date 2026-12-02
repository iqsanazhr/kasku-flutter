import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_config.dart';
import '../../core/utils/icon_mapper.dart';
import '../../data/preferences/ai_preferences.dart';
import '../../data/remote/ai_service.dart';
import '../../data/repository/kasku_repository.dart';
import '../../domain/models/transaction_models.dart';
import '../components/apple_components.dart';
import '../components/top_notif.dart';

class ReceiptScannerScreen extends StatefulWidget {
  final VoidCallback onNavigateBack;

  const ReceiptScannerScreen({
    super.key,
    required this.onNavigateBack,
  });

  @override
  State<ReceiptScannerScreen> createState() => _ReceiptScannerScreenState();
}

class _ReceiptScannerScreenState extends State<ReceiptScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _imageBytes;
  bool _isScanning = false;
  ReceiptScanResult? _scanResult;
  String? _errorMessage;

  final _storeController = TextEditingController();
  final _amountController = TextEditingController();
  int? _selectedCategoryId;
  int? _selectedAccountId;

  @override
  void dispose() {
    _storeController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickAndScan(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _scanResult = null;
        _errorMessage = null;
      });
      await _runAiScan(bytes);
    } catch (e) {
      setState(() {
        _errorMessage =
            'Tidak dapat membuka ${source == ImageSource.camera ? "kamera" : "galeri"}: $e';
      });
    }
  }

  Future<void> _runAiScan(Uint8List bytes) async {
    final aiService = context.read<AiService>();
    final aiPrefs = context.read<AiPreferences>();
    final repo = context.read<KasKuRepository>();

    setState(() {
      _isScanning = true;
      _errorMessage = null;
    });

    try {
      final res = await aiService.scanReceipt(
        imageBytes: bytes,
        mimeType: 'image/jpeg',
        activeCurrency: CurrencyConfig.instance.currentCurrency,
        exchangeRatesContext: CurrencyConfig.instance.getRatesTableSummary(),
        provider: aiPrefs.aiProvider,
        geminiApiKey: aiPrefs.geminiApiKey,
        geminiModel: aiPrefs.geminiModel,
        lmStudioUrl: aiPrefs.lmStudioUrl,
        lmStudioModel: aiPrefs.lmStudioModel,
      );

      final expenseCats =
          repo.categories.where((c) => c.type == TransactionType.expense).toList();
      final matchedCat = expenseCats
              .where((c) => c.name
                  .toLowerCase()
                  .contains(res.suggestedCategory.toLowerCase()))
              .firstOrNull ??
          expenseCats.firstOrNull;

      setState(() {
        _scanResult = res;
        _storeController.text = res.storeName;
        final code = CurrencyConfig.instance.currentCurrency;
        _amountController.text = (code == 'IDR' || code == 'JPY')
            ? res.totalAmount.round().toString()
            : res.totalAmount.toStringAsFixed(2);
        _selectedCategoryId = matchedCat?.id;
        _selectedAccountId = repo.accounts.firstOrNull?.id;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _saveScannedTransaction() async {
    final repo = context.read<KasKuRepository>();
    final expenseCats =
        repo.categories.where((c) => c.type == TransactionType.expense).toList();
    final cat = expenseCats.where((c) => c.id == _selectedCategoryId).firstOrNull ??
        expenseCats.firstOrNull;
    final acc = repo.accounts.where((a) => a.id == _selectedAccountId).firstOrNull ??
        repo.accounts.firstOrNull;

    final amount =
        double.tryParse(_amountController.text.replaceAll(',', '.').trim()) ?? 0.0;
    if (cat == null || acc == null || amount <= 0) {
      TopNotif.showWarning(
        'Data Belum Lengkap',
        'Pastikan nominal > 0, kategori, dan dompet sudah dipilih.',
      );
      return;
    }

    final amountInIdr = CurrencyConfig.instance.convertToIdr(amount);
    final title = _storeController.text.trim().isEmpty
        ? 'Belanja Struk'
        : _storeController.text.trim();

    await repo.addTransaction(TransactionModel(
      title: title,
      amount: amountInIdr,
      type: TransactionType.expense,
      categoryId: cat.id,
      categoryName: cat.name,
      categoryIcon: cat.iconName,
      categoryColor: cat.colorHex,
      accountId: acc.id,
      accountName: acc.name,
      date: DateTime.now().millisecondsSinceEpoch,
      note: _scanResult?.notes ?? '',
      rawReceiptItems: _scanResult?.items ?? [],
    ));

    TopNotif.showSuccess(
      'Struk Berhasil Disimpan',
      'Transaksi struk berhasil dicatat ke ${acc.name}!',
    );
    widget.onNavigateBack();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<KasKuRepository>();
    final expenseCats =
        repo.categories.where((c) => c.type == TransactionType.expense).toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1424),
        body: SafeArea(
          child: Column(
            children: [
              // Top Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    PressableScale(
                      onTap: widget.onNavigateBack,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded,
                            color: Colors.white, size: 20),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.copilotBlue.withOpacity(0.22),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                            color: AppColors.copilotBlueSky.withOpacity(0.45)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.auto_awesome_rounded,
                              color: AppColors.copilotBlueSky, size: 15),
                          SizedBox(width: 6),
                          Text(
                            'AI Vision Scanner',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 38),
                  ],
                ),
              ),

              Expanded(
                child: _scanResult != null
                    ? Container(
                        margin: const EdgeInsets.only(top: 8),
                        decoration: const ShapeDecoration(
                          color: AppColors.monzoSurface,
                          shape: ContinuousRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(68),
                            ),
                          ),
                        ),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: Container(
                                  width: 38,
                                  height: 4,
                                  margin: const EdgeInsets.only(bottom: 14),
                                  decoration: BoxDecoration(
                                    color: AppColors.monzoBorder,
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                ),
                              ),
                              const Text(
                                'Hasil Ekstraksi Struk',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.monzoTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: _storeController,
                                decoration: const InputDecoration(
                                  labelText: 'Nama Toko / Merchant',
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _amountController,
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true),
                                decoration: InputDecoration(
                                  labelText:
                                      'Total (${CurrencyConfig.instance.currentCurrency})',
                                  prefixText: CurrencyConfig.instance.getSymbol(),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const CopilotSectionHeader(title: 'Kategori'),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 38,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: expenseCats.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (_, idx) {
                                    final cat = expenseCats[idx];
                                    final sel = cat.id == _selectedCategoryId;
                                    return PressableScale(
                                      onTap: () => setState(
                                          () => _selectedCategoryId = cat.id),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: sel
                                              ? AppColors.copilotBlueSoft
                                              : AppColors.monzoElevated,
                                          borderRadius:
                                              BorderRadius.circular(100),
                                          border: Border.all(
                                            color: sel
                                                ? AppColors.copilotBlueBorder
                                                : Colors.transparent,
                                          ),
                                        ),
                                        child: Text(
                                          cat.name,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: sel
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            color: sel
                                                ? AppColors.copilotBlue
                                                : AppColors.monzoTextSecondary,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 16),
                              const CopilotSectionHeader(title: 'Dompet'),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 38,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: repo.accounts.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (_, idx) {
                                    final acc = repo.accounts[idx];
                                    final sel = acc.id == _selectedAccountId;
                                    return PressableScale(
                                      onTap: () => setState(
                                          () => _selectedAccountId = acc.id),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: sel
                                              ? AppColors.copilotBlueSoft
                                              : AppColors.monzoElevated,
                                          borderRadius:
                                              BorderRadius.circular(100),
                                          border: Border.all(
                                            color: sel
                                                ? AppColors.copilotBlueBorder
                                                : Colors.transparent,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(mapIconName(acc.iconName),
                                                size: 14,
                                                color: sel
                                                    ? AppColors.copilotBlue
                                                    : AppColors.monzoTextSecondary),
                                            const SizedBox(width: 6),
                                            Text(
                                              acc.name,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: sel
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                                color: sel
                                                    ? AppColors.copilotBlue
                                                    : AppColors.monzoTextSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              if (_scanResult!.items.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                const CopilotSectionHeader(title: 'Item Terdeteksi'),
                                const SizedBox(height: 8),
                                ..._scanResult!.items.map(
                                  (it) => Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 3),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${it.quantity}x ${it.name}',
                                            style: const TextStyle(fontSize: 12.5),
                                          ),
                                        ),
                                        Text(
                                          formatRupiah(it.price),
                                          style: AppTheme.monoAmount(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.monzoTextSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 22),
                              Row(
                                children: [
                                  Expanded(
                                    child: CopilotSoftButton(
                                      label: 'ULANG',
                                      isPrimary: false,
                                      onTap: () => setState(() {
                                        _scanResult = null;
                                        _imageBytes = null;
                                      }),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: CopilotSoftButton(
                                      label: 'SIMPAN',
                                      icon: Icons.check_rounded,
                                      isSolid: true,
                                      onTap: _saveScannedTransaction,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(
                              child: CustomPaint(
                                foregroundPainter: _ScannerBracketPainter(),
                                child: Container(
                                  width: double.infinity,
                                  decoration: ShapeDecoration(
                                    color: Colors.white.withOpacity(0.04),
                                    shape: AppColors.squircle(24),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: _imageBytes != null
                                      ? Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            Image.memory(_imageBytes!,
                                                fit: BoxFit.contain),
                                            if (_isScanning)
                                              Container(
                                                color: Colors.black54,
                                                child: const Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    CircularProgressIndicator(
                                                      color: AppColors.copilotBlueSky,
                                                    ),
                                                    SizedBox(height: 14),
                                                    Text(
                                                      'KasKu AI sedang membaca struk...',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        )
                                      : const Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.document_scanner_rounded,
                                              size: 58,
                                              color: AppColors.copilotBlueSky,
                                            ),
                                            SizedBox(height: 16),
                                            Text(
                                              'Arahkan ke Struk Belanja',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 17,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            SizedBox(height: 6),
                                            Padding(
                                              padding: EdgeInsets.symmetric(
                                                  horizontal: 28),
                                              child: Text(
                                                'Ambil foto struk atau pilih dari galeri untuk ekstraksi otomatis dengan Gemini Vision.',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 12.5,
                                                  height: 1.4,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.monzoExpenseRed.withOpacity(0.22),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 12),
                                ),
                              ),
                            ],
                            const SizedBox(height: 22),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _ScannerActionBtn(
                                  icon: Icons.photo_library_rounded,
                                  label: 'Galeri',
                                  onTap: _isScanning
                                      ? null
                                      : () => _pickAndScan(ImageSource.gallery),
                                ),
                                PressableScale(
                                  pressedScale: 0.92,
                                  onTap: _isScanning
                                      ? null
                                      : () => _pickAndScan(ImageSource.camera),
                                  child: Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white.withOpacity(0.9),
                                          width: 3),
                                    ),
                                    padding: const EdgeInsets.all(5),
                                    child: Container(
                                      decoration: const BoxDecoration(
                                        gradient: AppColors.monzoCoralGradient,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt_rounded,
                                        color: Colors.white,
                                        size: 27,
                                      ),
                                    ),
                                  ),
                                ),
                                _ScannerActionBtn(
                                  icon: Icons.refresh_rounded,
                                  label: 'Ulang',
                                  onTap: (_imageBytes != null && !_isScanning)
                                      ? () => _runAiScan(_imageBytes!)
                                      : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannerBracketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.copilotBlueSky
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    const len = 26.0;
    const pad = 12.0;

    // Top-left
    canvas.drawLine(const Offset(pad, pad + len), const Offset(pad, pad), p);
    canvas.drawLine(const Offset(pad, pad), const Offset(pad + len, pad), p);

    // Top-right
    canvas.drawLine(Offset(size.width - pad - len, pad), Offset(size.width - pad, pad), p);
    canvas.drawLine(Offset(size.width - pad, pad), Offset(size.width - pad, pad + len), p);

    // Bottom-left
    canvas.drawLine(Offset(pad, size.height - pad - len), Offset(pad, size.height - pad), p);
    canvas.drawLine(Offset(pad, size.height - pad), Offset(pad + len, size.height - pad), p);

    // Bottom-right
    canvas.drawLine(Offset(size.width - pad - len, size.height - pad), Offset(size.width - pad, size.height - pad), p);
    canvas.drawLine(Offset(size.width - pad, size.height - pad), Offset(size.width - pad, size.height - pad - len), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ScannerActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _ScannerActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.4 : 1.0,
      child: PressableScale(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 21),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}

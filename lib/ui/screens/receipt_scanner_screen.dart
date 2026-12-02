import 'dart:ui';
import 'package:camera/camera.dart';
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

class _ReceiptScannerScreenState extends State<ReceiptScannerScreen>
    with WidgetsBindingObserver {
  final ImagePicker _picker = ImagePicker();

  List<CameraDescription> _cameras = const [];
  CameraController? _cameraController;
  int _cameraIndex = 0;
  bool _isInitializingCamera = true;
  bool _isTakingPicture = false;
  bool _flashOn = false;
  String? _cameraError;

  Uint8List? _imageBytes;
  bool _isScanning = false;
  ReceiptScanResult? _scanResult;
  String? _errorMessage;

  final _storeController = TextEditingController();
  final _amountController = TextEditingController();
  int? _selectedCategoryId;
  int? _selectedAccountId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _storeController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _cameraController = null;
    } else if (state == AppLifecycleState.resumed &&
        _imageBytes == null &&
        _scanResult == null) {
      _startCameraController(_cameraIndex);
    }
  }

  Future<void> _initCamera() async {
    setState(() {
      _isInitializingCamera = true;
      _cameraError = null;
    });
    try {
      final cams = await availableCameras();
      if (!mounted) return;
      if (cams.isEmpty) {
        setState(() {
          _cameras = const [];
          _isInitializingCamera = false;
          _cameraError = 'Tidak ada kamera terdeteksi pada perangkat ini.';
        });
        return;
      }
      final backIdx = cams.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      _cameras = cams;
      _cameraIndex = backIdx >= 0 ? backIdx : 0;
      await _startCameraController(_cameraIndex);
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializingCamera = false;
        _cameraError = e.code == 'CameraAccessDenied' ||
                e.code == 'CameraAccessDeniedWithoutPrompt'
            ? 'Izin kamera ditolak. Aktifkan izin kamera untuk memindai struk secara langsung.'
            : (e.description ?? 'Gagal menyalakan kamera (${e.code}).');
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializingCamera = false;
        _cameraError = 'Kamera tidak tersedia: $e';
      });
    }
  }

  Future<void> _startCameraController(int index) async {
    if (_cameras.isEmpty) return;
    final oldController = _cameraController;
    _cameraController = null;
    await oldController?.dispose();

    final controller = CameraController(
      _cameras[index],
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await controller.initialize();
      await controller.setFlashMode(FlashMode.off);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
        _flashOn = false;
        _isInitializingCamera = false;
        _cameraError = null;
      });
    } on CameraException catch (e) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _isInitializingCamera = false;
        _cameraError = e.code == 'CameraAccessDenied' ||
                e.code == 'CameraAccessDeniedWithoutPrompt'
            ? 'Izin kamera diperlukan agar preview kamera aktif.'
            : (e.description ?? 'Gagal memuat kamera (${e.code}).');
      });
    }
  }

  Future<void> _toggleFlash() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      final next = !_flashOn;
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _flashOn = next);
    } catch (_) {}
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    setState(() => _isInitializingCamera = true);
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _startCameraController(_cameraIndex);
  }

  Future<void> _captureFromLiveCamera() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      await _pickAndScan(ImageSource.camera);
      return;
    }
    if (_isTakingPicture || _isScanning) return;

    setState(() {
      _isTakingPicture = true;
      _errorMessage = null;
    });

    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      if (_flashOn) {
        try {
          await controller.setFlashMode(FlashMode.off);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _flashOn = false;
        _isTakingPicture = false;
        _imageBytes = bytes;
        _scanResult = null;
      });
      await _runAiScan(bytes);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isTakingPicture = false;
        _errorMessage = 'Gagal mengambil foto struk: $e';
      });
    }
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
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _scanResult = null;
        _errorMessage = null;
      });
      await _runAiScan(bytes);
    } catch (e) {
      if (!mounted) return;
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

      final expenseCats = repo.categories
          .where((c) => c.type == TransactionType.expense)
          .toList();
      final matchedCat = expenseCats
              .where((c) => c.name
                  .toLowerCase()
                  .contains(res.suggestedCategory.toLowerCase()))
              .firstOrNull ??
          expenseCats.firstOrNull;

      if (!mounted) return;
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
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _saveScannedTransaction() async {
    final repo = context.read<KasKuRepository>();
    final expenseCats = repo.categories
        .where((c) => c.type == TransactionType.expense)
        .toList();
    final cat =
        expenseCats.where((c) => c.id == _selectedCategoryId).firstOrNull ??
            expenseCats.firstOrNull;
    final acc =
        repo.accounts.where((a) => a.id == _selectedAccountId).firstOrNull ??
            repo.accounts.firstOrNull;

    final amount = parseAmountInput(
      _amountController.text,
      currencyCode: CurrencyConfig.instance.currentCurrency,
    );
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

  void _resetToLiveCamera() {
    setState(() {
      _scanResult = null;
      _imageBytes = null;
      _errorMessage = null;
    });
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      _initCamera();
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<KasKuRepository>();
    final expenseCats = repo.categories
        .where((c) => c.type == TransactionType.expense)
        .toList();
    final topPad = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.monzoBackground,
        body: Stack(
          children: [
            // Signature Copilot Atmospheric Blue Fade Header
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topPad + 190,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: AppColors.copilotAtmosphericHeader,
                ),
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  // Clean Top Bar (Single left back button + centered title + Vision badge)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                    child: Row(
                      children: [
                        PressableScale(
                          onTap: widget.onNavigateBack,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withOpacity(0.28),
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                              size: 19,
                            ),
                          ),
                        ),
                        const Expanded(
                          child: Center(
                            child: Text(
                              'Scan Struk',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.28),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_awesome_rounded,
                                  color: Colors.white, size: 13),
                              SizedBox(width: 4),
                              Text(
                                'Vision',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: _scanResult != null
                        ? _buildResultView(repo, expenseCats)
                        : _buildCaptureView(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCaptureView() {
    final camReady =
        _cameraController != null && _cameraController!.value.isInitialized;

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
            child: Container(
              width: double.infinity,
              decoration: ShapeDecoration(
                color: AppColors.monzoSurface,
                shape: AppColors.squircle(28),
                shadows: AppColors.copilotCardShadow,
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: CustomPaint(
                        foregroundPainter: _CopilotLightBracketPainter(
                          onLiveCamera: camReady && _imageBytes == null,
                        ),
                        child: Container(
                          width: double.infinity,
                          color: const Color(0xFFF3F7FE),
                          child: _imageBytes != null
                              ? _buildCapturedPreview()
                              : camReady
                                  ? _buildLiveCameraPreview()
                                  : _buildCameraFallbackState(),
                        ),
                      ),
                    ),
                  ),

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 11),
                      decoration: ShapeDecoration(
                        color: AppColors.expenseRedContainer,
                        shape: AppColors.squircle(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.monzoExpenseRed,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: AppColors.monzoExpenseRed,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),

        // Copilot Light Bottom Action Card
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: ShapeDecoration(
              color: AppColors.monzoSurface,
              shape: AppColors.squircle(24),
              shadows: AppColors.copilotCardShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: CopilotSoftButton(
                        label: 'GALERI',
                        icon: Icons.photo_library_rounded,
                        isPrimary: true,
                        onTap: (_isScanning || _isTakingPicture)
                            ? null
                            : () => _pickAndScan(ImageSource.gallery),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: CopilotSoftButton(
                        label: _isTakingPicture
                            ? 'MEMOTRET...'
                            : (_imageBytes != null
                                ? 'FOTO BARU'
                                : 'AMBIL FOTO STRUK'),
                        icon: Icons.camera_alt_rounded,
                        isSolid: true,
                        onTap: (_isScanning || _isTakingPicture)
                            ? null
                            : (_imageBytes != null
                                ? _resetToLiveCamera
                                : _captureFromLiveCamera),
                      ),
                    ),
                  ],
                ),
                if (_imageBytes != null && !_isScanning) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: CopilotSoftButton(
                      label: 'PINDAI ULANG GAMBAR INI',
                      icon: Icons.refresh_rounded,
                      isPrimary: false,
                      onTap: () => _runAiScan(_imageBytes!),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLiveCameraPreview() {
    final controller = _cameraController!;
    final previewSize = controller.value.previewSize;

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            final box = context.findRenderObject() as RenderBox?;
            if (box == null) return;
            final local = box.globalToLocal(details.globalPosition);
            final dx = (local.dx / constraints.maxWidth).clamp(0.0, 1.0);
            final dy = (local.dy / constraints.maxHeight).clamp(0.0, 1.0);
            try {
              controller.setFocusPoint(Offset(dx, dy));
              controller.setExposurePoint(Offset(dx, dy));
            } catch (_) {}
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (previewSize != null)
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: previewSize.height,
                    height: previewSize.width,
                    child: CameraPreview(controller),
                  ),
                )
              else
                CameraPreview(controller),

              // Subtle frosted top-left live pill & top-right flash/flip controls
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.84),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: AppColors.monzoIncomeGreen,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Arahkan ke Struk',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.monzoTextPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    _FrostedCameraControl(
                      icon: _flashOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      active: _flashOn,
                      onTap: _toggleFlash,
                    ),
                    if (_cameras.length > 1) ...[
                      const SizedBox(width: 8),
                      _FrostedCameraControl(
                        icon: Icons.cameraswitch_rounded,
                        onTap: _switchCamera,
                      ),
                    ],
                  ],
                ),
              ),

              // Bottom gentle helper pill inside viewfinder
              Positioned(
                bottom: 14,
                left: 24,
                right: 24,
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.82),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: const Text(
                          'Ketuk layar untuk fokus • Tekan Ambil Foto',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.monzoTextPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCapturedPreview() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(
              _imageBytes!,
              fit: BoxFit.contain,
            ),
          ),
        ),
        if (_isScanning)
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                color: Colors.white.withOpacity(0.86),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: ShapeDecoration(
                        color: AppColors.copilotBlueSoft,
                        shape: AppColors.squircle(18),
                      ),
                      padding: const EdgeInsets.all(15),
                      child: const CircularProgressIndicator(
                        color: AppColors.copilotBlue,
                        strokeWidth: 2.8,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'KasKu AI membaca struk...',
                      style: TextStyle(
                        color: AppColors.monzoTextPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Mengekstrak merchant, item & total belanja',
                      style: TextStyle(
                        color: AppColors.monzoTextSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCameraFallbackState() {
    if (_isInitializingCamera) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: ShapeDecoration(
              color: AppColors.monzoSurface,
              shape: AppColors.squircle(18),
              shadows: AppColors.copilotCardShadow,
            ),
            padding: const EdgeInsets.all(16),
            child: const CircularProgressIndicator(
              color: AppColors.copilotBlue,
              strokeWidth: 2.6,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Menyalakan Kamera...',
            style: TextStyle(
              color: AppColors.monzoTextPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Menyiapkan live viewfinder AI Vision',
            style: TextStyle(
              color: AppColors.monzoTextSecondary,
              fontSize: 12.5,
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: ShapeDecoration(
              color: AppColors.monzoSurface,
              shape: AppColors.squircle(22),
              shadows: AppColors.copilotCardShadow,
            ),
            child: const Icon(
              Icons.videocam_off_rounded,
              size: 30,
              color: AppColors.copilotBlue,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Kamera Belum Aktif',
            style: TextStyle(
              color: AppColors.monzoTextPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _cameraError ??
                'Izinkan akses kamera atau pilih foto struk langsung dari galeri.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.monzoTextSecondary,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          CopilotSoftButton(
            label: 'AKTIFKAN KAMERA',
            icon: Icons.camera_rounded,
            isPrimary: true,
            onTap: _initCamera,
          ),
        ],
      ),
    );
  }

  Widget _buildResultView(
      KasKuRepository repo, List<CategoryModel> expenseCats) {
    final symbol = CurrencyConfig.instance.getSymbol();

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hero Amount & Merchant Card (Copilot Light Style)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                  decoration: ShapeDecoration(
                    color: AppColors.monzoSurface,
                    shape: AppColors.squircle(26),
                    shadows: AppColors.copilotCardShadow,
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.monzoIncomeContainer,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_rounded,
                                color: AppColors.monzoIncomeGreen, size: 14),
                            SizedBox(width: 5),
                            Text(
                              'STRUK BERHASIL DIEKSTRAK',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                                color: AppColors.monzoIncomeGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'TOTAL BELANJA',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                          color: AppColors.monzoTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            symbol,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: AppColors.monzoTextSecondary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          IntrinsicWidth(
                            child: TextField(
                              controller: _amountController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              textAlign: TextAlign.center,
                              style: AppTheme.monoAmount(
                                fontSize: 34,
                                fontWeight: FontWeight.w600,
                                color: AppColors.monzoTextPrimary,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                                hintText: '0',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(height: 1, color: AppColors.monzoBorder),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (_imageBytes != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(
                                _imageBytes!,
                                width: 38,
                                height: 38,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ] else ...[
                            Container(
                              width: 38,
                              height: 38,
                              decoration: ShapeDecoration(
                                color: AppColors.copilotBlueSoft,
                                shape: AppColors.squircle(12),
                              ),
                              child: const Icon(
                                Icons.storefront_rounded,
                                size: 19,
                                color: AppColors.copilotBlue,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: TextField(
                              controller: _storeController,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.monzoTextPrimary,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                                hintText: 'Nama Toko / Merchant',
                                hintStyle: TextStyle(
                                  color: AppColors.monzoTextSecondary,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.edit_rounded,
                            size: 16,
                            color: AppColors.monzoTextSecondary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),
                const CopilotSectionHeader(title: 'Kategori'),
                const SizedBox(height: 8),
                AppleCard(
                  cornerRadius: 22,
                  padding: const EdgeInsets.all(14),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: expenseCats.map((cat) {
                      final sel = cat.id == _selectedCategoryId;
                      return PressableScale(
                        onTap: () =>
                            setState(() => _selectedCategoryId = cat.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          curve: EmilCurves.easeOut,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: ShapeDecoration(
                            color: sel
                                ? AppColors.copilotBlueSoft
                                : AppColors.monzoElevated,
                            shape: ContinuousRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                              side: BorderSide(
                                color: sel
                                    ? AppColors.copilotBlueBorder
                                    : Colors.transparent,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                mapIconName(cat.iconName),
                                size: 14,
                                color: sel
                                    ? AppColors.copilotBlue
                                    : AppColors.monzoTextSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                cat.name,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight:
                                      sel ? FontWeight.w600 : FontWeight.w500,
                                  color: sel
                                      ? AppColors.copilotBlue
                                      : AppColors.monzoTextPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 18),
                const CopilotSectionHeader(title: 'Sumber Dompet'),
                const SizedBox(height: 8),
                SizedBox(
                  height: 54,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: repo.accounts.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final acc = repo.accounts[idx];
                      final sel = acc.id == _selectedAccountId;
                      return PressableScale(
                        onTap: () =>
                            setState(() => _selectedAccountId = acc.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          curve: EmilCurves.easeOut,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: ShapeDecoration(
                            color: sel
                                ? AppColors.copilotBlueSoft
                                : AppColors.monzoSurface,
                            shape: ContinuousRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                              side: BorderSide(
                                color: sel
                                    ? AppColors.copilotBlue
                                    : AppColors.monzoBorder,
                                width: sel ? 1.3 : 1.0,
                              ),
                            ),
                            shadows: sel
                                ? null
                                : const [
                                    BoxShadow(
                                      color: Color(0x0A143352),
                                      blurRadius: 8,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                mapIconName(acc.iconName),
                                size: 16,
                                color: sel
                                    ? AppColors.copilotBlue
                                    : AppColors.monzoTextSecondary,
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    acc.name,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: sel
                                          ? AppColors.copilotBlue
                                          : AppColors.monzoTextPrimary,
                                    ),
                                  ),
                                  Text(
                                    formatRupiah(acc.balance),
                                    style: AppTheme.monoAmount(
                                      fontSize: 11,
                                      color: AppColors.monzoTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                if (_scanResult!.items.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  CopilotSectionHeader(
                    title: 'Rincian Item (${_scanResult!.items.length})',
                  ),
                  const SizedBox(height: 8),
                  AppleCard(
                    cornerRadius: 22,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Column(
                      children: [
                        for (int i = 0; i < _scanResult!.items.length; i++) ...[
                          if (i > 0)
                            const Divider(
                                height: 16, color: AppColors.monzoBorder),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.monzoElevated,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${_scanResult!.items[i].quantity}x',
                                  style: AppTheme.monoAmount(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.copilotBlue,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _scanResult!.items[i].name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.monzoTextPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                formatRupiah(_scanResult!.items[i].price),
                                style: AppTheme.monoAmount(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.monzoTextPrimary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // Bottom Save Bar
        Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          decoration: const BoxDecoration(
            color: AppColors.monzoSurface,
            border: Border(
              top: BorderSide(color: AppColors.monzoBorder),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: CopilotSoftButton(
                  label: 'ULANG',
                  isPrimary: false,
                  onTap: _resetToLiveCamera,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: CopilotSoftButton(
                  label: 'SIMPAN TRANSAKSI',
                  icon: Icons.check_rounded,
                  isSolid: true,
                  onTap: _saveScannedTransaction,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FrostedCameraControl extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _FrostedCameraControl({
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: active
                  ? AppColors.copilotBlue
                  : Colors.white.withOpacity(0.84),
              shape: BoxShape.circle,
              border: Border.all(
                color: active
                    ? AppColors.copilotBlue
                    : Colors.white.withOpacity(0.9),
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: active ? Colors.white : AppColors.monzoTextPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CopilotLightBracketPainter extends CustomPainter {
  final bool onLiveCamera;

  const _CopilotLightBracketPainter({this.onLiveCamera = false});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = onLiveCamera
          ? Colors.white.withOpacity(0.9)
          : AppColors.copilotBlue.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    const len = 24.0;
    const pad = 16.0;

    // Top-left
    canvas.drawLine(const Offset(pad, pad + len), const Offset(pad, pad), p);
    canvas.drawLine(const Offset(pad, pad), const Offset(pad + len, pad), p);

    // Top-right
    canvas.drawLine(
        Offset(size.width - pad - len, pad), Offset(size.width - pad, pad), p);
    canvas.drawLine(
        Offset(size.width - pad, pad), Offset(size.width - pad, pad + len), p);

    // Bottom-left
    canvas.drawLine(Offset(pad, size.height - pad - len),
        Offset(pad, size.height - pad), p);
    canvas.drawLine(Offset(pad, size.height - pad),
        Offset(pad + len, size.height - pad), p);

    // Bottom-right
    canvas.drawLine(Offset(size.width - pad - len, size.height - pad),
        Offset(size.width - pad, size.height - pad), p);
    canvas.drawLine(Offset(size.width - pad, size.height - pad),
        Offset(size.width - pad, size.height - pad - len), p);
  }

  @override
  bool shouldRepaint(covariant _CopilotLightBracketPainter oldDelegate) =>
      oldDelegate.onLiveCamera != onLiveCamera;
}

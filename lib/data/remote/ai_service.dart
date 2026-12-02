import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../../domain/models/transaction_models.dart';

class GeminiModelInfo {
  final String id;
  final String displayName;
  const GeminiModelInfo(this.id, this.displayName);
}

class AiService {
  String? lastWorkingGeminiModel;

  Future<String> testConnection({
    required AiProvider provider,
    required String geminiApiKey,
    required String geminiModel,
    required String lmStudioUrl,
    required String lmStudioModel,
  }) async {
    const prompt = 'Balas satu kata: ONLINE';
    final response = switch (provider) {
      AiProvider.gemini => await _callGeminiText(prompt, geminiApiKey, geminiModel),
      AiProvider.lmStudio => await _callLmStudioText(prompt, lmStudioUrl, lmStudioModel),
    };
    final activeTag = (provider == AiProvider.gemini && lastWorkingGeminiModel != null)
        ? ' ($lastWorkingGeminiModel)'
        : '';
    return 'Koneksi berhasil$activeTag! Respon: ${response.trim()}';
  }

  Future<String> askFinancialAssistant({
    required String question,
    required String financialContext,
    required AiProvider provider,
    required String geminiApiKey,
    required String geminiModel,
    required String lmStudioUrl,
    required String lmStudioModel,
  }) async {
    final prompt = '''
Kamu adalah asisten keuangan pribadi KasKu yang cerdas, bijak, ramah, dan profesional.

$financialContext

Pertanyaan atau Permintaan Pengguna:
$question

Panduan Menjawab:
1. Jika pengguna menanyakan tentang saldo, dompet (wallet), rekening bank, e-wallet, atau uang tunai, sebutkan secara jelas rincian nama dompet, saldonya, serta total saldo keseluruhan berdasarkan data di atas.
2. Jika pengguna bertanya tentang pengeluaran, pemasukan, atau tips hemat/anggaran, berikan analisis yang relevan, praktis, dan akurat.
3. Jawab secara ramah, ringkas, dan jelas dalam 2-4 kalimat berbahasa Indonesia.
4. KEAHLIAN AKSI MANDIRI (AUTONOMOUS ACTION SKILLS):
   KasKu AI memiliki kemampuan mengeksekusi aksi database secara mandiri jika pengguna meminta tindakan langsung:
   a) Mencatat Pengeluaran Baru atau Pemasukan Baru (contoh: "Catat pengeluaran 50rb makan siang dari BCA", "Tambah pemasukan 5jt dari gaji", "Catat pengeluaran kopi 25rb").
   b) Mengurangi Pengeluaran atau Penyesuaian (contoh: "Kurangi pengeluaran makan siang 10rb", "Kurangi pengeluaran terakhir 5rb").
   c) Menghapus/Membatalkan Transaksi (contoh: "Hapus transaksi makan siang terakhir", "Batalkan transaksi kopi").
   d) Membuat Akun Dompet/Rekening Baru (contoh: "Buatkan dompet baru Bank Jago saldo 500rb", "Tambah dompet ShopeePay saldo 100rb", "Buat dompet Tunai saldo 200rb").

   JIKA DAN HANYA JIKA pengguna secara spesifik meminta salah satu aksi di atas:
   - Berikan jawaban konfirmasi yang ramah dan solutif pada teks responmu.
   - Di bagian PALING BAWAH responmu, sertakan blok kode JSON aksi di antara penanda persis <<<ACTION_JSON>>> dan <<<END_ACTION>>>.

   Format JSON Aksi:
   - Untuk Catat Transaksi:
     <<<ACTION_JSON>>>
     {
       "action": "CREATE_TRANSACTION",
       "type": "EXPENSE" atau "INCOME",
       "title": "Makan Siang",
       "amount": 50000.0,
       "currency": "IDR",
       "categoryName": "Makanan & Minuman",
       "accountName": "BCA"
     }
     <<<END_ACTION>>>

   - Untuk Kurangi Nominal Pengeluaran:
     <<<ACTION_JSON>>>
     {
       "action": "REDUCE_TRANSACTION",
       "searchTitle": "Makan Siang",
       "reduceAmount": 10000.0,
       "currency": "IDR"
     }
     <<<END_ACTION>>>

   - Untuk Hapus Transaksi:
     <<<ACTION_JSON>>>
     {
       "action": "DELETE_TRANSACTION",
       "searchTitle": "Makan Siang"
     }
     <<<END_ACTION>>>

   - Untuk Buat Dompet/Rekening Baru:
     <<<ACTION_JSON>>>
     {
       "action": "CREATE_ACCOUNT",
       "name": "Bank Jago",
       "type": "BANK",
       "initialBalance": 500000.0,
       "currency": "IDR"
     }
     <<<END_ACTION>>>
     (Nilai 'type' untuk dompet harus salah satu dari: "BANK", "E_WALLET", "CASH")
''';

    final response = switch (provider) {
      AiProvider.gemini => await _callGeminiText(prompt, geminiApiKey, geminiModel),
      AiProvider.lmStudio => await _callLmStudioText(prompt, lmStudioUrl, lmStudioModel),
    };
    return response.trim();
  }

  Future<ReceiptScanResult> scanReceipt({
    required Uint8List imageBytes,
    String mimeType = 'image/jpeg',
    String activeCurrency = 'IDR',
    String exchangeRatesContext = '',
    required AiProvider provider,
    required String geminiApiKey,
    required String geminiModel,
    required String lmStudioUrl,
    required String lmStudioModel,
  }) async {
    final base64Image = base64Encode(imageBytes);
    final ratesLine = exchangeRatesContext.isNotEmpty
        ? '- Tabel Kurs Acuan Valas: $exchangeRatesContext'
        : '';
    final prompt = '''
Kamu adalah asisten keuangan KasKu untuk memindai struk belanja (receipt scanner).
Analisis gambar struk belanja berikut dengan teliti.

PENGATURAN MATA UANG APLIKASI:
- Mata uang aktif aplikasi: $activeCurrency
$ratesLine

PEDOMAN MATA UANG STRUK & KONVERSI:
1. Kenali mata uang asal dari struk yang difoto (misal: Rupiah Rp, USD \$, SGD S\$, EUR €, MYR RM, JPY ¥, GBP £).
2. Field "totalAmount" pada output JSON HARUS dinyatakan dalam mata uang aktif aplikasi ($activeCurrency).
3. Catat rincian mata uang asli struk dan hasil konversi pada field "notes".

Kembalikan HANYA JSON murni (tanpa penjelasan tambahan, tanpa markdown formatting) dengan format persis seperti ini:
{
  "storeName": "Nama Toko atau Merchant",
  "dateString": "YYYY-MM-DD atau null jika tidak jelas",
  "totalAmount": 55000.0,
  "suggestedCategory": "Makanan & Minuman",
  "items": [
    {"name": "Nama Produk", "quantity": 1, "price": 25000.0}
  ],
  "notes": "Catatan singkat"
}
Kategori yang disarankan harus salah satu dari:
["Makanan & Minuman", "Belanja & Supermarket", "Transportasi", "Tagihan & Utilitas", "Hiburan & Rekreasi", "Kesehatan", "Pendidikan & Buku"]
''';

    final rawResponse = switch (provider) {
      AiProvider.gemini => await _callGeminiVision(prompt, base64Image, mimeType, geminiApiKey, geminiModel),
      AiProvider.lmStudio => await _callLmStudioVision(prompt, base64Image, mimeType, lmStudioUrl, lmStudioModel),
    };

    return _parseReceiptJson(_cleanJsonResponse(rawResponse));
  }

  Future<ReceiptScanResult> parseNaturalLanguageEntry({
    required String text,
    String activeCurrency = 'IDR',
    String exchangeRatesContext = '',
    required AiProvider provider,
    required String geminiApiKey,
    required String geminiModel,
    required String lmStudioUrl,
    required String lmStudioModel,
  }) async {
    final ratesLine = exchangeRatesContext.isNotEmpty
        ? '- Tabel Kurs Acuan Valas: $exchangeRatesContext'
        : '';
    final prompt = '''
Ekstrak transaksi keuangan dari kalimat berikut: "$text"

PENGATURAN MATA UANG APLIKASI:
- Mata uang aktif aplikasi: $activeCurrency
$ratesLine

ATURAN KONVERSI MATA UANG & NOMINAL:
1. Periksa apakah dalam kalimat pengguna disebutkan mata uang tertentu.
2. Jika mata uang dalam kalimat pengguna BERBEDA dengan mata uang aktif ($activeCurrency), konversikan ke $activeCurrency.
3. Jika pengguna di Indonesia menyebut singkatan seperti "50rb" atau "5jt" tanpa nama mata uang, anggap itu adalah Rupiah (IDR).

Kembalikan HANYA JSON murni tanpa markdown dengan format:
{
  "storeName": "Keterangan/Tempat/Nama Transaksi",
  "dateString": null,
  "totalAmount": 25000.0,
  "suggestedCategory": "Makanan & Minuman",
  "items": [],
  "notes": "Catatan transaksi"
}
Kategori yang disarankan harus salah satu dari:
["Makanan & Minuman", "Belanja & Supermarket", "Transportasi", "Tagihan & Utilitas", "Hiburan & Rekreasi", "Kesehatan", "Pendidikan & Buku", "Gaji & Pendapatan", "Investasi & Dividen", "Freelance & Usaha"]
''';

    final rawResponse = switch (provider) {
      AiProvider.gemini => await _callGeminiText(prompt, geminiApiKey, geminiModel),
      AiProvider.lmStudio => await _callLmStudioText(prompt, lmStudioUrl, lmStudioModel),
    };

    return _parseReceiptJson(_cleanJsonResponse(rawResponse));
  }

  Future<List<GeminiModelInfo>> fetchAvailableGeminiModels(String apiKey) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) {
      throw ArgumentError('API Key Gemini tidak boleh kosong.');
    }
    final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models?key=$cleanKey');
    final response = await http.get(uri).timeout(const Duration(seconds: 30));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Gagal menghubungi Google Gemini (${response.statusCode}): ${response.body}');
    }

    final rootJson = jsonDecode(response.body) as Map<String, dynamic>;
    final modelsArray = rootJson['models'] as List<dynamic>? ?? [];
    final resultList = <GeminiModelInfo>[];

    for (final item in modelsArray) {
      final obj = item as Map<String, dynamic>;
      final supported = (obj['supportedGenerationMethods'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList();
      if (supported.contains('generateContent')) {
        final rawName = obj['name'] as String?;
        if (rawName == null) continue;
        final modelId = rawName.replaceFirst('models/', '');
        final lower = modelId.toLowerCase();
        // Exclude non-chat models (embedding, image-only, tts, audio, vision-only legacy)
        if (lower.contains('embedding') ||
            lower.contains('aqa') ||
            lower.contains('imagen') ||
            lower.contains('tts') ||
            lower.contains('robotics') ||
            lower.contains('veo')) {
          continue;
        }
        final displayName = (obj['displayName'] as String?) ?? modelId;
        resultList.add(GeminiModelInfo(modelId, displayName));
      }
    }

    if (resultList.isEmpty) {
      throw Exception('Tidak ada model generateContent yang ditemukan untuk API Key ini.');
    }

    resultList.sort((a, b) {
      int score(String id) {
        final l = id.toLowerCase();
        if (l == 'gemini-flash-latest') return 10;
        if (l.contains('flash') && !l.contains('thinking') && !l.contains('exp')) {
          if (l.contains('4')) return 9;
          if (l.contains('3.8') || l.contains('3.7') || l.contains('3.6')) return 8;
          if (l.contains('3.5') || l.contains('3-')) return 7;
          if (l.contains('2.5')) return 6;
          return 5;
        }
        if (l.contains('4-argon') || l.contains('4-carbon')) return 4;
        if (l.contains('flash')) return 3;
        if (l.contains('pro')) return 2;
        return 1;
      }
      final cmp = score(b.id).compareTo(score(a.id));
      return cmp != 0 ? cmp : a.id.compareTo(b.id);
    });

    return resultList;
  }

  List<String>? _cachedLiveModels;
  String? _cachedKeyHash;

  Future<List<String>> _resolveCandidateModels(
      String primaryModel, String cleanKey) async {
    final clean = primaryModel.trim();
    final list = <String>[if (clean.isNotEmpty) clean];

    // Add stable aliases first
    for (final alias in const ['gemini-flash-latest', 'gemini-2.5-flash']) {
      if (!list.contains(alias)) list.add(alias);
    }

    // Dynamically discover active models for this API key (cached per key)
    final keySig = cleanKey.length > 8 ? cleanKey.substring(cleanKey.length - 8) : cleanKey;
    if (_cachedLiveModels == null || _cachedKeyHash != keySig) {
      try {
        final live = await fetchAvailableGeminiModels(cleanKey);
        _cachedLiveModels = live.map((m) => m.id).take(6).toList();
        _cachedKeyHash = keySig;
      } catch (_) {
        // Ignore discovery failure; proceed with primary & aliases
      }
    }

    if (_cachedLiveModels != null) {
      for (final m in _cachedLiveModels!) {
        if (!list.contains(m)) list.add(m);
      }
    }

    return list.take(6).toList();
  }

  Future<String> _postGeminiWithFallback({
    required String apiKey,
    required String model,
    required Map<String, dynamic> payload,
    required Duration timeout,
  }) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) {
      throw Exception('API Key Gemini belum diatur di Pengaturan.');
    }

    final candidates = await _resolveCandidateModels(model, cleanKey);
    final body = jsonEncode(payload);
    int? lastStatus;
    String lastBody = '';
    bool saw503 = false;

    for (final candidate in candidates) {
      final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$candidate:generateContent?key=$cleanKey');

      // Up to 2 quick attempts on transient 503/500 before falling back to next active model
      for (int attempt = 0; attempt < 2; attempt++) {
        final response = await http
            .post(
              uri,
              headers: {'Content-Type': 'application/json; charset=utf-8'},
              body: body,
            )
            .timeout(timeout);

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(response.body) as Map<String, dynamic>;
          final cands = decoded['candidates'] as List<dynamic>?;
          final text =
              cands?.firstOrNull?['content']?['parts']?[0]?['text'] as String?;
          if (text != null && text.isNotEmpty) {
            lastWorkingGeminiModel = candidate;
            return text;
          }
          throw Exception('Respon Gemini kosong.');
        }

        lastStatus = response.statusCode;
        lastBody = response.body;
        if (response.statusCode == 503) saw503 = true;

        // Invalid key / permission error: stop immediately
        if (response.statusCode == 400 ||
            response.statusCode == 401 ||
            response.statusCode == 403) {
          throw Exception(
              'API Key Gemini tidak valid atau ditolak (${response.statusCode}). Periksa API Key di Pengaturan.');
        }

        // Transient server overload (503/500): brief backoff then retry once
        if ((response.statusCode == 503 || response.statusCode == 500) &&
            attempt == 0) {
          await Future.delayed(const Duration(milliseconds: 600));
          continue;
        }

        // 503/500/429/404 -> immediately try next live active model
        if (response.statusCode == 503 ||
            response.statusCode == 500 ||
            response.statusCode == 429 ||
            response.statusCode == 404) {
          break;
        }

        throw Exception('Gemini API Error (${response.statusCode}): $lastBody');
      }
    }

    if (saw503) {
      throw Exception(
          'Server Google Gemini sedang padat (503) di model aktif saat ini. Ketuk "Muat Model" lalu coba pilih model lain atau tunggu sebentar.');
    }
    if (lastStatus == 429) {
      throw Exception(
          'Kuota/rate limit API Key Gemini sedang penuh (429). Tunggu 1 menit atau ganti model di Pengaturan.');
    }
    if (lastStatus == 404) {
      throw Exception(
          'Model "$model" sudah tidak tersedia (404). Ketuk "Muat Model" di Pengaturan lalu pilih model aktif dari daftar.');
    }
    throw Exception('Gemini API Error ($lastStatus): $lastBody');
  }

  Future<String> _callGeminiText(
      String prompt, String apiKey, String model) async {
    return _postGeminiWithFallback(
      apiKey: apiKey,
      model: model,
      timeout: const Duration(seconds: 60),
      payload: {
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': prompt}
            ]
          }
        ]
      },
    );
  }

  Future<String> _callGeminiVision(
    String prompt,
    String base64Image,
    String mimeType,
    String apiKey,
    String model,
  ) async {
    return _postGeminiWithFallback(
      apiKey: apiKey,
      model: model,
      timeout: const Duration(seconds: 90),
      payload: {
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': prompt},
              {
                'inlineData': {
                  'mimeType': mimeType,
                  'data': base64Image,
                }
              }
            ]
          }
        ]
      },
    );
  }

  Future<String> _callLmStudioText(String prompt, String baseUrl, String model) async {
    final cleaned = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleaned/chat/completions');
    final body = jsonEncode({
      'model': model.trim(),
      'temperature': 0.2,
      'messages': [
        {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': prompt}
          ]
        }
      ]
    });

    final response = await http
        .post(uri, headers: {'Content-Type': 'application/json; charset=utf-8'}, body: body)
        .timeout(const Duration(seconds: 120));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('LM Studio Error (${response.statusCode}): ${response.body}');
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final text = decoded['choices']?[0]?['message']?['content'] as String?;
    if (text == null) throw Exception('LM Studio response empty');
    return text;
  }

  Future<String> _callLmStudioVision(
    String prompt,
    String base64Image,
    String mimeType,
    String baseUrl,
    String model,
  ) async {
    final cleaned = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleaned/chat/completions');
    final dataUri = 'data:$mimeType;base64,$base64Image';
    final body = jsonEncode({
      'model': model.trim(),
      'temperature': 0.2,
      'messages': [
        {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': prompt},
            {
              'type': 'image_url',
              'image_url': {'url': dataUri}
            }
          ]
        }
      ]
    });

    final response = await http
        .post(uri, headers: {'Content-Type': 'application/json; charset=utf-8'}, body: body)
        .timeout(const Duration(seconds: 120));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('LM Studio Vision Error (${response.statusCode}): ${response.body}');
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final text = decoded['choices']?[0]?['message']?['content'] as String?;
    if (text == null) throw Exception('LM Studio vision response empty');
    return text;
  }

  String _cleanJsonResponse(String raw) {
    var text = raw.trim();
    if (text.startsWith('```json')) {
      text = text.substring(7).trim();
    } else if (text.startsWith('```')) {
      text = text.substring(3).trim();
    }
    if (text.endsWith('```')) {
      text = text.substring(0, text.length - 3).trim();
    }
    final startIdx = text.indexOf('{');
    final endIdx = text.lastIndexOf('}');
    if (startIdx >= 0 && endIdx >= startIdx) {
      return text.substring(startIdx, endIdx + 1);
    }
    return text;
  }

  ReceiptScanResult _parseReceiptJson(String cleanedJson) {
    final obj = jsonDecode(cleanedJson) as Map<String, dynamic>;
    final storeName = (obj['storeName'] as String?) ?? 'Toko / Merchant';
    final dateString = obj['dateString'] as String?;
    final totalAmount = (obj['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final suggestedCategory = (obj['suggestedCategory'] as String?) ?? 'Belanja & Supermarket';
    final notes = (obj['notes'] as String?) ?? '';
    final rawItems = obj['items'] as List<dynamic>? ?? [];
    final items = rawItems
        .map((e) => ReceiptItem.fromJson(e as Map<String, dynamic>))
        .toList();

    return ReceiptScanResult(
      storeName: storeName,
      dateString: dateString,
      totalAmount: totalAmount,
      suggestedCategory: suggestedCategory,
      items: items,
      notes: notes,
    );
  }
}

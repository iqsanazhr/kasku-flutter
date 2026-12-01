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
    return 'Koneksi berhasil! Respon: ${response.trim()}';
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
        final displayName = (obj['displayName'] as String?) ?? modelId;
        resultList.add(GeminiModelInfo(modelId, displayName));
      }
    }

    if (resultList.isEmpty) {
      throw Exception('Tidak ada model generateContent yang ditemukan untuk API Key ini.');
    }

    resultList.sort((a, b) {
      int score(String id) {
        if (id.contains('3.8')) return 6;
        if (id.contains('3.6')) return 5;
        if (id.contains('3.5')) return 4;
        if (id.contains('2.5-flash')) return 3;
        if (id.contains('flash')) return 2;
        return 1;
      }
      final cmp = score(b.id).compareTo(score(a.id));
      return cmp != 0 ? cmp : a.id.compareTo(b.id);
    });

    return resultList;
  }

  Future<String> _callGeminiText(String prompt, String apiKey, String model) async {
    if (apiKey.trim().isEmpty) {
      throw Exception('API Key Gemini belum diatur di Pengaturan.');
    }
    final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/${model.trim()}:generateContent?key=${apiKey.trim()}');
    final body = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ]
        }
      ]
    });

    final response = await http
        .post(uri, headers: {'Content-Type': 'application/json; charset=utf-8'}, body: body)
        .timeout(const Duration(seconds: 90));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Gemini API Error (${response.statusCode}): ${response.body}');
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    final text = candidates?.firstOrNull?['content']?['parts']?[0]?['text'] as String?;
    if (text == null) throw Exception('Gemini response empty');
    return text;
  }

  Future<String> _callGeminiVision(
    String prompt,
    String base64Image,
    String mimeType,
    String apiKey,
    String model,
  ) async {
    if (apiKey.trim().isEmpty) {
      throw Exception('API Key Gemini belum diatur di Pengaturan.');
    }
    final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/${model.trim()}:generateContent?key=${apiKey.trim()}');
    final body = jsonEncode({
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
    });

    final response = await http
        .post(uri, headers: {'Content-Type': 'application/json; charset=utf-8'}, body: body)
        .timeout(const Duration(seconds: 120));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Gemini API Error (${response.statusCode}): ${response.body}');
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    final text = candidates?.firstOrNull?['content']?['parts']?[0]?['text'] as String?;
    if (text == null) throw Exception('Gemini vision response empty');
    return text;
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

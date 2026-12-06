import 'dart:convert';
import 'package:uuid/uuid.dart';

enum TransactionType {
  expense,
  income,
  transfer;

  static TransactionType fromString(String value) {
    switch (value.toUpperCase()) {
      case 'INCOME':
        return TransactionType.income;
      case 'TRANSFER':
        return TransactionType.transfer;
      default:
        return TransactionType.expense;
    }
  }

  String toDbString() => name.toUpperCase();
}

enum AiProvider {
  gemini,
  lmStudio;

  static AiProvider fromString(String value) {
    if (value.toUpperCase() == 'LM_STUDIO') return AiProvider.lmStudio;
    return AiProvider.gemini;
  }

  String toPrefString() => this == AiProvider.lmStudio ? 'LM_STUDIO' : 'GEMINI';
}

class ReceiptItem {
  final String name;
  final int quantity;
  final double price;

  const ReceiptItem({
    required this.name,
    this.quantity = 1,
    required this.price,
  });

  factory ReceiptItem.fromJson(Map<String, dynamic> json) {
    return ReceiptItem(
      name: (json['name'] as String?) ?? 'Item',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'quantity': quantity,
        'price': price,
      };
}

class TransactionModel {
  final int id;
  final String title;
  final double amount;
  final TransactionType type;
  final int categoryId;
  final String categoryName;
  final String categoryIcon;
  final int categoryColor;
  final int accountId;
  final String accountName;
  final int date; // timestamp in ms
  final String note;
  final String? receiptImagePath;
  final List<ReceiptItem> rawReceiptItems;

  const TransactionModel({
    this.id = 0,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
    required this.accountId,
    required this.accountName,
    required this.date,
    this.note = '',
    this.receiptImagePath,
    this.rawReceiptItems = const [],
  });

  TransactionModel copyWith({
    int? id,
    String? title,
    double? amount,
    TransactionType? type,
    int? categoryId,
    String? categoryName,
    String? categoryIcon,
    int? categoryColor,
    int? accountId,
    String? accountName,
    int? date,
    String? note,
    String? receiptImagePath,
    List<ReceiptItem>? rawReceiptItems,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      categoryIcon: categoryIcon ?? this.categoryIcon,
      categoryColor: categoryColor ?? this.categoryColor,
      accountId: accountId ?? this.accountId,
      accountName: accountName ?? this.accountName,
      date: date ?? this.date,
      note: note ?? this.note,
      receiptImagePath: receiptImagePath ?? this.receiptImagePath,
      rawReceiptItems: rawReceiptItems ?? this.rawReceiptItems,
    );
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    List<ReceiptItem> items = [];
    final rawJson = map['rawReceiptItemsJson'] as String?;
    if (rawJson != null && rawJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson) as List<dynamic>;
        items = decoded
            .map((e) => ReceiptItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    return TransactionModel(
      id: (map['id'] as num?)?.toInt() ?? 0,
      title: (map['title'] as String?) ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      type: TransactionType.fromString((map['type'] as String?) ?? 'EXPENSE'),
      categoryId: (map['categoryId'] as num?)?.toInt() ?? 0,
      categoryName: (map['categoryName'] as String?) ?? '',
      categoryIcon: (map['categoryIcon'] as String?) ?? 'receipt_long',
      categoryColor: (map['categoryColor'] as num?)?.toInt() ?? 0xFF147B96,
      accountId: (map['accountId'] as num?)?.toInt() ?? 0,
      accountName: (map['accountName'] as String?) ?? '',
      date: (map['date'] as num?)?.toInt() ?? 0,
      note: (map['note'] as String?) ?? '',
      receiptImagePath: map['receiptImagePath'] as String?,
      rawReceiptItems: items,
    );
  }

  /// Mapping JSON snake_case untuk tabel `transactions` di Supabase PostgreSQL.
  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    List<ReceiptItem> items = [];
    final raw = json['raw_receipt_items'];
    if (raw is List) {
      items = raw
          .whereType<Map<String, dynamic>>()
          .map(ReceiptItem.fromJson)
          .toList();
    } else if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        items = decoded
            .whereType<Map<String, dynamic>>()
            .map(ReceiptItem.fromJson)
            .toList();
      } catch (_) {}
    }

    return TransactionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?) ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      type: TransactionType.fromString((json['type'] as String?) ?? 'EXPENSE'),
      categoryId: (json['category_id'] as num?)?.toInt() ?? 0,
      categoryName: (json['category_name'] as String?) ?? '',
      categoryIcon: (json['category_icon'] as String?) ?? 'receipt_long',
      categoryColor: (json['category_color'] as num?)?.toInt() ?? 0xFF147B96,
      accountId: (json['account_id'] as num?)?.toInt() ?? 0,
      accountName: (json['account_name'] as String?) ?? '',
      date: (json['date_ms'] as num?)?.toInt() ??
          (json['date'] as num?)?.toInt() ??
          0,
      note: (json['note'] as String?) ?? '',
      receiptImagePath: json['receipt_image_path'] as String?,
      rawReceiptItems: items,
    );
  }

  Map<String, dynamic> toMap({bool includeId = false}) {
    final map = <String, dynamic>{
      'title': title,
      'amount': amount,
      'type': type.toDbString(),
      'categoryId': categoryId,
      'categoryName': categoryName,
      'categoryIcon': categoryIcon,
      'categoryColor': categoryColor,
      'accountId': accountId,
      'accountName': accountName,
      'date': date,
      'note': note,
      'receiptImagePath': receiptImagePath,
      'rawReceiptItemsJson': rawReceiptItems.isNotEmpty
          ? jsonEncode(rawReceiptItems.map((e) => e.toJson()).toList())
          : null,
    };
    if (includeId && id > 0) {
      map['id'] = id;
    }
    return map;
  }

  Map<String, dynamic> toJson({String? userId, bool includeId = false}) {
    final map = <String, dynamic>{
      if (userId != null) 'user_id': userId,
      'title': title,
      'amount': amount,
      'type': type.toDbString(),
      'category_id': categoryId,
      'category_name': categoryName,
      'category_icon': categoryIcon,
      'category_color': categoryColor,
      'account_id': accountId,
      'account_name': accountName,
      'date_ms': date,
      'note': note,
      'receipt_image_path': receiptImagePath,
      'raw_receipt_items': rawReceiptItems.map((e) => e.toJson()).toList(),
    };
    if (includeId && id > 0) {
      map['id'] = id;
    }
    return map;
  }
}

class CategoryModel {
  final int id;
  final String name;
  final String iconName;
  final int colorHex;
  final TransactionType type;

  const CategoryModel({
    this.id = 0,
    required this.name,
    required this.iconName,
    required this.colorHex,
    this.type = TransactionType.expense,
  });

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: (map['name'] as String?) ?? '',
      iconName: (map['iconName'] as String?) ?? 'receipt_long',
      colorHex: (map['colorHex'] as num?)?.toInt() ?? 0xFF147B96,
      type: TransactionType.fromString((map['type'] as String?) ?? 'EXPENSE'),
    );
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      iconName: (json['icon_name'] as String?) ?? 'receipt_long',
      colorHex: (json['color_hex'] as num?)?.toInt() ?? 0xFF147B96,
      type: TransactionType.fromString((json['type'] as String?) ?? 'EXPENSE'),
    );
  }

  Map<String, dynamic> toMap({bool includeId = false}) {
    final map = <String, dynamic>{
      'name': name,
      'iconName': iconName,
      'colorHex': colorHex,
      'type': type.toDbString(),
    };
    if (includeId && id > 0) {
      map['id'] = id;
    }
    return map;
  }

  Map<String, dynamic> toJson({String? userId, bool includeId = false}) {
    final map = <String, dynamic>{
      if (userId != null) 'user_id': userId,
      'name': name,
      'icon_name': iconName,
      'color_hex': colorHex,
      'type': type.toDbString(),
    };
    if (includeId && id > 0) {
      map['id'] = id;
    }
    return map;
  }
}

class AccountModel {
  final int id;
  final String name;
  final String type; // CASH, BANK, E_WALLET
  final double balance;
  final String iconName;

  const AccountModel({
    this.id = 0,
    required this.name,
    required this.type,
    this.balance = 0.0,
    required this.iconName,
  });

  AccountModel copyWith({
    int? id,
    String? name,
    String? type,
    double? balance,
    String? iconName,
  }) {
    return AccountModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      iconName: iconName ?? this.iconName,
    );
  }

  factory AccountModel.fromMap(Map<String, dynamic> map) {
    return AccountModel(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: (map['name'] as String?) ?? '',
      type: (map['type'] as String?) ?? 'CASH',
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      iconName: (map['iconName'] as String?) ?? 'wallet',
    );
  }

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    return AccountModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      type: (json['type'] as String?) ?? 'CASH',
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      iconName: (json['icon_name'] as String?) ?? 'wallet',
    );
  }

  Map<String, dynamic> toMap({bool includeId = false}) {
    final map = <String, dynamic>{
      'name': name,
      'type': type,
      'balance': balance,
      'iconName': iconName,
    };
    if (includeId && id > 0) {
      map['id'] = id;
    }
    return map;
  }

  Map<String, dynamic> toJson({String? userId, bool includeId = false}) {
    final map = <String, dynamic>{
      if (userId != null) 'user_id': userId,
      'name': name,
      'type': type,
      'balance': balance,
      'icon_name': iconName,
    };
    if (includeId && id > 0) {
      map['id'] = id;
    }
    return map;
  }
}

class ReceiptScanResult {
  final String storeName;
  final String? dateString;
  final double totalAmount;
  final String suggestedCategory;
  final List<ReceiptItem> items;
  final String notes;

  const ReceiptScanResult({
    required this.storeName,
    this.dateString,
    required this.totalAmount,
    required this.suggestedCategory,
    this.items = const [],
    this.notes = '',
  });
}

enum ChatSender { user, ai }

class ChatMessage {
  final String id;
  final ChatSender sender;
  final String text;
  final int timestamp;

  ChatMessage({
    String? id,
    required this.sender,
    required this.text,
    int? timestamp,
  })  : id = id ?? const Uuid().v4(),
        timestamp = timestamp ?? DateTime.now().millisecondsSinceEpoch;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String?,
      sender: (json['sender'] as String?) == 'USER'
          ? ChatSender.user
          : ChatSender.ai,
      text: (json['text'] as String?) ?? '',
      timestamp: (json['timestamp'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sender': sender == ChatSender.user ? 'USER' : 'AI',
        'text': text,
        'timestamp': timestamp,
      };
}

class ChatSessionItem {
  final String id;
  final String title;
  final int createdAt;
  final int updatedAt;
  final List<ChatMessage> messages;

  ChatSessionItem({
    String? id,
    this.title = 'Obrolan Baru',
    int? createdAt,
    int? updatedAt,
    this.messages = const [],
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch,
        updatedAt = updatedAt ?? DateTime.now().millisecondsSinceEpoch;

  ChatSessionItem copyWith({
    String? title,
    int? updatedAt,
    List<ChatMessage>? messages,
  }) {
    return ChatSessionItem(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      messages: messages ?? this.messages,
    );
  }

  factory ChatSessionItem.fromJson(Map<String, dynamic> json) {
    final msgs = (json['messages'] as List<dynamic>? ?? [])
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList();
    return ChatSessionItem(
      id: json['id'] as String?,
      title: (json['title'] as String?) ?? 'Obrolan Baru',
      createdAt: (json['createdAt'] as num?)?.toInt(),
      updatedAt: (json['updatedAt'] as num?)?.toInt(),
      messages: msgs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'messages': messages.map((e) => e.toJson()).toList(),
      };
}

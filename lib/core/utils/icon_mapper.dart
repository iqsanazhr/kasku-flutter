import 'package:flutter/material.dart';

IconData mapIconName(String iconName) {
  switch (iconName.toLowerCase()) {
    case 'restaurant':
    case 'fastfood':
      return Icons.restaurant_rounded;
    case 'shopping_cart':
    case 'shopping_bag':
      return Icons.shopping_bag_rounded;
    case 'directions_car':
      return Icons.directions_car_rounded;
    case 'receipt_long':
      return Icons.receipt_long_rounded;
    case 'movie':
      return Icons.movie_rounded;
    case 'medical_services':
      return Icons.medical_services_rounded;
    case 'school':
      return Icons.school_rounded;
    case 'payments':
      return Icons.payments_rounded;
    case 'trending_up':
      return Icons.trending_up_rounded;
    case 'work':
      return Icons.work_rounded;
    case 'account_balance':
      return Icons.account_balance_rounded;
    case 'account_balance_wallet':
      return Icons.account_balance_wallet_rounded;
    case 'wallet':
      return Icons.wallet_rounded;
    case 'money':
      return Icons.attach_money_rounded;
    default:
      return Icons.receipt_rounded;
  }
}

import 'package:flutter/material.dart';

class CategoryHelper {
  CategoryHelper._();

  static IconData getIcon(String categoryName) {
    switch (categoryName.toLowerCase()) {
      case 'food & dining':
        return Icons.restaurant_rounded;
      case 'transport':
        return Icons.directions_car_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'bills & utilities':
        return Icons.receipt_long_rounded;
      case 'health':
        return Icons.favorite_rounded;
      case 'entertainment':
        return Icons.movie_rounded;
      case 'education':
        return Icons.school_rounded;
      case 'travel':
        return Icons.flight_rounded;
      case 'groceries':
        return Icons.local_grocery_store_rounded;
      case 'salary':
        return Icons.account_balance_rounded;
      case 'freelance':
        return Icons.laptop_mac_rounded;
      case 'investment':
        return Icons.trending_up_rounded;
      case 'gift':
        return Icons.card_giftcard_rounded;
      case 'refund':
        return Icons.replay_rounded;
      case 'other income':
        return Icons.attach_money_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  static IconData getPaymentModeIcon(String mode) {
    switch (mode.toLowerCase()) {
      case 'cash':
        return Icons.payments_rounded;
      case 'upi':
        return Icons.phone_android_rounded;
      case 'credit card':
        return Icons.credit_card_rounded;
      case 'debit card':
        return Icons.credit_card_rounded;
      case 'bank transfer':
        return Icons.account_balance_rounded;
      case 'wallet':
        return Icons.account_balance_wallet_rounded;
      default:
        return Icons.payment_rounded;
    }
  }
}

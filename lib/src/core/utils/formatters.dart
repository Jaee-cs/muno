import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Currency formatter - Always IDR (Rupiah)
class CurrencyFormatter {
  static const String currencyCode = 'IDR';
  static const String currencySymbol = 'Rp';

  /// Format number to Rupiah string (e.g., 50000 -> Rp50.000)
  static String format(
    num amount, {
    bool showSymbol = true,
    bool showDecimal = false,
    Locale? locale,
  }) {
    final formatter = NumberFormat.currency(
      locale: locale?.languageCode ?? 'id',
      symbol: showSymbol ? currencySymbol : '',
      decimalDigits: showDecimal ? 2 : 0,
      customPattern: showSymbol ? '#,##0.00' : '#,##0',
    );
    
    String result = formatter.format(amount);
    
    // Ensure Rp prefix for IDR
    if (showSymbol && !result.startsWith('Rp')) {
      result = 'Rp$result';
    }
    
    return result;
  }

  /// Parse Rupiah string back to number (e.g., Rp50.000 -> 50000)
  static double parse(String formatted) {
    final cleaned = formatted.replaceAll(RegExp(r'[^0-9.,\-]'), '');
    final normalized = cleaned.replaceAll(',', '').replaceAll('.', '');
    return double.tryParse(normalized) ?? 0.0;
  }
}

/// Date formatter - follows locale (ID: dd MMM yyyy, EN: dd MMM yyyy)
class DateFormatter {
  static String format(DateTime date, {Locale? locale}) {
    final localeCode = locale?.languageCode ?? 'id';
    final formatter = DateFormat('dd MMM yyyy', localeCode);
    return formatter.format(date);
  }

  static String formatShort(DateTime date, {Locale? locale}) {
    final localeCode = locale?.languageCode ?? 'id';
    final formatter = DateFormat('dd MMM', localeCode);
    return formatter.format(date);
  }

  static String formatTime(DateTime date, {Locale? locale}) {
    final localeCode = locale?.languageCode ?? 'id';
    final formatter = DateFormat('HH:mm', localeCode);
    return formatter.format(date);
  }

  static String formatFull(DateTime date, {Locale? locale}) {
    final localeCode = locale?.languageCode ?? 'id';
    final formatter = DateFormat('EEEE, dd MMMM yyyy', localeCode);
    return formatter.format(date);
  }

  /// Format for CSV export (ISO format: yyyy-MM-dd)
  static String formatForCsv(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  /// Get greeting based on time of day (Indonesian)
  static String getGreeting(String name, {Locale? locale}) {
    final hour = DateTime.now().hour;
    final isIndonesian = (locale?.languageCode ?? 'id') == 'id';
    
    String greeting;
    if (isIndonesian) {
      if (hour < 10) {
        greeting = 'Selamat pagi';
      } else if (hour < 15) {
        greeting = 'Selamat siang';
      } else if (hour < 18) {
        greeting = 'Selamat sore';
      } else {
        greeting = 'Selamat malam';
      }
    } else {
      if (hour < 12) {
        greeting = 'Good morning';
      } else if (hour < 17) {
        greeting = 'Good afternoon';
      } else {
        greeting = 'Good evening';
      }
    }
    
    return '$greeting, $name';
  }
}

/// App constants
class AppConstants {
  // Wallet types
  static const List<String> walletTypes = ['Cash', 'Bank', 'E-Wallet'];
  
  // Transaction types
  static const List<String> transactionTypes = ['income', 'expense', 'transfer'];
  
  // Category types
  static const List<String> categoryTypes = ['income', 'expense'];
  
  // Icon keys (mapped to Material Icons)
  static const Map<String, IconData> iconMap = {
    'cash': Icons.money,
    'bank': Icons.account_balance,
    'wallet': Icons.account_balance_wallet,
    'food': Icons.restaurant,
    'transport': Icons.directions_car,
    'shopping': Icons.shopping_bag,
    'bill': Icons.receipt,
    'fun': Icons.theaters,
    'health': Icons.local_hospital,
    'edu': Icons.school,
    'gift': Icons.card_giftcard,
    'salary': Icons.work,
    'bonus': Icons.star,
    'transfer': Icons.send_rounded,
    'other': Icons.category,
  };
  
  // Default category icons mapping
  static const Map<String, String> defaultCategoryIcons = {
    // Income
    'Gaji': 'salary',
    'Bonus': 'bonus',
    'Hadiah': 'gift',
    'Lainnya (Income)': 'other',
    // Expense
    'Makan & Minum': 'food',
    'Transportasi': 'transport',
    'Belanja': 'shopping',
    'Tagihan': 'bill',
    'Hiburan': 'fun',
    'Kesehatan': 'health',
    'Pendidikan': 'edu',
    'Transfer': 'transfer',
    'Lainnya (Expense)': 'other',
  };

  // Firestore collection names
  static const String usersCollection = 'users';
  static const String walletsCollection = 'wallets';
  static const String categoriesCollection = 'categories';
  static const String transactionsCollection = 'transactions';

  // Pagination
  static const int defaultPageSize = 50;
  
  // Validation
  static const int minNameLength = 2;
  static const int minPasswordLength = 6;

  // Google Sign-In (mobile only). Fill with the OAuth *Web client ID*
  // (`xxxx.apps.googleusercontent.com`) shown in Firebase Console →
  // Authentication → Google → Web SDK configuration, so Android/iOS builds can
  // obtain an idToken. Not needed on web (use the popup flow).
  static const String googleServerClientId = '565421411001-l7na9k2tll6tkvdlvjn22a165jnppkkv.apps.googleusercontent.com';
  
  // Date format for display
  static const String displayDateFormat = 'dd MMM yyyy';
  static const String csvDateFormat = 'yyyy-MM-dd';
}

/// Formats digits as Indonesian Rupiah with dot thousand separators and keeps
/// the caret anchored to the same digit position while typing/deleting.
class RupiahInputFormatter extends TextInputFormatter {
  static final RegExp _nonDigit = RegExp(r'[^0-9]');

  /// Groups a digit string with dots: "1250000" -> "1.250.000".
  static String group(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text;
    final digits = raw.replaceAll(_nonDigit, '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '', selection: TextSelection.collapsed(offset: 0));
    }

    final cursor = newValue.selection.baseOffset.clamp(0, raw.length);
    final digitsBeforeCursor = raw.substring(0, cursor).replaceAll(_nonDigit, '').length;

    final formatted = group(digits);

    var offset = 0;
    var counted = 0;
    while (offset < formatted.length && counted < digitsBeforeCursor) {
      if (formatted[offset] != '.') counted++;
      offset++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
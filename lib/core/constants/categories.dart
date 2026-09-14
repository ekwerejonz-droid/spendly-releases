import 'package:flutter/material.dart';

import '../../models/expense_category.dart';
import '../theme/app_colors.dart';

/// Presentation metadata for [ExpenseCategoryId].
///
/// [ExpenseCategoryId] (in models/) is the single canonical category type used
/// for persistence. This extension attaches the UI concerns — label, icon and
/// colour — so screens never need a second enum.
extension ExpenseCategoryPresentation on ExpenseCategoryId {
  String get label => switch (this) {
        ExpenseCategoryId.food => 'Food',
        ExpenseCategoryId.transport => 'Transport',
        ExpenseCategoryId.shopping => 'Shopping',
        ExpenseCategoryId.bills => 'Bills',
        ExpenseCategoryId.health => 'Health',
        ExpenseCategoryId.entertainment => 'Entertainment',
        ExpenseCategoryId.travel => 'Travel',
        ExpenseCategoryId.education => 'Education',
        ExpenseCategoryId.giving => 'Giving',
        ExpenseCategoryId.debt => 'Debt & Loans',
        ExpenseCategoryId.other => 'Other',
      };

  IconData get icon => switch (this) {
        ExpenseCategoryId.food => Icons.restaurant_rounded,
        ExpenseCategoryId.transport => Icons.directions_car_rounded,
        ExpenseCategoryId.shopping => Icons.shopping_bag_rounded,
        ExpenseCategoryId.bills => Icons.receipt_long_rounded,
        ExpenseCategoryId.health => Icons.favorite_rounded,
        ExpenseCategoryId.entertainment => Icons.movie_rounded,
        ExpenseCategoryId.travel => Icons.flight_rounded,
        ExpenseCategoryId.education => Icons.school_rounded,
        ExpenseCategoryId.giving => Icons.card_giftcard_rounded,
        ExpenseCategoryId.debt => Icons.account_balance_rounded,
        ExpenseCategoryId.other => Icons.category_rounded,
      };

  Color get color => switch (this) {
        ExpenseCategoryId.food => AppColors.categoryFood,
        ExpenseCategoryId.transport => AppColors.categoryTransport,
        ExpenseCategoryId.shopping => AppColors.categoryShopping,
        ExpenseCategoryId.bills => AppColors.categoryBills,
        ExpenseCategoryId.health => AppColors.categoryHealth,
        ExpenseCategoryId.entertainment => AppColors.categoryEntertainment,
        ExpenseCategoryId.travel => AppColors.categoryTravel,
        ExpenseCategoryId.education => AppColors.categoryEducation,
        ExpenseCategoryId.giving => AppColors.categoryGiving,
        ExpenseCategoryId.debt => AppColors.categoryDebt,
        ExpenseCategoryId.other => AppColors.categoryOther,
      };
}

const List<ExpenseCategoryId> allCategories = ExpenseCategoryId.values;

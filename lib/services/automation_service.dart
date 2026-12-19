
import 'package:hive_ce/hive.dart';

class AutomationService {
  static Future<double> calculateSavings({
    required String incomeCategory,
    required double incomeAmount,
  }) async {
    final box = await Hive.openBox<dynamic>(
      'flowmoney_automation_rules',
    );

    final savedRules = box.get(
      'savingsRules',
      defaultValue: <dynamic>[],
    );

    double totalSavings = 0;

    for (final item in savedRules as List) {
      final rule = Map<String, dynamic>.from(item as Map);

      if (rule['isActive'] == true &&
          rule['category'] == incomeCategory) {
        final percentage = (rule['percentage'] as num).toDouble();

        totalSavings += incomeAmount * percentage / 100;
      }
    }

    return totalSavings;
  }

static Future<void> saveSavings({
  required String transactionId,
  required double amount,
}) async {
  if (amount <= 0) return;

  final box = Hive.box('savings');

  final String key = 'income_$transactionId';

  // Aynı gelir için ikinci kez birikim oluşturulmasını önle.
  if (box.containsKey(key)) {
    return;
  }

  await box.put(key, {
    'transactionId': transactionId,
    'amount': amount,
    'createdAt': DateTime.now().toIso8601String(),
  });
}

static Future<String?> checkBudgetAlert({
  required String category,
  required double previousSpending,
  required double currentSpending,
}) async {
  final rulesBox = await Hive.openBox<dynamic>(
    'flowmoney_automation_rules',
  );

  final budgetsBox = Hive.box('budgets');

  final savedRules = rulesBox.get(
    'budgetAlertRules',
    defaultValue: <dynamic>[],
  ) as List;

  final budgetValue = budgetsBox.get(category);

  if (budgetValue is! num || budgetValue <= 0) {
    return null;
  }

  final double budget = budgetValue.toDouble();

  for (final item in savedRules) {
    final rule = Map<String, dynamic>.from(item as Map);

    if (rule['isActive'] != true ||
        rule['category'] != category) {
      continue;
    }

    final double threshold =
        (rule['threshold'] as num).toDouble();

    final double alertAmount = budget * threshold / 100;

    if (previousSpending < alertAmount &&
        currentSpending >= alertAmount) {
      return '$category harcamaların aylık bütçenin '
          '%${threshold.toStringAsFixed(0)} seviyesine ulaştı!\n'
          'Bütçe: ${budget.toStringAsFixed(2)} TL\n'
          'Toplam harcama: ${currentSpending.toStringAsFixed(2)} TL';
    }
  }

  return null;
}
static Future<void> deleteSavings({
  required String transactionId,
}) async {
  final box = Hive.box('savings');

  final keysToDelete = box.keys.where((key) {
    final item = box.get(key);

    return key == 'income_$transactionId' ||
        (item is Map &&
            item['transactionId']?.toString() ==
                transactionId);
  }).toList();

  await box.deleteAll(keysToDelete);
}
}
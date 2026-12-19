
import 'package:flutter/material.dart';
import '../models/transaction.dart' as model;
import 'package:intl/intl.dart';
import 'package:hive_ce/hive.dart';
import '../theme/app_styles.dart';

class HomeScreen extends StatelessWidget {
  final List<model.Transaction> transactions;

  const HomeScreen({
    super.key,
    required this.transactions,
  });

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final automationBox = Hive.box<dynamic>(
  'flowmoney_automation_rules',
);

final savingsRules = automationBox.get(
  'savingsRules',
  defaultValue: <dynamic>[],
) as List;

final budgetAlertRules = automationBox.get(
  'budgetAlertRules',
  defaultValue: <dynamic>[],
) as List;

final activeAutomationCount = [
  ...savingsRules,
  ...budgetAlertRules,
].where((rule) {
  return (rule as Map)['isActive'] == true;
}).length;
final savingsBox = Hive.box<dynamic>('savings');
double totalGoalSpending = 0.0;
double monthlyGoalSpending = 0.0;

for (final item in savingsBox.values) {
  if (item is Map &&
      item['type'] == 'goal_spending' &&
      item['amount'] is num) {
    final amount = (item['amount'] as num).abs().toDouble();

    totalGoalSpending += amount;

    final date = DateTime.tryParse(
      item['createdAt'].toString(),
    );

    if (date != null &&
        date.month == now.month &&
        date.year == now.year) {
      monthlyGoalSpending += amount;
    }
  }
}

final double totalSavings = savingsBox.values.fold<double>(
  0.0,
  (total, item) {
    if (item is Map && item['amount'] is num) {
      return total + (item['amount'] as num).toDouble();
    }

    return total;
  },
);

final double totalIncome = transactions
    .where((transaction) =>
        transaction.type == 'Gelir' &&
        transaction.date.month == now.month &&
        transaction.date.year == now.year)
    .fold(0.0, (sum, transaction) => sum + transaction.amount);

final double totalExpense = transactions
    .where((transaction) =>
        transaction.type == 'Gider' &&
        transaction.date.month == now.month &&
        transaction.date.year == now.year)
    .fold(0.0, (sum, transaction) => sum + transaction.amount);

final double balance = transactions.fold(
  0.0,
  (sum, transaction) {
    if (transaction.type == 'Gelir') {
      return sum + transaction.amount;
    } else if (transaction.type == 'Gider') {
      return sum - transaction.amount;
    }
    return sum;
  },
);
final currencyFormat = NumberFormat.currency(
  locale: 'tr_TR',
  symbol: '₺',
  decimalDigits: 2,
);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
  width: double.infinity,
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: const Color(0xFFFCF5DE),
    borderRadius: BorderRadius.circular(20),
  ),
  child: Row(
    children: [
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Merhaba!',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: Color(0xFF392578),
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Bugün hedeflerine bir adım daha yaklaşmaya ne dersin?',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF59468E),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 10),
      Image.asset(
        'assets/images/shelly_happy.png',
        width: 145,
        fit: BoxFit.contain,
      ),
    ],
  ),
),
const SizedBox(height: 24),
            const Text(
  'Finansal Durumum',
  style: AppStyles.mainHeading,
),
            const SizedBox(height: 20),

            _buildCard(
              'Kullanılabilir Bakiye',
            currencyFormat.format(
  balance - totalSavings - totalGoalSpending,
),
              Icons.account_balance_wallet_outlined,
              valueColor: const Color(0xFF1E3A8A),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildCard(
                    'Aylık Gelir',
                    currencyFormat.format(totalIncome),
                    Icons.trending_up,
                    valueColor: const Color.fromARGB(255, 56, 51, 206),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildCard(
                    'Aylık Gider',
                    currencyFormat.format(
  totalExpense + monthlyGoalSpending,
),
                    Icons.trending_down,
                    valueColor: const Color.fromARGB(255, 56, 51, 206),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            
           

          Container(
  width: double.infinity,
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: const Color(0xFFE8EAFB),
    borderRadius: BorderRadius.circular(20),
  ),
  child: Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Birikim Durumu',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF59468E),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              currencyFormat.format(totalSavings),
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: Color(0xFF392578),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 10),
      Image.asset(
        'assets/images/shelly_sleeping.png',
        width: 145,
        fit: BoxFit.contain,
      ),
    ],
  ),
),

            

             _buildCard(
              'Aktif Otomasyonlar',
              '$activeAutomationCount aktif kural',
              Icons.auto_awesome_outlined,
               valueColor: const Color.fromARGB(255, 80, 180, 235),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(
  String title,
  String value,
  IconData icon, {
  Color? valueColor,
}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.deepPurple),
            const SizedBox(height: 12),
            Text(title),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

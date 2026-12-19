
import 'package:flutter/material.dart';
import '../models/transaction.dart' as model;
import 'package:intl/intl.dart';
import 'package:hive_ce/hive.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/automation_service.dart';
import '../theme/app_styles.dart';

class TransactionsScreen extends StatefulWidget {
  final List<model.Transaction> transactions;
  final VoidCallback onTransactionsChanged;

  const TransactionsScreen({
    super.key,
    required this.transactions,
    required this.onTransactionsChanged,
  });


  @override
  State<TransactionsScreen> createState() =>
      _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  DateTime selectedDate = DateTime.now();
  List<model.Transaction> get transactions => widget.transactions;
  String transactionType = 'Gider';
  String selectedCategory = 'Market';

  final TextEditingController amountController =
      TextEditingController();

  final TextEditingController descriptionController =
      TextEditingController();

  final List<String> incomeCategories = [
    'Maaş',
    'Burs',
    'Ek Gelir',
    'Kira',
    'Harçlık',
    'Diğer',
  ];

  final List<String> expenseCategories = [
    'Market',
    'Kira',
    'Ulaşım',
    'Yemek',
    'Tatil',
    'Eğlence',
    'Fatura',
    'Alışveriş',
    'Diğer',
  ];

  @override
  void dispose() {
    amountController.dispose();
    descriptionController.dispose();
    super.dispose();
  }
  Future<void> selectDate() async {
  final DateTime today = DateTime.now();

  final DateTime? pickedDate = await showDatePicker(
    context: context,
    initialDate: selectedDate,
    firstDate: DateTime(today.year, today.month - 1, today.day),
    lastDate: today,
    locale: const Locale('tr', 'TR'),
  );

  if (pickedDate != null && mounted) {
    setState(() {
      selectedDate = pickedDate;
    });
  }
}

Future<void> addTransaction() async {
  final amount = double.tryParse(
    amountController.text
    .trim()
      .replaceAll('.', '')
      .replaceAll(',', '.'),
  );

  if (amount == null || !amount.isFinite || amount <= 0) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Lütfen geçerli bir tutar giriniz.'),
      ),
    );
    return;
  }
  
   final newTransaction = model.Transaction(
    id: DateTime.now().microsecondsSinceEpoch.toString(),
    type: transactionType,
    category: selectedCategory,
    amount: amount,
    description: descriptionController.text.trim(),
    date: selectedDate,
  );

  
setState(() {
  transactions.add(newTransaction);
});

widget.onTransactionsChanged();

// Yalnızca gelir işlemlerinde otomasyonu çalıştır.
if (newTransaction.type == 'Gelir') {
  final savingsAmount =
      await AutomationService.calculateSavings(
    incomeCategory: newTransaction.category,
    incomeAmount: newTransaction.amount,
  );
  debugPrint('Gelir kategorisi: ${newTransaction.category}');
debugPrint('Hesaplanan birikim: $savingsAmount');

  if (savingsAmount > 0) {
    await AutomationService.saveSavings(
      transactionId: newTransaction.id,
      amount: savingsAmount,
    );
  }
}
if (newTransaction.type == 'Gider') {
  final double previousSpending = transactions
      .where((transaction) =>
          transaction.id != newTransaction.id &&
          transaction.type == 'Gider' &&
          transaction.category == newTransaction.category &&
          transaction.date.year == newTransaction.date.year &&
          transaction.date.month == newTransaction.date.month)
      .fold<double>(
        0.0,
        (sum, transaction) => sum + transaction.amount,
      );

  final double currentSpending =
      previousSpending + newTransaction.amount;

  final String? alertMessage =
      await AutomationService.checkBudgetAlert(
    category: newTransaction.category,
    previousSpending: previousSpending,
    currentSpending: currentSpending,
  );

  if (!mounted) return;

  if (alertMessage != null) {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.orange,
            ),
            SizedBox(width: 8),
            Text('Bütçe Uyarısı'),
          ],
        ),
        content: Text(alertMessage),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text('Anladım'),
          ),
        ],
      ),
    );
  }
}

if (!mounted) return;

amountController.clear();
descriptionController.clear();


  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('İşlem başarıyla eklendi!'),
    ),
  );
}
Future<void> deleteTransaction(String id) async {
  await Hive.box('transactions').delete(id);
  await AutomationService.deleteSavings(
  transactionId: id,
);
  setState(() {
    transactions.removeWhere(
      (transaction) => transaction.id == id,
    );
  });
  widget.onTransactionsChanged();

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('İşlem silindi.'),
    ),
  );
}
Future<void> deleteGoalSpending(String goalId) async {
  final savingsBox = Hive.box<dynamic>('savings');

  final goalsBox = await Hive.openBox<dynamic>('goals');

  final savedGoals = goalsBox.get(
    'goalList',
    defaultValue: <dynamic>[],
  ) as List;

  final updatedGoals = savedGoals.map((item) {
    final goal = Map<String, dynamic>.from(item as Map);

    if (goal['id'].toString() == goalId) {
      goal['isCompleted'] = false;
      goal.remove('completedAt');
    }

    return goal;
  }).toList();

  await goalsBox.put('goalList', updatedGoals);

  await savingsBox.delete('goal_$goalId');

  if (!mounted) return;

  setState(() {});

  widget.onTransactionsChanged();

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text(
        'Hedef harcaması silindi. Tutar birikime geri aktarıldı.',
      ),
    ),
  );
}


  @override
  Widget build(BuildContext context) {
    final categories = transactionType == 'Gelir'
        ? incomeCategories
        : expenseCategories;
        final now = DateTime.now();

final Map<String, double> categoryExpenses = {};
final List<Color> chartColors = [
  Colors.purple,
  Colors.pink,
  Colors.orange,
  Colors.teal,
  Colors.blue,
  Colors.green,
  Colors.amber,
  Colors.indigo,
  Colors.red,
];

for (final transaction in transactions) {
  if (transaction.type == 'Gider' &&
      transaction.date.year == now.year &&
      transaction.date.month == now.month) {
    categoryExpenses.update(
      transaction.category,
      (total) => total + transaction.amount,
      ifAbsent: () => transaction.amount,
    );
  }
}

    return Scaffold(
  body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
  'İşlemlerim',
  style: AppStyles.mainHeading,
),

        const SizedBox(height: 20),
        const Text(
  'Aylık Harcama Dağılımı',
  style: AppStyles.subHeading,
),

const SizedBox(height: 16),

        const Text('İşlem Türü'),
        const SizedBox(height: 8),

        DropdownButtonFormField<String>(
          initialValue: transactionType,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
          items: ['Gelir', 'Gider'].map((type) {
            return DropdownMenuItem(
              value: type,
              child: Text(type),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() {
                transactionType = value;
                selectedCategory = value == 'Gelir'
                    ? 'Maaş'
                    : 'Market';
              });
            }
          },
        ),

        const SizedBox(height: 16),
        

const SizedBox(height: 20),

        TextField(
          controller: amountController,
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Tutar',
            prefixText: '₺ ',
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 16),

        const Text('Kategori'),
        const SizedBox(height: 8),

        DropdownButtonFormField<String>(
          menuMaxHeight: 220,
          key: ValueKey(transactionType),
          initialValue: selectedCategory,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
          items: categories.map((category) {
            return DropdownMenuItem(
              value: category,
              child: Text(category),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() {
                selectedCategory = value;
              });
            }
          },
        ),

        const SizedBox(height: 16),

        TextField(
          controller: descriptionController,
          decoration: const InputDecoration(
            labelText: 'Açıklama (İsteğe bağlı)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),

const Text('İşlem Tarihi'),

const SizedBox(height: 8),

OutlinedButton.icon(
  onPressed: selectDate,
  icon: const Icon(Icons.calendar_today),
  label: Text(
    DateFormat('dd.MM.yyyy').format(selectedDate),
  ),
),

        const SizedBox(height: 24),

        
FilledButton.icon(
  onPressed: addTransaction,
  icon: const Icon(Icons.add),
  label: const Text('İşlem Ekle'),
),

const SizedBox(height: 32),

const Text(
  'Son İşlemler',
  style: AppStyles.subHeading,
),

const SizedBox(height: 16),
...Hive.box<dynamic>('savings')
    .values
    .where((item) =>
        item is Map &&
        item['type'] == 'goal_spending' &&
        item['amount'] is num)
    .toList()
    .reversed
    .map((item) {
  final date = DateTime.tryParse(
    item['createdAt'].toString(),
  );

  final amount =
      (item['amount'] as num).abs();

  return Card(
    child: ListTile(
      leading: const Icon(
        Icons.emoji_events,
        color: Colors.amber,
        size: 30,
      ),
      title: Text(
        item['name']?.toString() ?? 'Hedef Harcaması',
      ),
      subtitle: Text(
        'Birikimden harcama\n'
        '${date != null ? DateFormat('dd.MM.yyyy').format(date) : ''}',
      ),
      trailing: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Text(
      '-${NumberFormat('#,##0.00', 'tr_TR').format(amount)} TL',
      style: const TextStyle(
        color: Colors.red,
        fontWeight: FontWeight.bold,
      ),
    ),

    const SizedBox(width: 12),

    IconButton(
      icon: const Icon(Icons.delete_outline),
      tooltip: 'Hedef harcamasını sil',
      onPressed: () async {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Hedef Harcamasını Sil'),
            content: const Text(
              'Bu harcama silinecek, tutar ortak birikime '
              'geri aktarılacak ve hedef yeniden aktif olacak. '
              'Onaylıyor musunuz?',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Vazgeç'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: const Text(
                  'Sil',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        );

        if (confirmed == true && mounted) {
          await deleteGoalSpending(
            item['goalId'].toString(),
          );
        }
      },
    ),
  ],
),
    ),
  );
}),

if (transactions.isEmpty &&
    !Hive.box<dynamic>('savings').values.any(
      (item) =>
          item is Map &&
          item['type'] == 'goal_spending' &&
          item['amount'] is num,
    ))
  const Text('Henüz bir işlem eklenmedi.')
else
  ...transactions.reversed.map((transaction) {
    return Card(
      child: ListTile(
        leading: Text(
  transaction.type == 'Gelir' ? '🤑' : '🥲',
  style: const TextStyle(fontSize: 30),
),
        title: Text(transaction.category),
        subtitle: Text(
  '${DateFormat('dd.MM.yyyy').format(transaction.date)}'
  '${transaction.description.isNotEmpty ? ' • ${transaction.description}' : ''}',
),
       
          
trailing: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Text(
      '${transaction.type == 'Gelir' ? '+' : '-'}${NumberFormat('#,##0.00', 'tr_TR').format(transaction.amount)} TL',
      style: TextStyle(
        fontWeight: FontWeight.bold,
        color: transaction.type == 'Gelir'
            ? Colors.green
            : Colors.red,
      ),
    ),
    const SizedBox(width: 12),
    IconButton(
      icon: const Icon(Icons.delete_outline),
      tooltip: 'İşlemi sil',
  

onPressed: () async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('İşlemi Sil'),
      content: const Text(
        'Bu işlemi silmek istediğinizden emin misiniz?',
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(dialogContext, false);
          },
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(dialogContext, true);
          },
          child: const Text('Sil'),
        ),
      ],
    ),
  );

  if (confirmed == true && mounted) {
    deleteTransaction(transaction.id);
  }
    }, // onPressed
), // IconButton
], // Row children
), // Row
        

 
      ), // ListTile
    ); // Card
  }),
  const Text(
  'Harcama Dağılımı',
  style: AppStyles.subHeading,
),

const SizedBox(height: 16),
  if (categoryExpenses.isNotEmpty)
  SizedBox(
  height: 250,
  child: PieChart(
      PieChartData(
        sections: categoryExpenses.entries.toList().asMap().entries.map((item) {
  final index = item.key;
  final entry = item.value;
          return PieChartSectionData(
            value: entry.value,
            color: chartColors[index % chartColors.length],
            title: entry.key,
            radius: 90,
            titleStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          );
        }).toList(),
      ),
    ),
  )
else
  const Text('Bu ay henüz harcama bulunmuyor.'),
  const SizedBox(height: 24),

const SizedBox(height: 16),
      ], // children
    ), // ListView
  ); // Scaffold
} // build
} // _TransactionsScreenState
       
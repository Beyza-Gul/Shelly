
import 'package:flutter/material.dart';
import '../models/transaction.dart' as model;
import '../theme/app_styles.dart';

class BudgetScreen extends StatefulWidget {
  final List<model.Transaction> transactions;
  final Map<String, double> budgets;
  final VoidCallback onBudgetsChanged;

  const BudgetScreen({
    super.key,
    required this.transactions,
    required this.budgets,
    required this.onBudgetsChanged,
  });

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  String? selectedCategory;

  final TextEditingController limitController =
      TextEditingController();


  Map<String, double> calculateMonthlyExpenses() {
  final Map<String, double> expenses = {};

  final now = DateTime.now();

  for (final transaction in widget.transactions) {
    if (transaction.type == 'Gider' &&
        transaction.date.year == now.year &&
        transaction.date.month == now.month) {

      expenses[transaction.category] =
          (expenses[transaction.category] ?? 0) +
          transaction.amount;
    }
  }

  return expenses;
}

  @override
  void dispose() {
    limitController.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return  Padding(
  padding: EdgeInsets.all(16),
  child: ListView(
    
    children: [
     const Text(
  'Bütçe Planlama',
  style: AppStyles.mainHeading,
),
      SizedBox(height: 20),
     const Text(
  'Aylık Bütçelerim',
  style: AppStyles.subHeading,
),
        


      
      SizedBox(height: 16),

SizedBox(
  width: double.infinity,
  child: ElevatedButton.icon(
    onPressed: () {
  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Yeni Bütçe Oluştur'),
        content: Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    const Text('Harcama Kategorisi'),
    const SizedBox(height: 8),

    DropdownButtonFormField<String>(
      menuMaxHeight: 220,
      decoration: const InputDecoration(
        border: OutlineInputBorder(),
        hintText: 'Kategori seçiniz',
      ),
      items: const [
        DropdownMenuItem(value: 'Market', child: Text('Market')),
        DropdownMenuItem(value: 'Ulaşım', child: Text('Ulaşım')),
        DropdownMenuItem(value: 'Yemek', child: Text('Yemek')),
        DropdownMenuItem(value: 'Alışveriş', child: Text('Alışveriş')),
         DropdownMenuItem(value: 'Kira', child: Text('Kira')),
          DropdownMenuItem(value: 'Tatil', child: Text('Tatil')),
           DropdownMenuItem(value: 'Eğlence', child: Text('Eğlence')),
            DropdownMenuItem(value: 'Fatura', child: Text('Fatura')),
        DropdownMenuItem(value: 'Diğer', child: Text('Diğer')),
      ],
      onChanged: (value) {
  selectedCategory = value;
},
    ),
    const SizedBox(height: 16),

const Text('Aylık Bütçe Limiti (TL)'),
const SizedBox(height: 8),

TextField(
  controller: limitController,
  keyboardType: TextInputType.numberWithOptions(decimal: true),
  decoration: InputDecoration(
    border: OutlineInputBorder(),
    hintText: 'Örn: 5000',
    prefixIcon: Icon(Icons.currency_lira),
  ),
),
  ],
),
       actions: [
  TextButton(
    onPressed: () => Navigator.pop(context),
    child: const Text('İptal'),
  ),

  ElevatedButton(
    onPressed: () {
      final double? limit = double.tryParse(
        limitController.text.trim().replaceAll(',', '.'),
      );

      if (selectedCategory == null ||
          limit == null ||
          !limit.isFinite ||
          limit <= 0) {
        ScaffoldMessenger.of(this.context).showSnackBar(
          const SnackBar(
            content: Text('Lütfen kategori ve geçerli bir limit giriniz.'),
          ),
        );
        return;
      }

      setState(() {
        widget.budgets[selectedCategory!] = limit;
      });
      widget.onBudgetsChanged();

      Navigator.pop(context);
    },
    child: const Text('Kaydet'),
  ),
],
      );
    },
  );
},
    icon: Icon(Icons.add),
    label: Text('Yeni Bütçe Ekle'),
  ),
),
    
    const SizedBox(height: 16),

if (widget.budgets.isEmpty)
  const Text(
    'Henüz bütçe oluşturulmadı.',
    style: TextStyle(color: Colors.grey),
  ),

...widget.budgets.entries.map((entry) {
  final monthlyExpenses = calculateMonthlyExpenses();

final double spent = monthlyExpenses[entry.key] ?? 0.0;

final double remaining = entry.value - spent;
final double usageRate = spent / entry.value;
  return Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
     child: Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          entry.key,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          '${entry.value.toStringAsFixed(2)} TL',
          style: const TextStyle(fontSize: 16),
        ),
      ],
    ),

    Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Text(
      entry.key,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    ),

    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${entry.value.toStringAsFixed(2)} TL',
          style: const TextStyle(fontSize: 14),
        ),

        IconButton(
          icon: const Icon(
            Icons.edit_outlined,
            color: Colors.deepPurple,
          ),
          tooltip: 'Bütçeyi Güncelle',
          onPressed: () {
  final editController = TextEditingController(
    text: entry.value.toStringAsFixed(2),
  );

  showDialog(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text('${entry.key} Bütçesini Düzenle'),

        content: TextField(
          controller: editController,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
          ),
          decoration: const InputDecoration(
            labelText: 'Yeni Aylık Limit (TL)',
            border: OutlineInputBorder(),
          ),
        ),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text('İptal'),
          ),

          ElevatedButton(
            onPressed: () {
              final newLimit = double.tryParse(
                editController.text.trim().replaceAll(',', '.'),
              );

              if (newLimit == null ||
                  !newLimit.isFinite ||
                  newLimit <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Geçerli bir bütçe limiti giriniz.'),
                  ),
                );
                return;
              }

              setState(() {
                widget.budgets[entry.key] = newLimit;
              });

              widget.onBudgetsChanged();

              Navigator.pop(dialogContext);
            },
            child: const Text('Güncelle'),
          ),
        ],
      );
    },
  );
},
        ),

        IconButton(
          icon: const Icon(
            Icons.delete_outline,
            color: Colors.red,
          ),
          tooltip: 'Bütçeyi Sil',
          onPressed: () {
  setState(() {
    widget.budgets.remove(entry.key);
  });

  widget.onBudgetsChanged();
},
        ),
      ],
    ),
  ],
),
Text(
  'Harcanan: ${spent.toStringAsFixed(2)} TL',
  style: const TextStyle(color: Colors.red),
),

const SizedBox(height: 8),

Text(
  'Kalan: ${remaining.toStringAsFixed(2)} TL',
  style: TextStyle(
    color: remaining >= 0 ? Colors.green : Colors.red,
  ),
),

const SizedBox(height: 16),

Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    const Text('Bütçe Kullanımı'),
    Text('%${(usageRate * 100).toStringAsFixed(0)}'),
  ],
),

const SizedBox(height: 8),

LinearProgressIndicator(
  value: usageRate.clamp(0.0, 1.0),
  minHeight: 10,
  borderRadius: BorderRadius.circular(8),
  backgroundColor: Colors.grey.shade300,
  valueColor: AlwaysStoppedAnimation<Color>(
    usageRate >= 1
        ? Colors.red
        : usageRate >= 0.8
            ? Colors.orange
            : Colors.green,
  ),
          ), // LinearProgressIndicator
        ], // Column children
      ), // Column
    ), // Padding
  ); // Card
}), // map
], // ListView children
), // ListView
); // Padding
  }
}

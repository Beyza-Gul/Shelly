
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/transactions_screen.dart';
import 'screens/budget_screen.dart';
import 'screens/automation_screen.dart';
import 'screens/goals_screen.dart';
import 'models/transaction.dart' as model;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:hive_ce/hive.dart';
import 'screens/welcome_screen.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  await Hive.openBox('transactions');
  await Hive.openBox('budgets');
  await Hive.openBox('flowmoney_automation_rules');
  await Hive.openBox('savings');

final transactionsBox = Hive.box('transactions');
final savingsBox = Hive.box('savings');

final validIncomeIds = transactionsBox.values
    .where((item) => item is Map && item['type'] == 'Gelir')
    .map((item) => (item as Map)['id'].toString())
    .toSet();

final invalidSavingsKeys = savingsBox.keys.where((key) {
  final item = savingsBox.get(key);

  if (item is! Map) return false;
  if (item['type'] == 'goal_spending') return false;

  final transactionId = item['transactionId'];

  return transactionId != null &&
      !validIncomeIds.contains(transactionId.toString());
}).toList();

await savingsBox.deleteAll(invalidSavingsKeys);
  runApp(const FlowMoneyApp());
}

class FlowMoneyApp extends StatelessWidget {
  const FlowMoneyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: const Locale('tr', 'TR'),

localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const [
    Locale('tr', 'TR'),
  ],
    
      debugShowCheckedModeBanner: false,
      title: 'Shelly',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9575CD),
        ),
        useMaterial3: true,
      ),
     home: Builder(
  builder: (context) {
    return WelcomeScreen(
      onStart: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const HomePage(),
          ),
        );
      },
    );
  },
),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;
  final List<model.Transaction> transactions = [];
  final Map<String, double> budgets = {};
  @override
void initState() {
  super.initState();
  loadTransactions();
  loadBudgets();
}

void loadTransactions() {
  final box = Hive.box('transactions');

  final savedTransactions = box.values.map((data) {
    return model.Transaction.fromMap(
      Map<dynamic, dynamic>.from(data as Map),
    );
  }).toList();

  setState(() {
  transactions.clear();
  transactions.addAll(savedTransactions);
});
}
Future<void> saveTransactions() async {
  final box = Hive.box('transactions');

  final savedData = transactions
      .map((transaction) => transaction.toMap())
      .toList();

  await box.clear();
  await box.addAll(savedData);
}
Future<void> saveBudgets() async {
  final box = Hive.box('budgets');

  final keysToDelete = box.keys
      .where((key) => !budgets.containsKey(key))
      .toList();

  await box.deleteAll(keysToDelete);
  await box.putAll(budgets);
}
Future<void> loadBudgets() async {
  final box = Hive.box('budgets');

  final Map<String, double> savedBudgets = {};

  for (final key in box.keys) {
    final value = box.get(key);

    if (key is String && value is num) {
      savedBudgets[key] = value.toDouble();
    }
  }

  if (!mounted) return;

  setState(() {
    budgets.clear();
    budgets.addAll(savedBudgets);
  });
}
  List<Widget> get pages => [
  HomeScreen(transactions: transactions),
 TransactionsScreen(
  transactions: transactions,
  onTransactionsChanged: () {
  saveTransactions();
  setState(() {});
},
),
  BudgetScreen(
  transactions: transactions,
  budgets: budgets,
  onBudgetsChanged: () {
    saveBudgets();
    setState(() {});
  },
),
  const AutomationScreen(),
  const GoalsScreen(),
];

@override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
       title: const Text(
  'Shelly',
  style: TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w600,
    color: Color(0xFF392779),
  ),
),
        centerTitle: true,
      ),
      body: pages[selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (int index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Ana Panel',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz),
            label: 'İşlemler',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            label: 'Bütçe',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            label: 'Otomasyon',
          ),
          NavigationDestination(
            icon: Icon(Icons.flag_outlined),
            label: 'Hedefler',
          ),
        ],
      ),
    );
  }
}

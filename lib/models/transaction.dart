
class Transaction {
  final String id;
  final String type;
  final String category;
  final double amount;
  final String description;
  final DateTime date;

  Transaction({
    required this.id,
    required this.type,
    required this.category,
    required this.amount,
    required this.description,
    required this.date,
  });
  Map<String, dynamic> toMap() {
  return {
    'id': id,
    'type': type,
    'category': category,
    'amount': amount,
    'description': description,
    'date': date.toIso8601String(),
  };
}

factory Transaction.fromMap(Map<dynamic, dynamic> map) {
  return Transaction(
    id: map['id'] as String,
    type: map['type'] as String,
    category: map['category'] as String,
    amount: (map['amount'] as num).toDouble(),
    description: map['description'] as String,
    date: DateTime.parse(map['date'] as String),
  );
}
}

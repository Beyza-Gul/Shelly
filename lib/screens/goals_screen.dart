import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;
import '../theme/app_styles.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  Box<dynamic>? goalsBox;

  final List<Map<String, dynamic>> goals = [];

  bool isLoading = true;
  bool isProcessing = false;
  String? loadError;

  final currencyFormat = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 2,
  );

  final dateFormat = DateFormat('dd.MM.yyyy');

  @override
  void initState() {
    super.initState();
    loadGoals();
  }

  // Hedefleri Hive'dan yükle.
  Future<void> loadGoals() async {
    try {
      final box = await Hive.openBox<dynamic>('goals');

      final savedGoals = box.get(
        'goalList',
        defaultValue: <dynamic>[],
      ) as List;

      if (!mounted) return;

      setState(() {
        goalsBox = box;

        goals.clear();

        goals.addAll(
          savedGoals.map(
            (item) => Map<String, dynamic>.from(item as Map),
          ),
        );

        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        loadError = 'Hedefler yüklenemedi: $error';
        isLoading = false;
      });
    }
  }

  // Hedefleri Hive'a kaydet.
  Future<void> saveGoals() async {
    await goalsBox!.put(
      'goalList',
      goals.map(
        (goal) => Map<String, dynamic>.from(goal),
      ).toList(),
    );
  }

  // Ortak birikim bakiyesini hesapla.
  double get totalSavings {
    final box = Hive.box<dynamic>('savings');

    return box.values.fold<double>(
      0.0,
      (total, item) {
        if (item is Map && item['amount'] is num) {
          return total + (item['amount'] as num).toDouble();
        }

        return total;
      },
    );
  }

  // Hedef oluşturma ve düzenleme penceresi.
  Future<void> showGoalDialog({
    Map<String, dynamic>? existingGoal,
  }) async {
    final nameController = TextEditingController(
      text: existingGoal?['name']?.toString() ?? '',
    );

    final amountController = TextEditingController(
      text: existingGoal == null
          ? ''
          : NumberFormat('#,##0.00', 'tr_TR').format(
              existingGoal['amount'],
            ),
    );

    String goalType =
        existingGoal?['type']?.toString() ?? 'Aylık';

    DateTime? targetDate = DateTime.tryParse(
      existingGoal?['targetDate']?.toString() ?? '',
    );

    String? errorMessage;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                existingGoal == null
                    ? 'Yeni Birikim Hedefi'
                    : 'Hedefi Düzenle',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Hedef Adı',
                        hintText: 'Örn: Bilgisayar',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Hedef Tutarı',
                        prefixText: '₺ ',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      initialValue: goalType,
                      menuMaxHeight: 220,
                      decoration: const InputDecoration(
                        labelText: 'Hedef Türü',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Aylık',
                          child: Text('Aylık'),
                        ),
                        DropdownMenuItem(
                          value: 'Yıllık',
                          child: Text('Yıllık'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            goalType = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Hedef Tarihi (İsteğe Bağlı)',
                    ),

                    const SizedBox(height: 8),

                    OutlinedButton.icon(
                      icon: const Icon(
                        Icons.calendar_today,
                      ),
                      label: Text(
                        targetDate == null
                            ? 'Tarih Seç'
                            : dateFormat.format(targetDate!),
                      ),
                      onPressed: () async {
                        final now = DateTime.now();

                        final today = DateTime(
                          now.year,
                          now.month,
                          now.day,
                        );

                        final selected = await showDatePicker(
                          context: context,
                          initialDate: targetDate != null &&
                                  !targetDate!.isBefore(today)
                              ? targetDate!
                              : today,
                          firstDate: today,
                          lastDate: DateTime(
                            today.year + 10,
                            12,
                            31,
                          ),
                          locale: const Locale('tr', 'TR'),
                        );

                        if (selected != null &&
                            context.mounted) {
                          setDialogState(() {
                            targetDate = selected;
                          });
                        }
                      },
                    ),

                    if (targetDate != null)
                      TextButton(
                        onPressed: () {
                          setDialogState(() {
                            targetDate = null;
                          });
                        },
                        child: const Text('Tarihi Kaldır'),
                      ),

                    if (errorMessage != null)
                      Padding(
                        padding:
                            const EdgeInsets.only(top: 12),
                        child: Text(
                          errorMessage!,
                          style: const TextStyle(
                            color: Colors.red,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('İptal'),
                ),

                FilledButton(
                  onPressed: () {
                    final name =
                        nameController.text.trim();

                    final amount = double.tryParse(
                      amountController.text
                          .trim()
                          .replaceAll('.', '')
                          .replaceAll(',', '.'),
                    );

                    if (name.isEmpty ||
                        amount == null ||
                        !amount.isFinite ||
                        amount <= 0) {
                      setDialogState(() {
                        errorMessage =
                            'Geçerli bir hedef adı ve tutar giriniz.';
                      });

                      return;
                    }

                    Navigator.pop(dialogContext, {
                      'id': existingGoal?['id'] ??
                          DateTime.now()
                              .microsecondsSinceEpoch
                              .toString(),
                      'name': name,
                      'amount': amount,
                      'type': goalType,
                      'targetDate':
                          targetDate?.toIso8601String(),
                      'isCompleted': false,
                      'createdAt':
                          existingGoal?['createdAt'] ??
                              DateTime.now()
                                  .toIso8601String(),
                    });
                  },
                  child: Text(
                    existingGoal == null
                        ? 'Oluştur'
                        : 'Güncelle',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;

    setState(() {
      if (existingGoal == null) {
        goals.add(result);
      } else {
        final index = goals.indexWhere(
          (goal) => goal['id'] == existingGoal['id'],
        );

        if (index != -1) {
          goals[index] = result;
        }
      }
    });

    await saveGoals();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          existingGoal == null
              ? 'Yeni hedef oluşturuldu.'
              : 'Hedef güncellendi.',
        ),
      ),
    );
  }

  // Hedef silme işlemi.
  Future<void> deleteGoal(
    Map<String, dynamic> goal,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hedefi Sil'),
          content: Text(
            '${goal['name']} hedefini silmek '
            'istediğine emin misin?',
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
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      goals.removeWhere(
        (item) => item['id'] == goal['id'],
      );
    });

    await saveGoals();
  }

  // Hedefi gerçekleştir.
  Future<void> completeGoal(
    Map<String, dynamic> goal,
  ) async {
    if (isProcessing || goal['isCompleted'] == true) {
      return;
    }

    final amount = (goal['amount'] as num).toDouble();

    if (totalSavings < amount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Birikim bakiyen yetersiz.'),
        ),
      );

      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hedefi Gerçekleştir'),
          content: Text(
            '${goal['name']} hedefini gerçekleştirmek '
            'istediğine emin misin?\n\n'
            '${currencyFormat.format(amount)} ortak '
            'birikim bakiyenden düşülecek.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Onayla'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    if (isProcessing ||
        goal['isCompleted'] == true ||
        totalSavings < amount) {
      return;
    }

    setState(() {
      isProcessing = true;
    });

    try {
      final savingsBox = Hive.box<dynamic>('savings');

      // Gerçekleştirilen hedefi birikimden düş.
      await savingsBox.put(
        'goal_${goal['id']}',
        {
          'goalId': goal['id'],
          'name': goal['name'],
          'type': 'goal_spending',
          'amount': -amount,
          'createdAt': DateTime.now().toIso8601String(),
        },
      );

      goal['isCompleted'] = true;

      goal['completedAt'] =
          DateTime.now().toIso8601String();

      await saveGoals();

      if (!mounted) return;

      setState(() {});

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('🎉 Tebrikler!'),
            content: Text(
              '${goal['name']} hedefini başarıyla '
              'gerçekleştirdin!\n\n'
              'Yeni hedeflerin için biriktirmeye devam et.',
            ),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Harika!'),
              ),
            ],
          );
        },
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Hedef gerçekleştirilirken hata oluştu: $error',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
  }

  // Hedef kartı tasarımı.
  Widget buildGoalCard(
    Map<String, dynamic> goal,
    double savings,
  ) {
    final double targetAmount =
        (goal['amount'] as num).toDouble();

    final bool isCompleted =
        goal['isCompleted'] == true;

    final double availableSavings =
        math.max(0.0, savings);

    final double progress = isCompleted
        ? 1.0
        : (availableSavings / targetAmount)
            .clamp(0.0, 1.0)
            .toDouble();

    final double remaining = isCompleted
        ? 0.0
        : math.max(
            0.0,
            targetAmount - availableSavings,
          );

    final bool isReached =
        availableSavings >= targetAmount;

    final targetDate = DateTime.tryParse(
      goal['targetDate']?.toString() ?? '',
    );

    final completedDate = DateTime.tryParse(
      goal['completedAt']?.toString() ?? '',
    );

    final progressColor = isCompleted || isReached
        ? Colors.green
        : const Color(0xFF9575CD);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isCompleted
                      ? Icons.emoji_events
                      : Icons.flag_outlined,
                  color: isCompleted
                      ? Colors.amber
                      : Colors.deepPurple,
                ),

                const SizedBox(width: 8),

                Expanded(
                  child: Text(
                    goal['name'].toString(),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                if (!isCompleted) ...[
                  IconButton(
                    tooltip: 'Hedefi Düzenle',
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: Colors.deepPurple,
                    ),
                    onPressed: isProcessing
                        ? null
                        : () {
                            showGoalDialog(
                              existingGoal: goal,
                            );
                          },
                  ),

                  IconButton(
                    tooltip: 'Hedefi Sil',
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    onPressed: isProcessing
                        ? null
                        : () => deleteGoal(goal),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 8),

            Text(
              '${goal['type']} Hedef',
              style: const TextStyle(
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 12),

            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                const Text('Hedef Tutarı'),

                Text(
                  currencyFormat.format(targetAmount),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                const Text('Biriken Tutar'),

                Text(
                  currencyFormat.format(
                    isCompleted
                        ? targetAmount
                        : math.min(
                            availableSavings,
                            targetAmount,
                          ),
                  ),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              borderRadius: BorderRadius.circular(10),
              color: progressColor,
              backgroundColor: Colors.grey.shade200,
            ),

            const SizedBox(height: 8),

            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Kalan: ${currencyFormat.format(remaining)}',
                ),

                Text(
                  '%${(progress * 100).toStringAsFixed(0)}',
                  style: TextStyle(
                    color: progressColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            if (targetDate != null) ...[
              const SizedBox(height: 12),

              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: Colors.grey,
                  ),

                  const SizedBox(width: 6),

                  Text(
                    'Hedef Tarihi: '
                    '${dateFormat.format(targetDate)}',
                  ),
                ],
              ),
            ],

            if (isReached && !isCompleted) ...[
              const SizedBox(height: 16),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '🎉 Tebrikler! Birikimin bu hedefi '
                  'gerçekleştirmek için yeterli.',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isProcessing
                      ? null
                      : () => completeGoal(goal),
                  icon: const Icon(Icons.check_circle),
                  label: const Text(
                    'Hedefi Gerçekleştir',
                  ),
                ),
              ),
            ],

            if (isCompleted) ...[
              const SizedBox(height: 12),

              const Text(
                '🏆 Hedef Başarıyla Tamamlandı!',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),

              if (completedDate != null)
                Text(
                  'Tamamlanma: '
                  '${dateFormat.format(completedDate)}',
                ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (loadError != null) {
      return Center(
        child: Text(loadError!),
      );
    }

    final activeGoals = goals.where(
      (goal) => goal['isCompleted'] != true,
    ).toList();

    final completedGoals = goals.where(
      (goal) => goal['isCompleted'] == true,
    ).toList();

    return ValueListenableBuilder<Box<dynamic>>(
      valueListenable:
          Hive.box<dynamic>('savings').listenable(),

      builder: (context, box, child) {
        final savings = totalSavings;

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
  'Birikim Hedeflerim',
  style: AppStyles.mainHeading,
),

            const SizedBox(height: 8),

            const Text(
              'Hayallerine bir adım daha yaklaş.',
              style: TextStyle(
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 20),

            // Ortak birikim kartı.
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
              'Ortak Birikim Bakiyesi',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF59468E),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              currencyFormat.format(savings),
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: Color(0xFF392578),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tüm hedeflerin ortak birikim bakiyesi üzerinden takip edilir.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF59468E),
                height: 1.4,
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

            const SizedBox(height: 20),

            // Yeni hedef oluşturma butonu.
            FilledButton.icon(
              onPressed: isProcessing
                  ? null
                  : () => showGoalDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Yeni Hedef Oluştur'),
            ),

            const SizedBox(height: 24),

            const Text(
              'Aktif Hedeflerim',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            if (activeGoals.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: Text(
                    'Henüz aktif bir hedefin bulunmuyor.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ),

            ...activeGoals.map(
              (goal) => buildGoalCard(goal, savings),
            ),

            const SizedBox(height: 20),

            // Başarılar ve tamamlanan hedefler.
            const Text(
              'Başarılarım',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emoji_events,
                      color: Colors.amber,
                      size: 36,
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${completedGoals.length} '
                            'Hedef Tamamlandı',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            completedGoals.isEmpty
                                ? 'İlk başarın seni bekliyor!'
                                : 'Birikim yolculuğunda '
                                  'ilerlemeye devam et!',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            if (completedGoals.isNotEmpty) ...[
              const Text(
                'Tamamlanan Hedefler',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              ...completedGoals.map(
                (goal) => buildGoalCard(goal, savings),
              ),
            ],
          ],
        );
      },
    );
  }
}



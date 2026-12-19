import 'package:flutter/material.dart';
import 'package:hive_ce/hive.dart';
import '../theme/app_styles.dart';

class AutomationScreen extends StatefulWidget {
  const AutomationScreen({super.key});

  @override
  State<AutomationScreen> createState() =>
      _AutomationScreenState();
}

class _AutomationScreenState extends State<AutomationScreen> {
 
final List<Map<String, dynamic>> savingsRules = [];
final List<Map<String, dynamic>> budgetAlertRules = [];

  Box<dynamic>? _rulesBox;
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadRules();
  }

  Future<void> _loadRules() async {
    try {
      final box = await Hive.openBox<dynamic>('flowmoney_automation_rules');
      final savedSavings = box.get('savingsRules', defaultValue: <dynamic>[]);
      final savedAlerts = box.get('budgetAlertRules', defaultValue: <dynamic>[]);
      if (!mounted) return;
      setState(() {
        _rulesBox = box;
        savingsRules
          ..clear()
          ..addAll((savedSavings as List).map(
            (item) => Map<String, dynamic>.from(item as Map),
          ));
        budgetAlertRules
          ..clear()
          ..addAll((savedAlerts as List).map(
            (item) => Map<String, dynamic>.from(item as Map),
          ));
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Otomasyonlar yüklenemedi: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _saveRules() async {
    final box = _rulesBox;
    if (box == null) return;
    try {
      await box.put('savingsRules',
          savingsRules.map((rule) => Map<String, dynamic>.from(rule)).toList());
      await box.put('budgetAlertRules',
          budgetAlertRules.map((rule) => Map<String, dynamic>.from(rule)).toList());
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Otomasyon kaydedilemedi: $error')),
      );
    }
  }


void showSavingsRuleDialog() {
  final nameController = TextEditingController();
  final percentageController = TextEditingController();

  String selectedIncomeCategory = 'Maaş';
  bool isActive = true;

  showDialog(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Gelirden Otomatik Birikim'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Kural Adı',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  DropdownButtonFormField<String>(
                  
                     menuMaxHeight: 220,
                    initialValue: selectedIncomeCategory,
                    decoration: const InputDecoration(
                      labelText: 'Gelir Kategorisi',
                      border: OutlineInputBorder(),
                    ),
                    items: [
  'Maaş',
  'Burs',
  'Ek Gelir',
  'Kira',
  'Harçlık',
  'Diğer',
]
                        .map(
                          (category) => DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedIncomeCategory = value;
                        });
                      }
                    },
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    controller: percentageController,
                    keyboardType:
                        const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Birikim Yüzdesi',
                      hintText: 'Örn: 10',
                      suffixText: '%',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 12),

                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Kural Aktif'),
                    value: isActive,
                    onChanged: (value) {
                      setDialogState(() {
                        isActive = value;
                      });
                    },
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
              
ElevatedButton(
  onPressed: () {
    final ruleName = nameController.text.trim();

    final percentage = double.tryParse(
      percentageController.text.trim().replaceAll(',', '.'),
    );

    if (ruleName.isEmpty ||
        percentage == null ||
        !percentage.isFinite ||
        percentage <= 0 ||
        percentage > 100) {
      ScaffoldMessenger.of(this.context).showSnackBar(
        const SnackBar(
          content: Text(
            'Lütfen geçerli bir kural adı ve yüzde giriniz.',
          ),
        ),
      );
      return;
    }

    setState(() {
      savingsRules.add({
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'name': ruleName,
        'category': selectedIncomeCategory,
        'percentage': percentage,
        'isActive': isActive,
      });
    });
    _saveRules();

    Navigator.pop(dialogContext);
  },
  child: const Text('Kaydet'),
),

            ],
          );
        },
      );
    },
  );
    
}

void showBudgetAlertDialog() {
  final TextEditingController alertPercentageController =
    TextEditingController();

final TextEditingController alertNameController =
    TextEditingController();

String? selectedBudgetCategory;
   
  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Bütçe Limiti Uyarısı'),
        
content: Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    const Text(
      'Kural Adı',
      style: TextStyle(fontWeight: FontWeight.bold),
    ),
    const SizedBox(height: 8),
    TextField(
      controller: alertNameController,
      decoration: const InputDecoration(
        border: OutlineInputBorder(),
        hintText: 'Örn: Market Harcama Uyarısı',
      ),
    ),

const SizedBox(height: 16),

const Text(
  'Bütçe Kategorisi',
  style: TextStyle(fontWeight: FontWeight.bold),
),

const SizedBox(height: 8),

DropdownButtonFormField<String>(
  menuMaxHeight: 220,
  decoration: const InputDecoration(
    border: OutlineInputBorder(),
    hintText: 'Kategori seçiniz',
  ),
  items: const [
  DropdownMenuItem(value: 'Market', child: Text('Market')),
  DropdownMenuItem(value: 'Kira', child: Text('Kira')),
  DropdownMenuItem(value: 'Ulaşım', child: Text('Ulaşım')),
  DropdownMenuItem(value: 'Yemek', child: Text('Yemek')),
  DropdownMenuItem(value: 'Tatil', child: Text('Tatil')),
  DropdownMenuItem(value: 'Eğlence', child: Text('Eğlence')),
  DropdownMenuItem(value: 'Fatura', child: Text('Fatura')),
  DropdownMenuItem(value: 'Alışveriş', child: Text('Alışveriş')),
  DropdownMenuItem(value: 'Diğer', child: Text('Diğer')),
],
  onChanged: (value) {
  selectedBudgetCategory = value;
},
),
const SizedBox(height: 16),

const Text(
  'Uyarı Eşiği (%)',
  style: TextStyle(fontWeight: FontWeight.bold),
),

const SizedBox(height: 8),

TextFormField(
  controller: alertPercentageController,
  keyboardType: TextInputType.number,
  decoration: const InputDecoration(
    border: OutlineInputBorder(),
    hintText: 'Örn: 80',
    suffixText: '%',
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
    final String ruleName = alertNameController.text.trim();
    final double? threshold =
        double.tryParse(alertPercentageController.text.trim());

    if (ruleName.isEmpty ||
        selectedBudgetCategory == null ||
        threshold == null ||
        !threshold.isFinite ||
        threshold <= 0 ||
        threshold > 100) {
      ScaffoldMessenger.of(this.context).showSnackBar(
        const SnackBar(
          content: Text(
            'Lütfen kural adı, kategori ve 1-100 arasında bir uyarı yüzdesi giriniz.',
          ),
        ),
      );
      return;
    }

    
setState(() {
  budgetAlertRules.add({
    'name': ruleName,
    'category': selectedBudgetCategory!,
    'threshold': threshold,
    'isActive': true,
  });
});
_saveRules();

Navigator.pop(context);

  },
  child: const Text('Kaydet'),
),

        ],
      );
    },
  );
}

@override
Widget build(BuildContext context) {
  if (_isLoading) {
    return const Center(child: CircularProgressIndicator());
  }
  if (_loadError != null) {
    return Center(child: Text(_loadError!));
  }
  return Padding(
  padding: const EdgeInsets.all(16),
  child: ListView(
    children: [
       const Text(
  'Otomasyonlarım',
  style: AppStyles.mainHeading,
),

        const SizedBox(height: 8),

        const Text(
          'Finansal işlemlerini kendi kurallarınla yönet.',
          style: TextStyle(color: Colors.grey),
        ),

        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                builder: (context) {
                  return SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const ListTile(
                          title: Text(
                            'Otomasyon Türü Seç',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        ListTile(
                          leading: const Icon(
  Icons.monetization_on,
  color: Color(0xFFE5AA25),
),
                          title: const Text(
                            'Gelirden Otomatik Birikim',
                          ),
                          subtitle: const Text(
                            'Gelirinin belirli bir yüzdesini biriktir.',
                          ),
                          onTap: () {
  Navigator.pop(context);

  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) {
      showSavingsRuleDialog();
    }
  });
},
                        ),

                        ListTile(
                          leading: const Icon(Icons.notifications_active),
                          title: const Text(
                            'Bütçe Limiti Uyarısı',
                          ),
                          subtitle: const Text(
                            'Harcama limitine yaklaştığında uyarı al.',
                          ),
                          onTap: () {
  Navigator.pop(context);

  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) {
      showBudgetAlertDialog();
    }
  });
},
                        ),

                        const SizedBox(height: 16),
                      ],
                    ),
                  );
                },
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('Yeni Otomasyon Oluştur'),
          ),
        ),

        const SizedBox(height: 24),

       
if (savingsRules.isEmpty && budgetAlertRules.isEmpty)
          const Center(
            child: Text(
              'Henüz otomasyon oluşturulmadı.',
              style: TextStyle(color: Colors.grey),
            ),
          ),

        ...savingsRules.map((rule) {
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
  Icons.monetization_on,
  color: Color(0xFFE5AA25),
),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rule['name'] as String,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Switch(
                        value: rule['isActive'] as bool,
                        onChanged: (value) {
                          setState(() {
                            rule['isActive'] = value;
                          });
                          _saveRules();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Gelir Kategorisi: ${rule['category']}'),
                  const SizedBox(height: 4),
                  Text('Birikim Oranı: %${rule['percentage']}'),
                  const SizedBox(height: 8),
IconButton(
  icon: const Icon(
    Icons.edit_outlined,
    color: Colors.deepPurple,
  ),
  tooltip: 'Otomasyonu Düzenle',
  onPressed: () {
    final nameController = TextEditingController(
      text: rule['name'] as String,
    );

    final percentageController = TextEditingController(
      text: rule['percentage'].toString(),
    );

    String selectedCategory = rule['category'] as String;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Birikim Kuralını Düzenle'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Kural Adı',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      menuMaxHeight: 220,
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Gelir Kategorisi',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        'Maaş',
                        'Burs',
                        'Ek Gelir',
                        'Kira',
                        'Harçlık',
                        'Diğer',
                      ].map((category) {
                        return DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedCategory = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: percentageController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Birikim Yüzdesi',
                        suffixText: '%',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name = nameController.text.trim();
                    final percentage = double.tryParse(
                      percentageController.text
                          .trim()
                          .replaceAll(',', '.'),
                    );

                    if (name.isEmpty ||
                        percentage == null ||
                        !percentage.isFinite ||
                        percentage <= 0 ||
                        percentage > 100) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Geçerli bir kural adı ve 1-100 arasında yüzde giriniz.',
                          ),
                        ),
                      );
                      return;
                    }

                    setState(() {
                      rule['name'] = name;
                      rule['category'] = selectedCategory;
                      rule['percentage'] = percentage;
                    });

                    _saveRules();
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Güncelle'),
                ),
              ],
            );
          },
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
  tooltip: 'Otomasyonu Sil',
  onPressed: () async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Otomasyonu Sil'),
          content: const Text(
            'Bu otomasyon kuralını silmek istediğinize emin misiniz?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Vazgeç'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Sil'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true || !mounted) return;

    setState(() {
      savingsRules.remove(rule);
    });

    await _saveRules();
  },
),
                  const SizedBox(height: 4),
                  Text(
                    (rule['isActive'] as bool) ? 'Aktif' : 'Pasif',
                    style: TextStyle(
                      color: (rule['isActive'] as bool)
                          ? Colors.green
                          : Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 10),

Container(
  width: double.infinity,
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(
    color: const Color(0xFFF1EDFC),
    borderRadius: BorderRadius.circular(10),
  ),
  child: const Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        Icons.info_outline,
        color: Color(0xFF7955D9),
        size: 18,
      ),
      SizedBox(width: 8),
      Expanded(
        child: Text(
          'Bu otomasyon yalnızca yeni eklenen gelirlerde çalışır. Geçmiş gelirleri etkilemez.',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF392779),
            height: 1.4,
          ),
        ),
      ),
    ],
  ),
),
                ],
              ),
            ),
          );
        }),

        ...budgetAlertRules.map((rule) {
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.notifications_active,
                        color: Color(0xFFE5AA25),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rule['name'] as String,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Switch(
                        value: rule['isActive'] as bool,
                        onChanged: (value) {
                          setState(() {
                            rule['isActive'] = value;
                          });
                          _saveRules();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Bütçe Kategorisi: ${rule['category']}'),
                  const SizedBox(height: 4),
                  Text('Uyarı Eşiği: %${rule['threshold']}'),
                  const SizedBox(height: 8),
IconButton(
  icon: const Icon(
    Icons.edit_outlined,
    color: Colors.deepPurple,
  ),
  tooltip: 'Otomasyonu Düzenle',
  onPressed: () {
    final nameController = TextEditingController(
      text: rule['name'] as String,
    );

    final thresholdController = TextEditingController(
      text: rule['threshold'].toString(),
    );

    String selectedCategory = rule['category'] as String;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Bütçe Uyarısını Düzenle'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Kural Adı',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      menuMaxHeight: 220,
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Bütçe Kategorisi',
                        border: OutlineInputBorder(),
                      ),
                      items: [
  'Market',
  'Kira',
  'Ulaşım',
  'Yemek',
  'Tatil',
  'Eğlence',
  'Fatura',
  'Alışveriş',
  'Diğer',
].map((category) {
                        return DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedCategory = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: thresholdController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Uyarı Eşiği',
                        suffixText: '%',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name = nameController.text.trim();
                    final threshold = double.tryParse(
                      thresholdController.text
                          .trim()
                          .replaceAll(',', '.'),
                    );

                    if (name.isEmpty ||
                        threshold == null ||
                        !threshold.isFinite ||
                        threshold <= 0 ||
                        threshold > 100) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Geçerli bir kural adı ve 1-100 arasında yüzde giriniz.',
                          ),
                        ),
                      );
                      return;
                    }

                    setState(() {
                      rule['name'] = name;
                      rule['category'] = selectedCategory;
                      rule['threshold'] = threshold;
                    });

                    _saveRules();
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Güncelle'),
                ),
              ],
            );
          },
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
  tooltip: 'Otomasyonu Sil',
  onPressed: () async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Otomasyonu Sil'),
          content: const Text(
            'Bu bütçe uyarısı otomasyonunu silmek istediğinize emin misiniz?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Vazgeç'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Sil'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true || !mounted) return;

    setState(() {
      budgetAlertRules.remove(rule);
    });

    await _saveRules();
  },
),
                  
                  const SizedBox(height: 4),
                  Text(
                    (rule['isActive'] as bool) ? 'Aktif' : 'Pasif',
                    style: TextStyle(
                      color: (rule['isActive'] as bool)
                          ? Colors.green
                          : Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 10),

Container(
  width: double.infinity,
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(
    color: const Color(0xFFF1EDFC),
    borderRadius: BorderRadius.circular(10),
  ),
  child: const Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        Icons.info_outline,
        color: Color(0xFF7955D9),
        size: 18,
      ),
      SizedBox(width: 8),
      Expanded(
        child: Text(
          'Uyarı, Yeni harcamalarınız için belirlenen bütçe eşiğine ulaştığında uyarı alırsınız. Önceden aşılmış eşikler için geriye dönük uyarı verilmez.',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF392779),
            height: 1.4,
          ),
        ),
      ),
    ],
  ),
),
                ],
              ),
            ),
          );
        }),
      ],
    ),
  );
}
}



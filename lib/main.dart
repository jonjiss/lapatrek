import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const LapaTrekApp());
}

class LapaTrekApp extends StatelessWidget {
  const LapaTrekApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ЛапаТрек',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF16A34A)),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class Procedure {
  String id;
  String title;
  String drug;
  int intervalDays;
  DateTime lastDone;
  int remindDaysBefore;
  bool reminderEnabled;

  Procedure({
    required this.id,
    required this.title,
    required this.drug,
    required this.intervalDays,
    required this.lastDone,
    this.remindDaysBefore = 3,
    this.reminderEnabled = true,
  });

  DateTime get nextDue => lastDone.add(Duration(days: intervalDays));

  int get daysLeft {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDue.year, nextDue.month, nextDue.day);
    return due.difference(today).inDays;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'drug': drug,
        'intervalDays': intervalDays,
        'lastDone': lastDone.toIso8601String(),
        'remindDaysBefore': remindDaysBefore,
        'reminderEnabled': reminderEnabled,
      };

  factory Procedure.fromJson(Map<String, dynamic> json) => Procedure(
        id: json['id'],
        title: json['title'],
        drug: json['drug'],
        intervalDays: json['intervalDays'],
        lastDone: DateTime.parse(json['lastDone']),
        remindDaysBefore: json['remindDaysBefore'] ?? 3,
        reminderEnabled: json['reminderEnabled'] ?? true,
      );
}

class SymptomEntry {
  String id;
  DateTime date;
  String category;
  String note;

  SymptomEntry({
    required this.id,
    required this.date,
    required this.category,
    required this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'category': category,
        'note': note,
      };

  factory SymptomEntry.fromJson(Map<String, dynamic> json) => SymptomEntry(
        id: json['id'],
        date: DateTime.parse(json['date']),
        category: json['category'],
        note: json['note'],
      );
}

String fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

String fmtDateTime(DateTime d) =>
    '${fmtDate(d)}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  // Профиль питомца
  String _petName = 'Арчи';
  String _petBreed = 'Собака • Вельш-корги';
  String _petAge = '1 г. 6 мес.';
  double _petWeight = 12.4;
  String _petAllergies = 'Аллергия на куриный белок';
  String _petChip = 'RU-482910';

  List<Procedure> _procedures = [];
  List<SymptomEntry> _symptoms = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    _petWeight = prefs.getDouble('pet_weight') ?? 12.4;

    final procRaw = prefs.getString('procedures');
    if (procRaw != null) {
      final List decoded = jsonDecode(procRaw);
      _procedures = decoded.map((e) => Procedure.fromJson(e)).toList();
    } else {
      final now = DateTime.now();
      _procedures = [
        Procedure(
          id: 'p1',
          title: 'Обработка от иксодовых клещей',
          drug: 'Симпарика (таблетка)',
          intervalDays: 35,
          lastDone: now.subtract(const Duration(days: 35)), // Срок СЕГОДНЯ
          remindDaysBefore: 3,
          reminderEnabled: true,
        ),
        Procedure(
          id: 'p2',
          title: 'Дегельминтизация',
          drug: 'Мильбемакс',
          intervalDays: 90,
          lastDone: now.subtract(const Duration(days: 38)),
          remindDaysBefore: 5,
          reminderEnabled: true,
        ),
        Procedure(
          id: 'p3',
          title: 'Комплексная вакцинация',
          drug: 'Эурикан DHPPI+LR',
          intervalDays: 365,
          lastDone: now.subtract(const Duration(days: 200)),
          remindDaysBefore: 14,
          reminderEnabled: true,
        ),
      ];
    }

    final symRaw = prefs.getString('symptoms');
    if (symRaw != null) {
      final List decoded = jsonDecode(symRaw);
      _symptoms = decoded.map((e) => SymptomEntry.fromJson(e)).toList();
    } else {
      final now = DateTime.now();
      _symptoms = [
        SymptomEntry(
          id: 's1',
          date: now.subtract(const Duration(hours: 4)),
          category: 'ЖКТ / Аппетит',
          note: 'Отказался от утреннего корма, однократная рвота после прогулки. Воду пьёт.',
        ),
        SymptomEntry(
          id: 's2',
          date: now.subtract(const Duration(days: 1, hours: 3)),
          category: 'Активность',
          note: 'На вечерней прогулке был менее активен, чем обычно, быстро устал.',
        ),
      ];
    }

    setState(() => _loaded = true);
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('pet_weight', _petWeight);
    await prefs.setString(
      'procedures',
      jsonEncode(_procedures.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      'symptoms',
      jsonEncode(_symptoms.map((e) => e.toJson()).toList()),
    );
  }

  Procedure? get _nearestProcedure {
    if (_procedures.isEmpty) return null;
    final sorted = [..._procedures]..sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
    return sorted.first;
  }

  List<Procedure> get _activeReminders => _procedures
      .where((p) => p.reminderEnabled && p.daysLeft <= p.remindDaysBefore)
      .toList()
    ..sort((a, b) => a.daysLeft.compareTo(b.daysLeft));

  void _markProcedureDone(Procedure p) {
    setState(() {
      p.lastDone = DateTime.now();
    });
    _saveData();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '«${p.title}» выполнено сегодня. Следующая дата: ${fmtDate(p.nextDue)} (+${p.intervalDays} дн.)',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openEditWeightDialog() {
    final ctrl = TextEditingController(text: _petWeight.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Обновить вес питомца'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Вес, кг',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (val != null && val > 0) {
                setState(() => _petWeight = val);
                _saveData();
                Navigator.pop(ctx);
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _openAddProcedureDialog() {
    final titleCtrl = TextEditingController();
    final drugCtrl = TextEditingController();
    final intervalCtrl = TextEditingController(text: '30');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Новая процедура'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Название', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: drugCtrl,
              decoration: const InputDecoration(labelText: 'Препарат', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: intervalCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Интервал (дней)', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: () {
              final days = int.tryParse(intervalCtrl.text) ?? 30;
              if (titleCtrl.text.trim().isNotEmpty) {
                setState(() {
                  _procedures.add(Procedure(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    title: titleCtrl.text.trim(),
                    drug: drugCtrl.text.trim().isEmpty ? 'Не указан' : drugCtrl.text.trim(),
                    intervalDays: days,
                    lastDone: DateTime.now(),
                  ));
                });
                _saveData();
                Navigator.pop(ctx);
              }
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
  }

  void _openAddSymptomSheet() {
    String category = 'ЖКТ / Аппетит';
    final noteCtrl = TextEditingController();
    const categories = ['ЖКТ / Аппетит', 'Активность', 'Кожа / Шерсть', 'Другое'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Новый симптом', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categories
                    .map((c) => ChoiceChip(
                          label: Text(c),
                          selected: category == c,
                          onSelected: (_) => setModalState(() => category = c),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Короткая заметка для врача',
                  hintText: 'Например: отказался от еды, воду пьёт',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (noteCtrl.text.trim().isNotEmpty) {
                      setState(() {
                        _symptoms.insert(
                          0,
                          SymptomEntry(
                            id: DateTime.now().millisecondsSinceEpoch.toString(),
                            date: DateTime.now(),
                            category: category,
                            note: noteCtrl.text.trim(),
                          ),
                        );
                      });
                      _saveData();
                      Navigator.pop(ctx);
                    }
                  },
                  child: const Text('Сохранить запись'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _buildDoctorSummary() {
    final buf = StringBuffer();
    buf.writeln('СВОДКА ДЛЯ ВЕТЕРИНАРА — $_petName');
    buf.writeln('$_petBreed, $_petAge, вес: ${_petWeight.toStringAsFixed(1)} кг');
    buf.writeln('Чип / ветпаспорт: $_petChip');
    buf.writeln('Особенности и аллергии: $_petAllergies');
    buf.writeln('');
    buf.writeln('ПРОФИЛАКТИКА И ПРИВИВКИ:');
    for (final p in _procedures) {
      buf.writeln(
          '• ${p.title} (${p.drug}) — выполнено ${fmtDate(p.lastDone)}, след. ${fmtDate(p.nextDue)}');
    }
    buf.writeln('');
    buf.writeln('СИМПТОМЫ И НАБЛЮДЕНИЯ (${_symptoms.length}):');
    for (final s in _symptoms) {
      buf.writeln('• ${fmtDateTime(s.date)} [${s.category}]: ${s.note}');
    }
    return buf.toString();
  }

  Widget _buildProfileTab() {
    final nearest = _nearestProcedure;
    final reminders = _activeReminders;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (reminders.isNotEmpty)
          Card(
            color: Colors.amber.shade100,
            child: ListTile(
              leading: const Icon(Icons.notifications_active, color: Colors.deepOrange),
              title: Text(
                'Напоминание: ${reminders.length} срочн. процедур(ы)',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                reminders.map((r) => '${r.title} (${r.daysLeft <= 0 ? 'СЕГОДНЯ' : 'через ${r.daysLeft} дн.'})').join(', '),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => setState(() => _selectedIndex = 1),
            ),
          ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 32,
                  child: Icon(Icons.pets, size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_petName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      Text(_petBreed),
                      Text('Возраст: $_petAge • Вес: ${_petWeight.toStringAsFixed(1)} кг',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('Чип: $_petChip', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
            title: const Text('Особенности и аллергии', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(_petAllergies),
          ),
        ),
        const SizedBox(height: 12),
        if (nearest != null)
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _selectedIndex = 1),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Ближайшая процедура (нажмите →)',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(nearest.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    Text('Препарат: ${nearest.drug} • интервал ${nearest.intervalDays} дн.'),
                    const SizedBox(height: 8),
                    Chip(
                      label: Text(
                        nearest.daysLeft <= 0
                            ? 'Срок: СЕГОДНЯ'
                            : 'Через ${nearest.daysLeft} дн. (${fmtDate(nearest.nextDue)})',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _openEditWeightDialog,
          icon: const Icon(Icons.edit),
          label: const Text('Обновить вес питомца'),
        ),
      ],
    );
  }

  Widget _buildTrackerTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ..._procedures.map((p) {
          final isDue = p.daysLeft <= 0;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(p.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                      IconButton(
                        tooltip: 'Напоминание',
                        icon: Icon(
                          p.reminderEnabled ? Icons.notifications_active : Icons.notifications_off,
                          color: p.reminderEnabled ? Colors.green : Colors.grey,
                        ),
                        onPressed: () {
                          setState(() => p.reminderEnabled = !p.reminderEnabled);
                          _saveData();
                        },
                      ),
                    ],
                  ),
                  Text('Препарат: ${p.drug} (интервал ${p.intervalDays} дн.)'),
                  const SizedBox(height: 4),
                  Text('Выполнено: ${fmtDate(p.lastDone)}'),
                  Text(
                    isDue
                        ? 'Срок: СЕГОДНЯ (${fmtDate(p.nextDue)})'
                        : 'Следующая дата: ${fmtDate(p.nextDue)} (осталось ${p.daysLeft} дн.)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isDue ? Colors.red.shade700 : Colors.green.shade800,
                    ),
                  ),
                  if (p.reminderEnabled)
                    Text('Напоминание включено: за ${p.remindDaysBefore} дн. до срока',
                        style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _markProcedureDone(p),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Отметить «Выполнено»'),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: _openAddProcedureDialog,
          icon: const Icon(Icons.add),
          label: const Text('Добавить новую процедуру'),
        ),
      ],
    );
  }

  Widget _buildSymptomsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _openAddSymptomSheet,
            icon: const Icon(Icons.add),
            label: const Text('Добавить симптом'),
          ),
        ),
        const SizedBox(height: 12),
        if (_symptoms.isEmpty)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Записей пока нет'))),
        ..._symptoms.map((s) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Chip(label: Text(s.category), visualDensity: VisualDensity.compact),
                    Text(fmtDateTime(s.date), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(s.note, style: const TextStyle(fontSize: 14, color: Colors.black87)),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildDoctorTab() {
    final summary = _buildDoctorSummary();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Готовый отчёт для приёма в клинике:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText(summary, style: const TextStyle(fontSize: 13.5, height: 1.4)),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: summary));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Сводка скопирована в буфер обмена'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            icon: const Icon(Icons.copy),
            label: const Text('Скопировать сводку для врача'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      'ЛапаТрек • Профиль',
      'Трекер процедур',
      'Журнал симптомов',
      'Сводка для врача',
    ];
    final pages = [
      _buildProfileTab(),
      _buildTrackerTab(),
      _buildSymptomsTab(),
      _buildDoctorTab(),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(titles[_selectedIndex])),
      body: _loaded ? pages[_selectedIndex] : const Center(child: CircularProgressIndicator()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.pets), label: 'Профиль'),
          NavigationDestination(icon: Icon(Icons.event_available), label: 'Трекер'),
          NavigationDestination(icon: Icon(Icons.list_alt), label: 'Симптомы'),
          NavigationDestination(icon: Icon(Icons.medical_information), label: 'Врачу'),
        ],
      ),
    );
  }
}
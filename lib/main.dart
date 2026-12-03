import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const bg = Color(0xFF0B0F19), card = Color(0xFF131A2A), line = Color(0xFF1E293B);
const cyan = Color(0xFF06B6D4), grey = TextStyle(color: Colors.white54, fontSize: 12);
const bold = TextStyle(fontWeight: FontWeight.bold);
const days = ['الأحد', 'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس'];

Map<String, String> cls(String time, String subject, String type, String room, String building, String prof) =>
    {'time': time, 'subject': subject, 'type': type, 'room': room, 'building': building, 'prof': prof};

Map<String, dynamic> seed() => {
      'name': 'ياسين',
      'budget': 10000,
      'schedule': {
        'الأحد': [
          cls('08:30 - 10:00', 'Algorithmique 3', 'Cours', 'مدرج B', 'المبنى الرئيسي', 'د. منصوري'),
          cls('10:30 - 12:00', 'Analyse 3', 'TD', 'قاعة 14', 'جناح B', 'د. بن علي'),
          cls('13:30 - 15:00', 'Architecture des Ordinateurs', 'TP', 'مخبر 03', 'الإعلام الآلي', 'أ. قادري'),
        ],
        'الإثنين': [
          cls('09:00 - 10:30', "Systèmes d'Information", 'Cours', 'مدرج A', 'المبنى الرئيسي', 'د. مرابط'),
          cls('11:00 - 12:30', 'Algorithmique 3', 'TP', 'مخبر 01', 'الإعلام الآلي', 'أ. سعيدي'),
        ],
        'الثلاثاء': [
          cls('08:30 - 10:00', 'Analyse 3', 'Cours', 'مدرج B', 'المبنى الرئيسي', 'د. بن علي'),
          cls('10:30 - 12:00', 'Probabilités & Stat', 'TD', 'قاعة 08', 'جناح A', 'أ. حمداني'),
        ],
        'الأربعاء': [cls('10:00 - 11:30', "Systèmes d'Information", 'TD', 'قاعة 11', 'جناح B', 'د. مرابط')],
        'الخميس': [cls('09:00 - 11:00', 'Anglais Technique', 'TD', 'قاعة 05', 'جناح اللغات', 'أ. زروقي')],
      },
      'tasks': [
        {'text': 'حل سلسلة تمارين Analyse 3', 'done': false, 'urgent': true},
        {'text': 'تحضير كود TP الخوارزميات', 'done': false, 'urgent': true},
      ],
      'files': [],
      'cats': ['أكل ومشروبات', 'نقل ومواصلات', 'طباعة ودراسة'],
      'expenses': [
        {'title': 'اشتراك النقل الجامعي', 'amount': 1200, 'cat': 'نقل ومواصلات', 'date': '2026-11-25'},
      ],
    };

class Store extends ChangeNotifier {
  late SharedPreferences p;
  late Map<String, dynamic> d;
  String get key => p.getString('key') ?? '';
  Future<void> load() async {
    p = await SharedPreferences.getInstance();
    final raw = p.getString('data');
    d = raw == null ? seed() : jsonDecode(raw) as Map<String, dynamic>;
  }

  void save() {
    p.setString('data', jsonEncode(d));
    notifyListeners();
  }

  List get tasks => d['tasks'];
  List get files => d['files'];
  List get expenses => d['expenses'];
  List get cats => d['cats'];
  List day(String n) => d['schedule'][n] ?? [];
  int get spent => expenses.fold<int>(0, (a, e) => a + (e['amount'] as int));
}

final s = Store();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await s.load();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext c) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'مساعد الطالب',
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData.dark(useMaterial3: true).copyWith(
          scaffoldBackgroundColor: bg,
          colorScheme: const ColorScheme.dark(primary: Color(0xFF3B82F6), secondary: Color(0xFF8B5CF6)),
        ),
        home: const Home(),
      );
}

Widget box(Widget child) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16), border: Border.all(color: line)),
    child: child);

Widget h(String t) =>
    Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(t, style: bold.copyWith(fontSize: 14)));

Future<String?> ask(BuildContext c, String title) {
  final t = TextEditingController();
  return showDialog<String>(
      context: c,
      builder: (d) => AlertDialog(
            title: Text(title),
            content: TextField(controller: t, autofocus: true),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(d, t.text), child: const Text('حفظ')),
            ],
          ));
}

Widget classCard(Map k, {VoidCallback? onLong}) {
  final col = {'Cours': Colors.blue, 'TD': Colors.purple, 'TP': Colors.green}[k['type']] ?? Colors.grey;
  return GestureDetector(
      onLongPress: onLong,
      child: box(Row(children: [
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: col.withOpacity(.2), borderRadius: BorderRadius.circular(8)),
            child: Text('${k['type']}', style: TextStyle(color: col, fontWeight: FontWeight.bold))),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${k['subject']}', style: bold),
          Text('${k['room']} • ${k['prof']}', style: grey),
        ])),
        Text('${k['time']}', style: grey),
      ])));
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _H();
}

class _H extends State<Home> {
  int i = 0;
  @override
  Widget build(BuildContext c) {
    final pages = [Dash(go: (n) => setState(() => i = n)), const Sched(), const Files(), const Wallet(), const Chat()];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: i, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => setState(() => i = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.calendar_month_rounded), label: 'الجدول'),
          NavigationDestination(icon: Icon(Icons.folder_rounded), label: 'ملفات TD'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_rounded), label: 'المصاريف'),
          NavigationDestination(icon: Icon(Icons.smart_toy_rounded), label: 'المساعد'),
        ],
      ),
    );
  }
}

// ---------- 1. Dashboard ----------
class Dash extends StatelessWidget {
  final void Function(int) go;
  const Dash({super.key, required this.go});

  Map? next() {
    final n = DateTime.now();
    final name = {7: 'الأحد', 1: 'الإثنين', 2: 'الثلاثاء', 3: 'الأربعاء', 4: 'الخميس'}[n.weekday];
    if (name == null) return null;
    for (final k in s.day(name)) {
      try {
        final st = (k['time'] as String).split(' - ')[0].split(':');
        if (int.parse(st[0]) * 60 + int.parse(st[1]) > n.hour * 60 + n.minute) return k;
      } catch (_) {}
    }
    return null;
  }

  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: s,
      builder: (_, __) {
        final k = next();
        final todo = s.tasks.where((t) => t['done'] != true).toList();
        return ListView(padding: const EdgeInsets.all(16), children: [
          Text('مرحباً ${s.d['name']} 👋', style: bold.copyWith(fontSize: 20)),
          h('الحصة القادمة'),
          if (k != null)
            Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF4338CA)]),
                    borderRadius: BorderRadius.circular(16)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${k['type']} • ${k['room']}', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                  Text('${k['subject']}', style: bold.copyWith(fontSize: 18)),
                  Text('${k['prof']} • ${k['building']}  |  ${k['time']}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]))
          else
            box(const Text('لا توجد حصص قادمة اليوم')),
          GestureDetector(
              onTap: () => go(2),
              child: box(Row(children: [
                const Icon(Icons.folder_rounded, color: cyan),
                const SizedBox(width: 12),
                const Expanded(child: Text('ملفات TD المحلية (بدون إنترنت)', style: bold)),
                Text('${s.files.length}', style: bold.copyWith(fontSize: 22, color: cyan)),
              ]))),
          h('المهام العاجلة'),
          if (todo.isEmpty) box(const Text('لا توجد مهام 🎉')),
          ...todo.take(3).map((t) => box(Text('${t['text']}'))),
        ]);
      });
}

// ---------- 2. Schedule & tasks ----------
class Sched extends StatefulWidget {
  const Sched({super.key});
  @override
  State<Sched> createState() => _S();
}

class _S extends State<Sched> {
  String day0 = days[0];
  final tc = TextEditingController();

  Future<void> addClass() async {
    final f = List.generate(5, (_) => TextEditingController());
    const labels = ['المادة', 'التوقيت (10:30 - 12:00)', 'النوع (Cours / TD / TP)', 'القاعة', 'الأستاذ'];
    final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
              title: Text('حصة جديدة - $day0'),
              content: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < 5; i++) TextField(controller: f[i], decoration: InputDecoration(labelText: labels[i])),
              ])),
              actions: [
                TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
                FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('حفظ')),
              ],
            ));
    if (ok == true && f[0].text.trim().isNotEmpty) {
      (s.d['schedule'][day0] as List).add(cls(f[1].text, f[0].text, f[2].text, f[3].text, '', f[4].text));
      s.save();
    }
  }

  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: s,
      builder: (_, __) {
        final list = s.day(day0);
        return ListView(padding: const EdgeInsets.all(16), children: [
          h('الجدول الأسبوعي'),
          Wrap(spacing: 6, children: [
            for (final d in days) ChoiceChip(label: Text(d), selected: d == day0, onSelected: (_) => setState(() => day0 = d)),
          ]),
          const SizedBox(height: 10),
          for (final k in list) classCard(k, onLong: () { list.remove(k); s.save(); }),
          if (list.isEmpty) box(const Text('لا توجد حصص')),
          TextButton.icon(onPressed: addClass, icon: const Icon(Icons.add), label: const Text('إضافة حصة (اضغط مطولاً للحذف)')),
          h('الواجبات والمهام'),
          Row(children: [
            Expanded(child: TextField(controller: tc, decoration: const InputDecoration(hintText: 'أضف واجباً جديداً...'))),
            IconButton.filled(
                onPressed: () {
                  if (tc.text.trim().isEmpty) return;
                  s.tasks.insert(0, {'text': tc.text.trim(), 'done': false, 'urgent': true});
                  tc.clear();
                  s.save();
                },
                icon: const Icon(Icons.add)),
          ]),
          for (final t in List.of(s.tasks))
            Dismissible(
                key: ValueKey(t),
                onDismissed: (_) { s.tasks.remove(t); s.save(); },
                child: CheckboxListTile(
                    value: t['done'] == true,
                    title: Text('${t['text']}', style: TextStyle(decoration: t['done'] == true ? TextDecoration.lineThrough : null)),
                    onChanged: (v) { t['done'] = v; s.save(); })),
        ]);
      });
}

// ---------- 3. Offline PDF library ----------
class Files extends StatelessWidget {
  const Files({super.key});

  Future<void> pick() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    if (r == null || r.files.single.path == null) return;
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/TD_Docs');
    await dir.create(recursive: true);
    final name = r.files.single.name;
    final dst = await File(r.files.single.path!).copy('${dir.path}/$name');
    s.files.removeWhere((f) => f['name'] == name);
    s.files.insert(0, {'name': name, 'path': dst.path, 'size': await dst.length(), 'date': DateTime.now().toString().substring(0, 16)});
    s.save();
  }

  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: s,
      builder: (_, __) => ListView(padding: const EdgeInsets.all(16), children: [
            box(const Row(children: [
              Icon(Icons.wifi_off_rounded, color: Colors.greenAccent),
              SizedBox(width: 10),
              Expanded(child: Text('متاح بدون إنترنت - مجلد TD_Docs داخل التطبيق', style: TextStyle(fontSize: 12))),
            ])),
            FilledButton.icon(onPressed: pick, icon: const Icon(Icons.file_upload_rounded), label: const Text('رفع ملف PDF للمجلد المحلي')),
            const SizedBox(height: 12),
            if (s.files.isEmpty) box(const Text('لا توجد ملفات بعد')),
            for (final f in List.of(s.files))
              box(Row(children: [
                const Icon(Icons.picture_as_pdf_rounded, color: Colors.redAccent),
                const SizedBox(width: 10),
                Expanded(
                    child: GestureDetector(
                        onTap: () => OpenFilex.open(f['path']),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${f['name']}', style: bold, overflow: TextOverflow.ellipsis),
                          Text('${((f['size'] as int) / 1048576).toStringAsFixed(1)} MB • ${f['date']}', style: grey),
                        ]))),
                IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () { try { File(f['path']).deleteSync(); } catch (_) {} s.files.remove(f); s.save(); }),
              ])),
          ]));
}

// ---------- 4. Wallet ----------
class Wallet extends StatefulWidget {
  const Wallet({super.key});
  @override
  State<Wallet> createState() => _W();
}

class _W extends State<Wallet> {
  final t = TextEditingController(), a = TextEditingController();
  String? cat;

  @override
  Widget build(BuildContext c) => ListenableBuilder(
      listenable: s,
      builder: (_, __) {
        final budget = s.d['budget'] as int;
        final cur = s.cats.contains(cat) ? cat! : s.cats.first as String;
        return ListView(padding: const EdgeInsets.all(16), children: [
          GestureDetector(
              onTap: () async {
                final v = int.tryParse(await ask(c, 'الميزانية الشهرية (د.ج)') ?? '');
                if (v != null) { s.d['budget'] = v; s.save(); }
              },
              child: box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('المبلغ المتبقي (اضغط لتعديل الميزانية)', style: grey),
                Text('${budget - s.spent} د.ج', style: bold.copyWith(fontSize: 26, color: Colors.greenAccent)),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: (s.spent / budget).clamp(0, 1).toDouble(), minHeight: 8, borderRadius: BorderRadius.circular(8)),
                const SizedBox(height: 4),
                Text('المصروف: ${s.spent} د.ج', style: grey),
              ]))),
          Row(children: [
            h('الفئات'),
            const Spacer(),
            TextButton(
                onPressed: () async {
                  final v = (await ask(c, 'اسم الفئة'))?.trim();
                  if (v != null && v.isNotEmpty && !s.cats.contains(v)) { s.cats.add(v); s.save(); }
                },
                child: const Text('فئة +')),
          ]),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final k in s.cats)
              Chip(label: Text('$k: ${s.expenses.where((e) => e['cat'] == k).fold<int>(0, (x, e) => x + (e['amount'] as int))}')),
          ]),
          h('تسجيل مصروف'),
          box(Column(children: [
            TextField(controller: t, decoration: const InputDecoration(labelText: 'البيان')),
            TextField(controller: a, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ (د.ج)')),
            DropdownButton<String>(
                value: cur,
                isExpanded: true,
                items: [for (final k in s.cats) DropdownMenuItem(value: k as String, child: Text(k))],
                onChanged: (v) => setState(() => cat = v)),
            FilledButton(
                onPressed: () {
                  final v = int.tryParse(a.text);
                  if (t.text.trim().isEmpty || v == null) return;
                  s.expenses.insert(0, {'title': t.text.trim(), 'amount': v, 'cat': cur, 'date': DateTime.now().toString().substring(0, 10)});
                  t.clear(); a.clear();
                  s.save();
                },
                child: const Text('حفظ')),
          ])),
          h('آخر المصاريف (اضغط مطولاً للحذف)'),
          for (final e in List.of(s.expenses))
            GestureDetector(
                onLongPress: () { s.expenses.remove(e); s.save(); },
                child: box(Row(children: [
                  Expanded(child: Text('${e['title']}\n${e['cat']} • ${e['date']}', style: const TextStyle(fontSize: 13))),
                  Text('-${e['amount']}', style: bold.copyWith(color: Colors.pinkAccent)),
                ]))),
        ]);
      });
}

// ---------- 5. AI assistant (Groq) ----------
class Chat extends StatefulWidget {
  const Chat({super.key});
  @override
  State<Chat> createState() => _C();
}

class _C extends State<Chat> {
  final msgs = <Map<String, String>>[
    {'r': 'ai', 'm': 'مرحباً! أنا مساعدك الدراسي. أعرف جدولك، مهامك، ميزانيتك وأسماء ملفاتك. اسألني أو قل: أضف مهمة...'}
  ];
  final ctl = TextEditingController(), sc = ScrollController();
  bool busy = false;

  Future<void> setKey() async {
    final k = (await ask(context, 'مفتاح Groq API'))?.trim();
    if (k != null && k.isNotEmpty) await s.p.setString('key', k);
  }

  Future<void> send(String q) async {
    q = q.trim();
    if (q.isEmpty || busy) return;
    if (s.key.isEmpty) { await setKey(); if (s.key.isEmpty) return; }
    setState(() { msgs.add({'r': 'user', 'm': q}); busy = true; ctl.clear(); });
    String reply;
    try {
      final ctx = jsonEncode({
        'name': s.d['name'], 'schedule': s.d['schedule'], 'tasks': s.tasks,
        'pdf_files': s.files.map((f) => f['name']).toList(),
        'budget': s.d['budget'], 'spent': s.spent, 'expenses': s.expenses,
      });
      final hist = msgs.skip(1).toList();
      final last = hist.length > 10 ? hist.sublist(hist.length - 10) : hist;
      final r = await http
          .post(Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
              headers: {'Authorization': 'Bearer ${s.key}', 'Content-Type': 'application/json'},
              body: jsonEncode({
                'model': 'llama-3.3-70b-versatile',
                'messages': [
                  {
                    'role': 'system',
                    'content': 'You are a helpful student assistant. Answer in the user language (Arabic by default), briefly. '
                        'Student data: $ctx. If the user asks to add a task, include [[ADD_TASK:task text]] in your reply.'
                  },
                  for (final m in last) {'role': m['r'] == 'ai' ? 'assistant' : 'user', 'content': m['m']},
                ]
              }))
          .timeout(const Duration(seconds: 30));
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      reply = r.statusCode == 200 ? j['choices'][0]['message']['content'] : 'خطأ ${r.statusCode}: ${j['error']?['message'] ?? ''}';
    } catch (e) {
      reply = 'تعذر الاتصال بالإنترنت.';
    }
    final re = RegExp(r'\[\[ADD_TASK:(.+?)\]\]');
    for (final m in re.allMatches(reply)) {
      s.tasks.insert(0, {'text': m.group(1)!.trim(), 'done': false, 'urgent': true});
    }
    s.save();
    reply = reply.replaceAll(re, '✅ تمت الإضافة للمهام').trim();
    if (!mounted) return;
    setState(() { msgs.add({'r': 'ai', 'm': reply}); busy = false; });
    await Future.delayed(const Duration(milliseconds: 100));
    if (sc.hasClients) sc.jumpTo(sc.position.maxScrollExtent);
  }

  @override
  Widget build(BuildContext c) {
    const chips = ['ما هي ملفات TD لدي؟', 'متى حصتي القادمة؟', 'حلل مصاريفي'];
    return Column(children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(children: [
            const Icon(Icons.memory, color: Color(0xFF8B5CF6), size: 18),
            const SizedBox(width: 6),
            const Expanded(child: Text('Groq • Llama 3.3 70B', style: grey)),
            IconButton(onPressed: setKey, icon: const Icon(Icons.key_rounded)),
          ])),
      Expanded(
          child: ListView.builder(
              controller: sc,
              padding: const EdgeInsets.all(12),
              itemCount: msgs.length,
              itemBuilder: (_, i) {
                final u = msgs[i]['r'] == 'user';
                return Align(
                    alignment: u ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                    child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(12),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(c).size.width * .8),
                        decoration: BoxDecoration(color: u ? const Color(0xFF2563EB) : card, borderRadius: BorderRadius.circular(16)),
                        child: SelectableText(msgs[i]['m']!, style: const TextStyle(fontSize: 13, height: 1.5))));
              })),
      if (busy) const LinearProgressIndicator(minHeight: 2),
      SizedBox(
          height: 42,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            for (final t in chips) Padding(padding: const EdgeInsets.only(left: 6), child: ActionChip(label: Text(t), onPressed: () => send(t))),
          ])),
      Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            Expanded(child: TextField(controller: ctl, onSubmitted: send, decoration: const InputDecoration(hintText: 'اسأل مساعدك...'))),
            IconButton.filled(onPressed: () => send(ctl.text), icon: const Icon(Icons.send_rounded)),
          ])),
    ]);
  }
}

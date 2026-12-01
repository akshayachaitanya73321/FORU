import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const LoveNotesApp());

const lines = [
  'Are you a campfire? Because you’re hot and I want s’more.',
  'Do you have a map? I keep getting lost in your eyes.',
  'Is your name Wi-Fi? Because I’m feeling a connection.',
  'Are you a magician? Whenever I look at you, everyone else disappears.',
  'Do you believe in love at first sight, or should I walk by again?',
  'You must be tired, because you’ve been running through my mind all day.',
  'If kisses were snowflakes, I’d send you a blizzard.',
  'I’m not a photographer, but I can picture us together.',
  'Are you French? Because Eiffel for you.',
  'You’re the reason my screen time says “texting you.”',
  'If you were a song, you’d be on repeat.',
  'Are you my coffee? Because I need you every morning.',
  'My love for you is like pi: never-ending and a little irrational.',
  'Are you a time traveler? Because I see you in my future.',
  'You had me at “hey.” Honestly, even before that.',
  'If I could rearrange the alphabet, I’d put U and I together.',
  'You’re my favorite notification.',
  'Are you a charger? Because I’m dead without you.',
  'You’re my Dynamite, darling.',
  'Be my Butter, sweetheart. I’ll melt every time.',
  'Do you have a name, or can I call you mine?',
];

const stripes = [
  Color(0xFFFF7AA8), Color(0xFFA77BFF), Color(0xFF5CC8FF), Color(0xFFFFB44C),
  Color(0xFF5FD6A0), Color(0xFFFF7A6B), Color(0xFFC58BFF),
];
const purple = Color(0xFF7B4BD8);

class Note {
  int id;
  String title, body;
  bool pin;
  List<String> photos;
  Note(this.id, this.title, this.body, this.pin, this.photos);
  Map<String, dynamic> toJson() =>
      {'id': id, 't': title, 'b': body, 'pin': pin, 'p': photos};
  factory Note.fromJson(Map<String, dynamic> j) => Note(
      j['id'], j['t'] ?? '', j['b'] ?? '', j['pin'] ?? false,
      List<String>.from(j['p'] ?? []));
}

class LoveNotesApp extends StatelessWidget {
  const LoveNotesApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Love Notes',
        theme: ThemeData(
          colorSchemeSeed: purple,
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF7F2FF),
        ),
        home: const HomePage(),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late SharedPreferences prefs;
  bool ready = false;
  int stage = 0;
  String name = '', line = '';
  List<Note> notes = [];
  List<String> pending = [];
  final nameC = TextEditingController();
  final titleC = TextEditingController();
  final bodyC = TextEditingController();
  final searchC = TextEditingController();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    prefs = await SharedPreferences.getInstance();
    name = prefs.getString('herName') ?? '';
    final raw = prefs.getString('notes');
    if (raw != null) {
      notes = (jsonDecode(raw) as List).map((e) => Note.fromJson(e)).toList();
    }
    final last = prefs.getInt('lastLine') ?? -1;
    int i;
    do {
      i = Random().nextInt(lines.length);
    } while (i == last);
    prefs.setInt('lastLine', i);
    line = lines[i];
    stage = name.isEmpty ? 0 : 2;
    setState(() => ready = true);
  }

  void _persist() =>
      prefs.setString('notes', jsonEncode(notes.map((n) => n.toJson()).toList()));

  Future<void> _pickPhotos() async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 75, maxWidth: 1400);
    if (picked.isEmpty) return;
    final dir = await getApplicationDocumentsDirectory();
    for (var i = 0; i < picked.length; i++) {
      final dest = '${dir.path}/img_${DateTime.now().microsecondsSinceEpoch}_$i.jpg';
      await File(picked[i].path).copy(dest);
      pending.add(dest);
    }
    setState(() {});
  }

  void _saveNote() {
    final t = titleC.text.trim(), b = bodyC.text.trim();
    if (t.isEmpty && b.isEmpty && pending.isEmpty) return;
    notes.add(Note(DateTime.now().millisecondsSinceEpoch, t, b, false, List.of(pending)));
    _persist();
    titleC.clear();
    bodyC.clear();
    pending = [];
    FocusScope.of(context).unfocus();
    setState(() {});
  }

  Future<void> _delete(Note n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this note, darling?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    for (final p in n.photos) {
      try {
        File(p).deleteSync();
      } catch (_) {}
    }
    notes.remove(n);
    _persist();
    setState(() {});
  }

  String _date(int id) {
    final d = DateTime.fromMillisecondsSinceEpoch(id);
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    if (!ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return stage < 2 ? _welcome() : _home();
  }

  Widget _welcome() {
    final first = stage == 0;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2B1055), purple, Color(0xFFE5486F)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(first ? '💜' : '🎂', style: const TextStyle(fontSize: 56)),
                  const SizedBox(height: 8),
                  Text(
                    first ? 'Hey sweetheart 💜' : 'Happy Birthday, $name, my love! 🎂',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    first
                        ? 'I made something special just for you, darling. Tell me your name first?'
                        : 'Today is all about you, my darling. I made this little app just for you: a cozy place for everything on your mind, and a sweet little line from me every day. Borahae 💜',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  if (first)
                    TextField(
                      controller: nameC,
                      textAlign: TextAlign.center,
                      maxLength: 30,
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: 'Your sweet name',
                        counterText: '',
                        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: Colors.white, foregroundColor: purple, padding: const EdgeInsets.all(14)),
                      onPressed: () {
                        if (first) {
                          final v = nameC.text.trim();
                          if (v.isEmpty) return;
                          name = v;
                          prefs.setString('herName', v);
                          setState(() => stage = 1);
                        } else {
                          setState(() => stage = 2);
                        }
                      },
                      child: Text(first ? 'Open my surprise 🎁' : 'Enter 💌'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _home() {
    final q = searchC.text.toLowerCase();
    final shown = notes.where((n) => '${n.title} ${n.body}'.toLowerCase().contains(q)).toList()
      ..sort((a, b) {
        if (a.pin != b.pin) return a.pin ? -1 : 1;
        return b.id.compareTo(a.id);
      });

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('💜 Hey $name, sweetheart',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const Text('💜💜💜💜💜💜💜  Borahae', style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(colors: [purple, Color(0xFFE5486F)]),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('A SWEET LINE FOR YOU, DARLING',
                      style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1)),
                  const SizedBox(height: 8),
                  Text(line,
                      style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w600)),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: line));
                      ScaffoldMessenger.of(context)
                          .showSnackBar(const SnackBar(content: Text('Copied 💜')));
                    },
                    child: const Text('Copy'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    TextField(
                      controller: titleC,
                      decoration: const InputDecoration(hintText: 'Name it, cutie (optional)'),
                    ),
                    TextField(
                      controller: bodyC,
                      minLines: 3,
                      maxLines: 6,
                      decoration: const InputDecoration(hintText: 'Tell me what’s on your heart, sweetheart…'),
                    ),
                    if (pending.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: pending
                              .map((p) => ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Image.file(File(p), width: 64, height: 64, fit: BoxFit.cover),
                                  ))
                              .toList(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickPhotos,
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Add photos'),
                        ),
                        const Spacer(),
                        FilledButton(onPressed: _saveNote, child: const Text('Save it 💜')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: searchC,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search), hintText: 'Find a note, darling…'),
            ),
            const SizedBox(height: 12),
            if (shown.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Nothing here yet, sweetheart. Write your first note 💜',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
              ),
            ...shown.map(_noteCard),
          ],
        ),
      ),
    );
  }

  Widget _noteCard(Note n) {
    return Card(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 6, color: stripes[n.id % stripes.length]),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('${n.pin ? '📌 ' : ''}${n.title.isEmpty ? 'My little note' : n.title}',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        ),
                        InkWell(
                          onTap: () {
                            n.pin = !n.pin;
                            _persist();
                            setState(() {});
                          },
                          child: const Padding(padding: EdgeInsets.all(6), child: Text('📌')),
                        ),
                        InkWell(
                          onTap: () => _delete(n),
                          child: const Padding(padding: EdgeInsets.all(6), child: Text('🗑️')),
                        ),
                      ],
                    ),
                    if (n.body.isNotEmpty)
                      Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(n.body)),
                    ...n.photos.map((p) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(File(p), width: double.infinity, fit: BoxFit.cover),
                          ),
                        )),
                    Text(_date(n.id), style: const TextStyle(fontSize: 11, color: Colors.black45)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

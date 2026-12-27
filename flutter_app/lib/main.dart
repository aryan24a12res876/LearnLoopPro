import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const ink = Color(0xff113b35),
    lime = Color(0xffcded80),
    peach = Color(0xffffb47f),
    paper = Color(0xfff4f5ef);
void main() => runApp(
  MaterialApp(
    title: 'LearnLoop',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(seedColor: ink, primary: ink),
      fontFamilyFallback: const ['Hindi'],
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(60, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    ),
    home: const Studio(),
  ),
);

class Studio extends StatefulWidget {
  const Studio({super.key});
  @override
  State<Studio> createState() => _StudioState();
}

class _StudioState extends State<Studio> {
  bool hi = false, teacher = false, sure = false, busy = false;
  String room = 'MATH',
      token = '',
      error = '',
      hint = '',
      source = '',
      network = '';
  int id = 0, phase = 0, chosen = -1, first = -1, split = 3, epoch = 0;
  Map q = {}, rows = {};
  Timer? clock;
  String t(String a, String b) => hi ? b : a;
  final scroll = ScrollController();
  @override
  void initState() {
    super.initState();
    final r = Uri.base.fragment.toUpperCase();
    if (RegExp(r'^[A-Z0-9]{4,10}$').hasMatch(r)) room = r;
    start();
    clock = Timer.periodic(const Duration(seconds: 5), (_) {
      if (teacher && !busy) refresh();
    });
  }

  @override
  void dispose() {
    clock?.cancel();
    scroll.dispose();
    super.dispose();
  }

  Future<Map> api(String op, [Map values = const {}]) async {
    final res = await http
        .post(
          Uri.base.resolve('/lab'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'room': room,
            'op': op,
            'id': id,
            'hi': hi,
            'first': first,
            ...values,
          }),
        )
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map;
    if (data.containsKey('error')) throw Exception('Request failed');
    return data;
  }

  Future<void> work(Future<void> Function() f) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await f();
      if (scroll.hasClients) scroll.jumpTo(0);
    } catch (_) {
      error = t(
        'Server unavailable. Check the connection and retry.',
        'सर्वर से संपर्क नहीं हुआ। फिर कोशिश करें।',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> start() => work(() async {
    q = await api('start');
    token =
        '${DateTime.now().millisecondsSinceEpoch}${Random.secure().nextInt(1000000000)}';
    first = chosen = -1;
    sure = false;
    phase = 0;
    split = 3;
    source = hint = '';
  });
  Future<void> refresh() async {
    final rev = ++epoch;
    try {
      final result = await api('report');
      if (mounted && rev == epoch)
        setState(() {
          rows = result['rows'];
          network =
              'PostgreSQL • ' +
              t('Updated', 'अपडेट') +
              ' ${TimeOfDay.now().format(context)}';
        });
    } catch (_) {
      if (mounted && rev == epoch)
        setState(
          () => network = t(
            'Refresh failed • stale counts',
            'अपडेट विफल • पुराने आँकड़े',
          ),
        );
    }
  }

  Future<void> explain() async {
    final rev = ++epoch, lang = hi;
    setState(() {
      source = hint = '';
    });
    try {
      final data = await api('coach');
      if (mounted && epoch == rev && lang == hi)
        setState(() {
          hint = data['text'];
          source = data['source'];
        });
    } catch (_) {
      if (mounted && rev == epoch) setState(() => source = 'error');
    }
  }

  void advance() {
    if (phase == 3) {
      id = (id + 2) % 8;
      start();
      return;
    }
    work(() async {
      if (phase == 0) {
        first = chosen;
        phase = 1;
        unawaited(explain());
      } else if (phase == 1) {
        q = await api('next');
        chosen = -1;
        phase = 2;
        split = 3;
        epoch++;
      } else {
        await api('save', {'last': chosen, 'confident': sure, 'token': token});
        phase = 3;
      }
    });
  }

  Future<void> switchRoom() async {
    String temp = room;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Join a classroom', 'कक्षा से जुड़ें')),
        content: TextFormField(
          initialValue: room,
          autofocus: true,
          maxLength: 10,
          onChanged: (s) => temp = s.toUpperCase().trim(),
          decoration: InputDecoration(
            helperText: t(
              '4–10 letters or digits • restarts round',
              '4–10 अंग्रेजी अक्षर या अंक • नया राउंड',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('Cancel', 'वापस')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, temp),
            child: Text(t('Join', 'जुड़ें')),
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    if (!RegExp(r'^[A-Z0-9]{4,10}$').hasMatch(result)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Use 4–10 letters A–Z or digits')),
      );
      return;
    }
    epoch++;
    room = result;
    rows = {};
    network = '';
    id = 0;
    q = {};
    await start();
    if (teacher) refresh();
  }

  Widget txt(
    String s, [
    double size = 16,
    Color c = ink,
    FontWeight w = FontWeight.w600,
  ]) => Text(
    s,
    style: TextStyle(fontSize: size, fontWeight: w, color: c, height: 1.35),
  );
  Widget gap([double n = 14]) => SizedBox(height: n);
  Widget panel(List<Widget> items, {Color color = Colors.white}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: ink.withValues(alpha: 0.07)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items,
    ),
  );
  Widget strip(int n, int green, [int orange = 0]) => SizedBox(
    height: 42,
    child: Row(
      children: List.generate(
        n,
        (i) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: i < green
                  ? lime
                  : i < green + orange
                  ? peach
                  : Colors.white24,
            ),
          ),
        ),
      ),
    ),
  );
  Widget visual() {
    int a = q['a'], b = q['b'], d = q['d'], x = q['x'], y = q['y'];
    bool after = phase.isOdd;
    return panel([
      txt(t('VISUAL LAB', 'चित्र प्रयोगशाला'), 12, lime),
      gap(8),
      txt(
        t('Same whole, different cuts', 'एक पूरी चीज़, अलग हिस्से'),
        23,
        Colors.white,
      ),
      gap(24),
      txt('1/$a' + (after ? '    =    $x/$d' : ''), 18, Colors.white),
      gap(6),
      strip(after ? d : a, after ? x : 1),
      gap(18),
      txt('1/$b' + (after ? '    =    $y/$d' : ''), 18, Colors.white),
      gap(6),
      strip(after ? d : b, 0, after ? y : 1),
      gap(22),
      if (after) ...[
        txt(t('Together', 'योग') + '    ${x + y}/$d', 18, lime),
        gap(6),
        strip(d, x, y),
        gap(),
        txt(
          t(
            'Count the coloured pieces. Each is now the same size.',
            'रंगीन टुकड़े गिनें। अब हर टुकड़ा एक ही आकार का है।',
          ),
          15,
          Colors.white70,
        ),
      ] else ...[
        txt(
          t('Explore one piece', 'एक टुकड़ा देखें') + '    1/$split',
          16,
          Colors.white,
        ),
        gap(6),
        strip(split, 1),
        Slider(
          value: split.toDouble(),
          min: 1,
          max: 16,
          divisions: 15,
          activeColor: lime,
          onChanged: (v) => setState(() => split = v.round()),
        ),
        txt(
          t(
            'Move the slider. What happens as the denominator grows?',
            'स्लाइडर चलाएँ। हर बढ़ने पर टुकड़े का क्या होता है?',
          ),
          14,
          Colors.white70,
        ),
      ],
    ], color: ink);
  }

  List<String> get patterns => [
    t('Added denominators', 'हर जोड़ दिए'),
    t('Kept first denominator', 'पहला हर रखा'),
    t('Missed scaling', 'अंश नहीं बढ़ाए'),
    t('Correct first try', 'पहला उत्तर सही'),
  ];
  Widget exercise() {
    final after = phase.isOdd;
    final opts = q['choices'] as List;
    final order = List.generate(
      4,
      (i) => (i + [0, 3, 2, 1][(q['id'] as int) % 4]) % 4,
    );
    int a = q['a'], b = q['b'];
    return panel([
      txt(
        [
          t('01    PREDICT', '01    अनुमान'),
          t('02    UNDERSTAND', '02    समझें'),
          t('03    TRY AGAIN', '03    फिर कोशिश करें'),
          t('04    REVIEW', '04    नतीजा'),
        ][phase],
        13,
      ),
      gap(),
      FittedBox(
        child: txt(
          '1/$a  +  1/$b  =  ${after ? opts[3] : "?"}',
          35,
          ink,
          FontWeight.w800,
        ),
      ),
      gap(18),
      if (!after) ...[
        for (int j in [0, 2]) ...[
          Row(
            children: [
              for (final i in order.skip(j).take(2))
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: chosen == i ? lime : paper,
                        minimumSize: const Size(70, 66),
                        side: BorderSide(
                          color: chosen == i ? ink : Colors.transparent,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: busy ? null : () => setState(() => chosen = i),
                      child: txt(opts[i], 23),
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (phase == 0)
          CheckboxListTile(
            value: sure,
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            onChanged: (v) => setState(() => sure = v!),
            title: txt(t('I feel confident', 'मुझे पूरा भरोसा है'), 15),
          ),
      ] else ...[
        txt(
          t('Your answer', 'आपका उत्तर') +
              '   ${opts[chosen]}   ·   ' +
              (chosen == 3
                  ? t('Correct', 'सही')
                  : t('Try this method', 'यह तरीका देखें')),
          16,
          chosen == 3 ? ink : const Color(0xff994521),
        ),
        gap(10),
        txt('${q["x"]}/${q["d"]}  +  ${q["y"]}/${q["d"]}  =  ${opts[3]}', 21),
        gap(),
        if (phase == 1) ...[
          txt(
            t('Likely pattern', 'संभावित तरीका') + '  ·  ' + patterns[first],
            15,
          ),
          gap(),
          if (source.isEmpty)
            const LinearProgressIndicator()
          else if (source == 'error')
            TextButton(
              onPressed: explain,
              child: Text(t('Retry hint', 'फिर समझाएँ')),
            )
          else ...[
            txt(
              {
                'gemini': 'Gemini',
                'redis': 'Gemini · Redis cache',
                'rules': t('Built-in hint', 'स्थानीय संकेत'),
              }[source]!,
              13,
            ),
            gap(5),
            txt(hint, 16, ink, FontWeight.w400),
          ],
        ] else ...[
          txt(
            (first == 3 ? t('Right', 'सही') : t('Miss', 'गलत')) +
                '   /   ' +
                (chosen == 3 ? t('Right', 'सही') : t('Miss', 'गलत')),
            23,
          ),
          txt(
            chosen != 3
                ? t('Practise with another pair.', 'अगले सवाल से अभ्यास करें।')
                : first == 3
                ? t('Two correct answers!', 'दोनों सही!')
                : t('You got the new question right!', 'नया सवाल सही किया!'),
            18,
          ),
          gap(),
          txt(t('Round saved • PostgreSQL', 'राउंड सेव हुआ • PostgreSQL'), 13),
        ],
      ],
      gap(18),
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: busy || chosen < 0 ? null : advance,
          child: Text(
            [
                  t('Check answer', 'उत्तर जाँचें'),
                  t('Try new numbers', 'नया सवाल'),
                  t('Save & review', 'सेव करें और देखें'),
                  t('Another round', 'अगला राउंड'),
                ][phase] +
                '',
          ),
        ),
      ),
    ]);
  }

  Widget report() {
    final r = [
      'both',
      'keep',
      'scale',
      'ok',
    ].map((k) => rows[k] ?? [0, 0, 0]).toList();
    int sum(int i) => r.take(3).fold<int>(0, (s, row) => s + (row[i] as int));
    int errors = sum(0), total = errors + (r[3][0] as int), lead = 0;
    for (int i = 1; i < 3; i++) {
      if (r[i][0] > r[lead][0]) lead = i;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        txt(network.isEmpty ? t('Loading…', 'लोड हो रहा है…') : network, 13),
        gap(),
        panel([
          Wrap(
            spacing: 38,
            runSpacing: 16,
            children: [
              for (final metric in [
                (total.toString(), t('Rounds', 'राउंड')),
                (
                  '${sum(1)} / $errors',
                  t('Recovered after error', 'गलती के बाद सही'),
                ),
                ('${sum(2)}', t('Confident errors', 'भरोसे के साथ गलत')),
              ])
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    txt(metric.$1, 32, lime),
                    txt(metric.$2, 14, Colors.white),
                  ],
                ),
            ],
          ),
        ], color: ink),
        gap(),
        panel([
          txt(t('First answer patterns', 'पहले जवाब के पैटर्न'), 23),
          for (int i = 0; i < 4; i++) ...[
            gap(),
            Row(
              children: [
                Expanded(child: txt(patterns[i])),
                txt('${r[i][0]}'),
              ],
            ),
            gap(6),
            LinearProgressIndicator(
              value: total == 0 ? 0 : r[i][0] / total,
              color: i == 3 ? const Color(0xff2a876c) : const Color(0xffdb8552),
              backgroundColor: paper,
              minHeight: 10,
              borderRadius: BorderRadius.circular(8),
            ),
          ],
          gap(24),
          txt(t('NEXT TEACHING MOVE', 'अगला सुझाव'), 13),
          gap(6),
          txt(
            total == 0
                ? t(
                    'Finish a round in Student view.',
                    'विद्यार्थी मोड में एक राउंड पूरा करें।',
                  )
                : errors == 0
                ? t('Try harder pairs.', 'कठिन सवाल आज़माएँ।')
                : [
                    t(
                      'Compare two equal paper strips cut into thirds and fourths before adding.',
                      'एक जैसी दो पट्टियों को तीन और चार भागों में बाँटकर तुलना करें।',
                    ),
                    t(
                      'Convert both fractions to sixths with 1/2 and 1/3.',
                      '1/2 और 1/3 को छठे हिस्सों में लिखें।',
                    ),
                    t(
                      'Model why multiplying both parts of a fraction by the same factor preserves its size.',
                      'अंश और हर को एक ही संख्या से गुणा करने पर मान समान रहता है। यह दिखाएँ।',
                    ),
                  ][lead],
            17,
          ),
          gap(),
          txt(
            t(
              'Counts are rounds, not unique learners. A retry measures immediate performance.',
              'गिनती राउंड की है। दोबारा दिया उत्तर तत्काल प्रदर्शन दिखाता है।',
            ),
            13,
          ),
        ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        controller: scroll,
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1080),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 20,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.all_inclusive, color: ink, size: 36),
                        txt(' LearnLoop', 24, ink, FontWeight.w800),
                      ],
                    ),
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: false,
                          label: Text(t('Student', 'विद्यार्थी')),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text(t('Teacher', 'शिक्षक')),
                        ),
                      ],
                      selected: {teacher},
                      onSelectionChanged: busy
                          ? null
                          : (v) {
                              setState(() => teacher = v.first);
                              if (teacher)
                                refresh();
                              else if (phase == 1 && source.isEmpty)
                                explain();
                            },
                    ),
                    OutlinedButton.icon(
                      onPressed: busy ? null : switchRoom,
                      icon: const Icon(Icons.groups_outlined),
                      label: Text(room),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () {
                              setState(() => hi = !hi);
                              if (!teacher && phase == 1) explain();
                            },
                      child: Text(hi ? 'English' : 'हिन्दी'),
                    ),
                  ],
                ),
                gap(30),
                txt(
                  t(
                    'MATHS    /    FRACTIONS    /    ADDITION',
                    'गणित    /    भिन्न    /    जोड़',
                  ),
                  12,
                ),
                gap(6),
                txt(
                  teacher
                      ? t('Class pulse', 'कक्षा की प्रगति')
                      : [
                          t(
                            'Can you add these fractions?',
                            'इन भिन्नों का योग क्या है?',
                          ),
                          t('Make the pieces match.', 'हिस्सों को बराबर करें।'),
                          t('Test your idea again.', 'अब खुद कोशिश करें।'),
                          t('See what changed.', 'देखिए क्या बदला।'),
                        ][phase],
                  29,
                  ink,
                  FontWeight.w800,
                ),
                gap(16),
                if (busy) const LinearProgressIndicator(),
                if (error.isNotEmpty) ...[
                  txt(error, 16, Colors.red),
                  TextButton(
                    onPressed: q.isEmpty ? start : advance,
                    child: Text(t('Retry', 'फिर प्रयास करें')),
                  ),
                ],
                if (teacher)
                  report()
                else if (q.isNotEmpty) ...[
                  LinearProgressIndicator(
                    value: (phase + 1) / 4,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  gap(18),
                  LayoutBuilder(
                    builder: (_, c) => c.maxWidth < 730
                        ? Column(children: [exercise(), gap(), visual()])
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 6, child: exercise()),
                              const SizedBox(width: 20),
                              Expanded(flex: 5, child: visual()),
                            ],
                          ),
                  ),
                ],
                gap(18),
                txt(
                  t(
                    'Room $room   •   Anonymous rounds   •   Flutter + Serverpod',
                    'कक्षा $room   •   बिना नाम का अभ्यास   •   Flutter + Serverpod',
                  ),
                  13,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

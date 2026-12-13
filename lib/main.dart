import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MushafApp());
}

class MushafApp extends StatefulWidget {
  const MushafApp({super.key});

  @override
  State<MushafApp> createState() => _MushafAppState();
}

class _MushafAppState extends State<MushafApp> {
  bool _darkMode = false;
  double _fontSize = 26.0;
  int _lastSurah = 1;
  int _lastVerse = 1;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _darkMode = prefs.getBool('darkMode') ?? false;
      _fontSize = prefs.getDouble('fontSize') ?? 26.0;
      _lastSurah = prefs.getInt('lastSurah') ?? 1;
      _lastVerse = prefs.getInt('lastVerse') ?? 1;
    });
  }

  Future<void> _savePrefs({bool? darkMode, double? fontSize, int? surah, int? verse}) async {
    final prefs = await SharedPreferences.getInstance();
    if (darkMode != null) {
      await prefs.setBool('darkMode', darkMode);
      setState(() => _darkMode = darkMode);
    }
    if (fontSize != null) {
      await prefs.setDouble('fontSize', fontSize);
      setState(() => _fontSize = fontSize);
    }
    if (surah != null) {
      await prefs.setInt('lastSurah', surah);
      setState(() => _lastSurah = surah);
    }
    if (verse != null) {
      await prefs.setInt('lastVerse', verse);
      setState(() => _lastVerse = verse);
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = _darkMode ? ThemeData.dark(useMaterial3: true) : ThemeData.light(useMaterial3: true);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'المصحف الشريف',
      locale: const Locale('ar'),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
      theme: baseTheme.copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0E6251),
          brightness: _darkMode ? Brightness.dark : Brightness.light,
        ),
        textTheme: GoogleFonts.cairoTextTheme(baseTheme.textTheme),
      ),
      home: HomeScreen(
        darkMode: _darkMode,
        fontSize: _fontSize,
        lastSurah: _lastSurah,
        lastVerse: _lastVerse,
        onToggleDark: (val) => _savePrefs(darkMode: val),
        onFontSizeChange: (val) => _savePrefs(fontSize: val),
        onBookmarkSaved: (s, v) => _savePrefs(surah: s, verse: v),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final bool darkMode;
  final double fontSize;
  final int lastSurah;
  final int lastVerse;
  final ValueChanged<bool> onToggleDark;
  final ValueChanged<double> onFontSizeChange;
  final void Function(int surah, int verse) onBookmarkSaved;

  const HomeScreen({
    super.key,
    required this.darkMode,
    required this.fontSize,
    required this.lastSurah,
    required this.lastVerse,
    required this.onToggleDark,
    required this.onFontSizeChange,
    required this.onBookmarkSaved,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = '';
  String _filterType = 'الكل';

  List<int> get _filteredSurahs {
    return List.generate(114, (index) => index + 1).where((num) {
      final nameAr = quran.getSurahNameArabic(num);
      final place = quran.getPlaceOfRevelation(num).toLowerCase();
      final matchesFilter = _filterType == 'الكل' ||
          (_filterType == 'مكية' && place.contains('makkah')) ||
          (_filterType == 'مدنية' && place.contains('madinah'));
      final matchesQuery = _query.trim().isEmpty ||
          nameAr.contains(_query.trim()) ||
          num.toString() == _query.trim();
      return matchesFilter && matchesQuery;
    }).toList();
  }

  void _openSurah(int surahNumber, {int initialVerse = 1}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SurahReaderScreen(
          surahNumber: surahNumber,
          initialVerse: initialVerse,
          fontSize: widget.fontSize,
          onBookmarkSaved: widget.onBookmarkSaved,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final surahs = _filteredSurahs;
    return Scaffold(
      appBar: AppBar(
        title: const Text('المصحف الشريف', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'البحث في الآيات',
            icon: const Icon(Icons.manage_search),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => VerseSearchScreen(
                    fontSize: widget.fontSize,
                    onSelectVerse: (s, v) => _openSurah(s, initialVerse: v),
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'الإعدادات',
            icon: const Icon(Icons.settings),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                builder: (_) => _SettingsSheet(
                  darkMode: widget.darkMode,
                  fontSize: widget.fontSize,
                  onToggleDark: widget.onToggleDark,
                  onFontSizeChange: widget.onFontSizeChange,
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.bookmark, color: Color(0xFF0E6251)),
                title: const Text('متابعة القراءة / العلامة المرجعية'),
                subtitle: Text(
                  'سورة ${quran.getSurahNameArabic(widget.lastSurah)} - آية ${widget.lastVerse}',
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => _openSurah(widget.lastSurah, initialVerse: widget.lastVerse),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'ابحث باسم السورة أو رقمها...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _query = ''),
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
              onChanged: (val) => setState(() => _query = val),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: ['الكل', 'مكية', 'مدنية'].map((type) {
                final selected = _filterType == type;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(type),
                    selected: selected,
                    onSelected: (_) => setState(() => _filterType = type),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: surahs.isEmpty
                ? const Center(child: Text('لا توجد سور مطابقة للبحث'))
                : ListView.separated(
                    itemCount: surahs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (context, index) {
                      final surahNum = surahs[index];
                      final isMeccan = quran.getPlaceOfRevelation(surahNum).toLowerCase().contains('makkah');
                      final versesCount = quran.getVerseCount(surahNum);
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF0E6251).withOpacity(0.12),
                          foregroundColor: const Color(0xFF0E6251),
                          child: Text('$surahNum', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        title: Text(
                          'سورة ${quran.getSurahNameArabic(surahNum)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        subtitle: Text('${isMeccan ? "مكية" : "مدنية"} • $versesCount آية'),
                        trailing: const Icon(Icons.chevron_left),
                        onTap: () => _openSurah(surahNum),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSheet extends StatefulWidget {
  final bool darkMode;
  final double fontSize;
  final ValueChanged<bool> onToggleDark;
  final ValueChanged<double> onFontSizeChange;

  const _SettingsSheet({
    required this.darkMode,
    required this.fontSize,
    required this.onToggleDark,
    required this.onFontSizeChange,
  });

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late bool _dark;
  late double _size;

  @override
  void initState() {
    super.initState();
    _dark = widget.darkMode;
    _size = widget.fontSize;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('إعدادات القراءة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SwitchListTile(
            title: const Text('الوضع الليلي'),
            value: _dark,
            onChanged: (v) {
              setState(() => _dark = v);
              widget.onToggleDark(v);
            },
          ),
          const SizedBox(height: 8),
          Text('حجم خط المصحف: ${_size.round()}'),
          Slider(
            min: 20,
            max: 42,
            divisions: 22,
            value: _size,
            onChanged: (v) {
              setState(() => _size = v);
              widget.onFontSizeChange(v);
            },
          ),
        ],
      ),
    );
  }
}

class SurahReaderScreen extends StatefulWidget {
  final int surahNumber;
  final int initialVerse;
  final double fontSize;
  final void Function(int surah, int verse) onBookmarkSaved;

  const SurahReaderScreen({
    super.key,
    required this.surahNumber,
    required this.initialVerse,
    required this.fontSize,
    required this.onBookmarkSaved,
  });

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  final AudioPlayer _player = AudioPlayer();
  quran.Reciter _selectedReciter = quran.Reciter.arAlafasy;
  int? _playingVerse;
  bool _isLoadingAudio = false;
  String? _audioError;
  StreamSubscription<PlayerState>? _playerSub;

  @override
  void initState() {
    super.initState();
    _playerSub = _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        setState(() {
          _playingVerse = null;
          _isLoadingAudio = false;
        });
      }
    });
  }

  Future<bool> _hasInternet() async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  Future<void> _playVerse(int verseNumber) async {
    setState(() {
      _audioError = null;
    });

    if (_playingVerse == verseNumber && _player.playing) {
      await _player.stop();
      setState(() => _playingVerse = null);
      return;
    }

    final online = await _hasInternet();
    if (!online) {
      setState(() {
        _audioError = 'لا يوجد اتصال بالإنترنت لتشغيل التلاوة.';
      });
      return;
    }

    setState(() {
      _isLoadingAudio = true;
      _playingVerse = verseNumber;
    });

    try {
      final url = quran.getAudioURLByVerse(
        widget.surahNumber,
        verseNumber,
        reciter: _selectedReciter,
      );
      await _player.setUrl(url);
      await _player.play();
      setState(() => _isLoadingAudio = false);
    } catch (_) {
      setState(() {
        _isLoadingAudio = false;
        _playingVerse = null;
        _audioError = 'تعذر تشغيل الصوت، حاول مرة أخرى.';
      });
    }
  }

  @override
  void dispose() {
    _playerSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalVerses = quran.getVerseCount(widget.surahNumber);
    final showBasmala = widget.surahNumber != 1 && widget.surahNumber != 9;

    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${quran.getSurahNameArabic(widget.surahNumber)}'),
        actions: [
          PopupMenuButton<quran.Reciter>(
            tooltip: 'اختيار القارئ',
            icon: const Icon(Icons.record_voice_over),
            onSelected: (reciter) async {
              await _player.stop();
              setState(() {
                _selectedReciter = reciter;
                _playingVerse = null;
              });
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: quran.Reciter.arAlafasy, child: Text('مشاري راشد العفاسي')),
              PopupMenuItem(value: quran.Reciter.arHusary, child: Text('محمود خليل الحصري')),
              PopupMenuItem(value: quran.Reciter.arMinshawi, child: Text('محمد صديق المنشاوي')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (_audioError != null)
            MaterialBanner(
              content: Text(_audioError!),
              backgroundColor: Theme.of(context).colorScheme.errorContainer,
              actions: [
                TextButton(
                  onPressed: () => setState(() => _audioError = null),
                  child: const Text('إغلاق'),
                ),
              ],
            ),
          if (showBasmala)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Text(
                quran.basmala,
                textAlign: TextAlign.center,
                style: GoogleFonts.amiriQuran(
                  fontSize: widget.fontSize + 2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: totalVerses,
              itemBuilder: (context, index) {
                final verseNum = index + 1;
                final isHighlighted = verseNum == widget.initialVerse;
                final isCurrentAudio = _playingVerse == verseNum;

                return Card(
                  color: isHighlighted
                      ? const Color(0xFF0E6251).withOpacity(0.10)
                      : null,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${quran.getVerse(widget.surahNumber, verseNum, verseEndSymbol: true)}',
                          textAlign: TextAlign.right,
                          style: GoogleFonts.amiriQuran(
                            fontSize: widget.fontSize,
                            height: 2.0,
                          ),
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('آية $verseNum', style: Theme.of(context).textTheme.bodySmall),
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'حفظ علامة مرجعية',
                                  icon: const Icon(Icons.bookmark_add_outlined),
                                  onPressed: () {
                                    widget.onBookmarkSaved(widget.surahNumber, verseNum);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم حفظ العلامة عند سورة ${quran.getSurahNameArabic(widget.surahNumber)} آية $verseNum',
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                IconButton(
                                  tooltip: isCurrentAudio && _player.playing ? 'إيقاف التلاوة' : 'استماع للآية',
                                  icon: isCurrentAudio && _isLoadingAudio
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : Icon(
                                          isCurrentAudio && _player.playing
                                              ? Icons.stop_circle
                                              : Icons.play_circle_fill,
                                          color: const Color(0xFF0E6251),
                                        ),
                                  onPressed: () => _playVerse(verseNum),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class VerseSearchScreen extends StatefulWidget {
  final double fontSize;
  final void Function(int surah, int verse) onSelectVerse;

  const VerseSearchScreen({
    super.key,
    required this.fontSize,
    required this.onSelectVerse,
  });

  @override
  State<VerseSearchScreen> createState() => _VerseSearchScreenState();
}

class _VerseSearchScreenState extends State<VerseSearchScreen> {
  final TextEditingController _controller = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _searched = false;

  void _runSearch() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() {
        _results = [];
        _searched = false;
      });
      return;
    }

    final raw = quran.searchWords([text]);
    final List<Map<String, dynamic>> parsed = [];
    final occurrences = raw['occurences'];
    if (occurrences is List) {
      for (final item in occurrences) {
        if (item is Map) {
          final s = item['surah'];
          final v = item['verse'];
          if (s is int && v is int) {
            parsed.add({'surah': s, 'verse': v});
          }
        }
      }
    }

    setState(() {
      _results = parsed;
      _searched = true;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('البحث في آيات القرآن')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _runSearch(),
                    decoration: InputDecoration(
                      hintText: 'اكتب كلمة للبحث في الآيات...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _runSearch,
                  child: const Text('بحث'),
                ),
              ],
            ),
          ),
          Expanded(
            child: !_searched
                ? const Center(child: Text('أدخل كلمة للبحث في جميع آيات المصحف'))
                : _results.isEmpty
                    ? const Center(child: Text('لم يتم العثور على نتائج'))
                    : ListView.builder(
                        itemCount: _results.length,
                        itemBuilder: (context, index) {
                          final surahNum = _results[index]['surah'] as int;
                          final verseNum = _results[index]['verse'] as int;
                          return ListTile(
                            title: Text(
                              quran.getVerse(surahNum, verseNum, verseEndSymbol: true),
                              style: GoogleFonts.amiriQuran(fontSize: (widget.fontSize - 4).clamp(18, 32)),
                            ),
                            subtitle: Text('سورة ${quran.getSurahNameArabic(surahNum)} - آية $verseNum'),
                            onTap: () {
                              Navigator.pop(context);
                              widget.onSelectVerse(surahNum, verseNum);
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

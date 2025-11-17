import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  final InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  runApp(RootedApp());
}

class RootedApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rooted',
      theme: ThemeData(
        primarySwatch: Colors.purple,
        brightness: Brightness.light,
        scaffoldBackgroundColor: Color(0xFFFFFBFA), // soft cream background
      ),
      home: HomePage(),
    );
  }
}

class Affirmation {
  final String text;
  final String reference;
  Affirmation(this.text, this.reference);
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Affirmation> _affirmations = _loadAffirmations();
  int _index = 0;
  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;
  TextEditingController _journalController = TextEditingController();
  List<String> _journals = [];
  late SharedPreferences _prefs;

  static const String _journalKey = 'journals_v1';

  @override
  void initState() {
    super.initState();
    _index = _todayIndex(_affirmations.length);
    _initPrefs();
    _loadBannerAd();
  }

  static List<Affirmation> _loadAffirmations() {
    final raw = [
      ["I am loved and held by God. He never leaves me.", "Deuteronomy 31:6"],
      ["I am fearfully and wonderfully made by the Lord.", "Psalm 139:14"],
      ["I can do all things through Christ who strengthens me.", "Philippians 4:13"],
      ["The Lord is my shepherd; I lack nothing.", "Psalm 23:1"],
      ["I trust in the Lord with all my heart.", "Proverbs 3:5"],
      ["The Lord works all things for my good.", "Romans 8:28"],
      ["The joy of the Lord is my strength.", "Nehemiah 8:10"],
      ["I am redeemed and forgiven through Christ.", "Ephesians 1:7"],
      ["God's plans for me are for hope and a future.", "Jeremiah 29:11"],
      ["I cast my cares on Him because He cares for me.", "1 Peter 5:7"]
    ];
    return raw.map((r) => Affirmation(r[0], r[1])).toList();
  }

  static int _todayIndex(int length) {
    final now = DateTime.now();
    final dayOfYear = int.parse(DateFormat("D").format(now));
    return dayOfYear % length;
  }

  Future<void> _initPrefs() async {
    _prefs = await SharedPreferences.getInstance();
    setState(() {
      _journals = _prefs.getStringList(_journalKey) ?? [];
    });
  }

  void _saveJournal() {
    if (_journalController.text.trim().isEmpty) return;
    setState(() {
      final entry = "${DateTime.now().toIso8601String()}|${_journalController.text.trim()}";
      _journals.insert(0, entry);
      _prefs.setStringList(_journalKey, _journals);
      _journalController.clear();
    });
  }

  void _loadBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111', // test id
      size: AdSize.banner,
      request: AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          setState(() => _isBannerLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _journalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = _affirmations[_index];
    return Scaffold(
      appBar: AppBar(title: Text('Rooted')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Card(
                color: Color(0xFFF6EFFF), // pastel lavender
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 6,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(a.text, style: TextStyle(fontSize: 20, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
                      SizedBox(height:12),
                      Text(a.reference, style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(height:16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(icon: Icon(Icons.skip_previous), onPressed: () { setState(() => _index = (_index-1+_affirmations.length)%_affirmations.length); }),
                          IconButton(icon: Icon(Icons.shuffle), onPressed: () { setState(() => _index = Random().nextInt(_affirmations.length)); }),
                          IconButton(icon: Icon(Icons.skip_next), onPressed: () { setState(() => _index = (_index+1)%_affirmations.length); }),
                        ],
                      )
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal:16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Journal', style: TextStyle(fontSize:16,fontWeight: FontWeight.bold)),
                  SizedBox(height:8),
                  TextField(controller: _journalController,maxLines:3,
                    decoration: InputDecoration(hintText: 'Write about this affirmation',border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                  ),
                  SizedBox(height:8),
                  ElevatedButton.icon(onPressed: _saveJournal, icon: Icon(Icons.save), label: Text('Save Journal'))
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal:16, vertical:8),
                child: ListView.builder(
                  itemCount: _journals.length,
                  itemBuilder: (_, idx){
                    final parts=_journals[idx].split('|'); final date=parts[0]; final text=parts.length>1?parts[1]:'';
                    return Card(child: ListTile(title: Text(text,maxLines:2,overflow: TextOverflow.ellipsis), subtitle: Text(date)));
                  }
                ),
              ),
            ),
            if(_isBannerLoaded && _bannerAd!=null) SizedBox(height:_bannerAd!.size.height.toDouble(),width:_bannerAd!.size.width.toDouble(),child: AdWidget(ad:_bannerAd!)),
          ],
        ),
      ),
    );
  }
}
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ZerficMediaApp());
}

const navy = Color(0xFF050B1D);
const panel = Color(0xFF0C1731);
const panel2 = Color(0xFF101F40);
const line = Color(0xFF20345F);
const blue = Color(0xFF2878FF);
const cyan = Color(0xFF56C8FF);
const muted = Color(0xFF91A6CC);
const green = Color(0xFF36D9AC);
const silver = Color(0xFFB9C9E2);

class ZerficMediaApp extends StatelessWidget {
  const ZerficMediaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ZERFIC MEDIA',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: navy,
      colorScheme: const ColorScheme.dark(primary: blue, surface: panel),
      fontFamily: 'Roboto',
    ),
    home: const AppShell(),
  );
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int tab = 0;
  bool splash = true;
  String marketType = 'Stocks';
  String filter = 'For You';
  final search = TextEditingController();
  final List<String> tabs = ['Home', 'Markets', 'Discover', 'Community', 'Profile'];

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1900), () {
      if (mounted) setState(() => splash = false);
    });
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void go(int i) => setState(() => tab = i);
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: navy,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: navy,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Stack(children: [
        Scaffold(
          backgroundColor: navy,
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              _topBar(),
              Expanded(child: IndexedStack(index: tab, children: [
                _home(), _markets(), _discover(), _community(), _profile(),
              ])),
            ]),
          ),
          bottomNavigationBar: _bottomNav(),
        ),
        if (splash) _splash(),
      ]),
    );
  }

  Widget _splash() => Positioned.fill(
    child: Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(center: Alignment(0, .65), radius: 1.1,
          colors: [Color(0xFF123B91), Color(0xFF07132F), Color(0xFF030817)]),
      ),
      child: Stack(children: [
        Positioned(bottom: -160, left: -50, right: -50,
          child: Container(height: 300, decoration: BoxDecoration(
            shape: BoxShape.circle, border: Border.all(color: blue.withOpacity(.5), width: 2),
          ))),
        Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ZerficMark(size: 112),
          const SizedBox(height: 17),
          const Text('ZERFIC MEDIA', style: TextStyle(fontSize: 24, letterSpacing: 3.2, fontWeight: FontWeight.w800)),
          const SizedBox(height: 7),
          const Text('GLOBAL ECONOMIC INTELLIGENCE', style: TextStyle(color: silver, fontSize: 9, letterSpacing: 1.3)),
          const SizedBox(height: 48),
          SizedBox(width: 88, child: LinearProgressIndicator(
            minHeight: 2, backgroundColor: const Color(0xFF263B6C),
            valueColor: const AlwaysStoppedAnimation(cyan))),
          const SizedBox(height: 34),
          Row(mainAxisSize: MainAxisSize.min, children: [
            const ZerficMark(size: 23),
            const SizedBox(width: 7),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
              Text('DIVOZA GROUP', style: TextStyle(color: Color(0xFFDCE6F6), fontSize: 10, letterSpacing: 1.15, fontWeight: FontWeight.w700)),
              SizedBox(height: 2),
              Text('A DIVOZA GROUP COMPANY', style: TextStyle(color: muted, fontSize: 6.5, letterSpacing: .65)),
            ]),
          ]),
        ])),
      ]),
    ),
  );

  Widget _topBar() => Container(
    height: 58, padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(color: navy.withOpacity(.98), border: Border(bottom: BorderSide(color: line.withOpacity(.6)))),
    child: Row(children: [
      const ZerficMark(size: 30),
      const SizedBox(width: 9),
      const Text('ZERFIC MEDIA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2, fontSize: 14)),
      const Spacer(),
      IconButton(onPressed: () => _notice('You are all caught up.'), icon: const Icon(Icons.notifications_none, size: 21)),
      InkWell(onTap: () => go(4), child: const CircleAvatar(radius: 15, backgroundColor: Color(0xFF9DBCEB), child: Text('D', style: TextStyle(color: navy, fontWeight: FontWeight.bold)))),
      const SizedBox(width: 3),
    ]),
  );

  Widget _bottomNav() => NavigationBar(
    height: 66, backgroundColor: const Color(0xFF071129),
    indicatorColor: blue.withOpacity(.17),
    selectedIndex: tab, onDestinationSelected: go,
    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    destinations: const [
      NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.show_chart), selectedIcon: Icon(Icons.query_stats), label: 'Markets'),
      NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Discover'),
      NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Community'),
      NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
    ],
  );

  Widget _home() => ListView(padding: const EdgeInsets.fromLTRB(15, 13, 15, 24), children: [
    _searchBar(),
    const SizedBox(height: 12),
    _chips(['For You', 'Economy', 'Markets', 'Business', 'Policy'], filter, (v) => setState(() => filter = v)),
    const SizedBox(height: 3),
    _heroCard(),
    _section('Top Stories', action: 'See All', onTap: () => go(2)),
    _storyTile('UNITED STATES', 'U.S. Economy Shows Resilience Amid Global Uncertainty', Icons.account_balance, '3 hours ago  •  Global Desk'),
    _storyTile('EUROPEAN UNION', 'EU Advances New Industrial Policy Agenda', Icons.apartment, '4 hours ago  •  Global Desk'),
    _section('Market Pulse', action: 'Explore', onTap: () => go(1)),
    _marketCard('S&P 500', '6,074.08', '+0.67%'),
    _marketCard('NASDAQ', '19,735.12', '+0.82%'),
    _marketCard('DOW JONES', '44,765.71', '+0.65%'),
    const SizedBox(height: 12),
    _demoLabel(),
  ]);

  Widget _searchBar() => Container(
    height: 39, padding: const EdgeInsets.symmetric(horizontal: 11),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(11), border: Border.all(color: line)),
    child: Row(children: [
      const Icon(Icons.search, color: muted, size: 19),
      const SizedBox(width: 8),
      Expanded(child: TextField(controller: search, style: const TextStyle(fontSize: 11),
        decoration: const InputDecoration(border: InputBorder.none, hintText: 'Search news, markets, or topics…', hintStyle: TextStyle(color: muted, fontSize: 11)),
        onSubmitted: (v) { if (v.trim().isNotEmpty) { go(2); _notice('Explore results for: $v'); } })),
      const Icon(Icons.tune, color: muted, size: 17),
    ]),
  );

  Widget _chips(List<String> values, String selected, ValueChanged<String> onTap) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(children: values.map((v) => Padding(
      padding: const EdgeInsets.only(right: 7),
      child: ChoiceChip(label: Text(v, style: const TextStyle(fontSize: 10)),
        selected: selected == v, onSelected: (_) => onTap(v),
        backgroundColor: panel, selectedColor: blue,
        side: BorderSide(color: selected == v ? blue : line),
        labelStyle: TextStyle(color: selected == v ? Colors.white : muted),
        visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 3)),
    )).toList()),
  );

  Widget _heroCard() => Container(
    height: 224, decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFF31538C)),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF1C427B), Color(0xFF10254C), Color(0xFF050B1D)]),
    ),
    child: Stack(children: [
      Positioned(right: 18, top: 25, child: Opacity(opacity: .12, child: ZerficMark(size: 150))),
      Positioned(left: 15, bottom: 15, right: 15, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('GLOBAL ECONOMY', style: TextStyle(color: cyan, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
        const SizedBox(height: 7),
        const Text('IMF Raises Global Growth Forecast to 3.2% in 2026', style: TextStyle(fontSize: 19, height: 1.2, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        const Text('Dec 16, 2026  •  ZERFIC MEDIA Editorial', style: TextStyle(color: muted, fontSize: 9)),
        const SizedBox(height: 10),
        Align(alignment: Alignment.centerRight, child: _roundButton(Icons.arrow_forward, () => _openStory('IMF Raises Global Growth Forecast to 3.2% in 2026'))),
      ])),
    ]),
  );

  Widget _section(String title, {String? action, VoidCallback? onTap}) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Row(children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
      const Spacer(),
      if (action != null) TextButton(onPressed: onTap, child: Text('$action  ›', style: const TextStyle(color: Color(0xFF69AFFF), fontSize: 10))),
    ]),
  );

  Widget _storyTile(String tag, String title, IconData icon, String meta) => InkWell(
    onTap: () => _openStory(title),
    child: Container(margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: panel, border: Border.all(color: line.withOpacity(.8)), borderRadius: BorderRadius.circular(13)),
      child: Row(children: [
        Container(width: 88, height: 72, decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          gradient: const LinearGradient(colors: [Color(0xFF244A81), Color(0xFF0C1C3A)])),
          child: Icon(icon, size: 35, color: const Color(0xFF9ACBFF))),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tag, style: const TextStyle(color: cyan, fontSize: 8, fontWeight: FontWeight.bold, letterSpacing: .7)),
          const SizedBox(height: 5),
          Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, height: 1.25)),
          const SizedBox(height: 5),
          Text(meta, style: const TextStyle(color: muted, fontSize: 9)),
        ])),
        const Icon(Icons.chevron_right, color: muted, size: 17),
      ]),
    ),
  );

  Widget _marketCard(String name, String value, String change) => Container(
    margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(12), border: Border.all(color: line.withOpacity(.8))),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(height: 3),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        Text('▲ $change', style: const TextStyle(fontSize: 9, color: green)),
      ])),
      SizedBox(width: 90, height: 34, child: CustomPaint(painter: SparkPainter())),
    ]),
  );

  Widget _markets() => ListView(padding: const EdgeInsets.all(15), children: [
    const Text('GLOBAL FINANCE', style: TextStyle(color: cyan, fontSize: 9, letterSpacing: 1, fontWeight: FontWeight.bold)),
    const SizedBox(height: 4),
    const Text('Markets', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
    const Text('Market overview and selected indicators', style: TextStyle(color: muted, fontSize: 10)),
    const SizedBox(height: 14),
    _chips(['Stocks', 'Commodities', 'Forex', 'Crypto'], marketType, (v) => setState(() => marketType = v)),
    const SizedBox(height: 10),
    ..._marketRows(),
    const SizedBox(height: 12),
    _chartPanel(),
    const SizedBox(height: 14),
    _section('Portfolio overview'),
    _portfolioCard(),
    _demoLabel(),
  ]);

  List<Widget> _marketRows() {
    final data = <String, List<List<String>>>{
      'Stocks': [['S&P 500','6,074.08','+0.67%'],['NASDAQ','19,735.12','+0.82%'],['DOW JONES','44,765.71','+0.65%'],['NIKKEI 225','38,714.56','+0.71%']],
      'Commodities': [['GOLD','2,648.20','+0.31%'],['BRENT OIL','74.80','+0.22%'],['SILVER','31.42','+0.48%'],['COPPER','4.21','+0.16%']],
      'Forex': [['EUR / USD','1.0842','+0.08%'],['USD / JPY','154.20','-0.12%'],['GBP / USD','1.2710','+0.14%'],['USD / IDR','15,920','+0.12%']],
      'Crypto': [['BITCOIN','96,420','+1.21%'],['ETHEREUM','3,420','+0.84%'],['SOLANA','188.20','+2.11%'],['XRP','2.42','+0.44%']],
    };
    return data[marketType]!.map((m) => _marketCard(m[0], m[1], m[2])).toList();
  }

  Widget _chartPanel() => Container(
    padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: line)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Text(_marketRowsName(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)), const Spacer(), const Text('▲ +0.67%', style: TextStyle(color: green, fontSize: 10))]),
      const SizedBox(height: 10),
      SizedBox(height: 125, width: double.infinity, child: CustomPaint(painter: ChartPainter())),
      const SizedBox(height: 8),
      const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('1D',style: TextStyle(color: cyan,fontSize: 9)),Text('1W',style: TextStyle(color: muted,fontSize: 9)),Text('1M',style: TextStyle(color: muted,fontSize: 9)),Text('3M',style: TextStyle(color: muted,fontSize: 9)),Text('1Y',style: TextStyle(color: muted,fontSize: 9)),Text('ALL',style: TextStyle(color: muted,fontSize: 9))]),
    ]),
  );
  String _marketRowsName() => marketType == 'Stocks' ? 'S&P 500' : marketType;

  Widget _portfolioCard() => Container(
    padding: const EdgeInsets.all(15), decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF29457D)),
      gradient: const LinearGradient(colors: [Color(0xFF112C5C), Color(0xFF0B1730)])),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Total Assets · Demo Portfolio', style: TextStyle(color: muted, fontSize: 9)),
      const SizedBox(height: 5),
      const Text('\$12,560.75', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900)),
      const Text('▲ +2.34% today', style: TextStyle(color: green, fontSize: 10)),
      const SizedBox(height: 14),
      Row(children: [
        Container(width: 82, height: 82, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: SweepGradient(colors: [blue, Color(0xFF9B7CFF), Color(0xFF45D7CB), blue]))),
        const SizedBox(width: 16),
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('●  Stocks     52%', style: TextStyle(fontSize: 10, color: Color(0xFF80AFFF))),
          SizedBox(height: 7), Text('●  Crypto     28%', style: TextStyle(fontSize: 10, color: Color(0xFFB99EFF))),
          SizedBox(height: 7), Text('●  Commodities 20%', style: TextStyle(fontSize: 10, color: Color(0xFF45D7CB))),
        ]),
      ]),
    ]),
  );

  Widget _discover() => ListView(padding: const EdgeInsets.all(15), children: [
    const Text('EXPLORE THE WORLD', style: TextStyle(color: cyan, fontSize: 9, letterSpacing: 1, fontWeight: FontWeight.bold)),
    const SizedBox(height: 4),
    const Text('Discover', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
    const Text('Ideas, research and analysis beyond the headlines.', style: TextStyle(color: muted, fontSize: 10)),
    const SizedBox(height: 14),
    _chips(['All', 'News', 'Analysis', 'Data', 'Trade'], filter, (v) => setState(() => filter = v)),
    const SizedBox(height: 10),
    _featureArticle('THE FUTURE OF GLOBAL TRADE', 'The Future of Global Trade in a Multipolar World', Icons.public, 'How shifting alliances, supply chains and industrial strategies are reshaping global trade.'),
    _storyTile('MARKET INSIGHT', 'Markets Brace for Federal Reserve Decision', Icons.show_chart, '5 min read  •  Macro'),
    _storyTile("ASIA'S TRADE", "Asia's Trade Growth Outlook for 2026", Icons.factory, '4 min read  •  Trade'),
    _storyTile('POLICY', 'Industrial Strategy and the New Global Economy', Icons.account_balance, '6 min read  •  Policy'),
    _demoLabel(),
  ]);

  Widget _featureArticle(String tag, String title, IconData icon, String desc) => InkWell(
    onTap: () => _openStory(title),
    child: Container(height: 255, margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(15), border: Border.all(color: line),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF244D8A), Color(0xFF11284F), Color(0xFF071129)])),
      child: Stack(children: [
        Positioned(right: 5, top: 15, child: Icon(icon, size: 145, color: Colors.white.withOpacity(.07))),
        Positioned(left: 14, right: 14, bottom: 14, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tag, style: const TextStyle(color: cyan, fontSize: 9, fontWeight: FontWeight.bold)),
          const SizedBox(height: 7),
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.2)),
          const SizedBox(height: 7),
          Text(desc, style: const TextStyle(color: Color(0xFFB6C8E7), fontSize: 10, height: 1.4)),
          const SizedBox(height: 8),
          const Text('ZERFIC MEDIA RESEARCH  •  9 MIN READ', style: TextStyle(color: muted, fontSize: 8)),
        ])),
      ]),
    ),
  );

  Widget _community() => ListView(padding: const EdgeInsets.all(15), children: [
    Row(children: [
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('CONNECT PERSPECTIVES', style: TextStyle(color: cyan, fontSize: 9, letterSpacing: 1, fontWeight: FontWeight.bold)),
        Text('Community', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
      ])),
      FilledButton.icon(onPressed: () => _notice('Posting will be enabled after account and server integration.'), icon: const Icon(Icons.add, size: 16), label: const Text('Post', style: TextStyle(fontSize: 10))),
    ]),
    const SizedBox(height: 14),
    _chips(['All', 'Discussion', 'Markets', 'Finance'], filter, (v) => setState(() => filter = v)),
    _post('N', 'NeoEconomist ✓', '2 hours ago  •  Economics', "What do you think about the Fed's next move? Will it cut rates in 2027?", '1.2K', '348'),
    _post('G', 'GlobalTrader ✓', '4 hours ago  •  Markets', 'Asia markets show strong momentum today. Which economies will lead regional growth?', '802', '129'),
    _post('M', 'MacroLens', 'Yesterday  •  Global Economy', 'Productivity, investment and education are foundations of sustainable long-term growth.', '546', '76'),
    _demoLabel(),
  ]);

  Widget _post(String letter, String name, String time, String body, String likes, String comments) => Container(
    margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: line)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        CircleAvatar(radius: 16, backgroundColor: const Color(0xFF9DBCEB), child: Text(letter, style: const TextStyle(color: navy, fontWeight: FontWeight.bold))),
        const SizedBox(width: 9),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
          Text(time, style: const TextStyle(color: muted, fontSize: 9)),
        ]),
      ]),
      const SizedBox(height: 12),
      Text(body, style: const TextStyle(fontSize: 11, height: 1.45)),
      const SizedBox(height: 10),
      Divider(color: line.withOpacity(.7), height: 1),
      const SizedBox(height: 8),
      Row(children: [
        InkWell(onTap: () => _notice('Likes are a local preview only.'), child: Text('♡  $likes', style: const TextStyle(color: muted, fontSize: 10))),
        const SizedBox(width: 22),
        Text('◯  $comments', style: const TextStyle(color: muted, fontSize: 10)),
        const Spacer(),
        const Text('↗  Share', style: TextStyle(color: muted, fontSize: 10)),
      ]),
    ]),
  );

  Widget _profile() => ListView(padding: const EdgeInsets.all(15), children: [
    const SizedBox(height: 12),
    const Center(child: CircleAvatar(radius: 38, backgroundColor: Color(0xFF9DBCEB), child: Text('D', style: TextStyle(color: navy, fontSize: 29, fontWeight: FontWeight.w900)))),
    const SizedBox(height: 10),
    const Center(child: Text('Divo Alliya Pratama', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
    const Center(child: Text('@divofcm  •  Member', style: TextStyle(color: muted, fontSize: 10))),
    const SizedBox(height: 17),
    Container(padding: const EdgeInsets.symmetric(vertical: 13), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(13), border: Border.all(color: line)),
      child: const Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _Stat(value: '124', label: 'Posts'), _Stat(value: '12.5K', label: 'Views'), _Stat(value: '8.7K', label: 'Likes'),
      ])),
    _section('Your portfolio'),
    _portfolioCard(),
    _section('Settings'),
    _setting(Icons.bookmark_border, 'Saved Articles', '›', () => _notice('No saved articles yet.')),
    _setting(Icons.notifications_none, 'Notifications', '›', () => _notice('Notification settings preview.')),
    _setting(Icons.language, 'Language', 'English  ⌄', () => _notice('Additional languages will be added in a future update.')),
    _setting(Icons.dark_mode_outlined, 'Appearance', 'Dark Mode  ⌄', () => _notice('Dark appearance is active.')),
    _setting(Icons.info_outline, 'About ZERFIC MEDIA', '›', () => showAboutDialog(context: context, applicationName: 'ZERFIC MEDIA', applicationVersion: '1.0.0', applicationLegalese: 'Global Economic Intelligence')),
    _demoLabel(),
  ]);

  Widget _setting(IconData icon, String title, String trailing, VoidCallback action) => InkWell(
    onTap: action, child: Container(padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 3),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: line.withOpacity(.7)))),
      child: Row(children: [Icon(icon, color: muted, size: 18), const SizedBox(width: 11), Expanded(child: Text(title, style: const TextStyle(fontSize: 11))), Text(trailing, style: const TextStyle(color: muted, fontSize: 10))])),
  );

  Widget _demoLabel() => const Padding(
    padding: EdgeInsets.only(top: 15, bottom: 8),
    child: Text('Prototype preview • Market figures and portfolio values are illustrative, not live data.', style: TextStyle(color: muted, fontSize: 9, height: 1.4)),
  );

  Widget _roundButton(IconData icon, VoidCallback action) => InkWell(onTap: action, child: Container(
    width: 31, height: 31, decoration: BoxDecoration(color: blue, borderRadius: BorderRadius.circular(20)),
    child: Icon(icon, size: 17, color: Colors.white),
  ));

  void _openStory(String title) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoryPage(title: title)));
  }
  void _notice(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), backgroundColor: panel2, behavior: SnackBarBehavior.floating));
  }
}

class ZerficMark extends StatelessWidget {
  final double size;
  const ZerficMark({super.key, this.size = 48});
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: GlobeMarkPainter()));
}

class GlobeMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * .39;
    final fill = Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF66C8FF), Color(0xFF1768D8), Color(0xFF0B2B68)]).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, fill);
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF63B8FF)..style = PaintingStyle.stroke..strokeWidth = size.width*.035);
    final land = Paint()..color = const Color(0xFFD6E9FF);
    final p1 = Path()..moveTo(c.dx-r*.72,c.dy-r*.34)..lineTo(c.dx-r*.38,c.dy-r*.62)..lineTo(c.dx-r*.08,c.dy-r*.52)..lineTo(c.dx+r*.04,c.dy-r*.22)..lineTo(c.dx-r*.20,c.dy-r*.05)..lineTo(c.dx-r*.42,c.dy+r*.02)..lineTo(c.dx-r*.58,c.dy-r*.10)..close();
    final p2 = Path()..moveTo(c.dx-r*.12,c.dy+r*.05)..lineTo(c.dx+r*.22,c.dy-r*.02)..lineTo(c.dx+r*.50,c.dy+r*.14)..lineTo(c.dx+r*.37,c.dy+r*.55)..lineTo(c.dx+r*.12,c.dy+r*.68)..lineTo(c.dx-r*.02,c.dy+r*.38)..close();
    canvas.drawPath(p1, land); canvas.drawPath(p2, land);
    final grid = Paint()..color = Colors.white.withOpacity(.28)..style = PaintingStyle.stroke..strokeWidth = size.width*.009;
    canvas.drawOval(Rect.fromCenter(center: c, width: r*1.05, height: r*1.85), grid);
    canvas.drawOval(Rect.fromCenter(center: c, width: r*1.85, height: r*.72), grid);
    final orbit = Paint()..color = const Color(0xFFB9E9FF)..style = PaintingStyle.stroke..strokeWidth = size.width*.045..strokeCap = StrokeCap.round;
    canvas.save(); canvas.translate(c.dx,c.dy); canvas.rotate(-.48);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r*2.65, height: r*.72), orbit);
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Stat extends StatelessWidget {
  final String value, label;
  const _Stat({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
    Text(label, style: const TextStyle(fontSize: 9, color: muted)),
  ]);
}

class StoryPage extends StatelessWidget {
  final String title;
  const StoryPage({super.key, required this.title});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ZERFIC MEDIA', style: TextStyle(fontSize: 14, letterSpacing: 1, fontWeight: FontWeight.w800))),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(height: 190, decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: const LinearGradient(colors: [Color(0xFF244D8A), Color(0xFF071129)])),
        child: const Center(child: ZerficMark(size: 86))),
      const SizedBox(height: 14),
      const Text('GLOBAL ECONOMY', style: TextStyle(color: cyan, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
      const SizedBox(height: 7),
      Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, height: 1.2)),
      const SizedBox(height: 9),
      const Text('Dec 16, 2026  •  ZERFIC MEDIA Editorial Desk  •  Demo article', style: TextStyle(color: muted, fontSize: 9)),
      const SizedBox(height: 18),
      const Text('Global economic developments are shaped by domestic demand, international trade, financial conditions and policy decisions. Policymakers continue to balance economic activity with inflation risks and uncertainty across regions.', style: TextStyle(fontSize: 13, height: 1.65)),
      const SizedBox(height: 18),
      const Text('Key highlights', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('• Global growth and productivity remain central themes.\n• Inflation trends influence monetary policy decisions.\n• Trade relationships and supply-chain resilience shape regional prospects.', style: TextStyle(color: Color(0xFFB5C6E5), fontSize: 12, height: 1.8)),
      const SizedBox(height: 20),
      const Text('Sample editorial content for the ZERFIC MEDIA prototype. This is not a verified live news report.', style: TextStyle(color: muted, fontSize: 10)),
    ]),
  );
}

class SparkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = green..strokeWidth = 2..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final path = Path()..moveTo(0, size.height*.8)..lineTo(size.width*.13,size.height*.65)..lineTo(size.width*.24,size.height*.72)..lineTo(size.width*.37,size.height*.4)..lineTo(size.width*.48,size.height*.53)..lineTo(size.width*.61,size.height*.25)..lineTo(size.width*.73,size.height*.39)..lineTo(size.width*.86,size.height*.12)..lineTo(size.width,size.height*.05);
    canvas.drawPath(path,p);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(0,size.height*.83)..lineTo(size.width*.08,size.height*.75)..lineTo(size.width*.16,size.height*.79)..lineTo(size.width*.25,size.height*.55)..lineTo(size.width*.34,size.height*.63)..lineTo(size.width*.43,size.height*.39)..lineTo(size.width*.52,size.height*.48)..lineTo(size.width*.61,size.height*.3)..lineTo(size.width*.7,size.height*.38)..lineTo(size.width*.8,size.height*.16)..lineTo(size.width*.9,size.height*.22)..lineTo(size.width,size.height*.08);
    final fill = Path.from(path)..lineTo(size.width,size.height)..lineTo(0,size.height)..close();
    final paint = Paint()..shader = const LinearGradient(colors: [Color(0x66318BFF), Color(0x00176BFF)], begin: Alignment.topCenter, end: Alignment.bottomCenter).createShader(Offset.zero & size);
    canvas.drawPath(fill,paint);
    final stroke = Paint()..color = const Color(0xFF3191FF)..strokeWidth=2.2..style=PaintingStyle.stroke;
    canvas.drawPath(path,stroke);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

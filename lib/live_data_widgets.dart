import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'live_data_service.dart';

const _panel = Color(0xFF0C1731);
const _line = Color(0xFF20345F);
const _cyan = Color(0xFF56C8FF);
const _muted = Color(0xFF91A6CC);

class LiveNewsFeed extends StatefulWidget {
  final String topic;
  final int limit;
  const LiveNewsFeed({super.key, this.topic = 'economy', this.limit = 12});

  @override
  State<LiveNewsFeed> createState() => _LiveNewsFeedState();
}

class _LiveNewsFeedState extends State<LiveNewsFeed> {
  late Future<List<NewsItem>> future;

  @override
  void initState() {
    super.initState();
    future = NewsService().fetch(topic: widget.topic, limit: widget.limit);
  }

  void refresh() {
    setState(() {
      future = NewsService().fetch(topic: widget.topic, limit: widget.limit);
    });
  }

  Future<void> open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'LATEST GLOBAL NEWS',
                style: TextStyle(
                  color: _cyan,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ),
            IconButton(
              onPressed: refresh,
              icon: const Icon(Icons.refresh, color: _muted, size: 18),
              tooltip: 'Refresh news',
            ),
          ],
        ),
        FutureBuilder<List<NewsItem>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: ZerficWaveLoader()),
              );
            }
            if (snapshot.hasError) {
              return _state(
                'Live news could not be reached. Check your connection or try again shortly. Details: ${snapshot.error}',
                onTap: refresh,
              );
            }

            final items = snapshot.data ?? [];
            if (items.isEmpty) {
              return _state(
                'No recent articles were returned for this topic.',
                onTap: refresh,
              );
            }

            return Column(
              children: items.map<Widget>((item) {
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => open(item.url),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.domain,
                                  style: const TextStyle(
                                    color: _cyan,
                                    fontSize: 9,
                                  ),
                                ),
                              ),
                              Text(
                                _date(item.seenDate),
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 8,
                                ),
                              ),
                              const SizedBox(width: 5),
                              const Icon(
                                Icons.open_in_new,
                                size: 12,
                                color: _muted,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const Padding(
          padding: EdgeInsets.only(top: 5, bottom: 10),
          child: Text(
            'News metadata provided by GDELT Project. Select a headline to read the original publisher. Coverage and update timing depend on the source feed.',
            style: TextStyle(color: _muted, fontSize: 8, height: 1.4),
          ),
        ),
      ],
    );
  }

  String _date(String value) {
    if (value.length < 8) return 'Recently';
    try {
      return '${value.substring(0, 4)}-${value.substring(4, 6)}-${value.substring(6, 8)}';
    } catch (_) {
      return value;
    }
  }

  Widget _state(String message, {required VoidCallback onTap}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          Text(
            message,
            style: const TextStyle(color: _muted, fontSize: 10),
          ),
          TextButton(onPressed: onTap, child: const Text('Try again')),
        ],
      ),
    );
  }
}

class LiveEconomyPanel extends StatefulWidget {
  const LiveEconomyPanel({super.key});

  @override
  State<LiveEconomyPanel> createState() => _LiveEconomyPanelState();
}

class _LiveEconomyPanelState extends State<LiveEconomyPanel> {
  late Future<List<EconomyIndicator>> future;

  @override
  void initState() {
    super.initState();
    future = EconomyService().fetchGdp();
  }

  void refresh() {
    setState(() {
      future = EconomyService().fetchGdp();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'GDP BY COUNTRY',
                  style: TextStyle(
                    color: _cyan,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
              IconButton(
                onPressed: refresh,
                icon: const Icon(Icons.refresh, color: _muted, size: 18),
                tooltip: 'Refresh economic data',
              ),
            ],
          ),
          FutureBuilder<List<EconomyIndicator>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: ZerficWaveLoader(compact: true)),
                );
              }
              if (snapshot.hasError) {
                return const Text(
                  'Economic data unavailable. Please retry later.',
                  style: TextStyle(color: _muted, fontSize: 10),
                );
              }
              final rows = snapshot.data ?? [];
              if (rows.isEmpty) {
                return const Text(
                  'No GDP values available.',
                  style: TextStyle(color: _muted, fontSize: 10),
                );
              }
              return Column(
                children: rows.map<Widget>((entry) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.country,
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                        Text(
                          '${entry.year}  ',
                          style: const TextStyle(color: _muted, fontSize: 9),
                        ),
                        Text(
                          _money(entry.value),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 6),
          const Text(
            'Source: World Bank • GDP, current US dollars. Annual data, not a live market quote.',
            style: TextStyle(color: _muted, fontSize: 8),
          ),
        ],
      ),
    );
  }

  String _money(String raw) {
    final number = double.tryParse(raw);
    if (number == null) return raw;
    if (number >= 1e12) return '\${(number / 1e12).toStringAsFixed(2)}T';
    if (number >= 1e9) return '\${(number / 1e9).toStringAsFixed(1)}B';
    return '\${number.toStringAsFixed(0)}';
  }
}

class ZerficWaveLoader extends StatefulWidget {
  final bool compact;
  const ZerficWaveLoader({super.key, this.compact = false});
  @override
  State<ZerficWaveLoader> createState() => _ZerficWaveLoaderState();
}

class _ZerficWaveLoaderState extends State<ZerficWaveLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1750),
  )..repeat();
  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.compact ? 118 : 190,
      height: widget.compact ? 34 : 56,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => CustomPaint(
          painter: _MarketWavePainter(_controller.value),
          child: widget.compact ? const SizedBox.expand() : const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(bottom: 1),
              child: Text('SYNCING GLOBAL DATA', style: TextStyle(
                color: _muted, fontSize: 8, letterSpacing: 1.7,
                fontWeight: FontWeight.w700,
              )),
            ),
          ),
        ),
      ),
    );
  }
}

class _MarketWavePainter extends CustomPainter {
  final double progress;
  const _MarketWavePainter(this.progress);
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height * .62;
    for (var wave = 0; wave < 3; wave++) {
      final path = Path();
      final amp = h * (wave == 0 ? .30 : wave == 1 ? .19 : .11);
      final base = h * (.49 + wave * .07);
      final phase = progress * math.pi * 2 + wave * 1.25;
      for (var x = 0.0; x <= size.width; x += 2) {
        final t = x / size.width;
        final envelope = math.sin(t * math.pi).clamp(.12, 1.0).toDouble();
        final y = base + math.sin(t * math.pi * 3.2 + phase) * amp * envelope
            + math.sin(t * math.pi * 7 + phase * .7) * amp * .18;
        if (x == 0) { path.moveTo(x, y); } else { path.lineTo(x, y); }
      }
      final color = wave == 0 ? _cyan : wave == 1
          ? const Color(0xFF398DFF) : const Color(0xFF8AABFF);
      canvas.drawPath(path, Paint()
        ..color = color.withOpacity(.18)
        ..style = PaintingStyle.stroke ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      canvas.drawPath(path, Paint()
        ..color = color.withOpacity(wave == 0 ? .95 : .55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = wave == 0 ? 2.2 : 1.4
        ..strokeCap = StrokeCap.round);
    }
    final x = progress * size.width;
    final scan = Paint()..shader = LinearGradient(colors: [
      _cyan.withOpacity(0), _cyan.withOpacity(.55), _cyan.withOpacity(0),
    ]).createShader(Rect.fromLTWH(x - 15, 0, 30, h));
    canvas.drawRect(Rect.fromLTWH(x - 15, 0, 30, h), scan);
    final y = h * .48 + math.sin(progress * math.pi * 2) * h * .16;
    canvas.drawCircle(Offset(x, y), 3, Paint()..color = Colors.white.withOpacity(.95));
    canvas.drawCircle(Offset(x, y), 7, Paint()
      ..color = _cyan.withOpacity(.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
  }
  @override
  bool shouldRepaint(covariant _MarketWavePainter old) => old.progress != progress;
}

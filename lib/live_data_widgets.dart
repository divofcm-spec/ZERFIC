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
                padding: EdgeInsets.all(22),
                child: Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }
            if (snapshot.hasError) {
              return _state(
                'Could not load live news. Check your connection and retry.',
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
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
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
    if (number >= 1e12) return '\$ ${(number / 1e12).toStringAsFixed(2)}T'.replaceFirst('\$ ', '\$');
    if (number >= 1e9) return '\$ ${(number / 1e9).toStringAsFixed(1)}B'.replaceFirst('\$ ', '\$');
    return '\$ ${number.toStringAsFixed(0)}'.replaceFirst('\$ ', '\$');
  }
}

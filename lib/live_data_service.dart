import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class NewsItem {
  final String title, url, domain, seenDate, country;
  const NewsItem({required this.title, required this.url, required this.domain, required this.seenDate, required this.country});
  factory NewsItem.fromJson(Map<String,dynamic> j) => NewsItem(
    title: (j['title'] ?? 'Untitled').toString(),
    url: (j['url'] ?? '').toString(),
    domain: (j['domain'] ?? j['source'] ?? 'News source').toString(),
    seenDate: (j['seendate'] ?? '').toString(),
    country: (j['sourcecountry'] ?? '').toString(),
  );
}

class NewsService {
  static const _base='https://api.gdeltproject.org/api/v2/doc/doc';
  Future<List<NewsItem>> fetch({String topic='economy', int limit=15}) async {
    final cleanTopic = topic.trim().isEmpty ? 'economy' : topic.trim();
    final queries = [
      '($cleanTopic OR "global economy" OR finance OR business OR trade)',
      '(economy OR finance OR business OR international trade OR markets)',
    ];
    Object? lastError;
    for (final query in queries) {
      try {
        final uri=Uri.parse(_base).replace(queryParameters:{
          'query':query, 'mode':'ArtList', 'format':'json',
          'maxrecords':'$limit', 'timespan':'7d', 'sort':'DateDesc'
        });
        final r=await http.get(uri,headers:{'Accept':'application/json'}).timeout(const Duration(seconds:25));
        if(r.statusCode!=200) {
          lastError=Exception('News provider returned HTTP ${r.statusCode}');
          if(r.statusCode==429 || r.statusCode>=500) {
            await Future<void>.delayed(const Duration(milliseconds:700));
            continue;
          }
          throw lastError;
        }
        final decoded=jsonDecode(r.body);
        final rows=decoded is Map ? decoded['articles'] : null;
        if(rows is! List) {
          lastError=Exception('News provider returned an unexpected response');
          continue;
        }
        final articles=rows.whereType<Map>()
          .map((e)=>NewsItem.fromJson(Map<String,dynamic>.from(e)))
          .where((e)=>e.title.isNotEmpty && (e.url.startsWith('https://') || e.url.startsWith('http://')))
          .toList();
        if(articles.isNotEmpty) return articles;
      } on TimeoutException catch(e) {
        lastError=e;
      } catch(e) {
        lastError=e;
      }
    }
    if(lastError!=null) throw Exception('Unable to retrieve news right now: $lastError');
    return [];
  }
}

class EconomyIndicator {
  final String country, year, value;
  const EconomyIndicator(this.country,this.year,this.value);
}

class EconomyService {
  Future<List<EconomyIndicator>> fetchGdp() async {
    final uri=Uri.parse('https://api.worldbank.org/v2/country/USA;CHN;IDN;JPN;IND;DEU/indicator/NY.GDP.MKTP.CD').replace(queryParameters:{'format':'json','per_page':'100'});
    final r=await http.get(uri).timeout(const Duration(seconds:20));
    if(r.statusCode!=200) throw Exception('World Bank returned HTTP ${r.statusCode}');
    final decoded=jsonDecode(r.body);
    if(decoded is! List||decoded.length<2||decoded[1] is! List) return [];
    final latest=<String,Map<String,dynamic>>{};
    for(final row in decoded[1] as List){
      if(row is! Map||row['value']==null) continue;
      final country=(row['country'] is Map ? row['country']['value'] : 'Country').toString();
      if(!latest.containsKey(country)) latest[country]=Map<String,dynamic>.from(row);
    }
    return latest.entries.map((e)=>EconomyIndicator(e.key,(e.value['date']??'').toString(),(e.value['value'] as num).toString())).toList();
  }
}

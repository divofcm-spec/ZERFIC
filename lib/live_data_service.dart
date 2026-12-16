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
    final uri=Uri.parse(_base).replace(queryParameters:{
      'query':'($topic OR global business OR international trade)',
      'mode':'ArtList','format':'json','maxrecords':'$limit','timespan':'24h','sort':'DateDesc'
    });
    final r=await http.get(uri,headers:{'Accept':'application/json'}).timeout(const Duration(seconds:20));
    if(r.statusCode!=200) throw Exception('News service returned HTTP ${r.statusCode}');
    final decoded=jsonDecode(r.body);
    final rows=decoded is Map ? decoded['articles'] : null;
    if(rows is! List) return [];
    return rows.whereType<Map>().map((e)=>NewsItem.fromJson(Map<String,dynamic>.from(e))).where((e)=>e.title.isNotEmpty&&e.url.startsWith('http')).toList();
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

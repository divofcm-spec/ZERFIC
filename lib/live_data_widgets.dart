import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'live_data_service.dart';

const _bg=Color(0xFF050B1D), _panel=Color(0xFF0C1731), _line=Color(0xFF20345F), _cyan=Color(0xFF56C8FF), _muted=Color(0xFF91A6CC), _blue=Color(0xFF2878FF);

class LiveNewsFeed extends StatefulWidget {
 final String topic;
 final int limit;
 const LiveNewsFeed({super.key,this.topic='economy',this.limit=12});
 @override State<LiveNewsFeed> createState()=>_LiveNewsFeedState();
}
class _LiveNewsFeedState extends State<LiveNewsFeed>{
 late Future<List<NewsItem>> future;
 @override void initState(){super.initState();future=NewsService().fetch(topic:widget.topic,limit:widget.limit);}
 void refresh()=>setState(()=>future=NewsService().fetch(topic:widget.topic,limit:widget.limit));
 Future<void> open(String url) async {final uri=Uri.tryParse(url);if(uri!=null) await launchUrl(uri,mode:LaunchMode.externalApplication);}
 @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  Row(children:[const Expanded(child:Text('LATEST GLOBAL NEWS',style:TextStyle(color:_cyan,fontSize:9,fontWeight:FontWeight.bold,letterSpacing:1))),IconButton(onPressed:refresh,icon:const Icon(Icons.refresh,color:_muted,size:18),tooltip:'Refresh news')]),
  FutureBuilder<List<NewsItem>>(future:future,builder:(context,s){
   if(s.connectionState==ConnectionState.waiting)return const Padding(padding:EdgeInsets.all(22),child:Center(child:CircularProgressIndicator(strokeWidth:2)));
   if(s.hasError)return _state('Could not load live news. Check your connection and retry.',onTap:refresh);
   final items=s.data??[];
   if(items.isEmpty)return _state('No recent articles were returned for this topic.',onTap:refresh);
   return Column(children:items.map((n)=>InkWell(onTap:()=>open(n.url),child:Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:_panel,borderRadius:BorderRadius.circular(12),border:Border.all(color:_line)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(n.title,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700,height:1.35)),
    const SizedBox(height:7),
    Row(children:[Expanded(child:Text(n.domain,style:const TextStyle(color:_cyan,fontSize:9))),Text(_date(n.seenDate),style:const TextStyle(color:_muted,fontSize:8)),const SizedBox(width:5),const Icon(Icons.open_in_new,size:12,color:_muted)])
   ]))).toList());
  }),
  const Padding(padding:EdgeInsets.only(top:5,bottom:10),child:Text('News metadata provided by GDELT Project. Select a headline to read the original publisher. Coverage and update timing depend on the source feed.',style:TextStyle(color:_muted,fontSize:8,height:1.4)))
 ]);
 String _date(String s){if(s.length<8)return 'Recently';try{return '${s.substring(0,4)}-${s.substring(4,6)}-${s.substring(6,8)}';}catch(_){return s;}}
 Widget _state(String t,{required VoidCallback onTap})=>Container(width:double.infinity,padding:const EdgeInsets.all(14),margin:const EdgeInsets.only(bottom:10),decoration:BoxDecoration(color:_panel,borderRadius:BorderRadius.circular(12),border:Border.all(color:_line)),child:Column(children:[Text(t,style:const TextStyle(color:_muted,fontSize:10)),TextButton(onPressed:onTap,child:const Text('Try again'))]));
}

class LiveEconomyPanel extends StatefulWidget {
 const LiveEconomyPanel({super.key});
 @override State<LiveEconomyPanel> createState()=>_LiveEconomyPanelState();
}
class _LiveEconomyPanelState extends State<LiveEconomyPanel>{
 late Future<List<EconomyIndicator>> future;
 @override void initState(){super.initState();future=EconomyService().fetchGdp();}
 @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:_panel,borderRadius:BorderRadius.circular(13),border:Border.all(color:_line)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 const Text('GDP BY COUNTRY',style:TextStyle(color:_cyan,fontSize:9,fontWeight:FontWeight.bold,letterSpacing:1)),
 const SizedBox(height:8),
 FutureBuilder<List<EconomyIndicator>>(future:future,builder:(context,s){
 if(s.connectionState==ConnectionState.waiting)return const Padding(padding:EdgeInsets.all(12),child:Center(child:CircularProgressIndicator(strokeWidth:2)));
 if(s.hasError)return Text('Economic data unavailable. Please retry later.',style:const TextStyle(color:_muted,fontSize:10));
 final rows=s.data??[];
 if(rows.isEmpty)return const Text('No GDP values available.',style:TextStyle(color:_muted,fontSize:10));
 return Column(children:rows.map((e)=>Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Row(children:[Expanded(child:Text(e.country,style:const TextStyle(fontSize:10))),Text('${e.year}  ',style:const TextStyle(color:_muted,fontSize:9)),Text(_money(e.value),style:const TextStyle(fontSize:10,fontWeight:FontWeight.bold))]))).toList());
 }),
 const SizedBox(height:6),
 const Text('Source: World Bank • GDP, current US dollars. Annual data, not a live market quote.',style:TextStyle(color:_muted,fontSize:8))
 ]));
 String _money(String raw){final n=double.tryParse(raw);if(n==null)return raw; if(n>=1e12)return '\$'+(n/1e12).toStringAsFixed(2)+'T';if(n>=1e9)return '\$'+(n/1e9).toStringAsFixed(1)+'B';return '\$'+n.toStringAsFixed(0);}
}

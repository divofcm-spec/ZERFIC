import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const _bg = Color(0xFF050B1D);
const _panel = Color(0xFF0C1731);
const _line = Color(0xFF20345F);
const _blue = Color(0xFF2878FF);
const _cyan = Color(0xFF56C8FF);
const _muted = Color(0xFF91A6CC);

class CommunityHub extends StatefulWidget {
  final bool indonesian;
  const CommunityHub({super.key, this.indonesian = false});
  @override
  State<CommunityHub> createState() => _CommunityHubState();
}

class _CommunityHubState extends State<CommunityHub> {
  int section = 0;
  bool loading = true;
  final search = TextEditingController();
  final composer = TextEditingController();
  final Set<String> friends = {};
  final Set<String> requests = {'Lina Chen'};
  final Set<String> outgoing = {};
  final Set<String> blocked = {};
  final Map<String, List<Map<String, String>>> chats = {};
  final List<Map<String, String>> posts = [
    {'name':'Ari Pratama','country':'Indonesia','body':'What economic sectors do you think will grow fastest in Southeast Asia?','time':'Today'},
    {'name':'Lina Chen','country':'Singapore','body':'I am following regional trade developments. What is your view on supply-chain diversification?','time':'2h'},
    {'name':'Mateo Ruiz','country':'Spain','body':'How can small businesses prepare for changes in global interest rates?','time':'4h'},
  ];
  final List<Map<String, String>> people = [
    {'name':'Lina Chen','country':'Singapore','interest':'International trade','initial':'L'},
    {'name':'Mateo Ruiz','country':'Spain','interest':'Macroeconomics','initial':'M'},
    {'name':'Aisha Khan','country':'Malaysia','interest':'Business & finance','initial':'A'},
    {'name':'Kenji Sato','country':'Japan','interest':'Global markets','initial':'K'},
    {'name':'Amara Okafor','country':'Nigeria','interest':'Development economics','initial':'A'},
  ];

  String tr(String en, String id) => widget.indonesian ? id : en;

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { search.dispose(); composer.dispose(); super.dispose(); }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      friends.addAll(p.getStringList('zf_friends') ?? []);
      requests
        ..clear()
        ..addAll(p.getStringList('zf_requests') ?? ['Lina Chen']);
      outgoing.addAll(p.getStringList('zf_outgoing') ?? []);
      blocked.addAll(p.getStringList('zf_blocked') ?? []);
      final raw = p.getString('zf_chats');
      if (raw != null) {
        try {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          for (final e in decoded.entries) {
            chats[e.key] = (e.value as List).map((m) => Map<String,String>.from(m)).toList();
          }
        } catch (_) {}
      }
      loading = false;
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('zf_friends', friends.toList());
    await p.setStringList('zf_requests', requests.toList());
    await p.setStringList('zf_outgoing', outgoing.toList());
    await p.setStringList('zf_blocked', blocked.toList());
    await p.setString('zf_chats', jsonEncode(chats));
  }

  void _toast(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating, backgroundColor: const Color(0xFF172B49)));

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(15,14,15,8), child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('CONNECT PERSPECTIVES','HUBUNGKAN PERSPEKTIF'), style: const TextStyle(color:_cyan,fontSize:9,letterSpacing:1,fontWeight:FontWeight.bold)),
          Text(tr('Community','Komunitas'), style: const TextStyle(fontSize:22,fontWeight:FontWeight.w900)),
        ])),
        IconButton(onPressed: _newPost, icon: const Icon(Icons.add_circle_outline,color:_cyan), tooltip: tr('Create post','Buat postingan')),
      ])),
      SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal:12), child: Row(children: [
        _tab(tr('Discussions','Diskusi'),0,Icons.forum_outlined),
        _tab(tr('Find Friends','Cari Teman'),1,Icons.person_search_outlined),
        _tab(tr('Friends','Teman'),2,Icons.people_outline),
        _tab(tr('Messages','Pesan'),3,Icons.chat_bubble_outline),
        _tab(tr('Requests','Permintaan'),4,Icons.mark_email_unread_outlined),
      ])),
      const SizedBox(height:8),
      Expanded(child: IndexedStack(index:section,children:[
        _discussions(),_findFriends(),_friends(),_messages(),_requests()
      ])),
    ]);
  }

  Widget _tab(String title,int index,IconData icon) => Padding(padding:const EdgeInsets.only(right:6),child:ChoiceChip(
    avatar:Icon(icon,size:15,color:section==index?Colors.white:_muted),
    label:Text(title,style:const TextStyle(fontSize:10)),
    selected:section==index,onSelected:(_)=>setState(()=>section=index),
    selectedColor:_blue,backgroundColor:_panel,side:BorderSide(color:section==index?_blue:_line),
  ));

  Widget _discussions() => ListView(padding:const EdgeInsets.fromLTRB(15,5,15,22),children:[
    _searchField(tr('Search discussions','Cari diskusi')),
    const SizedBox(height:8),
    ...posts.map((p)=>Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:_panel,borderRadius:BorderRadius.circular(12),border:Border.all(color:_line)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[CircleAvatar(radius:15,backgroundColor:_blue,child:Text(p['name']![0])),const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(p['name']!,style:const TextStyle(fontSize:11,fontWeight:FontWeight.bold)),Text('${p['country']} • ${p['time']}',style:const TextStyle(fontSize:9,color:_muted))])),IconButton(onPressed:()=>_report(p['name']!),icon:const Icon(Icons.more_horiz,color:_muted,size:19))]),
      const SizedBox(height:8),Text(p['body']!,style:const TextStyle(fontSize:12,height:1.4)),
      const SizedBox(height:9),Row(children:[TextButton.icon(onPressed:()=>_toast(tr('Discussion saved locally.','Diskusi disimpan secara lokal.')),icon:const Icon(Icons.bookmark_border,size:15),label:Text(tr('Save','Simpan'),style:const TextStyle(fontSize:10))),const Spacer(),TextButton(onPressed:()=>_toast(tr('Comments will be available in the connected community service.','Komentar tersedia setelah layanan komunitas terhubung.')),child:Text(tr('Comment','Komentar'),style:const TextStyle(fontSize:10)))])
    ]))),
    _note(tr('Discussion posts are sample content in this offline prototype.','Postingan diskusi adalah contoh dalam prototipe offline ini.')),
  ]);

  Widget _findFriends() => ListView(padding:const EdgeInsets.fromLTRB(15,5,15,20),children:[
    _searchField(tr('Search people, countries or interests','Cari orang, negara, atau minat')),
    const SizedBox(height:10),
    ...people.where((p)=>!blocked.contains(p['name'])).where((p)=>search.text.isEmpty || p.values.join(' ').toLowerCase().contains(search.text.toLowerCase())).map((p)=>_personCard(p,action: friends.contains(p['name'])?tr('Added','Ditambahkan'):outgoing.contains(p['name'])?tr('Pending','Menunggu'):tr('Add','Tambah'),onTap:(){setState(()=>outgoing.add(p['name']!));_save();_toast(tr('Friend request saved on this device.','Permintaan teman tersimpan di perangkat ini.'));})),
    _note(tr('These are sample community profiles. Real cross-user friend requests need accounts and a server.','Ini profil contoh. Permintaan pertemanan lintas pengguna membutuhkan akun dan server.')),
  ]);

  Widget _friends() => ListView(padding:const EdgeInsets.all(15),children:[
    if(friends.isEmpty) _empty(Icons.people_outline,tr('No friends yet','Belum ada teman'),tr('Accept a request or find people to connect with.','Terima permintaan atau cari orang untuk terhubung.')),
    ...friends.where((n)=>!blocked.contains(n)).map((n)=>_personCard(_person(n),action:tr('Chat','Chat'),onTap:()=>_openChat(n))),
  ]);

  Widget _requests() => ListView(padding:const EdgeInsets.all(15),children:[
    if(requests.isEmpty) _empty(Icons.mark_email_read_outlined,tr('No pending requests','Tidak ada permintaan'),tr('New friend requests will appear here.','Permintaan pertemanan baru akan muncul di sini.')),
    ...requests.map((n)=>_personCard(_person(n),action:tr('Accept','Terima'),onTap:(){setState((){requests.remove(n);friends.add(n);chats.putIfAbsent(n,()=>[]);});_save();_toast(tr('You are now connected with $n.','Sekarang kamu terhubung dengan $n.'));},secondary:tr('Decline','Tolak'),onSecondary:(){setState(()=>requests.remove(n));_save();})),
  ]);

  Widget _messages() => ListView(padding:const EdgeInsets.all(15),children:[
    if(friends.isEmpty) _empty(Icons.chat_bubble_outline,tr('Your inbox is empty','Kotak pesan kosong'),tr('Add friends first to start a conversation.','Tambahkan teman terlebih dahulu untuk memulai percakapan.')),
    ...friends.where((n)=>!blocked.contains(n)).map((n){final msgs=chats[n]??[];final last=msgs.isEmpty?tr('Start a conversation','Mulai percakapan'):msgs.last['text']!;return ListTile(contentPadding:const EdgeInsets.symmetric(vertical:4),leading:CircleAvatar(backgroundColor:_blue,child:Text(n[0])),title:Text(n,style:const TextStyle(fontSize:12,fontWeight:FontWeight.bold)),subtitle:Text(last,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10,color:_muted)),trailing:const Icon(Icons.chevron_right,color:_muted),onTap:()=>_openChat(n));}),
    _note(tr('Messages are stored locally on this device in this prototype; they are not delivered to other users yet.','Pesan tersimpan lokal di perangkat ini; belum terkirim ke pengguna lain.')),
  ]);

  Map<String,String> _person(String name) => people.firstWhere((p)=>p['name']==name,orElse:()=>{'name':name,'country':'Community','interest':'Member','initial':name.isEmpty?'?':name[0]});
  Widget _personCard(Map<String,String> p,{required String action,required VoidCallback onTap,String? secondary,VoidCallback? onSecondary}) => Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:_panel,borderRadius:BorderRadius.circular(11),border:Border.all(color:_line)),child:Row(children:[
    CircleAvatar(backgroundColor:const Color(0xFF1B3D70),child:Text(p['initial']??p['name']![0],style:const TextStyle(color:Colors.white))),
    const SizedBox(width:9),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(p['name']!,style:const TextStyle(fontSize:11,fontWeight:FontWeight.bold)),Text('${p['country']} • ${p['interest']}',style:const TextStyle(fontSize:9,color:_muted))])),
    if(secondary!=null)TextButton(onPressed:onSecondary,child:Text(secondary,style:const TextStyle(fontSize:9))),
    OutlinedButton(onPressed:action==tr('Pending','Menunggu')||action==tr('Added','Ditambahkan')?null:onTap,style:OutlinedButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:10),minimumSize:const Size(0,32)),child:Text(action,style:const TextStyle(fontSize:9))),
  ]));

  Widget _searchField(String hint) => TextField(controller:search,onChanged:(_)=>setState((){}),style:const TextStyle(fontSize:11),decoration:InputDecoration(prefixIcon:const Icon(Icons.search,size:18),hintText:hint,hintStyle:const TextStyle(fontSize:10,color:_muted),filled:true,fillColor:_panel,contentPadding:const EdgeInsets.symmetric(vertical:0),border:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:const BorderSide(color:_line)),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:const BorderSide(color:_line))));

  Widget _empty(IconData icon,String title,String detail)=>Padding(padding:const EdgeInsets.only(top:55),child:Column(children:[Icon(icon,size:38,color:_muted),const SizedBox(height:10),Text(title,style:const TextStyle(fontSize:14,fontWeight:FontWeight.bold)),const SizedBox(height:5),Text(detail,textAlign:TextAlign.center,style:const TextStyle(fontSize:10,color:_muted))]));
  Widget _note(String text)=>Padding(padding:const EdgeInsets.only(top:12,bottom:8),child:Text(text,style:const TextStyle(color:_muted,fontSize:9,height:1.4)));

  Future<void> _newPost() async {
    final c=TextEditingController();
    final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(backgroundColor:_panel,title:Text(tr('Create discussion','Buat diskusi')),content:TextField(controller:c,maxLines:4,decoration:InputDecoration(hintText:tr('Share an economic idea or question…','Bagikan ide atau pertanyaan ekonomi…'))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel','Batal'))),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:Text(tr('Post','Kirim')))]));
    if(result!=null&&result.isNotEmpty){setState(()=>posts.insert(0,{'name':'You','country':'Your profile','body':result,'time':tr('Just now','Baru saja')}));}
    c.dispose();
  }

  void _openChat(String name) {
    chats.putIfAbsent(name,()=>[]);
    Navigator.push(context,MaterialPageRoute(builder:(_)=>_ChatPage(name:name,initial:chats[name]!,indonesian:widget.indonesian,onChanged:(m){setState(()=>chats[name]=m);_save();},onBlock:()=>_block(name),onReport:()=>_report(name))));
  }

  Future<void> _block(String name) async {setState(()=>blocked.add(name));await _save();if(mounted)_toast(tr('$name has been blocked on this device.','$name diblokir di perangkat ini.'));}
  void _report(String name)=>showDialog(context:context,builder:(ctx)=>AlertDialog(backgroundColor:_panel,title:Text(tr('Report $name?','Laporkan $name?')),content:Text(tr('This demo records no report on a server. In the full service, reports go to moderation.','Demo ini belum mengirim laporan ke server. Pada layanan penuh, laporan diteruskan ke moderasi.')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close','Tutup'))),TextButton(onPressed:(){Navigator.pop(ctx);_block(name);},child:Text(tr('Block user','Blokir pengguna')))]));

  Future<void> _openChatTranslation(String text, bool from, void Function(String) done) async {
    try {
      final pair=widget.indonesian?'en|id':'id|en';
      final uri=Uri.https('api.mymemory.translated.net','/get',{'q':text,'langpair':pair});
      final response=await http.get(uri).timeout(const Duration(seconds:12));
      if(response.statusCode==200){final data=jsonDecode(response.body);final translated=data['responseData']?['translatedText'];if(translated is String&&translated.isNotEmpty){done(translated);return;}}
      throw Exception('translation unavailable');
    } catch(_){_toast(tr('Translation unavailable. Check your internet connection.','Terjemahan tidak tersedia. Periksa koneksi internet.'));}
  }
}

class _ChatPage extends StatefulWidget {
  final String name; final List<Map<String,String>> initial; final bool indonesian;
  final ValueChanged<List<Map<String,String>>> onChanged; final VoidCallback onBlock,onReport;
  const _ChatPage({required this.name,required this.initial,required this.indonesian,required this.onChanged,required this.onBlock,required this.onReport});
  @override State<_ChatPage> createState()=>_ChatPageState();
}
class _ChatPageState extends State<_ChatPage>{
  late List<Map<String,String>> messages;
  final input=TextEditingController();
  String tr(String en,String id)=>widget.indonesian?id:en;
  @override void initState(){super.initState();messages=widget.initial.map((e)=>Map<String,String>.from(e)).toList();}
  @override void dispose(){input.dispose();super.dispose();}
  void send(){final text=input.text.trim();if(text.isEmpty)return;setState(()=>messages.add({'text':text,'mine':'1','time':DateTime.now().toIso8601String()}));input.clear();widget.onChanged(messages);}
  Future<void> translate(int i) async {
    final msg=messages[i];if(msg['translated']!=null){setState(()=>msg.remove('translated'));widget.onChanged(messages);return;}
    try{final pair=widget.indonesian?'en|id':'id|en';final uri=Uri.https('api.mymemory.translated.net','/get',{'q':msg['text']!,'langpair':pair});final res=await http.get(uri).timeout(const Duration(seconds:12));final value=jsonDecode(res.body)['responseData']['translatedText'];if(value is String){setState(()=>msg['translated']=value);widget.onChanged(messages);}}
    catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tr('Could not translate. Check internet.','Gagal menerjemahkan. Periksa internet.'))));}
  }
  @override Widget build(BuildContext context)=>Scaffold(backgroundColor:_bg,appBar:AppBar(backgroundColor:_bg,title:Row(children:[CircleAvatar(radius:15,backgroundColor:_blue,child:Text(widget.name[0])),const SizedBox(width:8),Text(widget.name,style:const TextStyle(fontSize:14))]),actions:[PopupMenuButton<String>(onSelected:(v)=>v=='block'?widget.onBlock():widget.onReport(),itemBuilder:(_)=>[PopupMenuItem(value:'block',child:Text(tr('Block','Blokir'))),PopupMenuItem(value:'report',child:Text(tr('Report','Laporkan')))])]),body:Column(children:[
    Expanded(child:messages.isEmpty?Center(child:Text(tr('Say hello to start this local demo chat.','Sapa teman untuk memulai chat demo lokal.'),style:const TextStyle(color:_muted,fontSize:11))):ListView.builder(padding:const EdgeInsets.all(14),itemCount:messages.length,itemBuilder:(ctx,i){final m=messages[i];final mine=m['mine']=='1';return Align(alignment:mine?Alignment.centerRight:Alignment.centerLeft,child:Container(constraints:const BoxConstraints(maxWidth:290),margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(11),decoration:BoxDecoration(color:mine?const Color(0xFF153C78):_panel,borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.end,children:[Align(alignment:Alignment.centerLeft,child:Text(m['text']!,style:const TextStyle(fontSize:12,height:1.4))),if(m['translated']!=null)Padding(padding:const EdgeInsets.only(top:7),child:Align(alignment:Alignment.centerLeft,child:Text(m['translated']!,style:const TextStyle(color:_cyan,fontSize:11)))),TextButton(onPressed:()=>translate(i),style:TextButton.styleFrom(padding:EdgeInsets.zero,minimumSize:const Size(0,24)),child:Text(m['translated']==null?tr('Translate','Terjemahkan'):tr('Hide translation','Sembunyikan terjemahan'),style:const TextStyle(fontSize:9,color:_cyan)))])));})),
    SafeArea(top:false,child:Padding(padding:const EdgeInsets.fromLTRB(10,6,10,10),child:Row(children:[Expanded(child:TextField(controller:input,onSubmitted:(_)=>send(),minLines:1,maxLines:4,decoration:InputDecoration(hintText:tr('Write a message…','Tulis pesan…'),filled:true,fillColor:_panel,border:OutlineInputBorder(borderRadius:BorderRadius.circular(24),borderSide:const BorderSide(color:_line)),contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:10)))),const SizedBox(width:7),IconButton.filled(onPressed:send,icon:const Icon(Icons.send,size:18))])))
  ]));
}

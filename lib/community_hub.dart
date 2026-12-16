import 'dart:async';
import 'package:flutter/material.dart';
import 'community_backend.dart';
const _bg=Color(0xFF050B1D),_panel=Color(0xFF0C1731),_line=Color(0xFF20345F),_blue=Color(0xFF2878FF),_cyan=Color(0xFF56C8FF),_muted=Color(0xFF91A6CC);
String _s(dynamic v)=>v==null?'':v.toString();

class CommunityHub extends StatefulWidget {
 final bool indonesian; const CommunityHub({super.key,this.indonesian=false});
 @override State<CommunityHub> createState()=>_CommunityHubState();
}
class _CommunityHubState extends State<CommunityHub>{
 final api=CommunityBackend.instance; int tab=0; bool boot=true,busy=false,register=false;
 final email=TextEditingController(),password=TextEditingController(),display=TextEditingController(),country=TextEditingController(),search=TextEditingController();
 Timer? debounce;
 List<Map<String,dynamic>> posts=[],likes=[],incoming=[],outgoing=[],friendRows=[],people=[];
 Map<String,Map<String,dynamic>> profiles={}; Map<String,dynamic>? me; Set<String> saved={},blocked={};
 String tr(String a,String b)=>widget.indonesian?b:a;
 @override void initState(){super.initState();start();}
 @override void dispose(){for(final c in [email,password,display,country,search]){c.dispose();}debounce?.cancel();super.dispose();}
 void toast(String m){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(m),behavior:SnackBarBehavior.floating));}
 String name(String id)=>_s(profiles[id]?['display_name']).isEmpty?'ZERFIC Member':_s(profiles[id]?['display_name']);
 List<String> get friends=>friendRows.map((f)=>_s(f['user_a'])==api.userId?_s(f['user_b']):_s(f['user_a'])).toList();
 Future<void> start()async{try{await api.restore();if(api.signedIn)await reload();}catch(e){toast('$e');}if(mounted)setState(()=>boot=false);}
 Future<void> reload()async{
  if(!api.signedIn)return;
  final r=await Future.wait([api.posts(),api.incomingRequests(),api.outgoingRequests(),api.friendships(),api.savedPosts(),api.blockedUsers(),api.myProfile()]);
  final p=r[0] as List<Map<String,dynamic>>,inc=r[1] as List<Map<String,dynamic>>,out=r[2] as List<Map<String,dynamic>>,fr=r[3] as List<Map<String,dynamic>>;
  final ids=<String>{...p.map((x)=>_s(x['user_id'])),...inc.map((x)=>_s(x['sender_id'])),...out.map((x)=>_s(x['receiver_id']))};
  for(final f in fr){ids.add(_s(f['user_a'])==api.userId?_s(f['user_b']):_s(f['user_a']));}
  final ps=await api.profilesByIds(ids.toList());final lk=await api.likesForPosts(p.map((x)=>_s(x['id'])).toList());
  if(!mounted)return;
  setState((){posts=p;incoming=inc;outgoing=out;friendRows=fr;likes=lk;profiles={for(final x in ps)_s(x['user_id']):x};saved=(r[4] as List<Map<String,dynamic>>).map((x)=>_s(x['post_id'])).toSet();blocked=(r[5] as List<Map<String,dynamic>>).map((x)=>_s(x['blocked_id'])).toSet();me=r[6] as Map<String,dynamic>?;});
 }
 Future<void> run(Future<void> Function() fn,{String? success})async{if(busy)return;setState(()=>busy=true);try{await fn();await reload();if(success!=null)toast(success);}catch(e){toast('$e');}if(mounted)setState(()=>busy=false);}
 Future<void> auth()async{setState(()=>busy=true);try{if(register){toast(await api.signUp(email.text,password.text,display.text,country.text));}else{await api.signIn(email.text,password.text);await reload();toast(tr('Signed in.','Berhasil masuk.'));}}catch(e){toast('$e');}if(mounted)setState(()=>busy=false);}
 Future<void> logout()async{await api.signOut();if(mounted)setState((){posts=[];friendRows=[];tab=0;});}
 Future<void> searchPeople(String q)async{try{final r=await api.profiles(q);if(mounted)setState(()=>people=r.where((p)=>_s(p['user_id'])!=api.userId&&!blocked.contains(_s(p['user_id']))).toList());}catch(e){toast('$e');}}
 Future<void> createPost()async{final c=TextEditingController();String cat='Discussion';final v=await showDialog<Map<String,String>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,sd)=>AlertDialog(backgroundColor:_panel,title:Text(tr('Create post','Buat postingan')),content:Column(mainAxisSize:MainAxisSize.min,children:[DropdownButtonFormField<String>(value:cat,dropdownColor:_panel,items:['Discussion','Markets','Trade','Business','Policy','Question'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(x)=>sd(()=>cat=x??'Discussion')),TextField(controller:c,maxLines:5,maxLength:5000,decoration:InputDecoration(hintText:tr('Share an idea…','Bagikan ide…')))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel','Batal'))),FilledButton(onPressed:()=>Navigator.pop(ctx,{'body':c.text.trim(),'cat':cat}),child:Text(tr('Publish','Terbitkan')))])));if(v!=null&&_s(v['body']).isNotEmpty)await run(()=>api.createPost(v['body']!,v['cat']!),success:tr('Post published.','Postingan diterbitkan.'));c.dispose();}
 Future<void> comments(Map<String,dynamic> p)=>Navigator.push(context,MaterialPageRoute(builder:(_)=>_Comments(api:api,post:p,indonesian:widget.indonesian)));
 Future<void> chat(String id)=>Navigator.push(context,MaterialPageRoute(builder:(_)=>_Chat(api:api,id:id,title:name(id),indonesian:widget.indonesian)));
 Future<void> report(String id,{String? postId})async{final c=TextEditingController();final v=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(backgroundColor:_panel,title:Text(tr('Report content','Laporkan konten')),content:TextField(controller:c,maxLines:3,decoration:InputDecoration(hintText:tr('Reason…','Alasan…'))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel','Batal'))),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:Text(tr('Send','Kirim')))]));if(v!=null&&v.length>=3)await run(()=>api.reportUser(id,v,postId:postId),success:tr('Report sent.','Laporan dikirim.'));c.dispose();}
 Future<void> block(String id)async{final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(backgroundColor:_panel,title:Text(tr('Block member?','Blokir anggota?')),content:Text(tr('This member will be hidden and cannot message you.','Anggota ini disembunyikan dan tidak dapat mengirim pesan.')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel','Batal'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Block','Blokir')))]));if(yes==true)await run(()=>api.blockUser(id),success:tr('Member blocked.','Anggota diblokir.'));}
 @override Widget build(BuildContext context){
  if(boot)return const Center(child:CircularProgressIndicator());if(!api.signedIn)return authView();
  return Column(children:[
   Padding(padding:const EdgeInsets.fromLTRB(15,14,15,8),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('CONNECT PERSPECTIVES','HUBUNGKAN PERSPEKTIF'),style:const TextStyle(color:_cyan,fontSize:9,letterSpacing:1)),Text(tr('Community','Komunitas'),style:const TextStyle(fontSize:22,fontWeight:FontWeight.w900)),Text(_s(me?['display_name']),style:const TextStyle(color:_muted,fontSize:10))])),IconButton(onPressed:reload,icon:const Icon(Icons.refresh,color:_cyan)),IconButton(onPressed:createPost,icon:const Icon(Icons.add_circle_outline,color:_cyan))])),
   SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[chip('Feed',0,Icons.forum),chip(tr('Discover','Cari'),1,Icons.search),chip(tr('Friends','Teman'),2,Icons.people),chip(tr('Requests','Permintaan'),3,Icons.mail),chip(tr('Messages','Pesan'),4,Icons.chat),chip(tr('Saved','Tersimpan'),5,Icons.bookmark),chip(tr('Profile','Profil'),6,Icons.person)])),
   Expanded(child:IndexedStack(index:tab,children:[feed(),discover(),friendList(),requests(),messages(),savedView(),profileView()]))
  ]);
 }
 Widget authView()=>Center(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:_panel,borderRadius:BorderRadius.circular(18),border:Border.all(color:_line)),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Icon(Icons.public,color:_cyan,size:42),Text(tr('Join the global community','Gabung komunitas global'),textAlign:TextAlign.center,style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800)),const SizedBox(height:12),if(register)TextField(controller:display,decoration:InputDecoration(labelText:tr('Display name','Nama tampilan'))),if(register)TextField(controller:country,decoration:InputDecoration(labelText:tr('Country','Negara'))),TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email')),TextField(controller:password,obscureText:true,decoration:InputDecoration(labelText:tr('Password','Kata sandi'))),const SizedBox(height:12),FilledButton(onPressed:busy?null:auth,child:Text(register?tr('Create account','Buat akun'):tr('Sign in','Masuk'))),TextButton(onPressed:()=>setState(()=>register=!register),child:Text(register?tr('Have an account? Sign in','Sudah punya akun? Masuk'):tr('Create a new account','Buat akun baru')))]))));
 Widget chip(String label,int i,IconData icon)=>Padding(padding:const EdgeInsets.only(right:5),child:ChoiceChip(avatar:Icon(icon,size:14,color:tab==i?Colors.white:_muted),label:Text(label,style:const TextStyle(fontSize:10)),selected:tab==i,onSelected:(_){setState(()=>tab=i);if(i==1)searchPeople(search.text);},selectedColor:_blue,backgroundColor:_panel));
 Widget feed()=>RefreshIndicator(onRefresh:reload,child:ListView(padding:const EdgeInsets.all(14),children:[Text(tr('GLOBAL DISCUSSIONS','DISKUSI GLOBAL'),style:const TextStyle(color:_cyan,fontSize:9,letterSpacing:1)),if(posts.isEmpty)empty(Icons.forum,tr('No posts yet','Belum ada postingan'),tr('Create the first discussion.','Buat diskusi pertama.')),...posts.map(postCard)]));
 Widget postCard(Map<String,dynamic> p) {
  final id=_s(p['id']);
  final uid=_s(p['user_id']);
  final liked=likes.any((x)=>_s(x['post_id'])==id && _s(x['user_id'])==api.userId);
  final count=likes.where((x)=>_s(x['post_id'])==id).length;
  return Container(
   margin:const EdgeInsets.only(top:10),padding:const EdgeInsets.all(13),
   decoration:BoxDecoration(color:_panel,borderRadius:BorderRadius.circular(13),border:Border.all(color:_line)),
   child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[
     CircleAvatar(backgroundColor:_blue,child:Text(name(uid)[0].toUpperCase())),
     const SizedBox(width:8),
     Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(name(uid),style:const TextStyle(fontSize:11,fontWeight:FontWeight.bold)),
      Text(_s(profiles[uid]?['country'])+' • '+_s(p['category']),style:const TextStyle(fontSize:9,color:_muted)),
     ])),
     PopupMenuButton<String>(
      onSelected:(v){if(v=='report')report(uid,postId:id);if(v=='block')block(uid);if(v=='delete')run(()=>api.deletePost(id));},
      itemBuilder:(_)=>[
       if(uid!=api.userId)PopupMenuItem(value:'report',child:Text(tr('Report','Laporkan'))),
       if(uid!=api.userId)PopupMenuItem(value:'block',child:Text(tr('Block','Blokir'))),
       if(uid==api.userId)PopupMenuItem(value:'delete',child:Text(tr('Delete','Hapus'))),
      ],
     ),
    ]),
    const SizedBox(height:8),
    Text(_s(p['body']),style:const TextStyle(fontSize:12,height:1.4)),
    const Divider(color:_line),
    Row(children:[
     TextButton.icon(onPressed:()=>run(()async{await api.toggleLike(id,liked);}),icon:Icon(liked?Icons.favorite:Icons.favorite_border,color:liked?Colors.pinkAccent:_muted,size:17),label:Text('$count')),
     TextButton.icon(onPressed:()=>comments(p),icon:const Icon(Icons.comment_outlined,size:16),label:Text(tr('Comment','Komentar'))),
     const Spacer(),
     IconButton(onPressed:()=>run(()async{await api.toggleSaved(id,saved.contains(id));}),icon:Icon(saved.contains(id)?Icons.bookmark:Icons.bookmark_border,color:_cyan)),
    ]),
   ]),
  );
 }
 Widget discover()=>ListView(padding:const EdgeInsets.all(14),children:[TextField(controller:search,onChanged:(v){debounce?.cancel();debounce=Timer(const Duration(milliseconds:350),()=>searchPeople(v));},decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:tr('Search name, country, interest','Cari nama, negara, minat'),filled:true,fillColor:_panel)),const SizedBox(height:10),...people.map((p){final id=_s(p['user_id']);final f=friends.contains(id),pending=outgoing.any((x)=>_s(x['receiver_id'])==id);return member(p,f?tr('Friends','Teman'):pending?tr('Pending','Menunggu'):tr('Add','Tambah'),f||pending?null:()=>run(()=>api.sendRequest(id),success:tr('Request sent.','Permintaan dikirim.')));})]);
 Widget member(Map<String,dynamic> p,String label,VoidCallback? tap)=>Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:_panel,borderRadius:BorderRadius.circular(11),border:Border.all(color:_line)),child:Row(children:[CircleAvatar(backgroundColor:_blue,child:Text(_s(p['display_name']).isEmpty?'Z':_s(p['display_name'])[0].toUpperCase())),const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(_s(p['display_name']),style:const TextStyle(fontSize:11,fontWeight:FontWeight.bold)),Text(_s(p['country'])+' • '+_s(p['interests']),style:const TextStyle(fontSize:9,color:_muted))])),OutlinedButton(onPressed:tap,child:Text(label,style:const TextStyle(fontSize:9))) ]));
 Widget friendList()=>ListView(padding:const EdgeInsets.all(14),children:[if(friends.isEmpty)empty(Icons.people,tr('No friends yet','Belum ada teman'),tr('Find members to connect.','Cari anggota untuk terhubung.')),...friends.map((id)=>member(profiles[id]??{'display_name':name(id),'country':'','interests':''},tr('Message','Pesan'),()=>chat(id)))]);
 Widget requests()=>ListView(padding:const EdgeInsets.all(14),children:[Text(tr('INCOMING REQUESTS','PERMINTAAN MASUK'),style:const TextStyle(color:_cyan,fontSize:9)),if(incoming.isEmpty)empty(Icons.mail,tr('No requests','Tidak ada permintaan'),tr('New requests appear here.','Permintaan baru muncul di sini.')),...incoming.map((r){final id=_s(r['sender_id']);return Column(children:[member(profiles[id]??{'display_name':name(id),'country':'','interests':''},tr('Accept','Terima'),()=>run(()=>api.respondRequest(_s(r['id']),true),success:tr('Accepted.','Diterima.'))),TextButton(onPressed:()=>run(()=>api.respondRequest(_s(r['id']),false)),child:Text(tr('Decline','Tolak')))]);}),Text(tr('SENT REQUESTS','PERMINTAAN TERKIRIM'),style:const TextStyle(color:_cyan,fontSize:9)),...outgoing.map((r)=>Text(name(_s(r['receiver_id']))+' • '+tr('Pending','Menunggu'),style:const TextStyle(color:_muted,fontSize:10)))]);
 Widget messages()=>ListView(padding:const EdgeInsets.all(14),children:[if(friends.isEmpty)empty(Icons.chat,tr('Inbox empty','Kotak pesan kosong'),tr('Add a friend to start chatting.','Tambah teman untuk mulai chat.')),...friends.map((id)=>ListTile(leading:CircleAvatar(backgroundColor:_blue,child:Text(name(id)[0])),title:Text(name(id)),subtitle:Text(_s(profiles[id]?['country']),style:const TextStyle(color:_muted)),onTap:()=>chat(id)))]);
 Widget savedView()=>ListView(padding:const EdgeInsets.all(14),children:[if(saved.isEmpty)empty(Icons.bookmark,tr('No saved posts','Belum ada postingan tersimpan'),tr('Save posts to read later.','Simpan postingan untuk nanti.')),...posts.where((p)=>saved.contains(_s(p['id']))).map(postCard)]);
 Widget profileView() {
  final n=TextEditingController(text:_s(me?['display_name']));
  final c=TextEditingController(text:_s(me?['country']));
  final i=TextEditingController(text:_s(me?['interests']));
  return ListView(padding:const EdgeInsets.all(16),children:[
   const CircleAvatar(radius:30,backgroundColor:_blue,child:Icon(Icons.person,size:30)),
   Text(_s(api.email),textAlign:TextAlign.center,style:const TextStyle(color:_muted)),
   TextField(controller:n,decoration:InputDecoration(labelText:tr('Display name','Nama tampilan'))),
   TextField(controller:c,decoration:InputDecoration(labelText:tr('Country','Negara'))),
   TextField(controller:i,decoration:InputDecoration(labelText:tr('Interests','Minat'))),
   FilledButton(onPressed:()=>run(()=>api.updateProfile(n.text,c.text,i.text),success:tr('Profile saved.','Profil disimpan.')),child:Text(tr('Save profile','Simpan profil'))),
   OutlinedButton(onPressed:logout,child:Text(tr('Sign out','Keluar'))),
  ]);
 }
 Widget empty(IconData i,String a,String b)=>Padding(padding:const EdgeInsets.all(24),child:Column(children:[Icon(i,color:_muted,size:34),Text(a,style:const TextStyle(fontWeight:FontWeight.bold)),Text(b,textAlign:TextAlign.center,style:const TextStyle(color:_muted,fontSize:10))]));
}

class _Comments extends StatefulWidget{final CommunityBackend api;final Map<String,dynamic> post;final bool indonesian;const _Comments({required this.api,required this.post,required this.indonesian});@override State<_Comments> createState()=>_CommentsState();}
class _CommentsState extends State<_Comments>{final input=TextEditingController();List<Map<String,dynamic>> rows=[];bool loading=true;String tr(String a,String b)=>widget.indonesian?b:a;@override void initState(){super.initState();load();}Future<void> load()async{try{final r=await widget.api.comments(_s(widget.post['id']));if(mounted)setState((){rows=r;loading=false;});}catch(e){if(mounted)setState(()=>loading=false);}}Future<void> send()async{if(input.text.trim().isEmpty)return;try{await widget.api.addComment(_s(widget.post['id']),input.text.trim());input.clear();await load();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}}@override void dispose(){input.dispose();super.dispose();}@override Widget build(BuildContext context)=>Scaffold(backgroundColor:_bg,appBar:AppBar(backgroundColor:_bg,title:Text(tr('Comments','Komentar'))),body:Column(children:[Expanded(child:loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(14),children:[Text(_s(widget.post['body'])),const Divider(color:_line),...rows.map((r)=>ListTile(title:Text('Member'),subtitle:Text(_s(r['body']))))])),SafeArea(child:Row(children:[Expanded(child:TextField(controller:input,decoration:InputDecoration(hintText:tr('Write a comment…','Tulis komentar…')))),IconButton(onPressed:send,icon:const Icon(Icons.send))]))]));}

class _Chat extends StatefulWidget{final CommunityBackend api;final String id,title;final bool indonesian;const _Chat({required this.api,required this.id,required this.title,required this.indonesian});@override State<_Chat> createState()=>_ChatState();}
class _ChatState extends State<_Chat>{final input=TextEditingController();List<Map<String,dynamic>> rows=[];Timer? timer;bool loading=true;String? error;String tr(String a,String b)=>widget.indonesian?b:a;@override void initState(){super.initState();refresh();timer=Timer.periodic(const Duration(seconds:5),(_)=>refresh());}Future<void> refresh()async{try{final r=await widget.api.messages(widget.id);if(mounted)setState((){rows=r;loading=false;error=null;});}catch(e){if(mounted)setState(()=>error='$e');}}Future<void> send()async{final v=input.text.trim();if(v.isEmpty)return;try{await widget.api.sendMessage(widget.id,v);input.clear();await refresh();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}}@override void dispose(){timer?.cancel();input.dispose();super.dispose();}@override Widget build(BuildContext context)=>Scaffold(backgroundColor:_bg,appBar:AppBar(backgroundColor:_bg,title:Text(widget.title)),body:Column(children:[if(error!=null)Text(error!,style:const TextStyle(color:Colors.orange,fontSize:10)),Expanded(child:loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(12),children:rows.map((m){final mine=_s(m['sender_id'])==widget.api.userId;return Align(alignment:mine?Alignment.centerRight:Alignment.centerLeft,child:Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(11),constraints:const BoxConstraints(maxWidth:290),decoration:BoxDecoration(color:mine?const Color(0xFF153C78):_panel,borderRadius:BorderRadius.circular(12)),child:Text(_s(m['body']))));}).toList())),SafeArea(child:Row(children:[Expanded(child:TextField(controller:input,onSubmitted:(_)=>send(),decoration:InputDecoration(hintText:tr('Write a message…','Tulis pesan…')))),IconButton(onPressed:send,icon:const Icon(Icons.send))]))]));}

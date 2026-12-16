import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CommunityBackend {
  static const String projectUrl = 'https://osmunzartvunmbpthhfb.supabase.co';
  static const String publishableKey = 'sb_publishable___YfD3Fv1QzcLSzc_9TLQQ_yzEUUwxF';
  static const String _sessionKey = 'zerfic_community_session';
  static final CommunityBackend instance = CommunityBackend._();
  CommunityBackend._();
  String? _token, _userId, _email;
  bool get signedIn => _token != null && _userId != null;
  String? get userId => _userId;
  String? get email => _email;
  Map<String,String> get _headers => {'apikey':publishableKey,'Authorization':'Bearer \${_token ?? publishableKey}','Content-Type':'application/json','Accept':'application/json'};

  Future<void> restore() async {
    final p=await SharedPreferences.getInstance(); final raw=p.getString(_sessionKey); if(raw==null)return;
    try { final m=jsonDecode(raw) as Map<String,dynamic>; _token=m['access_token'] as String?;_userId=m['user_id'] as String?;_email=m['email'] as String?; } catch(_){await signOut();}
  }
  Future<void> _save(Map<String,dynamic> d) async {
    final u=d['user'] as Map<String,dynamic>?;_token=d['access_token'] as String?;_userId=u?['id'] as String?;_email=u?['email'] as String?;
    if(_token==null||_userId==null)throw Exception('Akun belum mendapat sesi. Verifikasi email jika diminta, lalu masuk kembali.');
    final p=await SharedPreferences.getInstance();await p.setString(_sessionKey,jsonEncode({'access_token':_token,'user_id':_userId,'email':_email}));
  }
  Map<String,dynamic> _decode(http.Response r) {
    dynamic v;try{v=jsonDecode(r.body);}catch(_){v={'message':r.body};}
    if(r.statusCode<200||r.statusCode>=300){final m=v is Map?(v['msg']??v['message']??v['error_description']??v['error']??'Request failed'):'Request failed';throw Exception(m.toString());}
    if(v is List)return {'rows':v};return v is Map<String,dynamic>?v:<String,dynamic>{};
  }
  Future<void> signUp(String email,String password,String name,String country) async {
    final r=await http.post(Uri.parse('$projectUrl/auth/v1/signup'),headers:{'apikey':publishableKey,'Content-Type':'application/json'},body:jsonEncode({'email':email,'password':password,'data':{'display_name':name,'country':country}})).timeout(const Duration(seconds:20));
    final d=_decode(r);if(d['access_token']!=null)await _save(d);
  }
  Future<void> signIn(String email,String password) async {
    final r=await http.post(Uri.parse('$projectUrl/auth/v1/token?grant_type=password'),headers:{'apikey':publishableKey,'Content-Type':'application/json'},body:jsonEncode({'email':email,'password':password})).timeout(const Duration(seconds:20));await _save(_decode(r));
  }
  Future<void> signOut() async {
    if(_token!=null){try{await http.post(Uri.parse('$projectUrl/auth/v1/logout'),headers:_headers).timeout(const Duration(seconds:8));}catch(_){}}
    _token=null;_userId=null;_email=null;final p=await SharedPreferences.getInstance();await p.remove(_sessionKey);
  }
  Future<List<Map<String,dynamic>>> _select(String table,{String query='select=*'}) async {
    if(!signedIn)throw Exception('Masuk ke akun ZERFIC terlebih dahulu.');
    final r=await http.get(Uri.parse('$projectUrl/rest/v1/$table?$query'),headers:_headers).timeout(const Duration(seconds:20));
    return (_decode(r)['rows'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
  }
  Future<List<Map<String,dynamic>>> _insert(String table,Map<String,dynamic> body) async {
    final r=await http.post(Uri.parse('$projectUrl/rest/v1/$table'),headers:{..._headers,'Prefer':'return=representation'},body:jsonEncode(body)).timeout(const Duration(seconds:20));
    return (_decode(r)['rows'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
  }
  Future<void> _delete(String table,String query) async {final r=await http.delete(Uri.parse('$projectUrl/rest/v1/$table?$query'),headers:_headers).timeout(const Duration(seconds:20));_decode(r);}
  Future<List<Map<String,dynamic>>> posts()=>_select('community_posts',query:'select=*&order=created_at.desc&limit=100');
  Future<void> createPost(String body,String category) async{await _insert('community_posts',{'user_id':_userId,'body':body,'category':category});}
  Future<List<Map<String,dynamic>>> comments(String id)=>_select('community_comments',query:'select=*&post_id=eq.$id&order=created_at.asc');
  Future<void> addComment(String id,String body) async{await _insert('community_comments',{'post_id':id,'user_id':_userId,'body':body});}
  Future<bool> toggleLike(String id,bool liked) async{if(liked){await _delete('community_likes','post_id=eq.$id&user_id=eq.$_userId');return false;}await _insert('community_likes',{'post_id':id,'user_id':_userId});return true;}
  Future<List<Map<String,dynamic>>> profiles(String term) async{final q=Uri.encodeQueryComponent(term);return _select('community_profiles',query:'select=user_id,display_name,country,interests&or=(display_name.ilike.*$q*,country.ilike.*$q*)&limit=60');}
  Future<List<Map<String,dynamic>>> requests({bool incoming=true})=>_select('community_friend_requests',query:incoming?'select=*&receiver_id=eq.$_userId&status=eq.pending&order=created_at.desc':'select=*&sender_id=eq.$_userId&status=eq.pending');
  Future<List<Map<String,dynamic>>> friends()=>_select('community_friendships',query:'select=*&or=(user_a.eq.$_userId,user_b.eq.$_userId)');
  Future<void> sendRequest(String id) async{await _insert('community_friend_requests',{'sender_id':_userId,'receiver_id':id});}
  Future<void> respondRequest(String id,bool accept) async{final r=await http.patch(Uri.parse('$projectUrl/rest/v1/community_friend_requests?id=eq.$id'),headers:{..._headers,'Prefer':'return=minimal'},body:jsonEncode({'status':accept?'accepted':'declined'})).timeout(const Duration(seconds:20));_decode(r);}
  Future<List<Map<String,dynamic>>> messages(String id)=>_select('community_messages',query:'select=*&or=(and(sender_id.eq.$_userId,receiver_id.eq.$id),and(sender_id.eq.$id,receiver_id.eq.$_userId))&order=created_at.asc&limit=300');
  Future<void> sendMessage(String id,String body) async{await _insert('community_messages',{'sender_id':_userId,'receiver_id':id,'body':body});}
  Future<String> displayName(String id) async{final r=await _select('community_profiles',query:'select=display_name&user_id=eq.$id&limit=1');return r.isEmpty?'ZERFIC Member':(r.first['display_name']??'ZERFIC Member').toString();}
}
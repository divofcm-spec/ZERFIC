import 'dart:async';
import 'dart:convert';
import 'package:app_links/app_links.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
class CommunityBackend {
 static const String projectUrl='https://osmunzartvunmbpthhfb.supabase.co';
 static const String publishableKey='sb_publishable___YfD3Fv1QzcLSzc_9TLQQ_yzEUUwxF';
 static const String _sessionKey='zerfic_community_session';
 static final CommunityBackend instance=CommunityBackend._(); CommunityBackend._();
 final AppLinks _appLinks=AppLinks(); StreamSubscription<Uri>? _linkSubscription;
 Future<void> initializeDeepLinks() async {
  Future<void> handle(Uri? uri) async {
   if(uri==null||uri.scheme!='zerfic'||uri.host!='login-callback')return;
   final params=<String,String>{...uri.queryParameters,...Uri.splitQueryString(uri.fragment)};
   final access=params['access_token'],refresh=params['refresh_token'];
   if(access==null||refresh==null)return;
   final response=await http.get(Uri.parse('$projectUrl/auth/v1/user'),headers:{'apikey':publishableKey,'Authorization':'Bearer $access'}).timeout(const Duration(seconds:20));
   final user=_decode(response);
   await _saveAuth({'access_token':access,'refresh_token':refresh,'user':user});
  }
  try { await handle(await _appLinks.getInitialLink()); } catch (_) {}
  _linkSubscription ??= _appLinks.uriLinkStream.listen((uri){handle(uri).catchError((_){});});
 }
 String? _token,_refreshToken,_userId,_email;
 bool get signedIn=>_token!=null&&_userId!=null; String? get userId=>_userId; String? get email=>_email;
 Map<String,String> get _headers=>{'apikey':publishableKey,'Authorization':'Bearer ${_token??publishableKey}','Content-Type':'application/json','Accept':'application/json'};
 Future<void> restore() async {final p=await SharedPreferences.getInstance();final raw=p.getString(_sessionKey);if(raw==null)return;try{final m=jsonDecode(raw) as Map<String,dynamic>;_token=m['access_token'] as String?;_refreshToken=m['refresh_token'] as String?;_userId=m['user_id'] as String?;_email=m['email'] as String?;if((_token==null||_userId==null)&&_refreshToken!=null)await refreshSession();}catch(_){await signOut();}}
 Future<void> _persist() async {final p=await SharedPreferences.getInstance();await p.setString(_sessionKey,jsonEncode({'access_token':_token,'refresh_token':_refreshToken,'user_id':_userId,'email':_email}));}
 Future<void> _saveAuth(Map<String,dynamic> d) async {final u=d['user'] as Map<String,dynamic>?;_token=d['access_token'] as String?;_refreshToken=d['refresh_token'] as String?;_userId=u?['id'] as String? ?? _userId;_email=u?['email'] as String? ?? _email;if(_token==null||_userId==null)throw Exception('Akun belum memiliki sesi. Periksa verifikasi email, lalu masuk kembali.');await _persist();}
 Map<String,dynamic> _decode(http.Response r){dynamic v;try{v=jsonDecode(r.body);}catch(_){v={'message':r.body};}if(r.statusCode<200||r.statusCode>=300){final msg=v is Map?(v['msg']??v['message']??v['error_description']??v['error']??'Request gagal'):'Request gagal';throw Exception(msg.toString());}if(v is List)return {'rows':v};return v is Map<String,dynamic>?v:<String,dynamic>{};}
 Future<void> refreshSession() async {if(_refreshToken==null)return;final r=await http.post(Uri.parse('$projectUrl/auth/v1/token?grant_type=refresh_token'),headers:{'apikey':publishableKey,'Content-Type':'application/json'},body:jsonEncode({'refresh_token':_refreshToken})).timeout(const Duration(seconds:20));await _saveAuth(_decode(r));}
 Future<String> signUp(String email,String password,String name,String country) async {final signupUri=Uri.parse('$projectUrl/auth/v1/signup').replace(queryParameters:{'redirect_to':'zerfic://login-callback/'});final r=await http.post(signupUri,headers:{'apikey':publishableKey,'Content-Type':'application/json'},body:jsonEncode({'email':email.trim(),'password':password,'data':{'display_name':name.trim(),'country':country.trim()}})).timeout(const Duration(seconds:20));final d=_decode(r);if(d['access_token']!=null){await _saveAuth(d);return 'Akun berhasil dibuat dan sesi aktif.';}return 'Akun dibuat. Buka email untuk verifikasi, lalu masuk.';}
 Future<void> signIn(String email,String password) async {final r=await http.post(Uri.parse('$projectUrl/auth/v1/token?grant_type=password'),headers:{'apikey':publishableKey,'Content-Type':'application/json'},body:jsonEncode({'email':email.trim(),'password':password})).timeout(const Duration(seconds:20));await _saveAuth(_decode(r));}
 Future<void> signOut() async {if(_token!=null){try{await http.post(Uri.parse('$projectUrl/auth/v1/logout'),headers:_headers).timeout(const Duration(seconds:8));}catch(_){}}_token=null;_refreshToken=null;_userId=null;_email=null;final p=await SharedPreferences.getInstance();await p.remove(_sessionKey);}
 Future<http.Response> _request(String method,String path,{Map<String,String>? query,Object? body,bool retry=true}) async {if(!signedIn)throw Exception('Masuk ke akun ZERFIC terlebih dahulu.');final uri=Uri.parse('$projectUrl$path').replace(queryParameters:query);Future<http.Response> send() async {final h={..._headers};if(method=='POST'||method=='PATCH')h['Prefer']='return=representation';if(method=='DELETE')h['Prefer']='return=minimal';if(method=='GET')return http.get(uri,headers:h).timeout(const Duration(seconds:20));if(method=='POST')return http.post(uri,headers:h,body:jsonEncode(body)).timeout(const Duration(seconds:20));if(method=='PATCH')return http.patch(uri,headers:h,body:jsonEncode(body)).timeout(const Duration(seconds:20));return http.delete(uri,headers:h).timeout(const Duration(seconds:20));}var r=await send();if(r.statusCode==401&&retry&&_refreshToken!=null){await refreshSession();r=await send();}return r;}
 List<Map<String,dynamic>> _rows(http.Response r)=>(_decode(r)['rows'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
 Future<List<Map<String,dynamic>>> _select(String table,Map<String,String> q) async=>_rows(await _request('GET','/rest/v1/$table',query:q));
 Future<List<Map<String,dynamic>>> _insert(String table,Map<String,dynamic> b) async=>_rows(await _request('POST','/rest/v1/$table',body:b));
 Future<List<Map<String,dynamic>>> posts()=>_select('community_posts',{'select':'id,user_id,body,category,created_at','order':'created_at.desc','limit':'100'});
 Future<void> createPost(String body,String category) async{await _insert('community_posts',{'user_id':_userId,'body':body.trim(),'category':category});}
 Future<void> deletePost(String id) async{_decode(await _request('DELETE','/rest/v1/community_posts',query:{'id':'eq.$id'}));}
 Future<List<Map<String,dynamic>>> comments(String id)=>_select('community_comments',{'select':'id,post_id,user_id,body,created_at','post_id':'eq.$id','order':'created_at.asc'});
 Future<void> addComment(String id,String body) async{await _insert('community_comments',{'post_id':id,'user_id':_userId,'body':body.trim()});}
 Future<List<Map<String,dynamic>>> likesForPosts(List<String> ids) async{if(ids.isEmpty)return [];return _select('community_likes',{'select':'post_id,user_id','post_id':'in.(${ids.join(',')})'});}
 Future<bool> toggleLike(String id,bool liked) async{if(liked){_decode(await _request('DELETE','/rest/v1/community_likes',query:{'post_id':'eq.$id','user_id':'eq.$_userId'}));return false;}await _insert('community_likes',{'post_id':id,'user_id':_userId});return true;}
 Future<List<Map<String,dynamic>>> profiles(String term) async{final q=term.trim();final p=<String,String>{'select':'user_id,display_name,country,interests','limit':'60','order':'display_name.asc'};if(q.isNotEmpty)p['or']='(display_name.ilike.*$q*,country.ilike.*$q*,interests.ilike.*$q*)';return _select('community_profiles',p);}
 Future<List<Map<String,dynamic>>> profilesByIds(List<String> ids) async{if(ids.isEmpty)return [];return _select('community_profiles',{'select':'user_id,display_name,country,interests','user_id':'in.(${ids.join(',')})'});}
 Future<List<Map<String,dynamic>>> incomingRequests()=>_select('community_friend_requests',{'select':'id,sender_id,receiver_id,status,created_at','receiver_id':'eq.$_userId','status':'eq.pending','order':'created_at.desc'});
 Future<List<Map<String,dynamic>>> outgoingRequests()=>_select('community_friend_requests',{'select':'id,sender_id,receiver_id,status,created_at','sender_id':'eq.$_userId','status':'eq.pending','order':'created_at.desc'});
 Future<List<Map<String,dynamic>>> friendships()=>_select('community_friendships',{'select':'id,user_a,user_b,created_at','or':'(user_a.eq.$_userId,user_b.eq.$_userId)','order':'created_at.desc'});
 Future<void> sendRequest(String id) async{await _insert('community_friend_requests',{'sender_id':_userId,'receiver_id':id});}
 Future<void> respondRequest(String id,bool accept) async{_decode(await _request('PATCH','/rest/v1/community_friend_requests',query:{'id':'eq.$id'},body:{'status':accept?'accepted':'declined'}));}
 Future<List<Map<String,dynamic>>> messages(String id)=>_select('community_messages',{'select':'id,sender_id,receiver_id,body,created_at','or':'(and(sender_id.eq.$_userId,receiver_id.eq.$id),and(sender_id.eq.$id,receiver_id.eq.$_userId))','order':'created_at.asc','limit':'300'});
 Future<void> sendMessage(String id,String body) async{await _insert('community_messages',{'sender_id':_userId,'receiver_id':id,'body':body.trim()});}
 Future<Map<String,dynamic>?> myProfile() async{final r=await _select('community_profiles',{'select':'user_id,display_name,country,interests','user_id':'eq.$_userId','limit':'1'});return r.isEmpty?null:r.first;}
 Future<void> updateProfile(String name,String country,String interests) async{_decode(await _request('PATCH','/rest/v1/community_profiles',query:{'user_id':'eq.$_userId'},body:{'display_name':name.trim(),'country':country.trim(),'interests':interests.trim()}));}
 Future<List<Map<String,dynamic>>> savedPosts()=>_select('community_saved_posts',{'select':'post_id','user_id':'eq.$_userId'});
 Future<bool> toggleSaved(String postId,bool saved) async {
  if(saved){_decode(await _request('DELETE','/rest/v1/community_saved_posts',query:{'user_id':'eq.$_userId','post_id':'eq.$postId'}));return false;}
  await _insert('community_saved_posts',{'user_id':_userId,'post_id':postId});return true;
 }
 Future<List<Map<String,dynamic>>> blockedUsers()=>_select('community_blocks',{'select':'blocked_id','blocker_id':'eq.$_userId'});
 Future<void> blockUser(String id) async{await _insert('community_blocks',{'blocker_id':_userId,'blocked_id':id});}
 Future<void> unblockUser(String id) async{_decode(await _request('DELETE','/rest/v1/community_blocks',query:{'blocker_id':'eq.$_userId','blocked_id':'eq.$id'}));}
 Future<void> reportUser(String id,String reason,{String? postId}) async{
  await _insert('community_reports',{'reporter_id':_userId,'target_user_id':id,'post_id':postId,'reason':reason});
 }
}
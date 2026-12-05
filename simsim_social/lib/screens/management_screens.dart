import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';

class MyPostsScreen extends StatefulWidget {
  const MyPostsScreen({super.key});
  @override
  State<MyPostsScreen> createState() => _MyPostsScreenState();
}

class _MyPostsScreenState extends State<MyPostsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _posts = [];
  final _client = Supabase.instance.client;
  String? get _uid => _client.auth.currentUser?.id;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    if (_uid == null) { setState(() => _loading = false); return; }
    try {
      final rows = await _client.from('posts').select().eq('user_id', _uid!).order('created_at', ascending: false);
      if (!mounted) return;
      setState(() { _posts = List<Map<String, dynamic>>.from(rows); _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _edit(Map<String, dynamic> post) async {
    final controller = TextEditingController(text: post['caption']?.toString() ?? '');
    final result = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('تعديل المنشور'),
      content: TextField(controller: controller, maxLines: 4, maxLength: 1000, decoration: const InputDecoration(hintText: 'اكتب وصف المنشور')),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('حفظ'))],
    ));
    if (result == null) return;
    try {
      await _client.from('posts').update({'caption': result}).eq('id', post['id']).eq('user_id', _uid!);
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تعديل المنشور'))); _load(); }
    } catch (_) { _message('تعذر تعديل المنشور'); }
  }

  Future<void> _delete(Map<String, dynamic> post) async {
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('حذف المنشور؟'), content: const Text('سيتم حذف المنشور نهائياً.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف'))],
    ));
    if (ok != true) return;
    try {
      await _client.from('posts').delete().eq('id', post['id']).eq('user_id', _uid!);
      if (mounted) { setState(() => _posts.removeWhere((p) => p['id'] == post['id'])); _message('تم حذف المنشور'); }
    } catch (_) { _message('تعذر حذف المنشور'); }
  }

  void _message(String value) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value))); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('منشوراتي')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : _posts.isEmpty
      ? const Center(child: Text('ما عندك منشورات حالياً'))
      : RefreshIndicator(onRefresh: _load, child: ListView.builder(padding: const EdgeInsets.all(12), itemCount: _posts.length, itemBuilder: (context, index) {
        final post = _posts[index];
        return Card(color: const Color(0xFF17141F), margin: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if ((post['media_url'] ?? '').toString().isNotEmpty)
            ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(12)), child: Image.network(post['media_url'], height: 210, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(height: 100, child: Icon(Icons.broken_image_outlined)))),
          Padding(padding: const EdgeInsets.all(12), child: Text((post['caption'] ?? '').toString().isEmpty ? 'بدون وصف' : post['caption'].toString())),
          ButtonBar(alignment: MainAxisAlignment.spaceBetween, children: [
            TextButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CommentsManagementScreen(postId: post['id']))), icon: const Icon(Icons.comment_outlined), label: const Text('التعليقات')),
            TextButton.icon(onPressed: () => _edit(post), icon: const Icon(Icons.edit_outlined), label: const Text('تعديل')),
            TextButton.icon(onPressed: () => _delete(post), style: TextButton.styleFrom(foregroundColor: Colors.redAccent), icon: const Icon(Icons.delete_outline), label: const Text('حذف')),
          ]),
        ]));
      })),
  );
}

class CommentsManagementScreen extends StatefulWidget {
  const CommentsManagementScreen({super.key, required this.postId});
  final dynamic postId;
  @override
  State<CommentsManagementScreen> createState() => _CommentsManagementScreenState();
}

class _CommentsManagementScreenState extends State<CommentsManagementScreen> {
  final _client = Supabase.instance.client;
  final _controller = TextEditingController();
  List<Map<String, dynamic>> _comments = [];
  bool _loading = true;
  String? get _uid => _client.auth.currentUser?.id;
  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  Future<void> _load() async {
    try {
      final rows = await _client.from('comments').select('id,user_id,body,created_at').eq('post_id', widget.postId).order('created_at');
      if (mounted) setState(() { _comments = List<Map<String, dynamic>>.from(rows); _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }
  Future<void> _add() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _uid == null) return;
    try { await _client.from('comments').insert({'post_id': widget.postId, 'user_id': _uid, 'body': body}); _controller.clear(); _load(); }
    catch (_) { _message('تعذر إضافة التعليق'); }
  }
  Future<void> _edit(Map<String, dynamic> comment) async {
    final c = TextEditingController(text: comment['body'].toString());
    final value = await showDialog<String>(context: context, builder: (context) => AlertDialog(title: const Text('تعديل التعليق'), content: TextField(controller: c, maxLength: 1000), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('حفظ'))]));
    if (value == null || value.isEmpty) return;
    try { await _client.from('comments').update({'body': value}).eq('id', comment['id']).eq('user_id', _uid!); _load(); }
    catch (_) { _message('تعذر تعديل التعليق'); }
  }
  Future<void> _delete(Map<String, dynamic> comment) async {
    try { await _client.from('comments').delete().eq('id', comment['id']).eq('user_id', _uid!); setState(() => _comments.removeWhere((c) => c['id'] == comment['id'])); }
    catch (_) { _message('تعذر حذف التعليق'); }
  }
  void _message(String value) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value))); }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('التعليقات')), body: Column(children: [
    Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : _comments.isEmpty ? const Center(child: Text('لا توجد تعليقات بعد')) : ListView.builder(itemCount: _comments.length, itemBuilder: (context, i) {
      final c = _comments[i]; final mine = c['user_id'] == _uid;
      return ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text(c['body'].toString()), subtitle: Text(mine ? 'تعليقك' : 'مستخدم سمسم'), trailing: mine ? PopupMenuButton<String>(onSelected: (v) => v == 'edit' ? _edit(c) : _delete(c), itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('تعديل')), PopupMenuItem(value: 'delete', child: Text('حذف'))]) : null);
    })),
    SafeArea(child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [Expanded(child: TextField(controller: _controller, decoration: const InputDecoration(hintText: 'اكتب تعليقاً...'))), IconButton(onPressed: _add, icon: const Icon(Icons.send, color: simsimPurple))]))),
  ]));
}

class ProfileVisitorsScreen extends StatefulWidget {
  const ProfileVisitorsScreen({super.key});
  @override
  State<ProfileVisitorsScreen> createState() => _ProfileVisitorsScreenState();
}
class _ProfileVisitorsScreenState extends State<ProfileVisitorsScreen> {
  List<Map<String, dynamic>> _visitors = [];
  bool _loading = true;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final rows = await Supabase.instance.client.from('profile_views').select('visitor_id,viewed_at').eq('owner_id', Supabase.instance.client.auth.currentUser!.id).order('viewed_at', ascending: false).limit(100);
      if (!mounted) return;
      setState(() { _visitors = List<Map<String, dynamic>>.from(rows); _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('مشاهدات الملف الشخصي')), body: _loading ? const Center(child: CircularProgressIndicator()) : _visitors.isEmpty ? const Center(child: Text('لا توجد زيارات مسجلة حالياً')) : ListView.builder(itemCount: _visitors.length, itemBuilder: (_, i) => ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text('زائر ${_visitors[i]['visitor_id'].toString().substring(0, 8)}'), subtitle: Text(_visitors[i]['viewed_at'].toString()))));
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _showViews = true;
  bool _loading = true;
  final _client = Supabase.instance.client;
  String? get _uid => _client.auth.currentUser?.id;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final row = await _client.from('profiles').select('show_profile_views').eq('id', _uid!).maybeSingle();
      if (mounted) setState(() { _showViews = row?['show_profile_views'] as bool? ?? true; _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _toggle(bool value) async {
    setState(() => _showViews = value);
    try {
      await _client.from('profiles').update({'show_profile_views': value}).eq('id', _uid!);
    } catch (_) {
      if (mounted) setState(() => _showViews = !value);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حفظ إعداد الخصوصية')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الإعدادات والخصوصية')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(children: [
      SwitchListTile(
        secondary: const Icon(Icons.visibility_outlined),
        title: const Text('إظهار مشاهدات الملف الشخصي'),
        subtitle: const Text('اسمح بتسجيل الزيارات إلى ملفك الشخصي'),
        value: _showViews,
        onChanged: _toggle,
      ),
      const Divider(),
      const ListTile(leading: Icon(Icons.lock_outline), title: Text('حماية الحساب'), subtitle: Text('لا تشارك كلمة المرور أو رمز التحقق مع أي شخص')),
    ]),
  );
}

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});
  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _client = Supabase.instance.client;
  final _search = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  bool _loading = false;
  String? get _uid => _client.auth.currentUser?.id;
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _find() async {
    final q = _search.text.trim();
    if (q.isEmpty) return;
    setState(() => _loading = true);
    try {
      final rows = await _client.from('profiles').select('id,display_name,username,avatar_url').ilike('username', '%$q%').neq('id', _uid!).limit(30);
      if (mounted) setState(() { _users = List<Map<String, dynamic>>.from(rows); _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _follow(String id) async {
    try {
      await _client.from('follows').upsert({'follower_id': _uid, 'followed_id': id});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت المتابعة')));
    } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذرت المتابعة'))); }
  }

  Future<void> _visit(String ownerId) async {
    try {
      final profile = await _client.from('profiles').select('show_profile_views').eq('id', ownerId).maybeSingle();
      if (profile?['show_profile_views'] == true && ownerId != _uid) {
        await _client.from('profile_views').insert({'owner_id': ownerId, 'visitor_id': _uid});
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('اكتشف الأصدقاء')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(14), child: Row(children: [
        Expanded(child: TextField(controller: _search, onSubmitted: (_) => _find(), decoration: const InputDecoration(hintText: 'ابحث باسم المستخدم', prefixIcon: Icon(Icons.search)))),
        const SizedBox(width: 8), IconButton(onPressed: _find, icon: const Icon(Icons.arrow_forward, color: simsimPurple)),
      ])),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : _users.isEmpty ? const Center(child: Text('ابحث عن أصدقائك باسم المستخدم')) : ListView.builder(itemCount: _users.length, itemBuilder: (context, i) {
        final user = _users[i];
        return ListTile(
          leading: const CircleAvatar(backgroundColor: simsimPurple, child: Icon(Icons.person, color: Colors.white)),
          title: Text(user['display_name']?.toString().isNotEmpty == true ? user['display_name'].toString() : user['username'].toString()),
          subtitle: Text('@${user['username']}'),
          onTap: () => _visit(user['id'].toString()),
          trailing: FilledButton(onPressed: () => _follow(user['id'].toString()), child: const Text('متابعة')),
        );
      })),
    ]),
  );
}

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});
  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  final _client = Supabase.instance.client;
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  String? get _uid => _client.auth.currentUser?.id;
  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final rows = await _client.from('messages').select('id,sender_id,receiver_id,body,created_at').or('sender_id.eq.$_uid,receiver_id.eq.$_uid').order('created_at', ascending: false).limit(100);
      if (!mounted) return;
      final seen = <String>{};
      final latest = <Map<String, dynamic>>[];
      for (final row in List<Map<String, dynamic>>.from(rows)) {
        final other = row['sender_id'] == _uid ? row['receiver_id'].toString() : row['sender_id'].toString();
        if (seen.add(other)) latest.add({...row, 'other_id': other});
      }
      setState(() { _messages = latest; _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('صندوق الوارد')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : _messages.isEmpty
      ? const Center(child: Text('لا توجد رسائل بعد'))
      : RefreshIndicator(onRefresh: _load, child: ListView.builder(itemCount: _messages.length, itemBuilder: (context, i) {
        final m = _messages[i];
        final other = m['other_id'].toString();
        return ListTile(
          leading: const CircleAvatar(backgroundColor: simsimPurple, child: Icon(Icons.person, color: Colors.white)),
          title: Text('مستخدم ${other.substring(0, 8)}'),
          subtitle: Text(m['body'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(otherUserId: other))).then((_) => _load()),
        );
      })),
  );
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.otherUserId});
  final String otherUserId;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _client = Supabase.instance.client;
  final _text = TextEditingController();
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _sending = false;
  String? get _uid => _client.auth.currentUser?.id;
  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _text.dispose(); super.dispose(); }

  Future<void> _load() async {
    try {
      final uid = _uid!;
      final other = widget.otherUserId;
      final rows = await _client.from('messages').select().or('and(sender_id.eq.$uid,receiver_id.eq.$other),and(sender_id.eq.$other,receiver_id.eq.$uid)').order('created_at');
      if (mounted) setState(() { _messages = List<Map<String, dynamic>>.from(rows); _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _uid == null || _sending) return;
    setState(() => _sending = true);
    try {
      await _client.from('messages').insert({'sender_id': _uid, 'receiver_id': widget.otherUserId, 'body': body});
      _text.clear();
      await _load();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إرسال الرسالة')));
    } finally { if (mounted) setState(() => _sending = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('محادثة ${widget.otherUserId.substring(0, 8)}')),
    body: Column(children: [
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : ListView.builder(padding: const EdgeInsets.all(12), itemCount: _messages.length, itemBuilder: (context, i) {
        final m = _messages[i];
        final mine = m['sender_id'] == _uid;
        return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(margin: const EdgeInsets.symmetric(vertical: 4), padding: const EdgeInsets.all(12), constraints: const BoxConstraints(maxWidth: 280), decoration: BoxDecoration(color: mine ? simsimPurple.withOpacity(.8) : const Color(0xFF24202B), borderRadius: BorderRadius.circular(14)), child: Text(m['body'].toString())));
      })),
      SafeArea(child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
        Expanded(child: TextField(controller: _text, minLines: 1, maxLines: 4, decoration: const InputDecoration(hintText: 'اكتب رسالة...'))),
        IconButton(onPressed: _sending ? null : _send, icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send, color: simsimPurple)),
      ]))),
    ]),
  );
}

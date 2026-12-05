import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import 'management_screens.dart';
import 'live_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.backendConfigured});
  final bool backendConfigured;
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  final _picker = ImagePicker();
  List<_Post> _posts = [
    _Post(null, 'لحظات هادئة عند الغروب 💜', '@simsim_user', 'https://images.unsplash.com/photo-1470770841072-f978cf4d019e?w=1000', '125.4K', '6.8K'),
    _Post(null, 'كل يوم فرصة لبداية أجمل ✨', '@simsim_daily', 'https://images.unsplash.com/photo-1500530855697-b586d89ba3ee?w=1000', '48.2K', '1.2K'),
    _Post(null, 'شارك لحظتك الحلوة ويانه', '@simsim_world', 'https://images.unsplash.com/photo-1470252649378-9c29740c9fa8?w=1000', '19.7K', '845'),
  ];

  @override
  void initState() { super.initState(); _loadPosts(); }

  Future<void> _loadPosts() async {
    if (!widget.backendConfigured) return;
    try {
      final rows = await Supabase.instance.client.from('posts').select('id,user_id,media_url,caption,media_type').order('created_at', ascending: false).limit(100);
      final remote = List<Map<String, dynamic>>.from(rows).map((row) => _Post(
        row['id'],
        (row['caption'] ?? '').toString(),
        '@user_${row['user_id'].toString().substring(0, 6)}',
        (row['media_url'] ?? '').toString(),
        '0',
        '0',
      )).toList();
      if (mounted && remote.isNotEmpty) setState(() => _posts = remote);
    } catch (_) { /* Keep the built-in preview feed available if the backend is not ready. */ }
  }

  Future<void> _createPost() async {
    if (!widget.backendConfigured) { _showMessage('اربط Supabase أولاً حتى تتمكن من النشر'); return; }
    final media = await _picker.pickMedia(imageQuality: 90);
    if (media == null || !mounted) return;
    final user = widget.backendConfigured ? Supabase.instance.client.auth.currentUser : null;
    if (user == null) {
      _showMessage('سجّل الدخول أولاً حتى تنشر');
      return;
    }
    try {
      final bytes = await media.readAsBytes();
      final extension = media.name.contains('.') ? media.name.split('.').last : 'jpg';
      final path = '${user.id}/${DateTime.now().millisecondsSinceEpoch}.$extension';
      await Supabase.instance.client.storage.from('posts').uploadBinary(path, bytes);
      final url = Supabase.instance.client.storage.from('posts').getPublicUrl(path);
      await Supabase.instance.client.from('posts').insert({
        'user_id': user.id,
        'media_url': url,
        'media_type': media.mimeType?.startsWith('video/') == true ? 'video' : 'image',
        'caption': '',
      });
      _showMessage('تم رفع المنشور بنجاح');
      await _loadPosts();
    } on StorageException catch (e) {
      _showMessage('تعذر رفع الملف: ${e.message}');
    } catch (_) {
      _showMessage('تعذر النشر. تأكد من إعداد جدول posts ومخزن posts');
    }
  }

  void _showMessage(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));

  Future<void> _openCreateMenu() async {
    final choice = await showModalBottomSheet<String>(
      context: context, backgroundColor: const Color(0xFF17121F),
      builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.video_library_outlined, color: simsimPink), title: const Text('نشر صورة أو فيديو'), onTap: () => Navigator.pop(context, 'post')),
        ListTile(leading: const Icon(Icons.wifi_tethering, color: simsimPurple), title: const Text('بدء بث مباشر LIVE'), onTap: () => Navigator.pop(context, 'live')),
      ])),
    );
    if (!mounted) return;
    if (choice == 'post') { await _createPost(); }
    if (choice == 'live') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _FeedPage(posts: _posts, backendConfigured: widget.backendConfigured, onMessage: _showMessage, onOpenComments: (postId) { if (postId == null) { _showMessage('هذا منشور تجريبي؛ التعليقات متاحة على المنشورات المنشورة'); return; } Navigator.push(context, MaterialPageRoute(builder: (_) => CommentsManagementScreen(postId: postId))); }),
      const FriendsScreen(),
      const SizedBox.shrink(),
      const InboxScreen(),
      _ProfilePage(backendConfigured: widget.backendConfigured),
    ];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: IndexedStack(index: _tab, children: pages),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            height: 68,
            decoration: const BoxDecoration(color: Color(0xFF0D0B12), border: Border(top: BorderSide(color: Color(0xFF292331)))),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _nav(Icons.home_rounded, 'الرئيسية', 0),
              _nav(Icons.people_alt_outlined, 'الأصدقاء', 1),
              GestureDetector(onTap: _openCreateMenu, child: Container(width: 48, height: 38, decoration: BoxDecoration(gradient: const LinearGradient(colors: [simsimPink, simsimPurple]), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.add, size: 30, color: Colors.white))),
              _nav(Icons.chat_bubble_outline_rounded, 'الوارد', 3),
              _nav(Icons.person_outline_rounded, 'ملفي', 4),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _nav(IconData icon, String label, int index) => InkWell(
    onTap: () => setState(() => _tab = index),
    child: SizedBox(width: 64, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: _tab == index ? const Color(0xFFB34BFF) : Colors.white70, size: 23),
      const SizedBox(height: 3),
      Text(label, style: TextStyle(fontSize: 10, color: _tab == index ? const Color(0xFFB34BFF) : Colors.white60)),
    ])),
  );
}

class _Post {
  const _Post(this.id, this.caption, this.username, this.image, this.likes, this.comments);
  final dynamic id;
  final String caption, username, image, likes, comments;
}

class _FeedPage extends StatefulWidget {
  const _FeedPage({required this.posts, required this.backendConfigured, required this.onMessage, required this.onOpenComments});
  final List<_Post> posts;
  final bool backendConfigured;
  final ValueChanged<String> onMessage;
  final ValueChanged<dynamic> onOpenComments;
  @override
  State<_FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<_FeedPage> {
  final Set<int> _liked = {};
  final Set<int> _saved = {};

  Future<void> _toggleLike(_Post post, int index) async {
    final wasLiked = _liked.contains(index);
    setState(() => wasLiked ? _liked.remove(index) : _liked.add(index));
    if (!widget.backendConfigured || post.id == null) return;
    final client = Supabase.instance.client;
    final uid = client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      if (wasLiked) { await client.from('likes').delete().eq('post_id', post.id).eq('user_id', uid); }
      else { await client.from('likes').upsert({'post_id': post.id, 'user_id': uid}); }
    } catch (_) { if (mounted) setState(() => wasLiked ? _liked.add(index) : _liked.remove(index)); }
  }

  Future<void> _toggleSave(_Post post, int index) async {
    final wasSaved = _saved.contains(index);
    setState(() => wasSaved ? _saved.remove(index) : _saved.add(index));
    if (!widget.backendConfigured || post.id == null) return;
    final client = Supabase.instance.client;
    final uid = client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      if (wasSaved) { await client.from('bookmarks').delete().eq('post_id', post.id).eq('user_id', uid); }
      else { await client.from('bookmarks').upsert({'post_id': post.id, 'user_id': uid}); }
    } catch (_) { if (mounted) setState(() => wasSaved ? _saved.add(index) : _saved.remove(index)); }
  }

  @override
  Widget build(BuildContext context) => PageView.builder(
    scrollDirection: Axis.vertical,
    itemCount: widget.posts.length,
    itemBuilder: (context, index) {
      final post = widget.posts[index];
      return Stack(fit: StackFit.expand, children: [
        Image.network(post.image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF36204F), Color(0xFF09070D)])), child: const Center(child: Icon(Icons.photo_outlined, size: 80, color: Colors.white24)))),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.center, colors: [Colors.black54, Colors.transparent], stops: [0, 1]))),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87], stops: [.45, 1]))),
        SafeArea(child: Column(children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            IconButton(icon: const Icon(Icons.search, size: 27, color: Colors.white), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FriendsScreen()))),
            Row(children: [const Text('أتابعه', style: TextStyle(color: Colors.white70, fontSize: 16)), const SizedBox(width: 24), Column(children: [const Text('لك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), Container(width: 28, height: 3, margin: const EdgeInsets.only(top: 5), decoration: BoxDecoration(color: simsimPink, borderRadius: BorderRadius.circular(4)))])]),
            const Text('سمسم', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          ])),
          const Spacer(),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(18, 0, 12, 22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(post.username, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 8),
              Text(post.caption, style: const TextStyle(fontSize: 14)),
              const SizedBox(height: 10),
              const Row(children: [Icon(Icons.music_note, size: 17), SizedBox(width: 5), Text('الصوت الأصلي - سمسم', style: TextStyle(fontSize: 12))]),
            ]))),
            Padding(padding: const EdgeInsets.only(left: 13, bottom: 20), child: Column(children: [
              const CircleAvatar(radius: 23, backgroundColor: simsimPurple, child: Icon(Icons.person, color: Colors.white)),
              const SizedBox(height: 18),
              _action(_liked.contains(index) ? Icons.favorite : Icons.favorite_border, post.likes, () => _toggleLike(post, index), color: _liked.contains(index) ? Colors.pinkAccent : Colors.white),
              _action(Icons.mode_comment_outlined, post.comments, () => widget.onOpenComments(post.id)),
              _action(_saved.contains(index) ? Icons.bookmark : Icons.bookmark_border, 'حفظ', () => _toggleSave(post, index)),
              _action(Icons.share_outlined, 'مشاركة', () { Clipboard.setData(ClipboardData(text: post.image)); widget.onMessage('تم نسخ رابط الوسائط'); }),
            ])),
          ]),
        ])),
      ]);
    },
  );

  Widget _action(IconData icon, String label, VoidCallback onTap, {Color color = Colors.white}) => Padding(padding: const EdgeInsets.only(bottom: 17), child: InkWell(onTap: onTap, child: Column(children: [Icon(icon, color: color, size: 29), const SizedBox(height: 3), Text(label, style: const TextStyle(fontSize: 10, color: Colors.white))])));
}

class _SimplePage extends StatelessWidget {
  const _SimplePage({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => SafeArea(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 58, color: simsimPurple), const SizedBox(height: 14), Text(title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)), const SizedBox(height: 8), Text(subtitle, style: const TextStyle(color: Colors.white54))])));
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({required this.backendConfigured});
  final bool backendConfigured;
  @override
  Widget build(BuildContext context) {
    final user = backendConfigured ? Supabase.instance.client.auth.currentUser : null;
    return SafeArea(child: Padding(padding: const EdgeInsets.all(22), child: Column(children: [
      const SizedBox(height: 24),
      const CircleAvatar(radius: 44, backgroundColor: simsimPurple, child: Icon(Icons.person, size: 48, color: Colors.white)),
      const SizedBox(height: 12),
      Text(user?.userMetadata?['display_name']?.toString() ?? 'مستخدم سمسم', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      Text(user?.phone ?? '@simsim_user', style: const TextStyle(color: Colors.white54)),
      const SizedBox(height: 26),
      const Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [ _Stat(value: '0', label: 'منشورات'), _Stat(value: '0', label: 'متابعون'), _Stat(value: '0', label: 'يتابع') ]),
      const SizedBox(height: 28),
      const Divider(color: Color(0xFF332B3D)),
      ListTile(leading: const Icon(Icons.grid_on), title: const Text('منشوراتي'), onTap: () { if (!backendConfigured) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اربط Supabase أولاً'))); return; } Navigator.push(context, MaterialPageRoute(builder: (_) => const MyPostsScreen())); }),
      ListTile(leading: const Icon(Icons.visibility_outlined), title: const Text('مشاهدات الملف الشخصي'), onTap: () { if (!backendConfigured) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اربط Supabase أولاً'))); return; } Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileVisitorsScreen())); }),
      ListTile(leading: const Icon(Icons.settings_outlined), title: const Text('الإعدادات'), onTap: () { if (!backendConfigured) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اربط Supabase أولاً'))); return; } Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())); }),
      const Spacer(),
      SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () async { if (backendConfigured) await Supabase.instance.client.auth.signOut(); if (context.mounted) Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false); }, icon: const Icon(Icons.logout), label: const Text('تسجيل الخروج'))),
    ])));
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value, label;
  @override
  Widget build(BuildContext context) => Column(children: [Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)), Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12))]);
}

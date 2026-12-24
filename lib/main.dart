import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ╔══════════════════════════════════════════════════════════════════╗
// ║  ضع مفتاح Agora App ID هنا (من Agora Console -> Project Mgmt)    ║
// ║  ملاحظة: اختر Testing Mode (APP ID فقط) بدون Token مؤقتاً        ║
// ╚══════════════════════════════════════════════════════════════════╝
const String agoraAppId = '5c90daf6cf7d4a51aa5501fc89cdb148';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );
  runApp(const SyriaApp());
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

enum AppThemeType { gold, green, dark }

class SoundHelper {
  static final AudioPlayer _msgPlayer = AudioPlayer();
  static final AudioPlayer _ringPlayer = AudioPlayer();

  static Future<void> playMessageSound() async {
    try {
      await _msgPlayer.stop();
      await _msgPlayer.play(AssetSource('sounds/msg_sound.wav'));
    } catch (_) {}
  }

  static Future<void> startRingtone() async {
    try {
      await _ringPlayer.setReleaseMode(ReleaseMode.loop);
      await _ringPlayer.play(AssetSource('sounds/ringtone.wav'));
    } catch (_) {}
  }

  static Future<void> stopRingtone() async {
    try {
      await _ringPlayer.stop();
    } catch (_) {}
  }
}

class SyriaApp extends StatefulWidget {
  const SyriaApp({super.key});

  @override
  State<SyriaApp> createState() => _SyriaAppState();
}

class _SyriaAppState extends State<SyriaApp> {
  AppThemeType _theme = AppThemeType.gold;
  bool _hideOnline = false;
  bool _hideBlueTicks = false;
  bool _antiDelete = true;
  bool _autoReply = true;
  String _wallpaperPath = '';
  List<String> _lockedChats = ['chat_sara'];

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _hideOnline = prefs.getBool('hideOnline') ?? false;
      _hideBlueTicks = prefs.getBool('hideBlueTicks') ?? false;
      _antiDelete = prefs.getBool('antiDelete') ?? true;
      _autoReply = prefs.getBool('autoReply') ?? true;
      _wallpaperPath = prefs.getString('wallpaperPath') ?? '';
      _lockedChats = prefs.getStringList('lockedChats') ?? ['chat_sara'];
      final idx = prefs.getInt('theme') ?? 0;
      _theme = AppThemeType.values[idx.clamp(0, 2)];
    });
  }

  Future<void> _save(String key, dynamic val) async {
    final prefs = await SharedPreferences.getInstance();
    if (val is bool) await prefs.setBool(key, val);
    if (val is int) await prefs.setInt(key, val);
    if (val is String) await prefs.setString(key, val);
    if (val is List<String>) await prefs.setStringList(key, val);
  }

  ThemeData _buildTheme() {
    if (_theme == AppThemeType.dark) {
      return ThemeData.dark().copyWith(
        primaryColor: const Color(0xFF161D21),
        scaffoldBackgroundColor: const Color(0xFF0C1114),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF161D21),
          foregroundColor: Colors.white,
        ),
      );
    }
    if (_theme == AppThemeType.green) {
      return ThemeData(
        primaryColor: const Color(0xFF0B4F44),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF188C66)),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0B4F44),
          foregroundColor: Colors.white,
        ),
      );
    }
    return ThemeData(
      primaryColor: const Color(0xFF5C4918),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFB88B23)),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF5C4918),
        foregroundColor: Colors.white,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'sirapp',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (!snapshot.hasData) {
            return const PhoneAuthScreen();
          }
          return GoldHomeScreen(
            theme: _theme,
            hideOnline: _hideOnline,
            hideBlueTicks: _hideBlueTicks,
            antiDelete: _antiDelete,
            autoReply: _autoReply,
            wallpaperPath: _wallpaperPath,
            lockedChats: _lockedChats,
            onThemeChanged: (t) {
              setState(() => _theme = t);
              _save('theme', t.index);
            },
            onToggleSetting: (key, val) {
              setState(() {
                if (key == 'hideOnline') _hideOnline = val;
                if (key == 'hideBlueTicks') _hideBlueTicks = val;
                if (key == 'antiDelete') _antiDelete = val;
                if (key == 'autoReply') _autoReply = val;
              });
              _save(key, val);
            },
            onWallpaperChanged: (path) {
              setState(() => _wallpaperPath = path);
              _save('wallpaperPath', path);
            },
            onToggleLock: (id) {
              setState(() {
                if (_lockedChats.contains(id)) {
                  _lockedChats.remove(id);
                } else {
                  _lockedChats.add(id);
                }
              });
              _save('lockedChats', _lockedChats);
            },
          );
        },
      ),
    );
  }
}

class PhoneAuthScreen extends StatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  String? _verificationId;
  String? _error;
  bool _sending = false;

  Future<void> _sendCode() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: phone,
      verificationCompleted: (credential) async {
        await FirebaseAuth.instance.signInWithCredential(credential);
      },
      verificationFailed: (error) {
        if (!mounted) return;
        setState(() {
          _sending = false;
          _error = error.message;
        });
      },
      codeSent: (verificationId, resendToken) {
        if (!mounted) return;
        setState(() {
          _sending = false;
          _verificationId = verificationId;
        });
      },
      codeAutoRetrievalTimeout: (verificationId) {
        if (!mounted) return;
        setState(() => _verificationId = verificationId);
      },
    );
  }

  Future<void> _verifyCode() async {
    final verificationId = _verificationId;
    final code = _codeController.text.trim();
    if (verificationId == null || code.isEmpty) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: code,
      );
      final result = await FirebaseAuth.instance.signInWithCredential(credential);
      final user = result.user;
      if (user != null) {
        final token = await FirebaseMessaging.instance.getToken();
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'phone': user.phoneNumber,
          'fcmToken': token,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final codeSent = _verificationId != null;
    return Scaffold(
      appBar: AppBar(title: const Text('تسجيل الدخول')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/images/logo.png', width: 120, height: 120),
              const SizedBox(height: 24),
              if (!codeSent) ...[
                const Text('أدخل رقم الهاتف بصيغة دولية، مثال: +9639xxxxxxxx'),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _sending ? null : _sendCode,
                  child: _sending
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('إرسال رمز التحقق'),
                ),
              ] else ...[
                const Text('أدخل رمز التحقق المرسل عبر SMS'),
                const SizedBox(height: 12),
                TextField(
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'رمز التحقق',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _sending ? null : _verifyCode,
                  child: _sending
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('تأكيد'),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class GoldHomeScreen extends StatefulWidget {
  final AppThemeType theme;
  final bool hideOnline;
  final bool hideBlueTicks;
  final bool antiDelete;
  final bool autoReply;
  final String wallpaperPath;
  final List<String> lockedChats;
  final ValueChanged<AppThemeType> onThemeChanged;
  final void Function(String, bool) onToggleSetting;
  final ValueChanged<String> onWallpaperChanged;
  final ValueChanged<String> onToggleLock;

  const GoldHomeScreen({
    super.key,
    required this.theme,
    required this.hideOnline,
    required this.hideBlueTicks,
    required this.antiDelete,
    required this.autoReply,
    required this.wallpaperPath,
    required this.lockedChats,
    required this.onThemeChanged,
    required this.onToggleSetting,
    required this.onWallpaperChanged,
    required this.onToggleLock,
  });

  @override
  State<GoldHomeScreen> createState() => _GoldHomeScreenState();
}

class _GoldHomeScreenState extends State<GoldHomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _usersSubscription;
  bool _dnd = false;

  final List<Map<String, String>> _chats = [];

  final List<Map<String, String>> _groups = [];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    final currentUser = FirebaseAuth.instance.currentUser;
    _usersSubscription = FirebaseFirestore.instance
        .collection('users')
        .snapshots()
        .listen((snapshot) {
      if (!mounted) return;
      setState(() {
        _chats
          ..clear()
          ..addAll(snapshot.docs
              .where((doc) => doc.id != currentUser?.uid)
              .map((doc) {
            final data = doc.data();
            final phone = (data['phone'] as String?)?.trim();
            return {
              'id': doc.id,
              'name': phone?.isNotEmpty == true ? phone! : 'مستخدم sirapp',
              'last': 'ابدأ محادثة',
              'time': '',
            };
          }));
      });
    });
  }

  @override
  void dispose() {
    _usersSubscription?.cancel();
    _tabs.dispose();
    super.dispose();
  }

  void _openChat(String id, String name) {
    if (widget.lockedChats.contains(id)) {
      final ctrl = TextEditingController();
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('محادثة مقفلة'),
          content: TextField(
            controller: ctrl,
            obscureText: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'الرمز السري (1234)'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                if (ctrl.text == '1234') {
                  Navigator.pop(context);
                  _pushChat(id, name);
                }
              },
              child: const Text('فتح'),
            ),
          ],
        ),
      );
      return;
    }
    _pushChat(id, name);
  }

  void _pushChat(String id, String name) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          chatId: id,
          chatName: name,
          hideOnline: widget.hideOnline,
          hideBlueTicks: widget.hideBlueTicks,
          antiDelete: widget.antiDelete,
          autoReply: widget.autoReply,
          wallpaperPath: widget.wallpaperPath,
          isLocked: widget.lockedChats.contains(id),
          onToggleLock: () => widget.onToggleLock(id),
        ),
      ),
    );
  }

  void _openCall(String peerUid, bool isVideo) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AgoraCallScreen(channelName: peerUid, isVideo: isVideo),
      ),
    );
  }

  Future<void> _pickWallpaper() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file != null) {
      widget.onWallpaperChanged(file.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset('assets/images/logo.png', fit: BoxFit.cover),
          ),
        ),
        title: const Text('sirapp', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(_dnd ? Icons.airplanemode_active : Icons.wifi),
            onPressed: () => setState(() => _dnd = !_dnd),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PlusSettingsPage(
                  theme: widget.theme,
                  hideOnline: widget.hideOnline,
                  hideBlueTicks: widget.hideBlueTicks,
                  antiDelete: widget.antiDelete,
                  autoReply: widget.autoReply,
                  onThemeChanged: widget.onThemeChanged,
                  onToggleSetting: widget.onToggleSetting,
                  onPickWallpaper: _pickWallpaper,
                  onTestRingtone: () => SoundHelper.startRingtone(),
                  onStopRingtone: () => SoundHelper.stopRingtone(),
                ),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: Colors.amber,
          tabs: const [
            Tab(text: 'الدردشات'),
            Tab(text: 'المجموعات'),
            Tab(text: 'الحالات'),
            Tab(text: 'المكالمات'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildList(_chats, false),
          _buildList(_groups, true),
          ListView(
            padding: const EdgeInsets.all(16),
            children: const [
              ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('لا توجد حالات بعد'),
                subtitle: Text('ستظهر حالات جهات اتصالك المسجلين هنا'),
              ),
            ],
          ),
          _chats.isEmpty
              ? const Center(child: Text('لا يوجد مستخدمون مسجلون للمكالمة بعد'))
              : ListView.separated(
                  itemCount: _chats.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final user = _chats[index];
                    return ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(user['name']!),
                      subtitle: const Text('بدء مكالمة صوتية أو فيديو'),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'مكالمة صوتية',
                            icon: const Icon(Icons.call),
                            onPressed: () => _openCall(user['id']!, false),
                          ),
                          IconButton(
                            tooltip: 'مكالمة فيديو',
                            icon: const Icon(Icons.videocam),
                            onPressed: () => _openCall(user['id']!, true),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildList(List<Map<String, String>> items, bool isGroup) {
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final item = items[i];
        final locked = widget.lockedChats.contains(item['id']);
        return ListTile(
          leading: CircleAvatar(child: Icon(isGroup ? Icons.group : Icons.person)),
          title: Row(
            children: [
              Text(item['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
              if (locked) const SizedBox(width: 6),
              if (locked) const Icon(Icons.lock, size: 15, color: Colors.amber),
            ],
          ),
          subtitle: Text(locked ? 'محادثة مقفلة' : item['last']!),
          trailing: Text(item['time']!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          onTap: () => _openChat(item['id']!, item['name']!),
        );
      },
    );
  }
}

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String chatName;
  final bool hideOnline;
  final bool hideBlueTicks;
  final bool antiDelete;
  final bool autoReply;
  final String wallpaperPath;
  final bool isLocked;
  final VoidCallback onToggleLock;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.chatName,
    required this.hideOnline,
    required this.hideBlueTicks,
    required this.antiDelete,
    required this.autoReply,
    required this.wallpaperPath,
    required this.isLocked,
    required this.onToggleLock,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final List<Map<String, dynamic>> _msgs = [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _messagesSubscription;

  String get _chatDocumentId {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final ids = [currentUid, widget.chatId]..sort();
    return ids.join('_');
  }

  @override
  void initState() {
    super.initState();
    _messagesSubscription = FirebaseFirestore.instance
        .collection('chats')
        .doc(_chatDocumentId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .listen((snapshot) {
      if (!mounted) return;
      setState(() {
        _msgs
          ..clear()
          ..addAll(snapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'me': data['senderId'] == FirebaseAuth.instance.currentUser?.uid,
              'text': data['text'] ?? '',
              'image': data['imageUrl'],
              'deleted': data['deleted'] ?? false,
            };
          }));
      });
    });
  }

  @override
  void dispose() {
    _messagesSubscription?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send({String? imagePath}) async {
    final text = _ctrl.text.trim();
    if (text.isEmpty && imagePath == null) return;
    _ctrl.clear();
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(_chatDocumentId)
        .collection('messages')
        .add({
      'senderId': currentUser.uid,
      'text': text,
      'imageUrl': imagePath,
      'deleted': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await FirebaseFirestore.instance.collection('chats').doc(_chatDocumentId).set({
      'participants': [currentUser.uid, widget.chatId],
      'updatedAt': FieldValue.serverTimestamp(),
      'lastMessage': text.isNotEmpty ? text : 'صورة',
    }, SetOptions(merge: true));
    await SoundHelper.playMessageSound();
  }

  Future<void> _pickImage() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final ref = FirebaseStorage.instance
        .ref('chat_media/${currentUser.uid}/$timestamp.jpg');
    await ref.putFile(File(file.path));
    final url = await ref.getDownloadURL();
    await _send(imagePath: url);
  }

  @override
  Widget build(BuildContext context) {
    final bgDecoration = widget.wallpaperPath.isNotEmpty
        ? BoxDecoration(
            image: DecorationImage(
              image: FileImage(File(widget.wallpaperPath)),
              fit: BoxFit.cover,
            ),
          )
        : const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/wallpaper.jpg'),
              fit: BoxFit.cover,
            ),
          );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.chatName, style: const TextStyle(fontSize: 16)),
            Text(
              widget.hideOnline ? 'الظهور مخفي' : 'متصل الآن',
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.call),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AgoraCallScreen(channelName: widget.chatId, isVideo: false),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.videocam),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AgoraCallScreen(channelName: widget.chatId, isVideo: true),
              ),
            ),
          ),
          IconButton(
            icon: Icon(widget.isLocked ? Icons.lock : Icons.lock_open),
            onPressed: () {
              widget.onToggleLock();
              Navigator.pop(context);
            },
          ),
        ],
      ),
      body: Container(
        decoration: bgDecoration,
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _msgs.length,
                itemBuilder: (_, i) {
                  final m = _msgs[i];
                  if (m['deleted'] == true && !widget.antiDelete) {
                    return const SizedBox.shrink();
                  }
                  final isMe = m['me'] as bool;
                  return Align(
                    alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isMe ? const Color(0xFFF4E8C6) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (m['image'] != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: (m['image'] as String).startsWith('http')
                                    ? Image.network(
                                        m['image'],
                                        width: 220,
                                        height: 160,
                                        fit: BoxFit.cover,
                                      )
                                    : Image.file(
                                        File(m['image']),
                                        width: 220,
                                        height: 160,
                                        fit: BoxFit.cover,
                                      ),
                              ),
                            ),
                          if ((m['text'] as String).isNotEmpty)
                            Text(m['text'], style: const TextStyle(color: Color(0xFF1C1914))),
                          if (isMe)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Icon(
                                Icons.done_all,
                                size: 14,
                                color: widget.hideBlueTicks ? Colors.grey : Colors.blue,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              color: Theme.of(context).cardColor,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.photo),
                    onPressed: _pickImage,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      decoration: InputDecoration(
                        hintText: 'اكتب رسالة...',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Theme.of(context).primaryColor,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: () => _send(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PlusSettingsPage extends StatelessWidget {
  final AppThemeType theme;
  final bool hideOnline;
  final bool hideBlueTicks;
  final bool antiDelete;
  final bool autoReply;
  final ValueChanged<AppThemeType> onThemeChanged;
  final void Function(String, bool) onToggleSetting;
  final VoidCallback onPickWallpaper;
  final VoidCallback onTestRingtone;
  final VoidCallback onStopRingtone;

  const PlusSettingsPage({
    super.key,
    required this.theme,
    required this.hideOnline,
    required this.hideBlueTicks,
    required this.antiDelete,
    required this.autoReply,
    required this.onThemeChanged,
    required this.onToggleSetting,
    required this.onPickWallpaper,
    required this.onTestRingtone,
    required this.onStopRingtone,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إعدادات sirapp')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('إخفاء حالة متصل الآن'),
            value: hideOnline,
            onChanged: (v) => onToggleSetting('hideOnline', v),
          ),
          SwitchListTile(
            title: const Text('إخفاء صحين القراءة الزرقاء'),
            value: hideBlueTicks,
            onChanged: (v) => onToggleSetting('hideBlueTicks', v),
          ),
          SwitchListTile(
            title: const Text('منع حذف الرسائل'),
            value: antiDelete,
            onChanged: (v) => onToggleSetting('antiDelete', v),
          ),
          SwitchListTile(
            title: const Text('الرد التلقائي'),
            value: autoReply,
            onChanged: (v) => onToggleSetting('autoReply', v),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('تسجيل الخروج'),
            onTap: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.wallpaper),
            title: const Text('تغيير خلفية الدردشة من الاستوديو'),
            onTap: onPickWallpaper,
          ),
          ListTile(
            leading: const Icon(Icons.ring_volume),
            title: const Text('تجربة رنة المكالمات المدمجة'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(onPressed: onTestRingtone, child: const Text('تشغيل')),
                TextButton(onPressed: onStopRingtone, child: const Text('إيقاف')),
              ],
            ),
          ),
          const Divider(),
          Wrap(
            spacing: 8,
            children: [
              ElevatedButton(
                onPressed: () => onThemeChanged(AppThemeType.gold),
                child: const Text('الذهبي'),
              ),
              ElevatedButton(
                onPressed: () => onThemeChanged(AppThemeType.green),
                child: const Text('الأخضر'),
              ),
              ElevatedButton(
                onPressed: () => onThemeChanged(AppThemeType.dark),
                child: const Text('الليلي'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AgoraCallScreen extends StatefulWidget {
  final String channelName;
  final bool isVideo;

  const AgoraCallScreen({super.key, required this.channelName, required this.isVideo});

  @override
  State<AgoraCallScreen> createState() => _AgoraCallScreenState();
}

class _AgoraCallScreenState extends State<AgoraCallScreen> {
  RtcEngine? _engine;
  int? _remoteUid;
  int? _localUid;
  String? _activeChannelName;
  String? _callError;
  bool _joined = false;
  bool _muted = false;
  bool _connecting = true;

  @override
  void initState() {
    super.initState();
    _initCall();
  }

  Future<void> _initCall() async {
    RtcEngine? engine;
    try {
      if (agoraAppId == 'YOUR_AGORA_APP_ID') {
        throw StateError('مفتاح Agora App ID غير مضبوط.');
      }

      final callable =
          FirebaseFunctions.instance.httpsCallable('generateAgoraToken');
      final response = await callable.call({'peerUid': widget.channelName});
      final tokenData = Map<String, dynamic>.from(response.data as Map);
      final token = tokenData['token'] as String;
      final channelName = tokenData['channelName'] as String;
      final uid = tokenData['uid'] as int;
      if (token.isEmpty || channelName.isEmpty || uid <= 0) {
        throw StateError('تعذر الحصول على بيانات آمنة للمكالمة.');
      }

      final requested = widget.isVideo
          ? await [Permission.microphone, Permission.camera].request()
          : await [Permission.microphone].request();
      if (requested.values.any((status) => !status.isGranted)) {
        throw StateError('يجب السماح باستخدام الميكروفون والكاميرا للمكالمة.');
      }
      await SoundHelper.startRingtone();

      engine = createAgoraRtcEngine();
      await engine.initialize(
        const RtcEngineContext(
          appId: agoraAppId,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );
      engine.registerEventHandler(
        RtcEngineEventHandler(
          onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
            if (mounted) setState(() => _joined = true);
          },
          onUserJoined:
              (RtcConnection connection, int remoteUid, int elapsed) async {
            await SoundHelper.stopRingtone();
            if (mounted) setState(() => _remoteUid = remoteUid);
          },
          onUserOffline: (RtcConnection connection, int remoteUid,
              UserOfflineReasonType reason) {
            if (mounted) setState(() => _remoteUid = null);
          },
        ),
      );

      if (widget.isVideo) {
        await engine.enableVideo();
        await engine.startPreview();
      } else {
        await engine.enableAudio();
      }

      await engine.joinChannel(
        token: token,
        channelId: channelName,
        uid: uid,
        options: const ChannelMediaOptions(),
      );
      if (mounted) {
        setState(() {
          _engine = engine;
          _activeChannelName = channelName;
          _localUid = uid;
          _connecting = false;
        });
      }
    } catch (error) {
      await engine?.release();
      await SoundHelper.stopRingtone();
      if (mounted) {
        setState(() {
          _callError = error is FirebaseFunctionsException
              ? error.message ?? error.code
              : error.toString();
          _connecting = false;
        });
      }
    }
  }

  @override
  void dispose() {
    SoundHelper.stopRingtone();
    _engine?.leaveChannel();
    _engine?.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(
            child: _callError != null
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _callError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  )
                : widget.isVideo && _remoteUid != null && _engine != null
                ? AgoraVideoView(
                    controller: VideoViewController.remote(
                      rtcEngine: _engine!,
                      canvas: VideoCanvas(uid: _remoteUid),
                      connection: RtcConnection(
                        channelId: _activeChannelName ?? '',
                      ),
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_connecting)
                        const CircularProgressIndicator(color: Colors.white)
                      else
                        const Icon(Icons.account_circle,
                            size: 110, color: Colors.white54),
                      const SizedBox(height: 12),
                      Text(
                        _remoteUid != null
                            ? 'متصل'
                            : _connecting
                                ? 'جاري الاتصال بالمكالمة...'
                                : 'بانتظار الطرف الآخر...',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
          ),
          if (widget.isVideo && _joined && _engine != null)
            Positioned(
              top: 48,
              left: 16,
              width: 110,
              height: 150,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AgoraVideoView(
                  controller: VideoViewController(
                    rtcEngine: _engine!,
                    canvas: VideoCanvas(uid: _localUid),
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: 36,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                FloatingActionButton(
                  heroTag: 'mute_btn',
                  backgroundColor: Colors.white24,
                  onPressed: () {
                    setState(() => _muted = !_muted);
                    _engine?.muteLocalAudioStream(_muted);
                  },
                  child: Icon(_muted ? Icons.mic_off : Icons.mic, color: Colors.white),
                ),
                FloatingActionButton(
                  heroTag: 'end_btn',
                  backgroundColor: Colors.red,
                  onPressed: () => Navigator.pop(context),
                  child: const Icon(Icons.call_end, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

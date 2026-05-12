import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../utils/page_background.dart';
import '../../theme/app_theme.dart';
import 'dart:ui';
import 'package:video_player/video_player.dart';

class DynamicsDetailPage extends StatefulWidget {
  final int dynamicId;
  const DynamicsDetailPage({super.key, required this.dynamicId});

  @override
  State<DynamicsDetailPage> createState() => _DynamicsDetailPageState();
}

class _DynamicsDetailPageState extends State<DynamicsDetailPage> {
  Map<String, dynamic>? detail;
  List<dynamic> commentGroups = [];
  bool loading = true;
  bool _isSending = false;
  int _currentMediaIndex = 0;
  
  List<Map<String, dynamic>> mediaList = [];
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;

  Map<String, dynamic>? _replyTarget;
  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchDetail();
    fetchComments();
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _commentController.dispose();
    super.dispose();
  }

  String get _userId => Provider.of<AuthProvider>(context, listen: false).member?['phone'] ?? '';

  Future<void> fetchDetail() async {
    try {
      final res = await ApiService.get('/dynamics/${widget.dynamicId}');
      if (res['success'] && mounted) {
        final data = res['data'];
        setState(() { 
          detail = data; 
          _setupMediaList(data);
          loading = false; 
        });
      }
    } catch (_) { if (mounted) setState(() => loading = false); }
  }

  void _setupMediaList(Map<String, dynamic> data) {
    mediaList = [];
    if (data['video_url'] != null && data['video_url'].toString().isNotEmpty) {
      mediaList.add({
        'type': 'video',
        'url': data['video_url'],
        'cover': (data['images'] != null && (data['images'] is List ? data['images'].isNotEmpty : data['images'].toString().length > 2)) 
                 ? _parseImages(data['images'])[0] 
                 : (data['video_cover'] ?? 'https://picsum.photos/800/600'),
      });
      _initVideo(data['video_url']);
    }

    final imgs = _parseImages(data['images']);
    for (var url in imgs) {
      mediaList.add({'type': 'image', 'url': url});
    }
  }

  List<String> _parseImages(dynamic imageData) {
    try {
      if (imageData == null) return [];
      if (imageData is List) return List<String>.from(imageData);
      if (imageData is String && imageData.startsWith('[')) {
        return List<String>.from(jsonDecode(imageData));
      }
    } catch (e) { debugPrint('Parse images error: $e'); }
    return [];
  }

  void _initVideo(String url) {
    _videoController = VideoPlayerController.networkUrl(Uri.parse(url))
      ..initialize().then((_) {
        if (mounted) {
          setState(() {
            _isVideoInitialized = true;
            _videoController!.seekTo(const Duration(milliseconds: 100));
          });
        }
      });
  }

  void _enterFullScreen() {
    if (!_isVideoInitialized) return;
    final isLandscape = _videoController!.value.aspectRatio > 1;
    if (isLandscape) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FullScreenVideoPage(controller: _videoController!),
      ),
    ).then((_) {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    });
  }

  Future<void> fetchComments() async {
    try {
      final res = await ApiService.get('/comments/dynamic/${widget.dynamicId}');
      if (res['success'] && mounted) {
        final data = res['data'];
        setState(() {
          commentGroups = (data != null && data is List) ? List<dynamic>.from(data) : [];
        });
      }
    } catch (e) { debugPrint('Fetch comments error: $e'); }
  }

  String _formatTime(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '刚刚';
    try {
      // 🌟 修正：直接解析并处理
      DateTime serverDate = DateTime.parse(dateStr);
      
      // 如果字符串不含 Z 或 +，说明是服务器数据库的原始本地时间字符串
      // 我们将其强制标记为 UTC 以便进行正确转换，或者直接作为 Local 处理
      if (!dateStr.contains('Z') && !dateStr.contains('+')) {
         // 后端数据库存的是 2024-xx-xx 10:00:00 (北京时间)
         // 如果我们 parse 出来是 10:00:00，而当前 now 也是北京时间 10:00:00，
         // 我们不需要再做 toLocal() 的偏置，直接比较即可。
         final now = DateTime.now();
         final diff = now.difference(serverDate);
         if (diff.inSeconds < 60) return '刚刚';
         if (diff.inMinutes < 60) return '${diff.inMinutes}分钟前';
         if (diff.inHours < 24) return '${diff.inHours}小时前';
         return DateFormat('MM-dd').format(serverDate);
      }
      
      final localDate = serverDate.toLocal();
      final now = DateTime.now();
      final diff = now.difference(localDate);
      if (diff.inSeconds < 60) return '刚刚';
      if (diff.inMinutes < 60) return '${diff.inMinutes}分钟前';
      if (diff.inHours < 24) return '${diff.inHours}小时前';
      return DateFormat('MM-dd').format(localDate);
    } catch (e) { return '刚刚'; }
  }

  Future<void> _submitComment() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先登录后再参与讨论')));
      return;
    }
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSending = true);
    try {
      final payload = {
        'dynamic_id': widget.dynamicId,
        'user_id': _userId,
        'content': text,
        'parent_id': _replyTarget != null ? (_replyTarget!['parent_id'] ?? _replyTarget!['id']) : 0,
        'reply_to': _replyTarget != null ? _replyTarget!['id'] : null,
      };
      // 🌟 修正：使用 ApiService.post
      final res = await ApiService.post('/comments', payload);
      if (res['success'] && mounted) {
        _commentController.clear();
        setState(() => _replyTarget = null);
        fetchComments();
      }
    } catch (e) {} finally { if (mounted) setState(() => _isSending = false); }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (detail == null) return const Scaffold(body: Center(child: Text('内容不存在')));

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Stack(
                  children: [
                    SizedBox(
                      height: 480,
                      child: mediaList.isNotEmpty 
                        ? PageView.builder(
                            itemCount: mediaList.length,
                            onPageChanged: (idx) {
                              setState(() => _currentMediaIndex = idx);
                              if (mediaList[idx]['type'] != 'video') {
                                _videoController?.pause();
                              }
                            },
                            itemBuilder: (context, idx) {
                              final item = mediaList[idx];
                              if (item['type'] == 'video') {
                                return _buildVideoPlayer(item);
                              } else {
                                return Image.network(item['url'], fit: BoxFit.cover);
                              }
                            },
                          )
                        : Image.network(detail!['video_cover'] ?? 'https://picsum.photos/800/600', fit: BoxFit.cover),
                    ),
                    Positioned(
                      bottom: 0, left: 0, right: 0,
                      child: Container(
                        height: 120,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.white.withOpacity(0.9), Colors.white],
                          ),
                        ),
                      ),
                    ),
                    if (mediaList.length > 1)
                      Positioned(
                        bottom: 40, right: 24,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              color: Colors.black26,
                              child: Text(
                                '${_currentMediaIndex + 1}/${mediaList.length}', 
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                            child: const Text('生活瞬间', style: TextStyle(color: AppTheme.primaryColor, fontSize: 10, fontWeight: FontWeight.w900)),
                          ),
                          const SizedBox(width: 10),
                          const Text('太太之光旗舰店', style: TextStyle(color: Color(0xFFB5B0AE), fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(detail!['title'] ?? '', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF332D2B), letterSpacing: -0.5)),
                      const SizedBox(height: 12),
                      Text(detail!['content'] ?? '', style: const TextStyle(fontSize: 15, color: Color(0xFF5C5552), height: 1.7, letterSpacing: 0.2)),
                      
                      const SizedBox(height: 32),
                      const Divider(height: 1, color: Color(0xFFF5F2F0)),
                      const SizedBox(height: 32),
                      
                      Row(
                        children: [
                          const Text('互动讨论', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF332D2B))),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFFF5F2F0), borderRadius: BorderRadius.circular(6)),
                            child: Text('${commentGroups.length}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFB5B0AE))),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _buildCommentList(),
                    ],
                  ),
                ),
              ),
            ],
          ),
          
          _buildFloatingBackButton(),
          Positioned(bottom: 0, left: 0, right: 0, child: _buildBottomInputBar()),
        ],
      ),
    );
  }

  Widget _buildVideoPlayer(Map<String, dynamic> item) {
    return Container(
      color: Colors.black,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_isVideoInitialized)
            Center(
              child: AspectRatio(
                aspectRatio: _videoController!.value.aspectRatio,
                child: VideoPlayer(_videoController!),
              ),
            )
          else
            Stack(
              children: [
                Image.network(item['cover'], fit: BoxFit.cover, width: double.infinity, height: double.infinity),
                const Center(child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
              ],
            ),
          
          if (_isVideoInitialized)
            ValueListenableBuilder(
              valueListenable: _videoController!,
              builder: (context, VideoPlayerValue value, child) {
                return GestureDetector(
                  onTap: () {
                    value.isPlaying ? _videoController!.pause() : _videoController!.play();
                  },
                  child: Container(
                    color: Colors.transparent,
                    child: Center(
                      child: AnimatedOpacity(
                        opacity: value.isPlaying ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 300),
                        child: const CircleAvatar(
                          radius: 35,
                          backgroundColor: Colors.black45,
                          child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 50),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

          if (_isVideoInitialized)
            Positioned(
              bottom: 30, left: 0, right: 0,
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: Alignment.center,
                child: VideoProgressIndicator(
                  _videoController!,
                  allowScrubbing: true,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  colors: const VideoProgressColors(
                    playedColor: AppTheme.primaryColor,
                    bufferedColor: Colors.white24,
                    backgroundColor: Colors.white10,
                  ),
                ),
              ),
            ),

          if (_isVideoInitialized)
            Positioned(
              right: 20,
              bottom: 85,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    _enterFullScreen();
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24, width: 0.5),
                    ),
                    child: const Icon(Icons.fullscreen_rounded, color: Colors.white, size: 30),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCommentList() {
    if (commentGroups.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('暂时没有评论，快来抢沙发', style: TextStyle(color: Color(0xFFB5B0AE)))));
    return ListView.separated(
      shrinkWrap: true, 
      physics: const NeverScrollableScrollPhysics(), 
      itemCount: commentGroups.length,
      separatorBuilder: (context, index) => const SizedBox(height: 24),
      itemBuilder: (context, index) {
        final group = commentGroups[index];
        final replies = (group['replies'] as List?) ?? [];
        return Column(
          children: [
            _commentItem(group),
            if (replies.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 48, top: 12),
                child: Column(children: replies.map((r) => _commentItem(r, isReply: true)).toList()),
              ),
          ],
        );
      },
    );
  }

  Widget _commentItem(Map<String, dynamic> c, {bool isReply = false}) {
    return InkWell(
      onTap: () {
        setState(() {
          _replyTarget = { 'id': c['id'], 'nickname': c['nickname'] ?? '伽人', 'parent_id': (c['parent_id'] == 0 || c['parent_id'] == null) ? c['id'] : c['parent_id'] };
        });
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: isReply ? 12 : 18, 
            backgroundColor: const Color(0xFFFDF2EB), 
            child: Text((c['nickname'] ?? '伽')[0], style: TextStyle(color: AppTheme.primaryColor, fontSize: isReply ? 10 : 12, fontWeight: FontWeight.w900))
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(c['nickname'] ?? '伽人', style: TextStyle(fontWeight: FontWeight.w800, fontSize: isReply ? 12 : 13, color: const Color(0xFF332D2B))),
                    const SizedBox(width: 8),
                    Text(_formatTime(c['created_at']), style: const TextStyle(color: Color(0xFFB5B0AE), fontSize: 10)),
                  ],
                ),
                const SizedBox(height: 4),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(color: Color(0xFF7A7471), fontSize: 13, height: 1.6),
                    children: [
                      if (isReply && c['reply_to_name'] != null)
                        TextSpan(text: '回复 @${c['reply_to_name']}：', style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w800)),
                      TextSpan(text: c['content'] ?? ''),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingBackButton() {
    return Positioned(
      top: 54, left: 20,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(10),
              color: Colors.white.withOpacity(0.2),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomInputBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 12, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -10))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replyTarget != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  const Icon(Icons.reply_rounded, size: 14, color: AppTheme.primaryColor),
                  const SizedBox(width: 8),
                  Text('正在回复 @${_replyTarget!['nickname']}', style: const TextStyle(color: AppTheme.primaryColor, fontSize: 12, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  GestureDetector(onTap: () => setState(() => _replyTarget = null), child: const Icon(Icons.close_rounded, size: 16, color: AppTheme.primaryColor)),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 48, padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(color: const Color(0xFFF7F7F7), borderRadius: BorderRadius.circular(24)),
                  child: TextField(
                    controller: _commentController,
                    decoration: const InputDecoration(hintText: '说点好听的吧...', border: InputBorder.none, hintStyle: TextStyle(fontSize: 14, color: Color(0xFFB5B0AE))),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: _isSending ? null : _submitComment,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: _isSending ? Colors.grey : AppTheme.primaryColor, 
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))]
                  ),
                  child: _isSending ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))) : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class FullScreenVideoPage extends StatefulWidget {
  final VideoPlayerController controller;
  const FullScreenVideoPage({super.key, required this.controller});

  @override
  State<FullScreenVideoPage> createState() => _FullScreenVideoPageState();
}

class _FullScreenVideoPageState extends State<FullScreenVideoPage> {
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration.inHours > 0) {
      return "${twoDigits(duration.inHours)}:$minutes:$seconds";
    }
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: widget.controller.value.aspectRatio,
              child: VideoPlayer(widget.controller),
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() => _showControls = !_showControls);
            },
            onDoubleTap: () {
              setState(() {
                widget.controller.value.isPlaying ? widget.controller.pause() : widget.controller.play();
              });
            },
            child: Container(color: Colors.transparent),
          ),
          IgnorePointer(
            ignoring: !_showControls,
            child: AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: Center(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      widget.controller.value.isPlaying ? widget.controller.pause() : widget.controller.play();
                    });
                  },
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.black45,
                    child: Icon(
                      widget.controller.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 60,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0, left: 0, right: 0,
            child: IgnorePointer(
              ignoring: !_showControls,
              child: AnimatedOpacity(
                opacity: _showControls ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: Container(
                  height: 100,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black87, Colors.transparent],
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 20),
                        decoration: const BoxDecoration(color: Colors.black26, shape: BoxShape.circle),
                        child: IconButton(
                          icon: const Icon(Icons.close, color: Colors.white, size: 28),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: IgnorePointer(
              ignoring: !_showControls,
              child: AnimatedOpacity(
                opacity: _showControls ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 40, 20, 40),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black87, Colors.transparent],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      VideoProgressIndicator(
                        widget.controller,
                        allowScrubbing: true,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        colors: const VideoProgressColors(
                          playedColor: Color(0xFFEF8D65),
                          bufferedColor: Colors.white24,
                          backgroundColor: Colors.white10,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ValueListenableBuilder(
                            valueListenable: widget.controller,
                            builder: (context, VideoPlayerValue value, child) {
                              return Text(
                                _formatDuration(value.position),
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                              );
                            },
                          ),
                          Text(
                            _formatDuration(widget.controller.value.duration),
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

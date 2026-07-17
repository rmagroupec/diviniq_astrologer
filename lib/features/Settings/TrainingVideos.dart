// lib/features/Settings/TrainingVideosScreen.dart
// ── DivinIQ theme + premium visual pass ───────────────────────────────────────
// ── Zero logic changes ────────────────────────────────────────────────────────

import 'dart:convert';
import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/service/apiClient.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

// ── Model ─────────────────────────────────────────────────────────────────────
class TrainingVideo {
  final String id;
  final String title;
  final String youtubeUrl;
  final String thumbnail;
  final String category;
  final String description;

  const TrainingVideo({
    required this.id,
    required this.title,
    required this.youtubeUrl,
    required this.thumbnail,
    required this.category,
    required this.description,
  });

  factory TrainingVideo.fromJson(Map<String, dynamic> j) => TrainingVideo(
        id         : j['id']?.toString()          ?? '',
        title      : j['title']?.toString()       ?? '',
        youtubeUrl : j['youtube_url']?.toString() ?? '',
        thumbnail  : j['thumbnail']?.toString()   ?? '',
        category   : j['category']?.toString()    ?? '',
        description: j['description']?.toString() ?? '',
      );

  String get videoId {
    final m = RegExp(r'(?:v=|youtu\.be/)([A-Za-z0-9_-]{11})').firstMatch(youtubeUrl);
    return m?.group(1) ?? '';
  }

  String get autoThumbnail =>
      thumbnail.isNotEmpty ? thumbnail : 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
}

// ── Screen ────────────────────────────────────────────────────────────────────
class TrainingVideosScreen extends StatefulWidget {
  const TrainingVideosScreen({super.key});

  @override
  State<TrainingVideosScreen> createState() => _TrainingVideosScreenState();
}

class _TrainingVideosScreenState extends State<TrainingVideosScreen> {
  final _client = ApiClient();

  List<TrainingVideo> _videos     = [];
  List<String>        _categories = ['All'];
  String              _selected   = 'All';
  bool                _loading    = true;
  String?             _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _loading = true; _error = null; });
    try {
      final res  = await _client.post('astrologer_api/training_videos', {}, isAuthRequired: true);
      final json = jsonDecode(res.body);
      if (!mounted) return;
      if (json['result'] == true) {
        final list = (json['data'] as List).map((e) => TrainingVideo.fromJson(e)).toList();
        final cats = <String>{'All'};
        for (final v in list) cats.add(v.category);
        setState(() {
          _videos     = list;
          _categories = cats.toList();
          _loading    = false;
        });
      } else {
        setState(() { _error = json['message']; _loading = false; });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error   = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  List<TrainingVideo> get _filtered =>
      _selected == 'All' ? _videos : _videos.where((v) => v.category == _selected).toList();

  Future<void> _open(TrainingVideo v) async {
    final uri = Uri.parse(v.youtubeUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open YouTube')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c      = context.colors;
    final isDark = context.isDark;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Training Videos', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: AppTheme.divinPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
            ),
          ),
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.divinPurple))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 72, height: 72,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.divinMagenta.withOpacity(0.10)),
                        child: Icon(Icons.error_outline_rounded, color: AppTheme.divinMagenta, size: 32),
                      ),
                      SizedBox(height: FigmaSize.h(14)),
                      Text(_error!, style: TextStyle(color: c.text, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
                      SizedBox(height: FigmaSize.h(16)),
                      ElevatedButton.icon(
                        onPressed: _load,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.divinPurple,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [

                    // ── Category filter chips ─────────────────────────────
                    if (_categories.length > 1) ...[
                      Container(
                        width  : double.infinity,
                        color  : c.surface,
                        padding: EdgeInsets.symmetric(vertical: FigmaSize.h(10)),
                        child: SizedBox(
                          height: FigmaSize.h(38),
                          child : ListView.separated(
                            scrollDirection : Axis.horizontal,
                            padding         : EdgeInsets.symmetric(horizontal: FigmaSize.w(16)),
                            itemCount       : _categories.length,
                            separatorBuilder: (_, __) => SizedBox(width: FigmaSize.w(8)),
                            itemBuilder: (_, i) {
                              final cat      = _categories[i];
                              final selected = cat == _selected;
                              return GestureDetector(
                                onTap: () => setState(() => _selected = cat),
                                child: AnimatedContainer(
                                  duration : const Duration(milliseconds: 200),
                                  alignment: Alignment.center,
                                  padding  : EdgeInsets.symmetric(horizontal: FigmaSize.w(16)),
                                  decoration: BoxDecoration(
                                    gradient: selected
                                        ? const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinPurple])
                                        : null,
                                    color: selected ? null : c.toggleBg,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: selected
                                        ? [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))]
                                        : null,
                                  ),
                                  child: Text(
                                    cat,
                                    style: TextStyle(
                                      fontSize  : FigmaSize.w(12),
                                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                                      color     : selected ? Colors.white : c.subText,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      Divider(height: 1, thickness: 1, color: c.divider),
                    ],

                    // ── Video list ────────────────────────────────────────
                    Expanded(
                      child: _filtered.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 84, height: 84,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [AppTheme.divinGolden.withOpacity(0.16), AppTheme.divinPurple.withOpacity(0.16)],
                                      ),
                                    ),
                                    child: Icon(Icons.video_library_rounded, size: 34, color: AppTheme.divinPurple),
                                  ),
                                  SizedBox(height: FigmaSize.h(14)),
                                  Text('No videos in this category', style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: FigmaSize.w(14))),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _load,
                              color    : AppTheme.divinPurple,
                              child    : ListView.separated(
                                padding: EdgeInsets.all(FigmaSize.w(16)),
                                itemCount: _filtered.length,
                                separatorBuilder: (_, __) => SizedBox(height: FigmaSize.h(14)),
                                itemBuilder: (_, i) => _VideoCard(
                                  _filtered[i],
                                  onTap: _open,
                                  c    : c,
                                  isDark: isDark,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
    );
  }
}

// ── Video card ────────────────────────────────────────────────────────────────
class _VideoCard extends StatelessWidget {
  final TrainingVideo              video;
  final void Function(TrainingVideo) onTap;
  final AppColors                  c;
  final bool                       isDark;

  const _VideoCard(this.video, {
    required this.onTap,
    required this.c,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onTap(video),
      child: Container(
        decoration: BoxDecoration(
          color       : c.surface,
          border      : Border.all(color: c.border),
          borderRadius: BorderRadius.circular(18),
          boxShadow   : [
            BoxShadow(color: AppTheme.divinPurple.withOpacity(0.06), blurRadius: 14, offset: const Offset(0, 6)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Thumbnail + play overlay ────────────────────────────────
            Stack(
              alignment: Alignment.center,
              children: [
                Image.network(
                  video.autoThumbnail,
                  width : double.infinity,
                  height: FigmaSize.h(170),
                  fit   : BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: FigmaSize.h(170),
                    color : c.toggleBg,
                    child : Icon(Icons.video_library_rounded, color: c.subText, size: 48),
                  ),
                ),
                // subtle dark gradient overlay for legibility of badges
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                        colors: [Colors.black.withOpacity(0.15), Colors.transparent, Colors.black.withOpacity(0.15)],
                        stops: const [0, 0.5, 1],
                      ),
                    ),
                  ),
                ),
                // Glowing gradient play button
                Container(
                  width : FigmaSize.w(56),
                  height: FigmaSize.h(56),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                    boxShadow: [
                      BoxShadow(color: AppTheme.divinGolden.withOpacity(0.5), blurRadius: 18, spreadRadius: 1),
                    ],
                  ),
                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32),
                ),
                // Category badge
                Positioned(
                  top: 10, right: 10,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(9), vertical: FigmaSize.h(4)),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppTheme.divinPurple, Color(0xFF5B2569)]),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                    child: Text(
                      video.category,
                      style: TextStyle(fontSize: FigmaSize.w(10), fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),

            // ── Title + description ─────────────────────────────────────
            Padding(
              padding: EdgeInsets.all(FigmaSize.w(13)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.title,
                    style: TextStyle(fontSize: FigmaSize.w(14.5), fontWeight: FontWeight.w800, color: c.text),
                  ),
                  if (video.description.isNotEmpty) ...[
                    SizedBox(height: FigmaSize.h(5)),
                    Text(
                      video.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style   : TextStyle(fontSize: FigmaSize.w(12), color: c.subText, height: 1.4),
                    ),
                  ],
                  SizedBox(height: FigmaSize.h(10)),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(color: AppTheme.divinMagenta.withOpacity(0.10), shape: BoxShape.circle),
                        child: Icon(Icons.play_circle_fill_rounded, color: AppTheme.divinMagenta, size: 15),
                      ),
                      SizedBox(width: FigmaSize.w(6)),
                      Text(
                        'Watch on YouTube',
                        style: TextStyle(fontSize: FigmaSize.w(12), color: AppTheme.divinMagenta, fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Icon(Icons.arrow_forward_ios_rounded, size: 12, color: c.subText),
                    ],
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
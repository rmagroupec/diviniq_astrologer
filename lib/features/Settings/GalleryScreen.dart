// lib/features/Settings/GalleryScreen.dart
// ── DivinIQ theme + premium visual pass ───────────────────────────────────────
// ── Delete API wired via astrologer_api/delete_galary (id param) ──────────────
// ── Toggle enable/disable wired via astrologer_api/update_galary_status ────────
// ── Upload, load, delete, toggle — all fully functional ──────────────────────

import 'dart:convert';
import 'dart:io';

import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/core/widgets/CustomSwitchButton.dart';
import 'package:astrologer_app/core/widgets/ThemeGradientButton.dart';
import 'package:astrologer_app/model/AstrologerGalleryModel.dart';
import 'package:astrologer_app/service/apiClient.dart';
import 'package:astrologer_app/service/apiService.dart';
import 'package:astrologer_app/service/liveService.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:image_picker/image_picker.dart';

// ─────────────────────────────────────────────────────────────────
// SCREEN
// ─────────────────────────────────────────────────────────────────
class Galleryscreen extends StatefulWidget {
  const Galleryscreen({super.key});

  @override
  State<Galleryscreen> createState() => _GalleryscreenState();
}

class _GalleryscreenState extends State<Galleryscreen> {
  bool isLoading   = true;
  bool isUploading = false;
  List<AstrologerGalleryItem> data = [];

  final _picker = ImagePicker();
  final _client = ApiClient();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService().getGalleryList();
      setState(() {
        data      = response.results;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Gallery load error: $e');
      setState(() => isLoading = false);
    }
  }

  Future<bool> _deleteImage(String id) async {
    try {
      final res  = await _client.post('astrologer_api/delete_galary', {'id': id}, isAuthRequired: true);
      final body = jsonDecode(res.body);
      return body['status'] == true;
    } catch (e) {
      debugPrint('❌ deleteImage error: $e');
      return false;
    }
  }

  Future<bool> _toggleImage(String id, bool enabled) async {
    try {
      final res  = await _client.post('astrologer_api/update_galary_status', {'id': id, 'status': enabled ? 'on' : 'off'}, isAuthRequired: true);
      final body = jsonDecode(res.body);
      return body['status'] == true;
    } catch (e) {
      debugPrint('❌ toggleImage error: $e');
      return false;
    }
  }

  Future<void> _showPickerSheet() async {
    final c = context.colors;
    await showModalBottomSheet(
      context           : context,
      backgroundColor   : Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color       : c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(20), vertical: FigmaSize.h(20)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width : 40, height: 4,
                  decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2)),
                ),
                SizedBox(height: FigmaSize.h(18)),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinPurple]),
                      ),
                      child: const Icon(Icons.add_photo_alternate_rounded, color: Colors.white, size: 16),
                    ),
                    SizedBox(width: FigmaSize.w(9)),
                    Text('Upload Image', style: TextStyle(fontSize: FigmaSize.w(16), fontWeight: FontWeight.w800, color: c.text)),
                  ],
                ),
                SizedBox(height: FigmaSize.h(20)),
                Row(
                  children: [
                    Expanded(
                      child: _PickerOption(
                        icon : Icons.camera_alt_rounded,
                        label: 'Camera',
                        c    : c,
                        colors: const [AppTheme.divinPurple, Color(0xFF5B2569)],
                        onTap: () {
                          Navigator.pop(context);
                          _pickAndUpload(ImageSource.camera);
                        },
                      ),
                    ),
                    SizedBox(width: FigmaSize.w(16)),
                    Expanded(
                      child: _PickerOption(
                        icon : Icons.photo_library_rounded,
                        label: 'Gallery',
                        c    : c,
                        colors: const [AppTheme.divinGolden, AppTheme.divinOrange],
                        onTap: () {
                          Navigator.pop(context);
                          _pickAndUpload(ImageSource.gallery);
                        },
                      ),
                    ),
                  ],
                ),
                SizedBox(height: FigmaSize.h(16)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    try {
      List<XFile> picked = [];
      if (source == ImageSource.gallery) {
        picked = await _picker.pickMultiImage(imageQuality: 80);
      } else {
        final img = await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
        if (img != null) picked = [img];
      }

      if (picked.isEmpty) return;
      setState(() => isUploading = true);

      final files   = picked.map((x) => File(x.path)).toList();
      final success = await Liveservice().addGallery(files);

      if (!mounted) return;
      _showSnack(
        success
            ? '${files.length} image${files.length > 1 ? 's' : ''} uploaded successfully'
            : 'Upload failed. Please try again.',
        isError: !success,
      );
      if (success) _loadData();
    } catch (e) {
      debugPrint('❌ Pick/upload error: $e');
      if (mounted) _showSnack('Error: $e', isError: true);
    } finally {
      if (mounted) setState(() => isUploading = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content        : Text(msg),
      backgroundColor: isError ? AppTheme.divinMagenta : const Color(0xFF2E9E5B),
      behavior       : SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c      = context.colors;
    final isDark = context.isDark;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Gallery', style: TextStyle(fontWeight: FontWeight.w800)),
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
        actions: [
          if (isUploading)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.divinGolden),
                ),
              ),
            ),
        ],
      ),

      body: isLoading
          ? Center(child: CircularProgressIndicator(color: AppTheme.divinPurple))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── Info banner ──────────────────────────────────────────
                Container(
                  margin : EdgeInsets.symmetric(horizontal: FigmaSize.w(16), vertical: FigmaSize.h(10)),
                  padding: EdgeInsets.all(FigmaSize.w(12)),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      colors: [AppTheme.divinGolden.withOpacity(0.14), AppTheme.divinPurple.withOpacity(0.12)],
                    ),
                    border: Border.all(color: AppTheme.divinPurple.withOpacity(0.15)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_rounded, size: 15, color: AppTheme.divinPurple),
                      SizedBox(width: FigmaSize.w(8)),
                      Expanded(
                        child: Text(
                          'Admin takes up to 7 days to approve the image. '
                          'Your images will be visible to customers when you enable at least 3 images.',
                          style: TextStyle(fontSize: FigmaSize.w(11), fontWeight: FontWeight.w500, color: c.text, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Tabs + grid ──────────────────────────────────────────
                Expanded(
                  child: DefaultTabController(
                    length: 2,
                    child: Column(
                      children: [
                        Container(
                          margin: EdgeInsets.symmetric(horizontal: FigmaSize.w(16)),
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: c.toggleBg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: TabBar(
                            dividerColor : Colors.transparent,
                            indicatorSize: TabBarIndicatorSize.tab,
                            indicator: BoxDecoration(
                              borderRadius: BorderRadius.circular(11),
                              gradient: const LinearGradient(colors: [AppTheme.divinPurple, Color(0xFF5B2569)]),
                              boxShadow: [BoxShadow(color: AppTheme.divinPurple.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
                            ),
                            labelColor          : Colors.white,
                            unselectedLabelColor: c.subText,
                            labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                            unselectedLabelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            tabs: const [
                              Tab(text: 'Profile Gallery'),
                              Tab(text: 'Live Event DP'),
                            ],
                          ),
                        ),
                        SizedBox(height: FigmaSize.h(8)),
                        Expanded(
                          child: TabBarView(
                            children: [
                              _GalleryGrid(
                                items      : data,
                                c          : c,
                                isDark     : isDark,
                                onRefresh  : _loadData,
                                onDelete   : _deleteImage,
                                onToggle   : _toggleImage,
                                onDeleteDone: _loadData,
                              ),
                              _GalleryGrid(
                                items      : data,
                                c          : c,
                                isDark     : isDark,
                                onRefresh  : _loadData,
                                onDelete   : _deleteImage,
                                onToggle   : _toggleImage,
                                onDeleteDone: _loadData,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

      // ── Upload button ────────────────────────────────────────────────────
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(FigmaSize.w(16), FigmaSize.h(8), FigmaSize.w(16), FigmaSize.h(20)),
        child: GradientButton(
          title       : isUploading ? 'Uploading...' : '+ Upload Image',
          onTap       : isUploading ? () {} : _showPickerSheet,
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// GALLERY GRID
// ─────────────────────────────────────────────────────────────────
class _GalleryGrid extends StatelessWidget {
  final List<AstrologerGalleryItem>         items;
  final AppColors                           c;
  final bool                                isDark;
  final Future<void> Function()             onRefresh;
  final Future<bool> Function(String id)    onDelete;
  final Future<bool> Function(String, bool) onToggle;
  final VoidCallback                        onDeleteDone;

  const _GalleryGrid({
    required this.items,
    required this.c,
    required this.isDark,
    required this.onRefresh,
    required this.onDelete,
    required this.onToggle,
    required this.onDeleteDone,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 84, height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppTheme.divinGolden.withOpacity(0.16), AppTheme.divinPurple.withOpacity(0.16)],
                ),
              ),
              child: Icon(Icons.image_rounded, size: 34, color: AppTheme.divinPurple),
            ),
            SizedBox(height: FigmaSize.h(16)),
            Text('No images yet', style: TextStyle(fontWeight: FontWeight.w700, fontSize: FigmaSize.w(14), color: c.text)),
            SizedBox(height: FigmaSize.h(4)),
            Text("Tap '+ Upload Image' below to add", style: TextStyle(color: c.subText, fontSize: FigmaSize.w(12.5))),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      color    : AppTheme.divinPurple,
      child    : GridView.builder(
        padding: EdgeInsets.all(FigmaSize.w(12)),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount  : 2,
          crossAxisSpacing: FigmaSize.w(12),
          mainAxisSpacing : FigmaSize.h(12),
          childAspectRatio: 0.72,
        ),
        itemCount  : items.length,
        itemBuilder: (_, i) => _GalleryCard(
          item        : items[i],
          c           : c,
          isDark      : isDark,
          onDelete    : onDelete,
          onToggle    : onToggle,
          onDeleteDone: onDeleteDone,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// GALLERY CARD
// ─────────────────────────────────────────────────────────────────
class _GalleryCard extends StatefulWidget {
  final AstrologerGalleryItem               item;
  final AppColors                           c;
  final bool                                isDark;
  final Future<bool> Function(String id)    onDelete;
  final Future<bool> Function(String, bool) onToggle;
  final VoidCallback                        onDeleteDone;

  const _GalleryCard({
    required this.item,
    required this.c,
    required this.isDark,
    required this.onDelete,
    required this.onToggle,
    required this.onDeleteDone,
  });

  @override
  State<_GalleryCard> createState() => _GalleryCardState();
}

class _GalleryCardState extends State<_GalleryCard> {
  bool _enabled   = true;
  bool _toggling  = false;
  bool _deleting  = false;

  @override
  void initState() {
    super.initState();
    _enabled = widget.item.isEnabled;
  }

  @override
  Widget build(BuildContext context) {
    final c      = widget.c;
    final isDark = widget.isDark;

    return Container(
      decoration: BoxDecoration(
        color       : c.surface,
        borderRadius: BorderRadius.circular(16),
        border      : Border.all(color: _enabled ? AppTheme.divinPurple.withOpacity(0.25) : c.border),
        boxShadow   : [
          BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Image ──────────────────────────────────────────────────────
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                widget.item.hasFile
                    ? Image.network(
                        widget.item.file,
                        fit: BoxFit.cover,
                        loadingBuilder: (_, child, progress) => progress == null
                            ? child
                            : Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.divinPurple)),
                        errorBuilder: (_, __, ___) => Container(
                          color: c.toggleBg,
                          child: Icon(Icons.broken_image_rounded, color: c.subText),
                        ),
                      )
                    : Container(
                        color: c.toggleBg,
                        child: Icon(Icons.image_rounded, color: c.subText),
                      ),

                // Status pill on the image
                Positioned(
                  top: 8, left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _enabled
                            ? [const Color(0xFF2E9E5B), const Color(0xFF1F7A44)]
                            : [Colors.grey.shade500, Colors.grey.shade600],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _enabled ? 'Live' : 'Hidden',
                      style: const TextStyle(fontSize: 9.5, color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Bottom actions ──────────────────────────────────────────────
          Container(
            padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(10), vertical: FigmaSize.h(8)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.verified_rounded, size: 14, color: AppTheme.divinGolden),
                    SizedBox(width: FigmaSize.w(3)),
                    Text('Verified', style: TextStyle(fontSize: FigmaSize.w(10.5), fontWeight: FontWeight.w700, color: c.text)),
                  ],
                ),
                Row(
                  children: [
                    _toggling
                        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.divinPurple))
                        : CustomToggleSwitch(
                            height   : 18,
                            width    : 45,
                            value    : _enabled,
                            onChanged: (val) async {
                              setState(() => _toggling = true);
                              final ok = await widget.onToggle(widget.item.id, val);
                              setState(() {
                                if (ok) _enabled = val;
                                _toggling = false;
                              });
                            },
                          ),
                    SizedBox(width: FigmaSize.w(8)),
                    _deleting
                        ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.divinMagenta))
                        : GestureDetector(
                            onTap: () => _confirmDelete(context),
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(color: AppTheme.divinMagenta.withOpacity(0.10), shape: BoxShape.circle),
                              child: SvgPicture.asset(
                                'assets/images/delete.svg',
                                height: FigmaSize.h(13),
                                width : FigmaSize.w(13),
                                colorFilter: const ColorFilter.mode(AppTheme.divinMagenta, BlendMode.srcIn),
                              ),
                            ),
                          ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final c = widget.c;
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title  : Text('Delete Image?', style: TextStyle(color: c.text, fontWeight: FontWeight.w800)),
        content: Text('This image will be permanently removed from your gallery.', style: TextStyle(color: c.subText)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Cancel', style: TextStyle(color: c.subText, fontWeight: FontWeight.w600))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: AppTheme.divinMagenta, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (yes != true || !context.mounted) return;
    setState(() => _deleting = true);
    final ok = await widget.onDelete(widget.item.id);
    if (!context.mounted) return;
    setState(() => _deleting = false);

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content        : Text(ok ? 'Image deleted' : 'Delete failed'),
      backgroundColor: ok ? const Color(0xFF2E9E5B) : AppTheme.divinMagenta,
      behavior       : SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
    if (ok) widget.onDeleteDone();
  }
}

// ─────────────────────────────────────────────────────────────────
// PICKER OPTION BUTTON — gradient icon badge
// ─────────────────────────────────────────────────────────────────
class _PickerOption extends StatelessWidget {
  final IconData     icon;
  final String       label;
  final VoidCallback onTap;
  final AppColors    c;
  final List<Color>  colors;

  const _PickerOption({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.c,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: FigmaSize.h(22)),
        decoration: BoxDecoration(
          color       : c.toggleBg,
          borderRadius: BorderRadius.circular(16),
          border      : Border.all(color: c.border),
        ),
        child: Column(
          children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: colors),
                boxShadow: [BoxShadow(color: colors.last.withOpacity(0.35), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Icon(icon, size: FigmaSize.w(24), color: Colors.white),
            ),
            SizedBox(height: FigmaSize.h(10)),
            Text(label, style: TextStyle(fontSize: FigmaSize.w(13), fontWeight: FontWeight.w700, color: c.text)),
          ],
        ),
      ),
    );
  }
}
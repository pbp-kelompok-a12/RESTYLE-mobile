import 'dart:typed_data';

import 'closet_tag_picker.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../models/post.dart';
import '../services/community_service.dart';

class CommentComposer extends StatefulWidget {
  const CommentComposer({required this.postId, this.replyTo, super.key});

  final int postId;
  final CommunityComment? replyTo;

  @override
  State<CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends State<CommentComposer> {
  final CommunityService _service = CommunityService();
  final TextEditingController _controller = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  final Map<int, CommunityTaggedItem> _selectedItems = {};

  Uint8List? _photoBytes;
  String? _photoName;

  bool _isSubmitting = false;

  bool get _canSubmit => !_isSubmitting && _controller.text.trim().isNotEmpty;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 86,
      );

      if (photo == null) return;

      final bytes = await photo.readAsBytes();

      if (!mounted) return;

      setState(() {
        _photoBytes = bytes;
        _photoName = photo.name;
      });
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unable to select photo.')));
    }
  }

  void _removePhoto() {
    setState(() {
      _photoBytes = null;
      _photoName = null;
    });
  }

  Future<void> _selectClosetItems() async {
    final selected = await showModalBottomSheet<Map<int, CommunityTaggedItem>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.orangeLinen,
      showDragHandle: true,
      builder: (_) => ClosetTagPicker(initialSelection: _selectedItems),
    );

    if (selected == null || !mounted) return;

    setState(() {
      _selectedItems
        ..clear()
        ..addAll(selected);
    });
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;

    setState(() => _isSubmitting = true);

    try {
      await _service.createComment(
        postId: widget.postId,
        content: _controller.text.trim(),
        parentId: widget.replyTo?.parentId ?? widget.replyTo?.id,
        taggedItemIds: _selectedItems.keys.toList(),
        photoBytes: _photoBytes,
        photoName: _photoName,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final replyTo = widget.replyTo;

    return PopScope(
      canPop: !_isSubmitting,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      replyTo == null
                          ? 'Write a comment'
                          : 'Reply to @${replyTo.authorUsername}',
                      style: const TextStyle(
                        color: AppColors.azureSanMarino,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.azureMartinique,
                    ),
                  ),
                ],
              ),

              if (replyTo != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.orangeLinen,
                    border: Border.all(color: AppColors.orangePearlBrush),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    replyTo.content,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.azureDolphin,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              TextField(
                controller: _controller,
                enabled: !_isSubmitting,
                onChanged: (_) => setState(() {}),
                minLines: 3,
                maxLines: 6,
                maxLength: 500,
                style: const TextStyle(
                  color: AppColors.azureMartinique,
                  fontSize: 16,
                  height: 1.4,
                ),
                decoration: InputDecoration(
                  hintText: replyTo == null
                      ? 'Write a comment...'
                      : 'Write a reply...',
                  hintStyle: const TextStyle(color: AppColors.azureDolphin),
                  filled: true,
                  fillColor: AppColors.whiteSolid,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppColors.orangePearlBrush,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppColors.orangePearlBrush,
                    ),
                  ),
                ),
              ),

              // Photo preview.
              if (_photoBytes != null) ...[
                const SizedBox(height: 10),
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(
                        _photoBytes!,
                        width: double.infinity,
                        height: 180,
                        fit: BoxFit.contain,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton(
                        onPressed: _isSubmitting ? null : _removePhoto,
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.whiteSolid,
                          foregroundColor: AppColors.azureMartinique,
                        ),
                        icon: const Icon(Icons.close_rounded),
                        tooltip: 'Remove photo',
                      ),
                    ),
                  ],
                ),
              ],

              // Selected closet items.
              if (_selectedItems.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Tagged closet items (${_selectedItems.length}/5)',
                  style: const TextStyle(
                    color: AppColors.azureMartinique,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: _selectedItems.values.map((item) {
                    return InputChip(
                      label: Text(item.name),
                      backgroundColor: AppColors.orangeLinen,
                      avatar: const Icon(
                        Icons.checkroom_rounded,
                        size: 17,
                        color: AppColors.azureSanMarino,
                      ),
                      onDeleted: _isSubmitting
                          ? null
                          : () =>
                                setState(() => _selectedItems.remove(item.id)),
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 14),

              const Divider(color: AppColors.azurePoloBlue),

              const SizedBox(height: 6),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _isSubmitting ? null : _pickPhoto,
                    icon: const Icon(Icons.image_outlined, size: 18),
                    label: Text(_photoBytes == null ? 'Photo' : 'Change photo'),
                    style: _outlineStyle(),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isSubmitting ? null : _selectClosetItems,
                    icon: const Icon(Icons.checkroom_rounded, size: 18),
                    label: const Text('Tag closet items'),
                    style: _outlineStyle(),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: _canSubmit ? _submit : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.azureSanMarino,
                    foregroundColor: AppColors.whiteSolid,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 26,
                      vertical: 13,
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.whiteSolid,
                          ),
                        )
                      : Text(
                          replyTo == null ? 'Comment' : 'Reply',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ButtonStyle _outlineStyle() {
    return OutlinedButton.styleFrom(
      foregroundColor: AppColors.azureMartinique,
      side: const BorderSide(color: AppColors.azureSanMarino),
      shape: const StadiumBorder(),
    );
  }
}

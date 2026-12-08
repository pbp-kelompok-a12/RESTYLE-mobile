import 'dart:typed_data';

import 'closet_tag_picker.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/post.dart';
import '../services/community_service.dart';

class CommentComposer extends StatefulWidget {
  const CommentComposer({
    required this.postId,
    this.replyTo,
    this.initialComment,
    super.key,
  }) : assert(replyTo == null || initialComment == null);

  final int postId;
  final CommunityComment? replyTo;
  final CommunityComment? initialComment;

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
  String? _existingPhotoUrl;

  bool _removeExistingPhoto = false;

  bool get _isEditing => widget.initialComment != null;

  bool get _isReply => _isEditing
      ? widget.initialComment!.parentId != null
      : widget.replyTo != null;

  String get _composerTitle {
    if (_isEditing) {
      return _isReply ? 'Edit reply' : 'Edit comment';
    }

    if (widget.replyTo != null) {
      return 'Reply to @${widget.replyTo!.authorUsername}';
    }

    return 'Write a comment';
  }

  String get _submitLabel {
    if (_isEditing) return 'Save changes';

    return _isReply ? 'Reply' : 'Comment';
  }

  bool get _canSubmit => !_isSubmitting && _controller.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();

    final comment = widget.initialComment;

    if (comment != null) {
      _controller.text = comment.content;
      _existingPhotoUrl = comment.photoUrl;

      for (final item in comment.taggedItems) {
        _selectedItems[item.id] = item;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_isSubmitting) return;

    try {
      final photo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 86,
      );

      if (photo == null) return;

      final bytes = await photo.readAsBytes();

      if (!mounted) return;

      final extension = photo.name.toLowerCase();

      if (!extension.endsWith('.jpg') &&
          !extension.endsWith('.jpeg') &&
          !extension.endsWith('.png') &&
          !extension.endsWith('.webp')) {
        AppToast.show(
          context,
          'Choose a JPG, PNG, or WEBP photo.',
          type: AppToastType.error,
        );
        return;
      }

      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        AppToast.show(
          context,
          'Photo must be 5 MB or smaller.',
          type: AppToastType.error,
        );
        return;
      }

      setState(() {
        _photoBytes = bytes;
        _photoName = photo.name;
      });
    } catch (_) {
      if (!mounted) return;

      AppToast.show(
        context,
        'Unable to select photo.',
        type: AppToastType.error,
      );
    }
  }

  void _removePhoto() {
    setState(() {
      if (_photoBytes != null) {
        _photoBytes = null;
        _photoName = null;
      } else {
        _existingPhotoUrl = null;
        _removeExistingPhoto = true;
      }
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
    final toast = AppToast.show(
      context,
      _isEditing ? 'Updating comment…' : 'Sending comment…',
      type: AppToastType.loading,
    );

    try {
      final content = _controller.text.trim();

      if (_isEditing) {
        await _service.updateComment(
          commentId: widget.initialComment!.id,
          content: content,
          taggedItemIds: _selectedItems.keys.toList(),
          photoBytes: _photoBytes,
          photoName: _photoName,
          removePhoto: _removeExistingPhoto,
        );
      } else {
        await _service.createComment(
          postId: widget.postId,
          content: content,
          parentId: widget.replyTo?.parentId ?? widget.replyTo?.id,
          taggedItemIds: _selectedItems.keys.toList(),
          photoBytes: _photoBytes,
          photoName: _photoName,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
      toast.update(
        _isEditing ? 'Comment updated.' : 'Comment sent.',
        type: AppToastType.success,
      );
    } catch (error) {
      if (!mounted) {
        toast.dismiss();
        return;
      }
      toast.update(
        error.toString().replaceFirst('Exception: ', ''),
        type: AppToastType.error,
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
                      _composerTitle,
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
                  hintText: _isReply
                      ? 'Write a reply...'
                      : 'Write a comment...',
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
              if (_photoBytes != null ||
                  (_existingPhotoUrl?.isNotEmpty ?? false)) ...[
                const SizedBox(height: 10),
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: _photoBytes != null
                          ? Image.memory(
                              _photoBytes!,
                              width: double.infinity,
                              height: 180,
                              fit: BoxFit.contain,
                            )
                          : Image.network(
                              _existingPhotoUrl!,
                              width: double.infinity,
                              height: 180,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const SizedBox(
                                height: 100,
                                child: Center(
                                  child: Icon(
                                    Icons.image_not_supported_outlined,
                                  ),
                                ),
                              ),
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
                    label: Text(
                      _photoBytes != null ||
                              (_existingPhotoUrl?.isNotEmpty ?? false)
                          ? 'Change photo'
                          : 'Photo',
                    ),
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
                          _submitLabel,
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

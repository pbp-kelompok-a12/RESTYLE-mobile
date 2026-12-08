import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/post.dart';
import '../services/community_service.dart';
import '../widgets/closet_tag_picker.dart';

class CreatePostSheet extends StatefulWidget {
  const CreatePostSheet({required this.onCreated, this.initialPost, super.key});

  final VoidCallback onCreated;
  final CommunityPost? initialPost;

  @override
  State<CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends State<CreatePostSheet> {
  final CommunityService _service = CommunityService();

  final TextEditingController _controller = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  final Map<int, CommunityTaggedItem> _selectedItems = {};

  static const _maxPhotos = 3;
  static const _maxPhotoBytes = 5 * 1024 * 1024;
  final List<ApiUpload> _newPhotos = [];
  final List<CommunityPostImage> _existingPhotos = [];
  final Set<int> _removePhotoIds = {};
  bool _isPicking = false;

  int get _photoCount => _existingPhotos.length + _newPhotos.length;

  bool _isSubmitting = false;
  bool get _isEditing => widget.initialPost != null;

  bool get _canSubmit =>
      !_isSubmitting && !_isPicking && _controller.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();

    final post = widget.initialPost;

    if (post != null) {
      _controller.text = post.content;
      _existingPhotos.addAll(post.images);
      if (_existingPhotos.isEmpty &&
          post.imageUrl != null &&
          post.imageUrl!.isNotEmpty) {
        _existingPhotos.add(CommunityPostImage(id: null, url: post.imageUrl!));
      }

      for (final item in post.taggedItems) {
        _selectedItems[item.id] = item;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Add photos without replacing the existing selection.
  Future<void> _pickPhoto() async {
    if (_isPicking || _isSubmitting || _photoCount >= _maxPhotos) return;
    setState(() => _isPicking = true);
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 86,
      );
      if (photo == null || !mounted) return;
      final name = photo.name.toLowerCase();
      if (![
        '.jpg',
        '.jpeg',
        '.png',
        '.webp',
      ].any((ext) => name.endsWith(ext))) {
        _showMessage('Choose a JPG, PNG or WEBP image.');
        return;
      }
      if (await photo.length() > _maxPhotoBytes) {
        if (mounted) _showMessage('Each photo must be 5 MB or smaller.');
        return;
      }
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      if (bytes.length > _maxPhotoBytes || bytes.isEmpty) {
        _showMessage('Choose a valid image up to 5 MB.');
        return;
      }
      setState(
        () => _newPhotos.add(
          ApiUpload(fieldName: 'photos', fileName: photo.name, bytes: bytes),
        ),
      );
    } catch (_) {
      if (mounted) _showMessage('Unable to select photo.');
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  void _showMessage(String message) {
    AppToast.show(context, message, type: AppToastType.error);
  }

  void _removeExistingPhoto(CommunityPostImage photo) {
    if (photo.id == null) return;
    setState(() {
      _removePhotoIds.add(photo.id!);
      _existingPhotos.remove(photo);
    });
  }

  Widget _photoPreview(Widget image, VoidCallback? onRemove) {
    return SizedBox(
      width: 104,
      height: 120,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(12), child: image),
          if (onRemove != null)
            Positioned(
              top: 2,
              right: 2,
              child: IconButton(
                onPressed: _isSubmitting || _isPicking ? null : onRemove,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.whiteSolid,
                  foregroundColor: AppColors.azureMartinique,
                ),
                icon: const Icon(Icons.close_rounded, size: 18),
                tooltip: 'Remove photo',
              ),
            ),
        ],
      ),
    );
  }

  // Reuse the same closet picker as Comment Composer.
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

  // Submit the post to Django.
  Future<void> _submit() async {
    if (!_canSubmit) return;

    setState(() => _isSubmitting = true);
    final toast = AppToast.show(
      context,
      _isEditing ? 'Updating post…' : 'Publishing post…',
      type: AppToastType.loading,
    );

    try {
      if (_isEditing) {
        await _service.updatePost(
          postId: widget.initialPost!.id,
          content: _controller.text.trim(),
          taggedItemIds: _selectedItems.keys.toList(),
          removePhotoIds: _removePhotoIds.toList(),
          photos: List.of(_newPhotos),
        );
      } else {
        await _service.createPost(
          content: _controller.text.trim(),
          taggedItemIds: _selectedItems.keys.toList(),
          photos: List.of(_newPhotos),
        );
      }

      if (!mounted) return;

      final onCreated = widget.onCreated;

      Navigator.pop(context, true);

      onCreated();
      toast.update(
        _isEditing ? 'Post updated.' : 'Post published.',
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
    return PopScope(
      canPop: !_isSubmitting && !_isPicking,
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
              // Composer header.
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Edit post' : 'Create post',
                      style: const TextStyle(
                        color: AppColors.azureSanMarino,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSubmitting || _isPicking
                        ? null
                        : () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.azureMartinique,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Post content.
              TextField(
                controller: _controller,
                enabled: !_isSubmitting,
                onChanged: (_) => setState(() {}),
                minLines: 4,
                maxLines: 8,
                maxLength: 1000,
                style: const TextStyle(
                  color: AppColors.azureMartinique,
                  fontSize: 16,
                  height: 1.4,
                ),
                decoration: InputDecoration(
                  hintText: 'Share your outfit ideas...',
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

              const SizedBox(height: 10),
              Text(
                'Photos ($_photoCount/$_maxPhotos)',
                style: const TextStyle(
                  color: AppColors.azureMartinique,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (_photoCount > 0) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final photo in _existingPhotos)
                      _photoPreview(
                        Image.network(
                          photo.url,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(Icons.image_not_supported_outlined),
                          ),
                        ),
                        photo.id == null
                            ? null
                            : () => _removeExistingPhoto(photo),
                      ),
                    for (final photo in _newPhotos)
                      _photoPreview(
                        Image.memory(
                          photo.bytes,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(Icons.image_not_supported_outlined),
                          ),
                        ),
                        () => setState(() => _newPhotos.remove(photo)),
                      ),
                  ],
                ),
              ],

              // Selected closet items.
              if (_selectedItems.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Tagged closet items '
                  '(${_selectedItems.length}/5)',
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
                      backgroundColor: AppColors.orangeLinen,
                      label: Text(
                        item.name,
                        style: const TextStyle(
                          color: AppColors.azureMartinique,
                        ),
                      ),
                      avatar: item.photoUrl != null && item.photoUrl!.isNotEmpty
                          ? CircleAvatar(
                              backgroundImage: NetworkImage(item.photoUrl!),
                              onBackgroundImageError: (_, _) {},
                            )
                          : const Icon(
                              Icons.checkroom_rounded,
                              size: 17,
                              color: AppColors.azureSanMarino,
                            ),
                      onDeleted: _isSubmitting || _isPicking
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

              // Photo and closet-tagging actions.
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed:
                        _isSubmitting || _isPicking || _photoCount >= _maxPhotos
                        ? null
                        : _pickPhoto,
                    icon: const Icon(Icons.image_outlined, size: 18),
                    label: Text(
                      _photoCount >= _maxPhotos
                          ? 'Photo limit reached'
                          : 'Add photo',
                    ),
                    style: _outlineStyle(),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isSubmitting || _isPicking
                        ? null
                        : _selectClosetItems,
                    icon: const Icon(Icons.checkroom_rounded, size: 18),
                    label: const Text('Tag closet items'),
                    style: _outlineStyle(),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Submit button.
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: _canSubmit ? _submit : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.azureSanMarino,
                    foregroundColor: AppColors.whiteSolid,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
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
                          _isEditing ? 'Save changes' : 'Post',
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

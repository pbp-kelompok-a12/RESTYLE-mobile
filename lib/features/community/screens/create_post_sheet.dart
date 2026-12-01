import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'dart:typed_data';

import '../../../core/constants/app_colors.dart';
import '../models/post.dart';
import '../services/community_service.dart';

class CreatePostSheet extends StatefulWidget {
  const CreatePostSheet({required this.onCreated, super.key});

  final VoidCallback onCreated;

  @override
  State<CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends State<CreatePostSheet> {
  final CommunityService _service = CommunityService();
  final TextEditingController _content = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  late Future<List<CommunityTaggedItem>> _itemsFuture;
  final Set<int> _selectedItems = {};
  XFile? _photo;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _itemsFuture = _service.getClosetItems();
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final photo = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 86,
    );
    if (photo != null && mounted) setState(() => _photo = photo);
  }

  Future<void> _submit() async {
    if (_content.text.trim().isEmpty || _submitting) return;
    setState(() => _submitting = true);
    try {
      await _service.createPost(
        content: _content.text.trim(),
        taggedItemIds: _selectedItems.toList(),
        photoBytes: _photo == null
            ? null
            : Uint8List.fromList(await _photo!.readAsBytes()),
        photoName: _photo?.name,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
      widget.onCreated();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Share an outfit',
                      style: TextStyle(
                        color: AppColors.azureMartinique,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: _submitting
                        ? null
                        : () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _content,
                onChanged: (_) => setState(() {}),
                minLines: 3,
                maxLines: 6,
                maxLength: 1000,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'What are you wearing today?',
                  filled: true,
                  fillColor: AppColors.whiteSolid,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
              if (_photo != null) ...[
                const SizedBox(height: 8),
                FutureBuilder<Uint8List>(
                  future: _photo!.readAsBytes(),
                  builder: (context, snapshot) => snapshot.hasData
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.memory(
                            snapshot.data!,
                            height: 170,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        )
                      : const LinearProgressIndicator(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _photo = null),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Remove photo'),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _submitting ? null : _pickPhoto,
                    icon: const Icon(Icons.image_outlined),
                    label: Text(_photo == null ? 'Photo' : 'Change photo'),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${_selectedItems.length}/5 closet tags',
                    style: const TextStyle(color: AppColors.azureDolphin),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Tag closet items',
                style: TextStyle(
                  color: AppColors.azureMartinique,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              FutureBuilder<List<CommunityTaggedItem>>(
                future: _itemsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return Text(
                      'Closet items could not be loaded: ${snapshot.error}',
                      style: const TextStyle(color: AppColors.redCherry),
                    );
                  }
                  final items = snapshot.data ?? const [];
                  if (items.isEmpty) {
                    return const Text(
                      'Your closet is empty. You can publish without tags.',
                      style: TextStyle(color: AppColors.azureDolphin),
                    );
                  }
                  return Wrap(
                    spacing: 7,
                    runSpacing: 5,
                    children: items.map((item) {
                      final selected = _selectedItems.contains(item.id);
                      return FilterChip(
                        label: Text(item.name),
                        selected: selected,
                        onSelected:
                            _submitting ||
                                (!selected && _selectedItems.length >= 5)
                            ? null
                            : (value) => setState(() {
                                if (value) {
                                  _selectedItems.add(item.id);
                                } else {
                                  _selectedItems.remove(item.id);
                                }
                              }),
                        selectedColor: AppColors.yellowPeachYellow,
                        checkmarkColor: AppColors.azureMartinique,
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submitting || _content.text.trim().isEmpty
                      ? null
                      : _submit,
                  icon: _submitting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(_submitting ? 'Posting…' : 'Post'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.azureSanMarino,
                    foregroundColor: AppColors.whiteSolid,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

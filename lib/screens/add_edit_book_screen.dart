import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../core/app_exception.dart';
import '../core/constants.dart';
import '../core/validators.dart';
import '../models/book.dart';
import '../services/book_service.dart';
import '../widgets/app_picker_field.dart';
import '../widgets/app_text_field.dart';
import '../widgets/book_image.dart';
import '../widgets/loading_button.dart';
import '../widgets/ui_helpers.dart';

/// One form for two jobs:
///   * Sell tab   -> `AddEditBookScreen(onSaved: ...)`  creates a new listing
///   * Edit       -> `AddEditBookScreen(book: book)`    edits an existing listing
class AddEditBookScreen extends StatefulWidget {
  const AddEditBookScreen({super.key, this.book, this.onSaved});

  /// The listing being edited, or null when creating a new one.
  final Book? book;

  /// Called after a NEW listing was saved (the Sell tab uses it to go Home).
  final VoidCallback? onSaved;

  @override
  State<AddEditBookScreen> createState() => _AddEditBookScreenState();
}

class _AddEditBookScreenState extends State<AddEditBookScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bookService = BookService();
  final _imagePicker = ImagePicker();

  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late final TextEditingController _priceController;
  late final TextEditingController _locationController;
  late final TextEditingController _descriptionController;

  late String _category;
  late String _condition;
  late String _type;

  /// A photo the user just picked (not uploaded yet).
  File? _pickedImage;
  bool _isSaving = false;

  bool get _isEditing => widget.book != null;

  @override
  void initState() {
    super.initState();
    final book = widget.book; // null when creating

    _titleController = TextEditingController(text: book?.title ?? '');
    _authorController = TextEditingController(text: book?.author ?? '');
    _locationController = TextEditingController(text: book?.location ?? '');
    _descriptionController = TextEditingController(text: book?.description ?? '');
    _priceController = TextEditingController(
      text: (book != null && !book.isExchange) ? _plainPrice(book.price) : '',
    );

    _category = book?.category ?? AppConstants.categories.first;
    _condition = book?.condition ?? 'Good';
    _type = book?.type ?? AppConstants.typeSell;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _plainPrice(double price) =>
      price.toStringAsFixed(price == price.roundToDouble() ? 0 : 2);

  // ------------------------------------------------------------------ photo

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1280, // Resize big camera photos before uploading.
        imageQuality: 80,
      );
      if (picked == null) return; // User cancelled.
      setState(() => _pickedImage = File(picked.path));
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, 'Could not open the camera or gallery.', isError: true);
      }
    }
  }

  void _showImageOptions() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickImage(ImageSource.gallery);
              },
            ),
            if (_pickedImage != null)
              ListTile(
                leading: const Icon(Icons.undo),
                title: const Text('Discard new photo'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  setState(() => _pickedImage = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------- save

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    try {
      final draft = BookDraft(
        title: _titleController.text.trim(),
        author: _authorController.text.trim(),
        category: _category,
        condition: _condition,
        type: _type,
        // Exchange listings have no price.
        price: _type == AppConstants.typeSell
            ? double.parse(_priceController.text.trim())
            : 0,
        location: _locationController.text.trim(),
        description: _descriptionController.text.trim(),
      );

      if (_isEditing) {
        await _bookService.updateBook(
          widget.book!,
          draft,
          newImageFile: _pickedImage,
        );
      } else {
        await _bookService.addBook(draft, imageFile: _pickedImage);
      }

      if (!mounted) return;
      showAppSnackBar(
        context,
        _isEditing ? 'Listing updated' : 'Your book is now listed!',
      );

      if (_isEditing) {
        Navigator.of(context).pop(); // Back to the Profile screen.
      } else {
        widget.onSaved?.call(); // Sell tab: reset the form and go Home.
      }
    } catch (error) {
      if (mounted) showAppSnackBar(context, errorMessage(error), isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // --------------------------------------------------------------------- UI

  Widget _buildPhotoPicker() {
    final scheme = Theme.of(context).colorScheme;
    final existingUrl = widget.book?.imageUrl ?? '';
    final hasPhoto = _pickedImage != null || existingUrl.isNotEmpty;

    return AspectRatio(
      aspectRatio: 16 / 10,
      child: Material(
        color: scheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          onTap: _isSaving ? null : _showImageOptions,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_pickedImage != null)
                Image.file(_pickedImage!, fit: BoxFit.cover)
              else if (existingUrl.isNotEmpty)
                BookImage(imageUrl: existingUrl)
              else
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_photo_alternate_outlined,
                        size: 44, color: scheme.primary),
                    const SizedBox(height: 8),
                    const Text('Add a cover photo'),
                    Text(
                      'Optional, but listings with photos sell faster',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              if (hasPhoto)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: scheme.surface,
                    child: Icon(Icons.edit_outlined,
                        size: 18, color: scheme.onSurface),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enabled = !_isSaving;

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: Text(_isEditing ? 'Edit listing' : 'Sell a book'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _buildPhotoPicker(),
                const SizedBox(height: 20),
                AppTextField(
                  controller: _titleController,
                  label: 'Title',
                  icon: Icons.menu_book_outlined,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  enabled: enabled,
                  validator: (v) => Validators.required(v, 'Title'),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _authorController,
                  label: 'Author',
                  icon: Icons.person_outline,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  enabled: enabled,
                  validator: (v) => Validators.required(v, 'Author'),
                ),
                const SizedBox(height: 16),
                AppPickerField(
                  label: 'Category',
                  icon: Icons.category_outlined,
                  value: _category,
                  options: AppConstants.categories,
                  enabled: enabled,
                  onChanged: (value) => setState(() => _category = value),
                ),
                const SizedBox(height: 16),
                AppPickerField(
                  label: 'Condition',
                  icon: Icons.auto_awesome_outlined,
                  value: _condition,
                  options: AppConstants.conditions,
                  enabled: enabled,
                  onChanged: (value) => setState(() => _condition = value),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: AppConstants.typeSell,
                        icon: Icon(Icons.sell_outlined),
                        label: Text('Sell'),
                      ),
                      ButtonSegment(
                        value: AppConstants.typeExchange,
                        icon: Icon(Icons.swap_horiz),
                        label: Text('Exchange'),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: enabled
                        ? (selection) => setState(() => _type = selection.first)
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                // The price only makes sense when selling.
                if (_type == AppConstants.typeSell) ...[
                  AppTextField(
                    controller: _priceController,
                    label: 'Price (${AppConstants.currency})',
                    icon: Icons.payments_outlined,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    inputFormatters: [
                      // Digits with at most 2 decimals.
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                    ],
                    enabled: enabled,
                    validator: Validators.price,
                  ),
                  const SizedBox(height: 16),
                ],
                AppTextField(
                  controller: _locationController,
                  label: 'Location',
                  hint: 'Campus, hostel or city',
                  icon: Icons.location_on_outlined,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  enabled: enabled,
                  validator: (v) => Validators.required(v, 'Location'),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _descriptionController,
                  label: 'Description',
                  hint: 'Edition, highlights, what is included…',
                  icon: Icons.notes_outlined,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  maxLines: 5,
                  minLines: 3,
                  maxLength: 500,
                  enabled: enabled,
                  validator: (v) => Validators.minLength(v, 10, 'Description'),
                ),
                const SizedBox(height: 16),
                LoadingButton(
                  label: _isEditing ? 'Save changes' : 'Publish listing',
                  icon: _isEditing ? Icons.check : Icons.upload_outlined,
                  isLoading: _isSaving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

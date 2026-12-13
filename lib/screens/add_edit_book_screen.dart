import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../core/app_exception.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../core/validators.dart';
import '../features/marketplace/isbn_lookup.dart';
import '../models/book.dart';
import '../services/book_service.dart';
import '../widgets/app_picker_field.dart';
import '../widgets/app_text_field.dart';
import '../widgets/book_image.dart';
import '../widgets/ui_helpers.dart';

/// Creates or edits a real Firebase marketplace listing.
class AddEditBookScreen extends StatefulWidget {
  const AddEditBookScreen({super.key, this.book, this.onSaved});

  final Book? book;
  final VoidCallback? onSaved;

  @override
  State<AddEditBookScreen> createState() => _AddEditBookScreenState();
}

class _AddEditBookScreenState extends State<AddEditBookScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bookService = BookService();
  final _imagePicker = ImagePicker();
  late final TextEditingController _title;
  late final TextEditingController _isbn;
  late final TextEditingController _author;
  late final TextEditingController _price;
  late final TextEditingController _originalPrice;
  late final TextEditingController _location;
  late final TextEditingController _description;
  late final TextEditingController _handover;
  late String _category;
  late String _condition;
  late String _type;
  File? _pick;
  bool _removeSavedPhoto = false;
  bool _isSaving = false;
  bool _lookingUp = false;
  double? _uploadProgress;

  bool get _isEditing => widget.book != null;
  bool get _isSale => _type == AppConstants.typeSell;
  String get _previousPhoto => widget.book?.imageUrl ?? '';
  String get _photoUrl => _removeSavedPhoto ? '' : _previousPhoto;
  bool get _hasPhoto => _pick != null || _photoUrl.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final b = widget.book;
    _title = TextEditingController(text: b?.title);
    _isbn = TextEditingController(text: b?.isbn);
    _author = TextEditingController(text: b?.author);
    _price = TextEditingController(
      text: b?.type == AppConstants.typeSell ? _plainPrice(b?.price) : '',
    );
    _originalPrice = TextEditingController(text: _plainPrice(b?.originalPrice));
    _location = TextEditingController(text: b?.location);
    _description = TextEditingController(text: b?.description);
    _handover = TextEditingController(text: b?.deliveryPreference);
    _category = b?.category ?? AppConstants.categories.first;
    _condition = b?.condition ?? 'Good';
    _type = b?.type ?? AppConstants.typeSell;
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _isbn,
      _author,
      _price,
      _originalPrice,
      _location,
      _description,
      _handover
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _plainPrice(double? price) => price == null || !price.isFinite
      ? ''
      : price.toStringAsFixed(price == price.roundToDouble() ? 0 : 2);

  Future<void> _findBook() async {
    if (_lookingUp || _isSaving) return;
    final isbn = _isbn.text.trim();
    if (isbn.isEmpty || Validators.isbn(isbn) != null) {
      showAppSnackBar(context, 'Enter a valid ISBN first.', isError: true);
      return;
    }
    setState(() => _lookingUp = true);
    final client = http.Client();
    try {
      final result = await lookupIsbn(isbn, client);
      if (!mounted || isbn != _isbn.text.trim()) return;
      if (result == null) {
        showAppSnackBar(context, 'No match found. Add the details manually.');
        return;
      }
      if (_title.text.trim().isEmpty) _title.text = result.title;
      if (_author.text.trim().isEmpty) _author.text = result.author;
      showAppSnackBar(
          context, 'Review the title and author before publishing.');
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context,
            'ISBN lookup is unavailable. You can still list the book.');
      }
    } finally {
      client.close();
      if (mounted) setState(() => _lookingUp = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (image == null || !mounted) return;
      if (await image.length() >= 5 * 1024 * 1024) {
        if (mounted) {
          showAppSnackBar(context, 'Pick a cover photo smaller than 5 MB.',
              isError: true);
        }
        return;
      }
      if (mounted) setState(() => _pick = File(image.path));
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not open photos. Check camera or photo permissions, then try again.',
          isError: true,
        );
      }
    }
  }

  Future<void> _showImageOptions() async {
    FocusScope.of(context).unfocus();
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title:
                  Text(_hasPhoto ? 'Manage cover photo' : 'Add a cover photo'),
              subtitle: const Text('Use a clear photo of the front cover.'),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheetContext, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheetContext, 'gallery'),
            ),
            if (_hasPhoto || _removeSavedPhoto)
              ListTile(
                leading: Icon(_removeSavedPhoto && _pick == null
                    ? Icons.undo
                    : Icons.delete_outline),
                title: Text(_pick != null
                    ? 'Discard selected photo'
                    : _removeSavedPhoto
                        ? 'Restore saved photo'
                        : 'Remove saved photo'),
                onTap: () => Navigator.pop(sheetContext, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'camera':
        await _pickImage(ImageSource.camera);
      case 'gallery':
        await _pickImage(ImageSource.gallery);
      case 'remove':
        setState(() {
          if (_pick != null) {
            _pick = null;
          } else {
            _removeSavedPhoto = !_removeSavedPhoto;
          }
        });
    }
  }

  BookDraft _draft() => BookDraft(
        title: _title.text.trim(),
        author: _author.text.trim(),
        isbn: Validators.normalizeIsbn(_isbn.text),
        category: _category,
        condition: _condition,
        type: _type,
        price: _isSale ? double.tryParse(_price.text.trim()) ?? 0 : 0,
        originalPrice:
            _isSale ? double.tryParse(_originalPrice.text.trim()) : null,
        deliveryPreference:
            _handover.text.trim().isEmpty ? null : _handover.text.trim(),
        location: _location.text.trim(),
        description: _description.text.trim(),
      );

  void _progress(double value) {
    if (mounted) setState(() => _uploadProgress = value);
  }

  Future<void> _save() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    final fields = _formKey.currentState!.validateGranularly();
    if (fields.isNotEmpty) {
      final first = fields.first.context;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!first.mounted) return;
        Scrollable.ensureVisible(first, alignment: .14);
      });
      return;
    }
    setState(() {
      _isSaving = true;
      _uploadProgress = _pick == null ? null : 0;
    });

    try {
      final draft = _draft();
      if (_isEditing) {
        await _bookService.updateBook(
          widget.book!,
          draft,
          newImageFile: _pick,
          removeImage: _removeSavedPhoto,
          onPhotoProgress: _progress,
        );
      } else {
        await _bookService.addBook(draft,
            imageFile: _pick, onPhotoProgress: _progress);
      }
      if (!mounted) return;
      showAppSnackBar(
          context,
          _isEditing
              ? 'Listing updated.'
              : 'Published! Your book is now in the marketplace.');
      if (_isEditing) {
        Navigator.pop(context);
      } else {
        widget.onSaved?.call();
      }
    } catch (error) {
      if (mounted) showAppSnackBar(context, errorMessage(error), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _uploadProgress = null;
        });
      }
    }
  }

  Widget _coverImage() {
    if (_pick != null) {
      return Image.file(
        _pick!,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
      );
    }
    return BookImage(imageUrl: _photoUrl);
  }

  void _preview() {
    FocusScope.of(context).unfocus();
    final draft = _draft();
    final salePrice =
        draft.price > 0 ? formatPrice(draft.price) : 'Price not set';
    final details = switch (_type) {
      AppConstants.typeExchange => 'Swap',
      AppConstants.typeDonate => 'Free donation',
      _ => salePrice,
    };

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final t = Theme.of(context);
        final c = t.colorScheme;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              Text('Listing preview',
                  style: t.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Only you can see this preview.',
                  style: TextStyle(color: c.onSurfaceVariant)),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                    height: 168, width: double.infinity, child: _coverImage()),
              ),
              const SizedBox(height: 14),
              Text(draft.title.isEmpty ? 'Untitled book' : draft.title,
                  style: t.textTheme.titleLarge),
              if (draft.author.isNotEmpty) Text(draft.author),
              const SizedBox(height: 6),
              Text(details,
                  style: t.textTheme.titleMedium?.copyWith(color: c.primary)),
              const SizedBox(height: 6),
              Text('${draft.condition} · ${draft.category}'),
            ],
          ),
        );
      },
    );
  }

  Widget _photoPicker(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Material(
      color: c.primaryContainer.withValues(alpha: .55),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: c.primary.withValues(alpha: .19)),
      ),
      child: InkWell(
        onTap: _isSaving ? null : _showImageOptions,
        child: SizedBox(
          width: double.infinity,
          height: 154,
          child: _hasPhoto
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    _coverImage(),
                    const Positioned(
                      right: 8,
                      bottom: 8,
                      child: Chip(
                        avatar: Icon(Icons.edit_outlined, size: 17),
                        label: Text('Replace or remove'),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: c.primary.withValues(alpha: .12),
                      foregroundColor: c.primary,
                      child: const Icon(Icons.add_a_photo_outlined),
                    ),
                    const SizedBox(height: 9),
                    Text('Add a cover photo',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(
                      _removeSavedPhoto
                          ? 'Removal applies when saved'
                          : 'Camera or gallery',
                      style: TextStyle(color: c.onSurfaceVariant),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _priceInput({
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validate,
    required bool enabled,
  }) =>
      TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        inputFormatters: [
          TextInputFormatter.withFunction((previous, current) =>
              RegExp(r'^\d{0,9}(\.\d{0,2})?$').hasMatch(current.text)
                  ? current
                  : previous),
        ],
        decoration: appInputDecoration(context, label: label, hint: '0')
            .copyWith(prefixText: '${AppConstants.currency} '),
        validator: validate,
        autovalidateMode: AutovalidateMode.onUserInteraction,
      );

  @override
  Widget build(BuildContext context) {
    final enabled = !_isSaving;
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final conditions = {
      ...AppConstants.conditions,
      _condition, // Keep legacy Firestore values editable without silently converting them.
    };
    final categories = {...AppConstants.categories, _category}.toList();
    final types = {
      AppConstants.typeSell,
      AppConstants.typeExchange,
      AppConstants.typeDonate,
      _type,
    };
    final savingLabel = _uploadProgress != null && _uploadProgress! < 1
        ? 'Uploading cover · ${(_uploadProgress! * 100).round()}%'
        : _isEditing
            ? 'Saving changes…'
            : 'Publishing listing…';
    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: Text(_isEditing ? 'Edit listing' : 'Sell a book'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 26),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ListingHero(editing: _isEditing),
                  const SizedBox(height: 16),
                  _ListingSection(
                    number: '01',
                    title: 'Cover photo',
                    subtitle: 'Show readers the copy they’ll actually get.',
                    icon: Icons.photo_outlined,
                    children: [_photoPicker(context)],
                  ),
                  const SizedBox(height: 14),
                  _ListingSection(
                    number: '02',
                    title: 'Book details',
                    subtitle: 'Help the right reader find your book.',
                    icon: Icons.menu_book_outlined,
                    children: [
                      AppTextField(
                        controller: _title,
                        label: 'Book title',
                        icon: Icons.menu_book_outlined,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        enabled: enabled,
                        validator: (value) =>
                            Validators.required(value, 'Title'),
                      ),
                      const SizedBox(height: 11),
                      AppTextField(
                        controller: _author,
                        label: 'Author',
                        icon: Icons.person_outline,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        enabled: enabled,
                        validator: (value) =>
                            Validators.required(value, 'Author'),
                      ),
                      const SizedBox(height: 11),
                      AppPickerField(
                        label: 'Category',
                        icon: Icons.category_outlined,
                        value: _category,
                        options: categories,
                        enabled: enabled,
                        onChanged: (value) => setState(() => _category = value),
                      ),
                      const SizedBox(height: 11),
                      AppTextField(
                        controller: _isbn,
                        label: 'ISBN (optional)',
                        icon: Icons.qr_code_2,
                        textInputAction: TextInputAction.next,
                        enabled: enabled,
                        validator: Validators.isbn,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _lookingUp || !enabled ? null : _findBook,
                          icon: const Icon(Icons.auto_stories_outlined),
                          label:
                              Text(_lookingUp ? 'Looking up…' : 'Look up ISBN'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Book condition',
                          style: t.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        children: [
                          for (final value in conditions)
                            ChoiceChip(
                              label: Text(value),
                              selected: _condition == value,
                              onSelected: enabled
                                  ? (_) => setState(() => _condition = value)
                                  : null,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: _description,
                        label: 'Description',
                        hint: 'Edition, wear, annotations, what’s included…',
                        icon: Icons.notes_outlined,
                        maxLines: 5,
                        minLines: 3,
                        maxLength: 500,
                        enabled: enabled,
                        textCapitalization: TextCapitalization.sentences,
                        validator: (value) =>
                            Validators.minLength(value, 10, 'Description'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _ListingSection(
                    number: '03',
                    title: 'How to list it',
                    subtitle: 'Sell it in rupees, swap it, or give it away.',
                    icon: Icons.swap_horiz,
                    emphasized: true,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        children: [
                          for (final type in types)
                            ChoiceChip(
                              label: Text(type),
                              selected: _type == type,
                              onSelected: enabled
                                  ? (_) => setState(() => _type = type)
                                  : null,
                            ),
                        ],
                      ),
                      if (_isSale) ...[
                        const SizedBox(height: 12),
                        _priceInput(
                            label: 'Selling price',
                            controller: _price,
                            validate: Validators.price,
                            enabled: enabled),
                        const SizedBox(height: 11),
                        _priceInput(
                          label: 'Original price (optional)',
                          controller: _originalPrice,
                          validate: (v) =>
                              Validators.originalPrice(v, _price.text),
                          enabled: enabled,
                        ),
                        AnimatedBuilder(
                          animation: Listenable.merge([_price, _originalPrice]),
                          builder: (context, _) {
                            final discount = calculateDiscountPercent(
                              double.tryParse(_originalPrice.text.trim()),
                              double.tryParse(_price.text.trim()),
                            );
                            if (discount == null) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Chip(
                                avatar: const Icon(Icons.savings_outlined,
                                    size: 18),
                                label:
                                    Text('$discount% below the original price'),
                              ),
                            );
                          },
                        ),
                      ],
                      if (!_isSale) ...[
                        const SizedBox(height: 8),
                        Text(
                          _type == AppConstants.typeDonate
                              ? 'This listing is free.'
                              : 'No price is shown on swap listings.',
                          style: TextStyle(color: c.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  _ListingSection(
                    number: '04',
                    title: 'Hand-off',
                    subtitle: 'Tell the buyer where and how to collect it.',
                    icon: Icons.local_shipping_outlined,
                    children: [
                      AppTextField(
                        controller: _location,
                        label: 'Location',
                        hint: 'Campus, neighbourhood or city',
                        icon: Icons.location_on_outlined,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 120,
                        enabled: enabled,
                        validator: (value) =>
                            Validators.required(value, 'Location'),
                      ),
                      const SizedBox(height: 8),
                      AppTextField(
                        controller: _handover,
                        label: 'Delivery or exchange preferences',
                        hint:
                            'Campus pickup, local courier, or a preferred swap',
                        icon: Icons.handshake_outlined,
                        maxLength: 160,
                        maxLines: 2,
                        minLines: 1,
                        enabled: enabled,
                        textCapitalization: TextCapitalization.sentences,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: keyboardOpen
          ? null
          : Material(
              color: c.surface,
              elevation: 3,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 650),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isSaving) ...[
                          LinearProgressIndicator(
                              value: _uploadProgress != null &&
                                      _uploadProgress! < 1
                                  ? _uploadProgress
                                  : null),
                          const SizedBox(height: 7),
                          Text(savingLabel, style: t.textTheme.labelMedium),
                          const SizedBox(height: 6),
                        ],
                        Row(
                          children: [
                            OutlinedButton(
                              onPressed: enabled ? _preview : null,
                              style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 52)),
                              child: const Text('Preview'),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                                child: FilledButton.icon(
                              onPressed: enabled ? _save : null,
                              style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 52)),
                              icon: Icon(
                                  _isEditing ? Icons.check : Icons.north_east),
                              label: Text(_isEditing
                                  ? 'Save changes'
                                  : 'Publish listing'),
                            )),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _ListingHero extends StatelessWidget {
  const _ListingHero({required this.editing});
  final bool editing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 17, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        color: const Color(0xff123b32),
        gradient: const LinearGradient(
          colors: [Color(0xff123b32), Color(0xff215648)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('THE BOOKSWAP MARKET',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: const Color(0xfff0d38b),
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w800,
                    )),
                const SizedBox(height: 7),
                Text(editing ? 'Make it yours.' : 'Find its next reader.',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: const Color(0xfff9f1df),
                      fontWeight: FontWeight.w800,
                    )),
                const SizedBox(height: 4),
                Text(
                    editing
                        ? 'Update any details below.'
                        : 'A good book is worth passing on.',
                    style: TextStyle(
                      color: colors.brightness == Brightness.dark
                          ? const Color(0xffc8dfd5)
                          : const Color(0xffd6eee4),
                    )),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              color: Colors.white.withValues(alpha: .12),
            ),
            child: const Icon(Icons.auto_stories_outlined,
                size: 29, color: Color(0xfff0d38b)),
          ),
        ],
      ),
    );
  }
}

class _ListingSection extends StatelessWidget {
  const _ListingSection({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.children,
    this.emphasized = false,
  });

  final String number;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Widget> children;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 16),
      decoration: BoxDecoration(
        color: emphasized
            ? c.tertiaryContainer.withValues(alpha: .37)
            : c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: c.outlineVariant.withValues(alpha: .72)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: c.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: c.onPrimaryContainer, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(color: c.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Text(number,
                  style: theme.textTheme.labelMedium?.copyWith(
                      color: c.primary, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 13),
          ...children,
        ],
      ),
    );
  }
}

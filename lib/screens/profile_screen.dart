import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../core/app_exception.dart';
import '../core/appearance.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../features/profile/my_listings.dart';
import '../features/security/biometric_gate.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/book_service.dart';
import '../services/user_service.dart';
import '../widgets/ui_helpers.dart';
import 'add_edit_book_screen.dart';
import 'book_details_screen.dart';
import 'saved_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.onSell});
  final VoidCallback? onSell;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = AuthService();
  final _books = BookService();
  final _users = UserService();
  final _deleting = <String>{};
  bool _busy = false;
  User? _user;
  Stream<AppUser?>? _profile;
  Stream<int>? _saved;
  MyListingsController? _listings;
  Future<Uint8List?>? _photo;
  static const _photoLimit = 5 * 1024 * 1024;

  @override
  void initState() {
    super.initState();
    _user = FirebaseAuth.instance.currentUser;
    final user = _user;
    if (user == null) return;
    _bind(user);
  }

  void _bind(User user) {
    _profile = _users.watchUser(user.uid);
    _saved = FirebaseFirestore.instance
        .collection(FirestorePaths.favorites)
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) => snapshot.size);
    _listings = MyListingsController(() {
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
        throw const AppException('Sign back in to manage your listings.');
      }
      return _books.watchBooksBySeller(user.uid, waitForServerWhenEmpty: true);
    });
    _photo = _loadPhoto(user.uid);
  }

  @override
  void dispose() {
    _listings?.dispose();
    super.dispose();
  }

  Reference _photoRef(String uid) =>
      FirebaseStorage.instance.ref('profile_images/$uid/avatar');

  Future<Uint8List?> _loadPhoto(String uid) async {
    try {
      return await _photoRef(uid)
          .getData(_photoLimit)
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      return null;
    }
  }

  void _message(String message, {bool error = false}) {
    if (mounted) showAppSnackBar(context, message, isError: error);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      _message(errorMessage(error), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _updatePhoto({required bool remove}) async {
    final user = _user;
    if (user == null) return;
    await _run(() async {
      final ref = _photoRef(user.uid);
      if (remove) {
        await ref.delete().timeout(const Duration(seconds: 15));
        if (mounted) setState(() => _photo = Future.value(null));
        _message('Profile photo removed.');
        return;
      }
      final file = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 1200, imageQuality: 86);
      if (file == null) return;
      if (await file.length() > _photoLimit) {
        throw const AppException('Choose a photo under 5 MB.');
      }
      final bytes = await file.readAsBytes();
      final type = _photoContentType(bytes);
      if (type == null || bytes.length > _photoLimit) {
        throw const AppException(
            'Choose a JPEG, PNG or WebP photo under 5 MB.');
      }
      final upload = ref.putData(bytes, SettableMetadata(contentType: type));
      try {
        await upload.timeout(const Duration(seconds: 35));
      } catch (_) {
        await upload.cancel();
        rethrow;
      }
      if (mounted) setState(() => _photo = Future.value(bytes));
      _message('Profile photo updated.');
    });
  }

  Future<void> _editName(String name) async {
    final user = _user;
    if (user == null) return;
    final edited = await showDialog<String>(
        context: context, builder: (_) => _EditName(initial: name));
    if (!mounted || edited == null || edited == name) return;
    await _run(() async {
      final ref = FirebaseFirestore.instance
          .collection(FirestorePaths.users)
          .doc(user.uid);
      await ref.set({'uid': user.uid, 'name': edited},
          SetOptions(merge: true)).timeout(const Duration(seconds: 15));
      try {
        await user
            .updateDisplayName(edited)
            .timeout(const Duration(seconds: 10));
      } catch (_) {
        // The public marketplace profile is already updated. Auth is a fallback.
      }
      _message('Profile updated.');
    });
  }

  Future<void> _verification(bool refresh) async {
    final user = _user;
    if (user == null) return;
    await _run(() async {
      if (refresh) {
        await user.reload().timeout(const Duration(seconds: 15));
        _user = FirebaseAuth.instance.currentUser;
        await _user?.getIdToken(true);
        _message(_user?.emailVerified == true
            ? 'Email verified.'
            : 'Open the verification link first.');
      } else {
        await user.sendEmailVerification().timeout(const Duration(seconds: 15));
        _message('Verification email sent.');
      }
    });
  }

  Future<void> _passwordReset() async {
    final email = _user?.email;
    if (email == null) return;
    final confirmed = await confirmDialog(context,
        title: 'Change password?',
        message: 'Send a password reset link to $email?',
        confirmLabel: 'Send reset link');
    if (!mounted || !confirmed) return;
    await _run(() async {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(email: email)
          .timeout(const Duration(seconds: 15));
      _message('Password reset link sent.');
    });
  }

  Future<void> _logout() async {
    final confirmed = await confirmDialog(context,
        title: 'Sign out?',
        message: 'You can sign in again with the same account.',
        confirmLabel: 'Sign out');
    if (mounted && confirmed) await _run(_auth.signOut);
  }

  void _open(Widget page) => Navigator.push<void>(
      context, MaterialPageRoute<void>(builder: (_) => page));

  void _showListings() {
    final controller = _listings;
    if (controller == null) return;
    Navigator.push<void>(context, MaterialPageRoute<void>(builder: (route) {
      return StatefulBuilder(
          builder: (context, refresh) => Scaffold(
                appBar: AppBar(title: const Text('My listings'), actions: [
                  IconButton(
                      onPressed: controller.retry,
                      icon: const Icon(Icons.refresh_rounded),
                      tooltip: 'Refresh listings')
                ]),
                body: Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: MyListingsView(
                          controller: controller,
                          onSell: () {
                            if (widget.onSell != null) {
                              Navigator.pop(route);
                              widget.onSell!();
                            } else {
                              Navigator.push<void>(
                                  route,
                                  MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const AddEditBookScreen()));
                            }
                          },
                          onOpen: (book) => Navigator.push<void>(
                              route,
                              MaterialPageRoute<void>(
                                  builder: (_) =>
                                      BookDetailsScreen(book: book))),
                          onEdit: (book) => Navigator.push<void>(
                              route,
                              MaterialPageRoute<void>(
                                  builder: (_) =>
                                      AddEditBookScreen(book: book))),
                          onDelete: (book) async {
                            if (_deleting.contains(book.bookId)) return;
                            final ok = await confirmDialog(route,
                                title: 'Delete listing?',
                                message:
                                    '“${book.title}” will be removed for everyone. This cannot be undone.',
                                confirmLabel: 'Delete');
                            if (!ok || !route.mounted) return;
                            refresh(() => _deleting.add(book.bookId));
                            try {
                              await _books
                                  .deleteBook(book)
                                  .timeout(const Duration(seconds: 20));
                              if (route.mounted) {
                                showAppSnackBar(route, 'Listing deleted.');
                              }
                            } catch (error) {
                              if (route.mounted) {
                                showAppSnackBar(route, errorMessage(error),
                                    isError: true);
                              }
                            } finally {
                              _deleting.remove(book.bookId);
                              if (route.mounted) refresh(() {});
                            }
                          },
                          deleting: _deleting,
                        ))),
              ));
    }));
  }

  void _info(String title, String body) {
    _open(_InfoScreen(title: title, body: body));
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final listings = _listings;
    if (user == null || listings == null) {
      return const Scaffold(
          body: Center(child: Text('Sign in to view your profile.')));
    }
    final appearance = BookAppearance.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), scrolledUnderElevation: 0),
      body: StreamBuilder<AppUser?>(
        stream: _profile,
        builder: (context, profileSnapshot) {
          final profile = profileSnapshot.data;
          final displayName = profile?.name.trim() ?? '';
          final name = displayName.isNotEmpty
              ? displayName
              : (user.displayName ?? 'BookSwap member');
          final email = user.email ?? profile?.email ?? '';
          final since = user.metadata.creationTime ?? profile?.createdAt;
          final c = Theme.of(context).colorScheme;
          final theme = Theme.of(context);
          return Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(19, 12, 19, 38),
                    children: [
                      Card(
                        margin: EdgeInsets.zero,
                        elevation: 0,
                        color: c.surfaceContainer,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                            side: BorderSide(color: c.outlineVariant)),
                        child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    FutureBuilder<Uint8List?>(
                                      future: _photo,
                                      builder: (context, snapshot) =>
                                          PopupMenuButton<String>(
                                        enabled: !_busy,
                                        tooltip: 'Edit profile photo',
                                        onSelected: (action) => _updatePhoto(
                                            remove: action == 'remove'),
                                        itemBuilder: (_) => [
                                          const PopupMenuItem(
                                              value: 'choose',
                                              child: Text('Choose photo')),
                                          if (snapshot.data != null)
                                            const PopupMenuItem(
                                                value: 'remove',
                                                child: Text('Remove photo')),
                                        ],
                                        child: Stack(
                                            alignment: Alignment.bottomRight,
                                            children: [
                                              CircleAvatar(
                                                radius: 34,
                                                backgroundColor:
                                                    c.primaryContainer,
                                                foregroundColor:
                                                    c.onPrimaryContainer,
                                                foregroundImage:
                                                    snapshot.data == null
                                                        ? null
                                                        : MemoryImage(
                                                            snapshot.data!),
                                                child: Text(
                                                    name.trim().isEmpty
                                                        ? 'B'
                                                        : name.characters.first
                                                            .toUpperCase(),
                                                    style: theme
                                                        .textTheme.titleLarge
                                                        ?.copyWith(
                                                            color: c
                                                                .onPrimaryContainer,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w800)),
                                              ),
                                              CircleAvatar(
                                                  radius: 12,
                                                  backgroundColor: c.primary,
                                                  foregroundColor: c.onPrimary,
                                                  child: const Icon(
                                                      Icons.edit_rounded,
                                                      size: 12)),
                                            ]),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Text('BOOKSWAP MEMBER',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                      color: c.primary,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      letterSpacing: 1.15)),
                                          const SizedBox(height: 4),
                                          Text(name,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.titleLarge
                                                  ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w800)),
                                          if (email.isNotEmpty)
                                            Text(email,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                        color: c
                                                            .onSurfaceVariant)),
                                          if (since != null)
                                            Text(
                                                'Member since ${formatDate(since)}',
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                        color: c
                                                            .onSurfaceVariant)),
                                        ])),
                                  ]),
                                  const SizedBox(height: 15),
                                  OutlinedButton.icon(
                                      onPressed:
                                          _busy ? null : () => _editName(name),
                                      icon: const Icon(Icons.edit_outlined,
                                          size: 17),
                                      label: const Text('Edit profile')),
                                ])),
                      ),
                      const SizedBox(height: 13),
                      Row(children: [
                        Expanded(
                            child: ListenableBuilder(
                                listenable: listings,
                                builder: (_, __) => _Stat(
                                    label: 'Books listed',
                                    value: listings.books?.length,
                                    icon: Icons.library_books_outlined,
                                    onTap: _showListings))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: StreamBuilder<int>(
                                stream: _saved,
                                builder: (_, snapshot) => _Stat(
                                    label: 'Books saved',
                                    value: snapshot.data,
                                    icon: Icons.bookmark_outline_rounded,
                                    onTap: () => _open(const SavedScreen())))),
                      ]),
                      const SizedBox(height: 20),
                      _Section(title: 'My activity', children: [
                        _option(
                            Icons.library_books_outlined,
                            'My listings',
                            'View, edit or remove your listings',
                            _showListings),
                        _option(
                            Icons.bookmark_outline_rounded,
                            'Saved books',
                            'Open your wishlist',
                            () => _open(const SavedScreen())),
                        _option(
                            Icons.receipt_long_outlined,
                            'Transactions',
                            'Sales, swaps and donations',
                            () => _info('Transactions',
                                'BookSwap connects members so they can arrange a handoff. Payments, completed handoffs, and transaction totals are not recorded in the app. Open Messages to review your conversations and swap offers.')),
                      ]),
                      _Section(title: 'Account & preferences', children: [
                        _option(
                            Icons.manage_accounts_outlined,
                            'Personal information',
                            'Update your visible marketplace name',
                            _busy ? null : () => _editName(name)),
                        if (!user.emailVerified) ...[
                          _option(
                              Icons.mark_email_unread_outlined,
                              'Verify email',
                              'Send a link to your registered address',
                              _busy ? null : () => _verification(false)),
                          _option(
                              Icons.refresh_outlined,
                              'Check verification',
                              'Use this after opening your verification link',
                              _busy ? null : () => _verification(true)),
                        ],
                        if (email.isNotEmpty)
                          _option(
                              Icons.lock_reset_outlined,
                              'Change password',
                              'Receive a secure reset link by email',
                              _busy ? null : _passwordReset),
                        if (BiometricGate.maybeOf(context) case final access?)
                          if (access.available || access.enabled)
                            BiometricSetting(access),
                        ListenableBuilder(
                          listenable: appearance,
                          builder: (context, _) => ListTile(
                            leading: const Icon(Icons.contrast_rounded),
                            title: const Text('Appearance'),
                            subtitle: const Text(
                                'Follow your device or pick a theme'),
                            trailing: DropdownButton<ThemeMode>(
                              value: appearance.mode,
                              items: const [
                                DropdownMenuItem(
                                    value: ThemeMode.system,
                                    child: Text('System')),
                                DropdownMenuItem(
                                    value: ThemeMode.light,
                                    child: Text('Light')),
                                DropdownMenuItem(
                                    value: ThemeMode.dark, child: Text('Dark')),
                              ],
                              onChanged: (mode) {
                                if (mode != null) {
                                  _run(() => appearance.setMode(mode));
                                }
                              },
                            ),
                          ),
                        ),
                        _option(
                            Icons.privacy_tip_outlined,
                            'Privacy & security',
                            'What other members can see',
                            () => _info('Privacy & security',
                                'Keep private details out of descriptions and messages. Listings and marketplace profiles can be seen by signed-in members. Saved books and your uploaded profile photo are visible only to your account. Conversations are available to their participants. The account deletion service is not configured in this build.')),
                      ]),
                      _Section(title: 'Help & information', children: [
                        _option(
                            Icons.help_outline_rounded,
                            'Help center & FAQs',
                            'Listing, swaps, donations and safety',
                            () => _info('Help center',
                                'How do I list a book?\nOpen Sell, choose sale, swap or donate, and add the book details.\n\nHow do I arrange a handoff?\nOpen a real listing and use Message owner. Agree on a public meeting place.\n\nWhy do some books say Starter catalog?\nThese examples help you discover the marketplace. They can be saved, but do not have a seller or inventory.')),
                        _option(Icons.flag_outlined, 'Report a problem',
                            'Copy troubleshooting details', () async {
                          await Clipboard.setData(const ClipboardData(
                              text:
                                  'BookSwap • Problem report\nScreen:\nWhat happened:\nExpected behavior:\nApp version: 1.0.0'));
                          _message(
                              'Report template copied. Add details before sharing.');
                        }),
                        _option(Icons.share_outlined, 'Share BookSwap',
                            'Copy the project link', () async {
                          await Clipboard.setData(const ClipboardData(
                              text: 'https://github.com/sourajit-01/BookSwap'));
                          _message('BookSwap link copied.');
                        }),
                        _option(
                            Icons.info_outline_rounded,
                            'About BookSwap',
                            'Version 1.0.0',
                            () => _info('About BookSwap',
                                'BookSwap is a community marketplace for giving books a second life.\n\nVersion 1.0.0\n\nBookSwap does not process payments, guarantee condition, or arrange transportation. Agree on the details directly with the other member.')),
                      ]),
                      OutlinedButton.icon(
                          onPressed: _busy ? null : _logout,
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Sign out')),
                    ],
                  )));
        },
      ),
    );
  }
}

String? _photoContentType(Uint8List data) {
  if (data.length >= 3 && data[0] == 255 && data[1] == 216 && data[2] == 255) {
    return 'image/jpeg';
  }
  if (data.length >= 8 &&
      [137, 80, 78, 71, 13, 10, 26, 10]
          .asMap()
          .entries
          .every((entry) => data[entry.key] == entry.value)) {
    return 'image/png';
  }
  if (data.length >= 12 &&
      String.fromCharCodes(data.take(4)) == 'RIFF' &&
      String.fromCharCodes(data.skip(8).take(4)) == 'WEBP') {
    return 'image/webp';
  }
  return null;
}

Widget _option(IconData icon, String title, String detail, VoidCallback? tap) =>
    ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(detail),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: tap,
    );

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 52, endIndent: 14),
                children[i],
              ],
            ]),
          ),
        ]),
      );
}

class _Stat extends StatelessWidget {
  const _Stat(
      {required this.label,
      required this.value,
      required this.icon,
      required this.onTap});
  final String label;
  final int? value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: theme.colorScheme.primary, size: 21),
              const SizedBox(height: 6),
              Text(value?.toString() ?? '–',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800)),
              Text(label, style: theme.textTheme.bodySmall),
            ]),
          )),
    );
  }
}

class _InfoScreen extends StatelessWidget {
  const _InfoScreen({required this.title, required this.body});
  final String title, body;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(padding: const EdgeInsets.all(22), children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            SelectableText(body, style: Theme.of(context).textTheme.bodyLarge),
          ]),
        )),
      );
}

class _EditName extends StatefulWidget {
  const _EditName({required this.initial});
  final String initial;
  @override
  State<_EditName> createState() => _EditNameState();
}

class _EditNameState extends State<_EditName> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (_key.currentState!.validate()) {
      Navigator.pop(context, _name.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Edit profile name'),
        content: Form(
            key: _key,
            child: TextFormField(
              controller: _name,
              maxLength: 60,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (value) => (value?.trim().length ?? 0) < 2
                  ? 'Enter at least 2 characters.'
                  : null,
              onFieldSubmitted: (_) => _save(),
            )),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(onPressed: _save, child: const Text('Save name')),
        ],
      );
}

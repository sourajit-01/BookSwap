import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bookswap/features/marketplace/chat_seen_state.dart';
import 'package:bookswap/features/marketplace/chat_widgets.dart';

void main() {
  test('search matches all words across book and participant fields', () {
    const fields = ['The Algorithm Notebook', 'Sana Desai', 'Swap'];
    expect(chatMatches('algorithm sana', fields), isTrue);
    expect(chatMatches('  DESAI  Notebook  ', fields), isTrue);
    expect(chatMatches('algorithm donate', fields), isFalse);
  });

  test('confirmed unread state persists locally and stays account-scoped',
      () async {
    final disk = <String, int>{};
    ChatSeenState make() => ChatSeenState(
          read: (key) async => disk[key],
          write: (key, value) async => disk[key] = value,
        );
    final state = make();
    final sent = DateTime.utc(2026, 12, 8, 10, 7);
    bool unread(ChatSeenState reference, String uid, String sender,
            DateTime? stamp) =>
        reference.isUnread(
            uid: uid, conversationId: 'c1', senderUid: sender, sentAt: stamp);
    expect(unread(state, 'buyer', 'seller', sent), isFalse);
    await state.load('buyer', 'c1');
    expect(unread(state, 'buyer', 'seller', sent), isTrue);
    expect(unread(state, 'buyer', 'buyer', sent), isFalse);
    expect(unread(state, 'buyer', 'seller', null), isFalse);
    await state.markSeen('buyer', 'c1', sent);
    expect(unread(state, 'buyer', 'seller', sent), isFalse);

    final afterRestart = make();
    await afterRestart.load('buyer', 'c1');
    expect(unread(afterRestart, 'buyer', 'seller', sent), isFalse);
    expect(
        unread(afterRestart, 'buyer', 'seller',
            sent.add(const Duration(seconds: 1))),
        isTrue);
    await afterRestart.load('seller', 'c1');
    expect(unread(afterRestart, 'seller', 'buyer', sent), isTrue);
    state.dispose();
    afterRestart.dispose();
  });

  testWidgets('narrow dark chat renders pending and saved status honestly',
      (tester) async {
    tester.view.physicalSize = const Size(320, 660);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData.dark(),
      home: Scaffold(
          body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const ChatPeerAvatar(name: 'Sana Desai'),
          ChatMessageBubble(
            mine: true,
            body: List.filled(24, 'Long message').join(' '),
            sentAt: DateTime.utc(2026, 12, 8),
            pending: false,
          ),
          const ChatMessageBubble(
            mine: true,
            body: 'Waiting to sync',
            sentAt: null,
            pending: true,
          ),
          ChatMessageBubble(
            mine: false,
            body: 'Incoming message',
            sentAt: DateTime.utc(2026, 12, 8),
            pending: false,
          ),
        ],
      )),
    ));
    expect(find.text('SD'), findsOneWidget);
    expect(find.text('Syncing'), findsOneWidget);
    expect(find.byTooltip('Saved to Firebase · not a read receipt'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

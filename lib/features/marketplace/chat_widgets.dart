import 'package:material_ui/material_ui.dart';

String chatTimeText(
  BuildContext context,
  DateTime sentAt, {
  bool compact = false,
}) {
  final date = sentAt.toLocal();
  final locals = MaterialLocalizations.of(context);
  if (compact && !DateUtils.isSameDay(date, DateTime.now())) {
    return locals.formatShortDate(date);
  }
  return locals.formatTimeOfDay(
    TimeOfDay.fromDateTime(date),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
}

class ChatPeerAvatar extends StatelessWidget {
  const ChatPeerAvatar({
    super.key,
    required this.name,
    this.size = 42,
  });
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final initials =
        words.take(2).map((w) => w.characters.first.toUpperCase()).join();
    return Semantics(
      label: name.isEmpty ? 'BookSwap member' : name,
      image: true,
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: c.primaryContainer,
        foregroundColor: c.onPrimaryContainer,
        child: initials.isEmpty
            ? Icon(Icons.person_outline_rounded, size: size * .49)
            : Text(initials,
                style: TextStyle(
                    fontWeight: FontWeight.w800, fontSize: size * .34)),
      ),
    );
  }
}

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.mine,
    required this.body,
    required this.sentAt,
    required this.pending,
  });

  final bool mine, pending;
  final String body;
  final DateTime? sentAt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final fg = mine ? c.onPrimaryContainer : c.onSurface;
    final bg = mine ? c.primaryContainer : c.surfaceContainerHigh;
    final width = MediaQuery.sizeOf(context).width;
    final stamp = pending
        ? 'Syncing'
        : sentAt == null
            ? ''
            : chatTimeText(context, sentAt!);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints:
            BoxConstraints(maxWidth: (width * .74).clamp(140.0, 430.0)),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(17),
            topRight: const Radius.circular(17),
            bottomLeft: Radius.circular(mine ? 17 : 5),
            bottomRight: Radius.circular(mine ? 5 : 17),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            SelectableText(body,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: fg, height: 1.35)),
            if (stamp.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Text(stamp,
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: fg.withValues(alpha: .77))),
                if (mine) ...[
                  const SizedBox(width: 4),
                  Tooltip(
                    message: pending
                        ? 'Waiting to sync'
                        : 'Saved to Firebase · not a read receipt',
                    child: Icon(
                        pending ? Icons.schedule_rounded : Icons.check_rounded,
                        size: 13,
                        color: fg.withValues(alpha: .77)),
                  ),
                ],
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

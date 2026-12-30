import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../authentication/domain/auth_repository.dart';
import '../domain/chat.dart';

final conversationsProvider = StreamProvider.autoDispose<List<Conversation>>((
  ref,
) {
  final user = ref.watch(authProvider).currentUser;
  if (user == null) return Stream.value(const []);
  return ref.watch(chatProvider).conversations(user.id);
});

final messagesProvider = StreamProvider.autoDispose
    .family<List<Message>, String>(
      (ref, id) => ref.watch(chatProvider).messages(id),
    );

class ConnectScreen extends ConsumerWidget {
  const ConnectScreen({super.key});

  Future<void> _newChat(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    var email = '';
    final input = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l.newChat),
        content: TextField(
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(labelText: l.email),
          onChanged: (v) => email = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, email),
            child: Text(l.start),
          ),
        ],
      ),
    );
    if (input == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final me = ref.read(authProvider).currentUser!;
      final id = await ref.read(chatProvider).start(me, input);
      if (!context.mounted) return;
      if (id == null) {
        messenger.showSnackBar(SnackBar(content: Text(l.userNotFound)));
      } else {
        context.push('/home/connect/$id');
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.errGeneric)));
    }
  }

  Future<void> _newGroup(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    var name = '';
    var emails = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l.newGroup),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              maxLength: 60,
              decoration: InputDecoration(labelText: l.groupName),
              onChanged: (v) => name = v,
            ),
            TextField(
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: l.memberEmails,
                helperText: l.groupHelp,
                helperMaxLines: 2,
              ),
              onChanged: (v) => emails = v,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.start),
          ),
        ],
      ),
    );
    if (ok != true || name.trim().isEmpty || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final me = ref.read(authProvider).currentUser!;
      final id = await ref
          .read(chatProvider)
          .createGroup(me, name.trim(), emails.split(RegExp('[,،]')));
      if (!context.mounted) return;
      if (id == null) {
        messenger.showSnackBar(SnackBar(content: Text(l.groupHelp)));
      } else {
        context.push('/home/connect/$id');
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.errGeneric)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final me = ref.watch(authProvider).currentUser?.id ?? '';
    return Scaffold(
      appBar: AppBar(
        title: Text(l.connect),
        actions: [
          IconButton(
            tooltip: l.newGroup,
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => _newGroup(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l.newChat,
        onPressed: () => _newChat(context, ref),
        child: const Icon(Icons.add_comment_outlined),
      ),
      body: ref
          .watch(conversationsProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(child: Text(l.errGeneric)),
            data: (chats) => chats.isEmpty
                ? Center(child: Text(l.noChats))
                : ListView(
                    children: [
                      for (final c in chats)
                        ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.person),
                          ),
                          title: Text(c.title(me)),
                          subtitle: Text(
                            c.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => context.push('/home/connect/${c.id}'),
                        ),
                    ],
                  ),
          ),
    );
  }
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<ChatScreen> createState() => _ChatState();
}

class _ChatState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context)!.errGeneric;
    final me = ref.read(authProvider).currentUser!.id;
    // Not awaited: offline sends complete only after sync.
    unawaited(
      ref.read(chatProvider).send(widget.id, me, text).catchError((Object _) {
        messenger.showSnackBar(SnackBar(content: Text(failed)));
      }),
    );
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final me = ref.watch(authProvider).currentUser?.id ?? '';
    var title = l.connect;
    Conversation? current;
    for (final c
        in ref.watch(conversationsProvider).value ?? const <Conversation>[]) {
      if (c.id == widget.id) {
        current = c;
        title = c.title(me);
      }
    }
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ref
                  .watch(messagesProvider(widget.id))
                  .when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, __) => Center(child: Text(l.errGeneric)),
                    data: (messages) => ListView(
                      reverse: true,
                      padding: const EdgeInsets.all(12),
                      children: [
                        for (final m in messages)
                          Align(
                            key: ValueKey(m.id),
                            alignment: m.senderId == me
                                ? AlignmentDirectional.centerEnd
                                : AlignmentDirectional.centerStart,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.all(12),
                              constraints: const BoxConstraints(maxWidth: 300),
                              decoration: BoxDecoration(
                                color: m.senderId == me
                                    ? scheme.primary
                                    : scheme.surface,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                (current?.name.isNotEmpty ?? false) &&
                                        m.senderId != me
                                    ? '${current!.emails[m.senderId] ?? ''}\n${m.text}'
                                    : m.text,
                                style: TextStyle(
                                  color: m.senderId == me
                                      ? scheme.onPrimary
                                      : scheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      decoration: InputDecoration(
                        hintText: l.message,
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l.send,
                    icon: const Icon(Icons.send),
                    onPressed: _send,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

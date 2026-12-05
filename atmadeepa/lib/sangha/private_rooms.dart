import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../ui_components.dart';
import '../widgets/atma_skeletons.dart';
import 'circle_chat_widgets.dart';
import 'circle_practice_view.dart';
import 'sangha_models.dart';
import 'sangha_service.dart';
import 'sangha_widgets.dart';

Future<void> showSanghaJoinCodeSheet(
  BuildContext context,
  AppController app, {
  String? expectedKind,
}) => showGlassBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _SanghaJoinCodeSheet(app: app, expectedKind: expectedKind),
);

class _SanghaJoinCodeSheet extends StatefulWidget {
  const _SanghaJoinCodeSheet({required this.app, this.expectedKind});
  final AppController app;
  final String? expectedKind;

  @override
  State<_SanghaJoinCodeSheet> createState() => _SanghaJoinCodeSheetState();
}

class _SanghaJoinCodeSheetState extends State<_SanghaJoinCodeSheet> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _scanQr() async {
    if (_busy) return;
    final code = await Navigator.of(context).push<String>(
      AtmaPageRoute<String>(builder: (_) => const SanghaQrScannerScreen()),
    );
    if (!mounted || code == null || code.trim().isEmpty) return;
    _controller.text = code;
    await _submit(code);
  }

  Future<void> _submit([String? override]) async {
    if (_busy) return;
    final raw = (override ?? _controller.text).trim();
    if (raw.isEmpty) {
      setState(() => _error = 'Enter an invitation code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!await ensureSanghaMember(context, widget.app) || !mounted) {
        return;
      }
      final uid = widget.app.sangha.uid;
      if (uid == null) return;

      final defaultCircle = SanghaCircle.fromInvitation(raw);
      if (defaultCircle != null) {
        if (widget.expectedKind == 'friend') {
          setState(
            () =>
                _error = 'That code opens a public circle, not a friend chat.',
          );
          return;
        }
        if (widget.app.sangha.member?.joined.contains(defaultCircle.id) !=
            true) {
          await widget.app.sangha.changeList('joined', defaultCircle.id, true);
        }
        if (!mounted) return;
        Navigator.pop(context);
        widget.app.go(Destination.sanghaCircle, id: defaultCircle.id);
        return;
      }

      final room = await widget.app.sangha.repository.joinPrivateRoomByCode(
        uid,
        raw,
        expectedKind: widget.expectedKind,
      );
      if (!mounted) return;
      final nav = Navigator.of(context);
      nav.pop();
      await nav.push(
        AtmaPageRoute<void>(
          builder: (_) =>
              PrivateCircleChatScreen(app: widget.app, roomId: room.id),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = SanghaService.message(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final title = widget.expectedKind == 'friend'
        ? 'Add friend'
        : 'Join with code';
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 8, 22, bottom + 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: AtmaText(
                    title,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AtmaFilledButton.icon(
              key: const ValueKey('sangha-scan-qr-button'),
              onPressed: _busy ? null : _scanQr,
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: const AtmaText('Scan QR code'),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: AtmaText(
                    'Or enter code',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('sangha-invitation-input'),
              controller: _controller,
              enabled: !_busy,
              textCapitalization: TextCapitalization.characters,
              maxLength: 64,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: context.tr('Invitation code'),
                hintText: 'XXXX-XXXX',
                counterText: '',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: AtmaText(
                  _error!,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton(
              key: const ValueKey('sangha-join-code-submit'),
              onPressed: _busy ? null : () => _submit(),
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const AtmaText('Join'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showCreatePrivateCircleSheet(
  BuildContext context,
  AppController app,
) => showGlassBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _CreatePrivateCircleSheet(app: app),
);

class _CreatePrivateCircleSheet extends StatefulWidget {
  const _CreatePrivateCircleSheet({required this.app});
  final AppController app;

  @override
  State<_CreatePrivateCircleSheet> createState() =>
      _CreatePrivateCircleSheetState();
}

class _CreatePrivateCircleSheetState extends State<_CreatePrivateCircleSheet> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_busy) return;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please add a circle name.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!await ensureSanghaMember(context, widget.app) || !mounted) {
        return;
      }
      final uid = widget.app.sangha.uid;
      if (uid == null) return;
      final room = await widget.app.sangha.repository.createPrivateRoom(
        uid,
        name: name,
        description: _description.text.trim(),
        kind: 'circle',
      );
      if (!mounted) return;
      final nav = Navigator.of(context);
      nav.pop();
      await nav.push(
        AtmaPageRoute<void>(
          builder: (_) =>
              PrivateCircleChatScreen(app: widget.app, roomId: room.id),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = SanghaService.message(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 8, 22, bottom + 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: AtmaText(
                    'Create private circle',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('sangha-private-name-input'),
              controller: _name,
              enabled: !_busy,
              autofocus: true,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: context.tr('Circle name')),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('sangha-private-desc-input'),
              controller: _description,
              enabled: !_busy,
              maxLength: 240,
              maxLines: 2,
              minLines: 1,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: context.tr('Circle description (optional)'),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: AtmaText(
                  _error!,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            AtmaFilledButton(
              key: const ValueKey('sangha-create-private-submit'),
              onPressed: _busy ? null : _create,
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AtmaColors.onAction,
                      ),
                    )
                  : const AtmaText('Create'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showFriendPass(
  BuildContext context,
  AppController app,
  SanghaPrivateRoom room,
) {
  final uid = app.sangha.uid!;
  return showSanghaInvitePass(
    context,
    title: context.tr('Your friend pass'),
    subtitle: context.tr('One scan connects both of you'),
    code: room.shareCode,
    shareText: (code) =>
        '${context.tr('Join me in a private AtmaDeepa Sangha chat.')}\n${context.tr('Invitation code')}: $code',
    onRegenerate: room.isAdmin(uid) && room.members.length == 1
        ? () => app.sangha.repository.regeneratePrivateRoomCode(uid, room)
        : null,
  );
}

Future<void> showPrivateCircleInvitePass(
  BuildContext context,
  AppController app,
  SanghaPrivateRoom room,
) {
  final uid = app.sangha.uid!;
  return showSanghaInvitePass(
    context,
    title: room.name,
    subtitle: context.tr('Invite someone you trust'),
    code: room.shareCode,
    shareText: (code) =>
        '${context.tr('Join my private AtmaDeepa Sangha circle.')}\n${room.name}\n${context.tr('Invitation code')}: $code',
    onRegenerate: room.isAdmin(uid)
        ? () => app.sangha.repository.regeneratePrivateRoomCode(uid, room)
        : null,
  );
}

class FriendsTabView extends StatefulWidget {
  const FriendsTabView({super.key, required this.app});
  final AppController app;

  @override
  State<FriendsTabView> createState() => _FriendsTabViewState();
}

class _FriendsTabViewState extends State<FriendsTabView> {
  bool _creating = false;

  Future<void> _openMyQr() async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      if (!await ensureSanghaMember(context, widget.app) || !mounted) {
        return;
      }
      final uid = widget.app.sangha.uid;
      if (uid == null) return;
      final existing = widget.app.sangha.friendRooms
          .where((r) => r.members.length == 1 && !r.closed && r.isAdmin(uid))
          .firstOrNull;
      final room =
          existing ??
          await widget.app.sangha.repository.createPrivateRoom(
            uid,
            name: widget.app.sangha.member?.nickname ?? 'Sadhaka',
            kind: 'friend',
          );
      if (!mounted) return;
      setState(() => _creating = false);
      await _showFriendPass(context, widget.app, room);
    } catch (e) {
      if (mounted) showMessage(context, SanghaService.message(e));
    } finally {
      if (mounted && _creating) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final accent = AtmaColors.accent(context);
    final muted = AtmaColors.muted(context);

    return ListenableBuilder(
      listenable: app.sangha,
      builder: (context, _) {
        final uid = app.sangha.uid;
        final rooms = app.sangha.friendRooms;
        final preparing =
            !app.sangha.ready &&
            app.sangha.error == null &&
            app.sangha.privateRoomsError == null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassCard(
              key: const ValueKey('sangha-friends-hero'),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: .14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.people_outline_rounded,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AtmaText(
                                'Study with a friend',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              AtmaText(
                                "Connect with someone you trust, chat privately, and support each other's practice.",
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: muted,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: AtmaFilledButton.icon(
                            key: const ValueKey('sangha-my-qr-btn'),
                            onPressed: _creating ? null : _openMyQr,
                            icon: _creating
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AtmaColors.onAction,
                                    ),
                                  )
                                : const Icon(Icons.qr_code_2_rounded, size: 18),
                            label: const AtmaText('My QR'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const ValueKey('sangha-add-friend-btn'),
                            onPressed: _creating
                                ? null
                                : () => showSanghaJoinCodeSheet(
                                    context,
                                    app,
                                    expectedKind: 'friend',
                                  ),
                            icon: const Icon(
                              Icons.person_add_alt_1_rounded,
                              size: 18,
                            ),
                            label: const AtmaText('Add friend'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const AtmaText(
              'Your friends',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            if (preparing)
              GlassCard(
                dense: true,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AtmaText(
                        'Preparing Sangha profile…',
                        style: TextStyle(color: muted),
                      ),
                      const SizedBox(height: 10),
                      const AtmaListSkeleton(
                        itemCount: 2,
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),
              )
            else if (app.sangha.privateRoomsError != null)
              GlassCard(
                dense: true,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(child: AtmaText(app.sangha.privateRoomsError!)),
                      TextButton(
                        onPressed: app.sangha.retry,
                        child: const AtmaText('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            else if (rooms.isEmpty)
              GlassCard(
                dense: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 22,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 32,
                        color: accent,
                      ),
                      const SizedBox(height: 8),
                      const AtmaText(
                        'No friends yet',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      AtmaText(
                        'Share your QR or add a friend with a code.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: muted),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final room in rooms)
                _FriendRoomTile(
                  app: app,
                  room: room,
                  myUid: uid ?? '',
                  onOpen: () => Navigator.of(context).push(
                    AtmaPageRoute<void>(
                      builder: (_) =>
                          PrivateCircleChatScreen(app: app, roomId: room.id),
                    ),
                  ),
                  onShowQr: () => _showFriendPass(context, app, room),
                ),
          ],
        );
      },
    );
  }
}

class _FriendRoomTile extends StatelessWidget {
  const _FriendRoomTile({
    required this.app,
    required this.room,
    required this.myUid,
    required this.onOpen,
    required this.onShowQr,
  });
  final AppController app;
  final SanghaPrivateRoom room;
  final String myUid;
  final VoidCallback onOpen;
  final VoidCallback onShowQr;

  @override
  Widget build(BuildContext context) {
    final pending = room.members.length < 2;
    final peerUid = room.members.firstWhere(
      (id) => id != myUid,
      orElse: () => '',
    );
    final accent = AtmaColors.accent(context);
    final muted = AtmaColors.muted(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        dense: true,
        child: InkWell(
          key: ValueKey('sangha-friend-room-${room.id}'),
          borderRadius: BorderRadius.circular(18),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                if (!pending && peerUid.isNotEmpty)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SanghaAuthor(
                          app: app,
                          uid: peerUid,
                          fallback: room.name,
                        ),
                        const SizedBox(height: 3),
                        Padding(
                          padding: const EdgeInsets.only(left: 40),
                          child: AtmaText(
                            'Private chat',
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.hourglass_bottom_rounded,
                            color: accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AtmaText(
                                'Waiting for friend',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              AtmaText(
                                formatSanghaInviteCode(room.shareCode),
                                translate: false,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                if (pending)
                  IconButton(
                    tooltip: context.tr('Show QR'),
                    onPressed: onShowQr,
                    icon: Icon(Icons.qr_code_2_rounded, color: accent),
                  )
                else
                  Icon(Icons.chevron_right_rounded, color: muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PrivateCircleChatScreen extends StatefulWidget {
  const PrivateCircleChatScreen({
    super.key,
    required this.app,
    required this.roomId,
  });
  final AppController app;
  final String roomId;

  @override
  State<PrivateCircleChatScreen> createState() =>
      _PrivateCircleChatScreenState();
}

class _PrivateCircleChatScreenState extends State<PrivateCircleChatScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _messageController = TextEditingController();
  final _focusNode = FocusNode();
  final _scrollController = ScrollController();
  late Stream<SanghaPrivateRoom?> _roomStream;
  late Stream<List<SanghaChatMessage>> _messagesStream;

  int _limit = 40;
  Passage? _attachedVerse;
  SanghaChatMessage? _quotedMessage;
  String _draftId = newSanghaDraftId();
  String? _chatError;

  AppController get app => widget.app;
  String get _draftKey => 'room-${widget.roomId}';
  String get _chatKey => SanghaService.roomChatKey(widget.roomId);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final draft = app.sangha.draft(_draftKey);
    if (draft != null) {
      _messageController.text = draft.text;
      _draftId = draft.id;
      _quotedMessage = draft.quotedMessage;
      _attachedVerse = app.catalog.findPassage(draft.verseId);
    }
    _messageController.addListener(_rememberDraft);
    _connect();
  }

  void _connect() {
    _roomStream = app.sangha.repository.watchPrivateRoom(widget.roomId);
    _messagesStream = app.sangha.repository.watchRoomMessages(
      widget.roomId,
      limit: _limit,
    );
  }

  void _rememberDraft() => app.sangha.rememberDraft(
    _draftKey,
    SanghaDraft(
      id: _draftId,
      text: _messageController.text,
      verseId: _attachedVerse?.id ?? '',
      quotedMessage: _quotedMessage,
    ),
  );

  @override
  void dispose() {
    _tabController.dispose();
    _messageController.removeListener(_rememberDraft);
    _messageController.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _pickVerse() async {
    final selected = await showSanghaVersePicker(context, app);
    if (!mounted || selected == null) return;
    setState(() => _attachedVerse = selected);
    _rememberDraft();
  }

  Future<void> _send(SanghaPrivateRoom room) async {
    if (room.closed) return;
    final raw = _messageController.text.trim();
    if (raw.isEmpty && _attachedVerse == null) return;
    final body = raw.isEmpty ? context.tr('Sharing a verse with Sangha.') : raw;
    final validation = validateSanghaWriting(body, maxCharacters: 4000);
    if (validation != null) {
      setState(() => _chatError = validation);
      return;
    }
    if (app.sangha.uid == null || !app.sangha.ready) {
      final ok = await ensureSanghaMember(context, app);
      if (!ok || !mounted || app.sangha.uid == null || !app.sangha.ready) {
        return;
      }
    }
    final quoteText = _quotedMessage == null
        ? ''
        : '${_quotedMessage!.nickname}: ${_quotedMessage!.body}';
    final verseId = _attachedVerse?.id ?? '';
    final verseRef = _attachedVerse?.reference ?? '';
    final id = _draftId;

    _messageController.clear();
    setState(() {
      _attachedVerse = null;
      _quotedMessage = null;
      _draftId = newSanghaDraftId();
      _chatError = null;
    });
    app.sangha.clearDraft(_draftKey);
    app.sangha.sendRoomChatMessage(
      room.id,
      body: body,
      quote: quoteText,
      verseId: verseId,
      verseReference: verseRef,
      draftId: id,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _deleteMessage(
    SanghaPrivateRoom room,
    SanghaChatMessage msg,
  ) async {
    if (app.sangha.isLocalUnsentMessage(_chatKey, msg.id)) {
      app.sangha.removeOutboxMessage(_chatKey, msg.id);
      return;
    }
    final confirmed = await showSanghaConfirmDialog(
      context,
      title: 'Delete message',
      message: 'This removes the message for everyone in this chat.',
      confirmLabel: 'Delete message',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await app.sangha.repository.deleteRoomMessage(room.id, msg.id);
      app.sangha.removeOutboxMessage(_chatKey, msg.id);
    } catch (e) {
      if (mounted) showMessage(context, SanghaService.message(e));
    }
  }

  Future<void> _editCircle(SanghaPrivateRoom room) async {
    final edited = await showGlassBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EditPrivateCircleSheet(app: app, room: room),
    );
    if (edited == true && mounted) {
      showMessage(context, 'Updated');
    }
  }

  Future<void> _leaveRoom(SanghaPrivateRoom room) async {
    final confirmed = await showSanghaConfirmDialog(
      context,
      title: room.isCircle ? 'Leave circle?' : 'Leave chat?',
      message: room.isCircle
          ? 'You will need an invite code to rejoin this private circle.'
          : 'Leaving closes this 1:1 friend chat.',
      confirmLabel: room.isCircle ? 'Leave circle' : 'Leave chat',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final uid = app.sangha.uid;
    if (uid == null) return;
    try {
      await app.sangha.repository.leavePrivateRoom(uid, room);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, SanghaService.message(e));
    }
  }

  Future<void> _closeRoom(SanghaPrivateRoom room) async {
    final confirmed = await showSanghaConfirmDialog(
      context,
      title: 'Close this private circle?',
      message: 'All members will lose access to this chat.',
      confirmLabel: 'Close circle',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await app.sangha.repository.closePrivateRoom(room);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, SanghaService.message(e));
    }
  }

  void _openManageSheet(SanghaPrivateRoom room) {
    showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PrivateCircleManageSheet(
        app: app,
        roomId: room.id,
        onRoomClosedOrLeft: () {
          if (mounted) Navigator.pop(context);
        },
      ),
    );
  }

  Widget _buildChatBody(SanghaPrivateRoom room) {
    final uid = app.sangha.uid;
    final isAdmin = room.isAdmin(uid);
    final accent = AtmaColors.accent(context);
    final muted = AtmaColors.muted(context);

    return ColoredBox(
      color: sanghaChatCanvas(context),
      child: Column(
        children: [
          if (room.closed)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Theme.of(context).colorScheme.errorContainer,
              child: const AtmaText(
                'This circle was closed.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            )
          else if (room.isFriend && room.members.length < 2)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
              decoration: BoxDecoration(
                color: sanghaIncomingBubble(context),
                border: Border(
                  bottom: BorderSide(
                    color: Theme.of(context).dividerColor
                        .withValues(alpha: .16),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.qr_code_2_rounded, color: accent, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AtmaText(
                      'Waiting for friend',
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showFriendPass(context, app, room),
                    child: const AtmaText('Show QR'),
                  ),
                ],
              ),
            ),
          Expanded(
            key: const ValueKey('sangha-room-messages-expanded'),
            child: ListenableBuilder(
              listenable: app.sangha,
              builder: (context, _) => StreamBuilder<List<SanghaChatMessage>>(
                stream: _messagesStream,
                builder: (context, snapshot) {
                  final remoteMessages =
                      snapshot.data ?? const <SanghaChatMessage>[];
                  final messages = app.sangha
                      .mergeChatMessages(_chatKey, remoteMessages)
                      .where((m) => app.sangha.visible(m.uid))
                      .toList();
                  if (snapshot.hasError && messages.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AtmaText(
                              SanghaService.message(snapshot.error!),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: () => setState(_connect),
                              child: const AtmaText('Retry'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  if (!snapshot.hasData && messages.isEmpty) {
                    return const SingleChildScrollView(
                      child: AtmaFeedCardSkeleton(itemCount: 3),
                    );
                  }
                  if (messages.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.forum_outlined, size: 38, color: accent),
                            const SizedBox(height: 10),
                            const AtmaText(
                              'No messages yet',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AtmaText(
                              'Start the conversation below.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: muted),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final canLoadMore =
                      remoteMessages.length >= _limit && _limit < 100;
                  final loadingEarlier =
                      snapshot.connectionState == ConnectionState.waiting &&
                      messages.isNotEmpty;
                  return ListView.builder(
                    controller: _scrollController,
                    physics: AtmaScrollPhysics.elastic,
                    scrollCacheExtent: const ScrollCacheExtent.pixels(250),
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    itemCount:
                        messages.length +
                        ((canLoadMore || loadingEarlier) ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (loadingEarlier && index == 0) {
                        return const AtmaFeedCardSkeleton(
                          itemCount: 1,
                          padding: EdgeInsets.symmetric(vertical: 8),
                        );
                      }
                      if (canLoadMore && index == 0) {
                        return Center(
                          child: TextButton(
                            onPressed: () => setState(() {
                              _limit = (_limit + 25).clamp(40, 100);
                              _connect();
                            }),
                            child: const AtmaText('Earlier messages'),
                          ),
                        );
                      }
                      final msgIndex =
                          (canLoadMore || loadingEarlier) ? index - 1 : index;
                      final msg = messages[msgIndex];
                      final prev = msgIndex > 0 ? messages[msgIndex - 1] : null;
                      final showDate =
                          prev == null ||
                          !DateUtils.isSameDay(
                            prev.createdAt.toLocal(),
                            msg.createdAt.toLocal(),
                          );
                      final mine = uid != null && msg.uid == uid;
                      final canDelete =
                          !room.closed && (mine || (room.isCircle && isAdmin));
                      final canModerateMessage =
                          !mine && !msg.isSending && !msg.isFailed;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (showDate) SanghaChatDatePill(date: msg.createdAt),
                          SanghaChatBubble(
                            app: app,
                            message: msg,
                            showAuthor: room.isCircle,
                            canDelete: canDelete,
                            onReply: room.closed
                                ? null
                                : () {
                                    setState(() => _quotedMessage = msg);
                                    _rememberDraft();
                                    _focusNode.requestFocus();
                                  },
                            onDelete: canDelete
                                ? () => _deleteMessage(room, msg)
                                : null,
                            onReport: canModerateMessage
                                ? () => showSanghaReportSheet(
                                    context,
                                    app,
                                    authorId: msg.uid,
                                    roomId: room.id,
                                    messageId: msg.id,
                                    messagePreview: msg.body,
                                  )
                                : null,
                            onBlock: canModerateMessage
                                ? () => confirmAndBlockSanghaSeeker(
                                    context,
                                    app,
                                    targetUid: msg.uid,
                                    displayName: msg.nickname,
                                  )
                                : null,
                            onRetry: msg.isFailed
                                ? () => app.sangha.retryChatMessage(
                                    _chatKey,
                                    msg.id,
                                  )
                                : null,
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
          if (!room.closed && !(room.isFriend && room.members.length < 2))
            SanghaChatComposerBar(
              controller: _messageController,
              focusNode: _focusNode,
              sending: false,
              onSend: () => _send(room),
              onPickVerse: _pickVerse,
              onClearVerse: () {
                setState(() => _attachedVerse = null);
                _rememberDraft();
              },
              verse: _attachedVerse,
              quotedSender: _quotedMessage?.nickname ?? '',
              quotedBody: _quotedMessage?.body ?? '',
              onClearQuote: () {
                setState(() => _quotedMessage = null);
                _rememberDraft();
              },
              error: _chatError,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<SanghaPrivateRoom?>(
    stream: _roomStream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          appBar: PageHeader(
            title: 'Circles',
            onBack: () => Navigator.pop(context),
            logo: false,
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AtmaText(
                    SanghaService.message(snapshot.error!),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => setState(_connect),
                    child: const AtmaText('Retry'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      final room = snapshot.data;
      if (snapshot.connectionState == ConnectionState.waiting && room == null) {
        return Scaffold(
          appBar: PageHeader(
            title: 'Circles',
            onBack: () => Navigator.pop(context),
            logo: false,
          ),
          body: const SingleChildScrollView(
            child: AtmaFeedCardSkeleton(itemCount: 3),
          ),
        );
      }
      if (room == null) {
        return Scaffold(
          appBar: PageHeader(
            title: 'Circles',
            onBack: () => Navigator.pop(context),
            logo: false,
          ),
          body: const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: AtmaText(
                'This circle is unavailable.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      }

      final uid = app.sangha.uid ?? '';
      if (app.auth.isAuthenticated &&
          !app.sangha.loading &&
          !app.sangha.ready &&
          app.sangha.error == null) {
        return SanghaGuidelinesGateView(
          app: app,
          onBack: () => Navigator.pop(context),
        );
      }
      final isAdmin = room.isAdmin(uid);
      final peerUid = room.members.firstWhere(
        (id) => id != uid,
        orElse: () => '',
      );

      return Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: room.isFriend && room.members.length >= 2 && peerUid.isNotEmpty
              ? Row(
                  children: [
                    Expanded(
                      child: SanghaAuthor(
                        app: app,
                        uid: peerUid,
                        fallback: room.name,
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          room.isCircle
                              ? Icons.lock_outline_rounded
                              : Icons.person_outline_rounded,
                          size: 16,
                          color: AtmaColors.accent(context),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: AtmaText(
                            room.name,
                            translate: false,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    AtmaText(
                      room.isCircle
                          ? '${room.members.length} ${context.tr('members')}${isAdmin ? ' · ${context.tr('Admin')}' : ''}'
                          : context.tr('Waiting for friend'),
                      translate: false,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  ],
                ),
          actions: [
            if (!room.closed &&
                ((room.isCircle && isAdmin) ||
                    (room.isFriend && room.members.length == 1)))
              IconButton(
                key: const ValueKey('sangha-room-qr-btn'),
                tooltip: context.tr('Show QR'),
                onPressed: () => room.isCircle
                    ? showPrivateCircleInvitePass(context, app, room)
                    : _showFriendPass(context, app, room),
                icon: const Icon(Icons.qr_code_2_rounded),
              ),
            if (room.isCircle)
              IconButton(
                key: const ValueKey('sangha-room-members-btn'),
                tooltip: context.tr('Manage circle'),
                onPressed: () => _openManageSheet(room),
                icon: const Icon(Icons.group_outlined),
              ),
            PopupMenuButton<String>(
              tooltip: context.tr('Chat options'),
              onSelected: (action) {
                switch (action) {
                  case 'manage':
                    _openManageSheet(room);
                  case 'edit':
                    _editCircle(room);
                  case 'leave':
                    _leaveRoom(room);
                  case 'close':
                    _closeRoom(room);
                }
              },
              itemBuilder: (_) => [
                if (room.isCircle)
                  const PopupMenuItem(
                    value: 'manage',
                    child: AtmaText('Manage circle'),
                  ),
                if (room.isCircle && isAdmin && !room.closed)
                  const PopupMenuItem(
                    value: 'edit',
                    child: AtmaText('Edit circle'),
                  ),
                if (!room.closed)
                  PopupMenuItem(
                    value: 'leave',
                    child: AtmaText(
                      room.isCircle ? 'Leave circle' : 'Leave chat',
                    ),
                  ),
                if (room.isCircle && isAdmin && !room.closed)
                  PopupMenuItem(
                    value: 'close',
                    child: Text(
                      context.tr('Close circle'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          bottom: room.isCircle
              ? TabBar(
                  controller: _tabController,
                  tabs: [
                    Tab(
                      key: const ValueKey('sangha-room-tab-chat'),
                      text: context.tr('Chat'),
                    ),
                    Tab(
                      key: const ValueKey('sangha-room-tab-streaks'),
                      text: context.tr('Streaks'),
                    ),
                  ],
                )
              : null,
        ),
        body: room.isCircle
            ? TabBarView(
                controller: _tabController,
                children: [
                  _buildChatBody(room),
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(18),
                    child: CirclePracticeView(app, room.id),
                  ),
                ],
              )
            : _buildChatBody(room),
      );
    },
  );
}

class _EditPrivateCircleSheet extends StatefulWidget {
  const _EditPrivateCircleSheet({required this.app, required this.room});
  final AppController app;
  final SanghaPrivateRoom room;

  @override
  State<_EditPrivateCircleSheet> createState() =>
      _EditPrivateCircleSheetState();
}

class _EditPrivateCircleSheetState extends State<_EditPrivateCircleSheet> {
  late final _name = TextEditingController(text: widget.room.name);
  late final _description = TextEditingController(
    text: widget.room.description,
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please add a circle name.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.app.sangha.repository.updatePrivateRoomDetails(
        widget.room,
        name: name,
        description: _description.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = SanghaService.message(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 8, 22, bottom + 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: AtmaText(
                    'Edit circle',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('sangha-edit-circle-name'),
              controller: _name,
              enabled: !_saving,
              maxLength: 80,
              decoration: InputDecoration(labelText: context.tr('Circle name')),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('sangha-edit-circle-desc'),
              controller: _description,
              enabled: !_saving,
              maxLength: 240,
              maxLines: 2,
              minLines: 1,
              decoration: InputDecoration(
                labelText: context.tr('Circle description (optional)'),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              AtmaText(
                _error!,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            AtmaFilledButton(
              key: const ValueKey('sangha-edit-circle-save'),
              onPressed: _saving ? null : _save,
              child: const AtmaText('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivateCircleManageSheet extends StatefulWidget {
  const _PrivateCircleManageSheet({
    required this.app,
    required this.roomId,
    required this.onRoomClosedOrLeft,
  });
  final AppController app;
  final String roomId;
  final VoidCallback onRoomClosedOrLeft;

  @override
  State<_PrivateCircleManageSheet> createState() =>
      _PrivateCircleManageSheetState();
}

class _PrivateCircleManageSheetState extends State<_PrivateCircleManageSheet> {
  bool _busy = false;
  late Stream<SanghaPrivateRoom?> _roomStream;

  @override
  void initState() {
    super.initState();
    _roomStream = widget.app.sangha.repository.watchPrivateRoom(widget.roomId);
  }

  @override
  void didUpdateWidget(covariant _PrivateCircleManageSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roomId != widget.roomId || oldWidget.app != widget.app) {
      _roomStream = widget.app.sangha.repository.watchPrivateRoom(
        widget.roomId,
      );
    }
  }

  Future<void> _run(Future<void> Function() task) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await task();
    } catch (e) {
      if (mounted) showMessage(context, SanghaService.message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myUid = widget.app.sangha.uid ?? '';
    final accent = AtmaColors.accent(context);
    final muted = AtmaColors.muted(context);

    return StreamBuilder<SanghaPrivateRoom?>(
      stream: _roomStream,
      builder: (context, snapshot) {
        final room = snapshot.data;
        if (room == null) {
          return const SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(24),
              child: AtmaListSkeleton(itemCount: 3, padding: EdgeInsets.zero),
            ),
          );
        }
        final isAdmin = room.isAdmin(myUid);

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AtmaText(
                            room.name,
                            translate: false,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          if (room.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            AtmaText(
                              room.description,
                              translate: false,
                              style: TextStyle(color: muted, fontSize: 13),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (isAdmin && !room.closed)
                      IconButton(
                        tooltip: context.tr('Edit circle'),
                        onPressed: _busy
                            ? null
                            : () => showGlassBottomSheet<bool>(
                                context: context,
                                isScrollControlled: true,
                                builder: (_) => _EditPrivateCircleSheet(
                                  app: widget.app,
                                  room: room,
                                ),
                              ),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonLabel,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                if (isAdmin && !room.closed) ...[
                  const SizedBox(height: 14),
                  GlassCard(
                    dense: true,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AtmaText(
                                      'Invitation code',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: muted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    SelectableText(
                                      formatSanghaInviteCode(room.shareCode),
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton.icon(
                                key: const ValueKey('sangha-manage-show-qr'),
                                onPressed: _busy
                                    ? null
                                    : () => showPrivateCircleInvitePass(
                                        context,
                                        widget.app,
                                        room,
                                      ),
                                icon: const Icon(
                                  Icons.qr_code_2_rounded,
                                  size: 18,
                                ),
                                label: const AtmaText('Show QR'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              key: const ValueKey('sangha-manage-reset-code'),
                              onPressed: _busy
                                  ? null
                                  : () => _run(() async {
                                      await widget.app.sangha.repository
                                          .regeneratePrivateRoomCode(
                                            myUid,
                                            room,
                                          );
                                      if (context.mounted) {
                                        showMessage(
                                          context,
                                          'Code updated. Previous code no longer works.',
                                        );
                                      }
                                    }),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const AtmaText('Reset code'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                AtmaText(
                  '${context.tr('Members')} (${room.members.length})',
                  translate: false,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                for (final memberUid in room.members)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GlassCard(
                      dense: true,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: SanghaAuthor(
                                app: widget.app,
                                uid: memberUid,
                                fallback: memberUid == myUid
                                    ? context.tr('You')
                                    : context.tr('Seeker'),
                              ),
                            ),
                            if (room.effectiveAdminId == memberUid)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: .14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: AtmaText(
                                  'Admin',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: accent,
                                  ),
                                ),
                              )
                            else if (memberUid == myUid)
                              AtmaText(
                                'You',
                                style: TextStyle(fontSize: 12, color: muted),
                              ),
                            if (isAdmin && !room.closed && memberUid != myUid)
                              PopupMenuButton<String>(
                                key: ValueKey('sangha-member-menu-$memberUid'),
                                onSelected: (action) async {
                                  if (action == 'transfer') {
                                    final ok = await showSanghaConfirmDialog(
                                      context,
                                      title: 'Transfer admin role?',
                                      message: 'They will become the admin of this private circle.',
                                      confirmLabel: 'Make admin',
                                    );
                                    if (ok && mounted) {
                                      await _run(
                                        () => widget.app.sangha.repository
                                            .transferPrivateRoomAdmin(
                                              room,
                                              memberUid,
                                            ),
                                      );
                                    }
                                  } else if (action == 'remove') {
                                    final ok = await showSanghaConfirmDialog(
                                      context,
                                      title: 'Remove this member?',
                                      message: 'They will be removed from this circle and cannot rejoin with the current code.',
                                      confirmLabel: 'Remove from circle',
                                      destructive: true,
                                    );
                                    if (ok && mounted) {
                                      await _run(
                                        () => widget.app.sangha.repository
                                            .removePrivateRoomMember(
                                              room,
                                              memberUid,
                                              ban: true,
                                            ),
                                      );
                                    }
                                  }
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'transfer',
                                    child: AtmaText('Make admin'),
                                  ),
                                  PopupMenuItem(
                                    value: 'remove',
                                    child: Text(
                                      context.tr('Remove from circle'),
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (isAdmin && room.banned.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const AtmaText(
                    'Removed members',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  for (final bannedUid in room.banned)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GlassCard(
                        dense: true,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: SanghaAuthor(
                                  app: widget.app,
                                  uid: bannedUid,
                                  fallback: context.tr('Seeker'),
                                ),
                              ),
                              TextButton(
                                key: ValueKey('sangha-unban-$bannedUid'),
                                onPressed: _busy
                                    ? null
                                    : () => _run(
                                        () => widget.app.sangha.repository
                                            .unbanPrivateRoomMember(
                                              room,
                                              bannedUid,
                                            ),
                                      ),
                                child: const AtmaText('Allow rejoin'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
                if (!room.closed) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(
                    key: const ValueKey('sangha-manage-leave'),
                    onPressed: _busy
                        ? null
                        : () async {
                            final ok = await showSanghaConfirmDialog(
                              context,
                              title: 'Leave circle?',
                              message: 'You will need an invite code to rejoin this private circle.',
                              confirmLabel: 'Leave circle',
                              destructive: true,
                            );
                            if (ok && context.mounted) {
                              await _run(() async {
                                await widget.app.sangha.repository
                                    .leavePrivateRoom(myUid, room);
                                if (context.mounted) {
                                  Navigator.pop(context);
                                  widget.onRoomClosedOrLeft();
                                }
                              });
                            }
                          },
                    child: const AtmaText('Leave circle'),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      key: const ValueKey('sangha-manage-close'),
                      onPressed: _busy
                          ? null
                          : () async {
                              final ok = await showSanghaConfirmDialog(
                                context,
                                title: 'Close this private circle?',
                                message: 'All members will lose access to this chat.',
                                confirmLabel: 'Close circle',
                                destructive: true,
                              );
                              if (ok && context.mounted) {
                                await _run(() async {
                                  await widget.app.sangha.repository
                                      .closePrivateRoom(room);
                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    widget.onRoomClosedOrLeft();
                                  }
                                });
                              }
                            },
                      child: Text(
                        context.tr('Close circle'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

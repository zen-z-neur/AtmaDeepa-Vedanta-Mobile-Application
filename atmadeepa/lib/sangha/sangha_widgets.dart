import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../screens/login_screen.dart';
import '../ui_components.dart';
import 'sangha_models.dart';
import 'sangha_service.dart';

Future<bool> ensureSanghaMember(BuildContext context, AppController app) async {
  app.sangha.start();
  if (!app.auth.isAuthenticated) {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const AtmaText('Join Sangha'),
        content: const AtmaText(
          'Sign in to read and take part. Your nickname, name and profile photo appear in Sangha. Your email stays private.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const AtmaText('Cancel'),
          ),
          AtmaFilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const AtmaText('Sign in'),
          ),
        ],
      ),
    );
    if (proceed != true || !context.mounted) return false;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            LoginScreen(app: app, isPushed: true, preserveRoute: true),
      ),
    );
    if (!context.mounted || !app.auth.isAuthenticated) return false;
  }
  // Wait for the authenticated member snapshot rather than overwriting a
  // returning seeker's nickname/preferences during the initial read.
  if (app.sangha.loading) {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => _MemberWait(service: app.sangha),
    );
  }
  if (!context.mounted || app.sangha.loading) return false;
  if (app.sangha.error != null) {
    showMessage(context, app.sangha.error!);
    return false;
  }
  if (!app.sangha.ready) {
    await showSanghaNicknameEditor(context, app);
  }
  return context.mounted && app.sangha.ready;
}

class _MemberWait extends StatefulWidget {
  const _MemberWait({required this.service});
  final SanghaService service;
  @override
  State<_MemberWait> createState() => _MemberWaitState();
}

class _MemberWaitState extends State<_MemberWait> {
  bool closing = false;
  @override
  void initState() {
    super.initState();
    widget.service.addListener(_check);
    _check();
  }

  void _check() {
    if (!widget.service.loading && !closing) {
      closing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  @override
  void dispose() {
    widget.service.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    content: Row(
      children: [
        const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 18),
        const Expanded(child: AtmaText('Opening Sangha…')),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const AtmaText('Cancel'),
      ),
    ],
  );
}

Future<void> showSanghaNicknameEditor(
  BuildContext context,
  AppController app,
) async {
  if (!app.auth.isAuthenticated) {
    await ensureSanghaMember(context, app);
    return;
  }
  await showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _NicknameEditor(app: app),
  );
}

class _NicknameEditor extends StatefulWidget {
  const _NicknameEditor({required this.app});
  final AppController app;
  @override
  State<_NicknameEditor> createState() => _NicknameEditorState();
}

class _NicknameEditorState extends State<_NicknameEditor> {
  late final controller = TextEditingController(
    text: widget.app.sangha.member?.usesProfileName == true
        ? ''
        : widget.app.sangha.member?.nickname ?? '',
  );
  final form = GlobalKey<FormState>();
  bool agreed = false, busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    agreed = widget.app.sangha.ready;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (busy || !form.currentState!.validate() || !agreed) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.app.sangha.saveNickname(controller.text);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = SanghaService.message(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          8,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              AtmaText(
                'Your Sangha nickname',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              const AtmaText(
                'Choose a nickname, or leave it blank to use your profile name. This name and your profile photo will be visible in community discussions. Your email stays private.',
              ),
              const SizedBox(height: 20),
              TextFormField(
                key: const ValueKey('sangha-nickname-input'),
                controller: controller,
                maxLength: 32,
                enabled: !busy,
                onChanged: (_) => setState(() {}),
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: context.tr('Nickname (optional)'),
                  hintText: context.tr('Choose a name for your journey'),
                ),
                validator: (value) {
                  final issue = (value?.trim().isEmpty ?? true)
                      ? validateSanghaProfileName(
                          widget.app.auth.currentUser?.displayName ?? '',
                        )
                      : validateSanghaNickname(value!);
                  return issue == null ? null : context.tr(issue);
                },
              ),
              const SizedBox(height: 8),
              const AtmaText(
                'You will appear as',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 4),
              AtmaText(
                controller.text.trim().isEmpty
                    ? widget.app.auth.currentUser?.displayName ?? ''
                    : controller.text.trim(),
                key: const ValueKey('sangha-identity-preview'),
                translate: false,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AtmaColors.accent(context),
                ),
              ),
              const SizedBox(height: 8),
              const AtmaText('A little inspiration'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final suggestion in sanghaNicknames)
                    Tooltip(
                      message: context.tr(suggestion.$2),
                      child: ActionChip(
                        label: Text(suggestion.$1),
                        onPressed: busy
                            ? null
                            : () {
                                controller.text = suggestion.$1;
                                setState(() {});
                              },
                      ),
                    ),
                ],
              ),
              if (sanghaNicknames.any((n) => n.$1 == controller.text))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: AtmaText(
                    sanghaNicknames
                        .firstWhere((n) => n.$1 == controller.text)
                        .$2,
                    style: TextStyle(color: AtmaColors.muted(context)),
                  ),
                ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => showSanghaGuidelines(context),
                child: const AtmaText('Read community guidelines'),
              ),
              Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  value: agreed,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const AtmaText(
                    'I agree to be respectful, protect privacy and follow the community guidelines.',
                  ),
                  onChanged: busy
                      ? null
                      : (value) => setState(() => agreed = value == true),
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AtmaText(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              AtmaFilledButton(
                onPressed: busy || !agreed ? null : _save,
                child: AtmaText(busy ? 'Saving…' : 'Confirm community name'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void showSanghaGuidelines(BuildContext context) => showGlassBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (sheet) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AtmaText(
            'A space for sincere enquiry',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 20),
          for (final item in const [
            (
              'Speak with care',
              'Discuss ideas without insulting people, traditions or identities. Harassment, hate and threats are not welcome.',
            ),
            (
              'Keep the source clear',
              'Name your source when quoting a teaching. Personal reflections are not published scripture or an Acharya’s instruction.',
            ),
            (
              'Protect one another',
              'Do not share private details, harmful material, promotions or spam. Use Report or Block when needed.',
            ),
            (
              'Leave room to listen',
              'A thoughtful question is enough. There are no public popularity scores or pressure to post every day.',
            ),
            (
              'Care for this space',
              'Moderators may remove contributions or close discussions that break these guidelines. Reports are private.',
            ),
          ]) ...[
            AtmaText(
              item.$1,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            AtmaText(item.$2),
            const SizedBox(height: 20),
          ],
          AtmaFilledButton(
            onPressed: () => Navigator.pop(sheet),
            child: const AtmaText('Done'),
          ),
        ],
      ),
    ),
  ),
);

Future<void> inviteToSangha(BuildContext context, SanghaCircle circle) async {
  final box = context.findRenderObject() as RenderBox?;
  try {
    await SharePlus.instance.share(
      ShareParams(
        text:
            '$sanghaName\n\n${context.tr(circle.title)}\n${context.tr('Join me for thoughtful study and conversation.')}\n\n${context.tr('In AtmaDeepa, open Sangha → Join with invitation and enter:')}\n${circle.code}',
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  } catch (_) {
    if (context.mounted) {
      showMessage(context, 'Could not open sharing. Please try again.');
    }
  }
}

class SanghaNicknameCard extends StatefulWidget {
  const SanghaNicknameCard({super.key, required this.app});
  final AppController app;
  @override
  State<SanghaNicknameCard> createState() => _SanghaNicknameCardState();
}

class _SanghaNicknameCardState extends State<SanghaNicknameCard> {
  @override
  void initState() {
    super.initState();
    widget.app.sangha.start();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.app.sangha,
    builder: (context, _) => GlassCard(
      child: ListTile(
        key: const ValueKey('profile-sangha-nickname'),
        leading: const Icon(Icons.groups_outlined),
        title: const AtmaText('Sangha nickname'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.app.sangha.member != null)
              AtmaText(
                widget.app.sangha.member!.nickname,
                translate: false,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            const AtmaText(
              'Sangha shows your nickname, name and profile photo. Your email stays private.',
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () async {
          if (widget.app.sangha.ready) {
            await showSanghaNicknameEditor(context, widget.app);
          } else {
            await ensureSanghaMember(context, widget.app);
          }
        },
      ),
    ),
  );
}

/// Content and nicknames opt out of interface translation/script filtering.
class SanghaAuthor extends StatefulWidget {
  const SanghaAuthor({
    super.key,
    required this.app,
    required this.uid,
    required this.fallback,
  });
  final AppController app;
  final String uid, fallback;
  @override
  State<SanghaAuthor> createState() => _SanghaAuthorState();
}

class _SanghaAuthorState extends State<SanghaAuthor> {
  Stream<SanghaPublicProfile?>? stream;
  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void didUpdateWidget(covariant SanghaAuthor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) _connect();
  }

  void _connect() {
    try {
      stream = widget.app.sangha.repository.watchProfile(widget.uid);
    } catch (_) {
      stream = null;
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<SanghaPublicProfile?>(
    stream: stream,
    builder: (context, snapshot) {
      final profile = snapshot.data;
      final nickname = profile?.nickname ?? widget.fallback;
      return Row(
        children: [
          SeekerAvatar(
            avatarUrl: profile?.avatarUrl,
            displayName: nickname,
            size: 32,
            fallbackToEmblem: false,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AtmaText(
                  nickname,
                  translate: false,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (profile?.displayName.isNotEmpty == true &&
                    profile!.displayName != nickname) ...[
                  const SizedBox(height: 2),
                  AtmaText(
                    profile.displayName,
                    translate: false,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    },
  );
}

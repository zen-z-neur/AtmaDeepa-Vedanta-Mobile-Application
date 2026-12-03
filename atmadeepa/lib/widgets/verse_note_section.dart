import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../ui_components.dart';
import 'access_notice.dart';

/// A private note & reflection section attached to the current verse or chapter.
/// Persisted in the authenticated user's cloud data (Firestore), not on the local device.
class VerseNoteSection extends StatefulWidget {
  const VerseNoteSection({
    super.key,
    required this.app,
    required Passage this.verse,
  }) : customNoteId = null;

  const VerseNoteSection.chapter({
    super.key,
    required this.app,
    required String noteId,
  }) : verse = null,
       customNoteId = noteId;

  final AppController app;
  final Passage? verse;
  final String? customNoteId;

  String get noteId => customNoteId ?? verse!.id;
  bool get isChapter => customNoteId != null;

  @override
  State<VerseNoteSection> createState() => _VerseNoteSectionState();
}

class _VerseNoteSectionState extends State<VerseNoteSection> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.app.getVerseNote(widget.noteId),
    );
    widget.app.addListener(_onAppChanged);
  }

  @override
  void didUpdateWidget(covariant VerseNoteSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.noteId != widget.noteId) {
      _controller.text = widget.app.getVerseNote(widget.noteId);
      _isEditing = false;
    }
  }

  void _onAppChanged() {
    if (!_isEditing && mounted) {
      final currentNote = widget.app.getVerseNote(widget.noteId);
      if (_controller.text != currentNote) {
        _controller.text = currentNote;
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    widget.app.removeListener(_onAppChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (widget.app.isGuest) {
      if (mounted) {
        setState(() => _isEditing = false);
        await showFeatureUnavailableSheet(
          context: context,
          app: widget.app,
          feature: RestrictedFeature.saved,
        );
      }
      return;
    }
    final text = _controller.text.trim();
    final saved = await widget.app.saveVerseNote(widget.noteId, text);
    HapticFeedback.lightImpact();
    if (mounted) {
      if (saved) {
        setState(() => _isEditing = false);
        showMessage(context, text.isNotEmpty ? 'Note saved' : 'Note deleted');
      } else {
        showMessage(
          context,
          widget.app.syncService.lastMessage ??
              'Could not save note to cloud. Please check your connection.',
        );
      }
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const AtmaText('Delete Note'),
        content: AtmaText(
          widget.isChapter
              ? 'Are you sure you want to remove your note on this chapter?'
              : 'Are you sure you want to remove your note on this verse?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const AtmaText('Cancel'),
          ),
          AtmaFilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const AtmaText('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final deleted = await widget.app.deleteVerseNote(widget.noteId);
      HapticFeedback.lightImpact();
      if (mounted) {
        if (deleted) {
          _controller.clear();
          setState(() => _isEditing = false);
          showMessage(context, 'Note deleted');
        } else {
          showMessage(
            context,
            widget.app.syncService.lastMessage ??
                'Could not save note to cloud. Please check your connection.',
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hasNote = widget.app.hasVerseNote(widget.noteId);
    final accentColor = AtmaTone.contemplation.accent(context);
    final primaryCta = AtmaColors.accent(context);

    return Container(
      key: ValueKey('verse_note_card_${widget.noteId}'),
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      decoration: BoxDecoration(
        color: (dark ? const Color(0xFF241711) : const Color(0xFFFFF9F3))
            .withValues(alpha: 0.70),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.22 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (hasNote || _isEditing)
                      ? accentColor.withValues(alpha: dark ? 0.22 : 0.14)
                      : primaryCta.withValues(alpha: dark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  hasNote ? Icons.edit_note_rounded : Icons.notes_rounded,
                  color: (hasNote || _isEditing) ? accentColor : primaryCta,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const AtmaText(
                          'My Notes',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.1,
                          ),
                        ),
                        if (hasNote && !_isEditing) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: AtmaText(
                              'Saved',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: accentColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'स्वाध्याय विचारः · ${context.tr('Personal Reflection')}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
              if (hasNote && !_isEditing) ...[
                IconButton(
                  tooltip: context.tr('Edit Note'),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () {
                    setState(() => _isEditing = true);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _focusNode.requestFocus();
                    });
                  },
                ),
                IconButton(
                  tooltip: context.tr('Delete Note'),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: Theme.of(context).colorScheme.error
                        .withValues(alpha: 0.8),
                  ),
                  onPressed: _delete,
                ),
              ] else if (_isEditing) ...[
                IconButton(
                  tooltip: context.tr('Cancel'),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () {
                    setState(() {
                      _controller.text = widget.app.getVerseNote(
                        widget.noteId,
                      );
                      _isEditing = false;
                    });
                  },
                ),
              ],
            ],
          ),

          const SizedBox(height: 14),

          // Body Content
          if (_isEditing) ...[
            TextField(
              controller: _controller,
              focusNode: _focusNode,
              minLines: 3,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(fontSize: 14.5, height: 1.5),
              decoration: InputDecoration(
                hintText: context.tr(
                  widget.isChapter
                      ? 'Write your personal reflection, insight, or inquiry on this chapter…'
                      : 'Write your personal reflection, insight, or inquiry on this verse…',
                ),
                hintStyle: TextStyle(
                  fontSize: 13.5,
                  color: AtmaColors.muted(context).withValues(alpha: 0.7),
                ),
                filled: true,
                fillColor: dark
                    ? Colors.black.withValues(alpha: 0.20)
                    : Colors.white.withValues(alpha: 0.60),
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: AtmaColors.line(context).withValues(alpha: 0.4),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: primaryCta, width: 1.4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      _controller.text = widget.app.getVerseNote(
                        widget.noteId,
                      );
                      _isEditing = false;
                    });
                  },
                  child: const AtmaText('Cancel'),
                ),
                const SizedBox(width: 8),
                AtmaFilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const AtmaText('Save Note'),
                ),
              ],
            ),
          ] else if (hasNote) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: dark
                    ? Colors.white.withValues(alpha: 0.03)
                    : Colors.black.withValues(alpha: 0.02),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AtmaColors.line(context).withValues(alpha: 0.2),
                ),
              ),
              child: SelectableText(
                widget.app.getVerseNote(widget.noteId),
                scrollPhysics: const NeverScrollableScrollPhysics(),
                style: const TextStyle(
                  fontSize: 14.5,
                  height: 1.55,
                  letterSpacing: 0.1,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 13,
                  color: AtmaColors.muted(context),
                ),
                const SizedBox(width: 5),
                AtmaText(
                  'Private reflection synced to your cloud account',
                  style: TextStyle(
                    fontSize: 11,
                    color: AtmaColors.muted(context),
                  ),
                ),
              ],
            ),
          ] else ...[
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                if (widget.app.isGuest) {
                  showFeatureUnavailableSheet(
                    context: context,
                    app: widget.app,
                    feature: RestrictedFeature.saved,
                  );
                  return;
                }
                setState(() => _isEditing = true);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _focusNode.requestFocus();
                });
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: dark
                      ? Colors.white.withValues(alpha: 0.02)
                      : Colors.black.withValues(alpha: 0.015),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AtmaColors.line(context).withValues(alpha: 0.25),
                    style: BorderStyle.solid,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AtmaText(
                      widget.isChapter
                          ? 'Record your personal reflections, insights, or contemplation on this chapter.'
                          : 'Record your personal reflections, insights, or contemplation on this verse.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AtmaColors.muted(context),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: primaryCta.withValues(
                            alpha: dark ? 0.20 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: primaryCta.withValues(
                              alpha: dark ? 0.50 : 0.35,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_rounded,
                              size: 16,
                              color: primaryCta,
                            ),
                            const SizedBox(width: 6),
                            AtmaText(
                              'Add Note',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: primaryCta,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

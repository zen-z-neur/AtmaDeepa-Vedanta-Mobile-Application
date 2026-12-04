import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/acharya_service.dart';
import '../services/atma_ai_config.dart';
import '../services/dipti_credit_service.dart';
import '../ui_components.dart';
import 'dipa_widgets.dart';
import 'vagdhenu_developer_host_panel.dart';

enum ConnectionTestStatus { none, testing, success, failure }

class AiSettingsPanel extends StatefulWidget {
  const AiSettingsPanel({super.key, required this.app});
  final AppController app;
  @override
  State<AiSettingsPanel> createState() => _AiSettingsPanelState();
}

class _AiSettingsPanelState extends State<AiSettingsPanel> {
  late AiAccessMode accessMode = widget.app.aiAccessMode;
  late AiProvider provider = widget.app.selectedAiProvider;
  late String model = widget.app.model;
  late final keyInput = TextEditingController(text: widget.app.apiKeyDraft);
  late final managedKeyInput = TextEditingController(
    text: widget.app.managedApiKey,
  );
  List<AiModel> models = [];
  final drafts = <String, String>{};
  bool obscure = true,
      managedObscure = true,
      loading = true,
      saving = false,
      testing = false;
  String? error;
  int revision = 0;

  String modelFilter = 'All'; // 'All', 'Free Tier', 'Paid'
  ConnectionTestStatus testStatus = ConnectionTestStatus.none;
  String? testMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _defaultModelFor(AiProvider p, List<AiModel> available) {
    final preferredId = switch (p.name) {
      'Gemini' => AtmaAiConfig.managedModel,
      'Groq' => 'llama-3.3-70b-versatile',
      'OpenRouter' => 'deepseek/deepseek-chat:free',
      'OpenAI' => 'gpt-4o-mini',
      'Anthropic' => 'claude-haiku-5-5',
      'Mistral' => 'mistral-small-latest',
      'DeepSeek' => 'deepseek-chat',
      'xAI' => 'grok-code-fast-1',
      'Together AI' => 'meta-llama/Llama-3.3-70B-Instruct-Turbo',
      _ => '',
    };
    if (available.any((m) => m.id == preferredId)) return preferredId;
    final free = available.where((m) => m.isFree).firstOrNull;
    if (free != null) return free.id;
    return available.isNotEmpty ? available.first.id : '';
  }

  Future<void> _load({bool switchProvider = false}) async {
    final version = ++revision;
    final selected = provider;
    final suppliedKey = keyInput.text.trim();
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final key = switchProvider
          ? drafts[selected.name] ?? await widget.app.aiKeyFor(selected.name)
          : suppliedKey;
      final list = await widget.app.acharya.bundledModels(selected);
      if (!mounted || version != revision) return;
      setState(() {
        if (switchProvider) keyInput.text = key;
        models = list;
        final defId = _defaultModelFor(selected, models);
        if (switchProvider ||
            model.isEmpty ||
            !models.any((m) => m.id == model)) {
          model = defId;
        }
      });
    } catch (e) {
      if (mounted && version == revision) {
        setState(
          () => error = e is AcharyaException
              ? e.message
              : 'Could not load models. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted && version == revision) setState(() => loading = false);
    }
  }

  Future<void> _openKeyPage() async {
    try {
      if (!await launchUrl(
        Uri.parse(provider.keyUrl),
        mode: LaunchMode.externalApplication,
      )) {
        throw StateError('browser unavailable');
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Could not open the API page. Please try again.');
      }
    }
  }

  Future<void> _save() async {
    if (model.isEmpty || keyInput.text.trim().isEmpty) {
      setState(() => error = 'Select a model and enter its provider API key.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.app.saveAiConfiguration(provider.name, model, keyInput.text);
      if (mounted) showMessage(context, 'AI configuration saved securely.');
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _test() async {
    final trimmedKey = keyInput.text.trim();
    if (model.isEmpty || trimmedKey.isEmpty) {
      setState(() {
        testStatus = ConnectionTestStatus.failure;
        testMessage =
            'Enter your ${provider.name} API key to test the connection.';
        error = testMessage;
      });
      return;
    }
    setState(() {
      testing = true;
      testStatus = ConnectionTestStatus.testing;
      testMessage = null;
      error = null;
    });
    try {
      await widget.app.acharya.testConnection(
        provider: provider,
        model: model,
        key: trimmedKey,
      );
      if (mounted) {
        setState(() {
          testStatus = ConnectionTestStatus.success;
          testMessage =
              'Connection successful! Model "$model" is active and responding properly.';
        });
        showMessage(context, 'AI connection is working.');
      }
    } catch (e) {
      if (mounted) {
        final msg = e is AcharyaException ? e.message : e.toString();
        setState(() {
          testStatus = ConnectionTestStatus.failure;
          testMessage = msg;
          error = msg;
        });
      }
    } finally {
      if (mounted) setState(() => testing = false);
    }
  }

  @override
  void dispose() {
    keyInput.dispose();
    managedKeyInput.dispose();
    super.dispose();
  }

  Widget _buildTierBadge(bool isFree, bool isPaid) {
    final text = isFree && isPaid
        ? 'Free / Paid'
        : (isFree ? 'Free Tier' : 'Paid');
    final color = isFree ? const Color(0xFF4CAF50) : AtmaColors.accent(context);
    final bg = isFree
        ? const Color(0xFF2E7D32).withValues(alpha: 0.18)
        : AtmaColors.accent(context).withValues(alpha: 0.18);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final busy = loading || saving || testing;
    final defaultId = _defaultModelFor(provider, models);

    // Filter models by category filter
    final matchingModels = models.where((m) {
      if (modelFilter == 'Free Tier') return m.isFree;
      if (modelFilter == 'Paid') return m.isPaid;
      return true;
    }).toList();

    // Deduplicate models by ID to guarantee uniqueness
    final seen = <String>{};
    final uniqueMatching = <AiModel>[];
    for (final m in matchingModels) {
      if (seen.add(m.id)) {
        uniqueMatching.add(m);
      }
    }

    // Place default model at first if present
    final sortedModels = [
      ...uniqueMatching.where((m) => m.id == defaultId),
      ...uniqueMatching.where((m) => m.id != defaultId),
    ];

    final currentModelValid = sortedModels.any((m) => m.id == model);
    final activeModelId = currentModelValid
        ? model
        : (sortedModels.isNotEmpty ? sortedModels.first.id : null);
    if (!currentModelValid && activeModelId != null) {
      model = activeModelId;
    }

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('AI Acharya'),
          const AtmaText(
            'Commentary and contemplation follow the verse study language. Chat follows your language and questions.',
          ),
          const SizedBox(height: 14),

          // Access Mode Selector (Dīpti Credit System vs Manual API Key)
          Container(
            decoration: BoxDecoration(
              color: dark ? const Color(0x335B3B2B) : const Color(0x18C5A58E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AtmaColors.line(context)),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() => accessMode = AiAccessMode.diptiCredits);
                      widget.app.setAiAccessMode(AiAccessMode.diptiCredits);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: accessMode == AiAccessMode.diptiCredits
                            ? AtmaColors.actionFill(context)
                            : null,
                      ),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: 16,
                              color: accessMode == AiAccessMode.diptiCredits
                                  ? AtmaColors.onAction
                                  : AtmaColors.muted(context),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: AtmaText(
                                'Dīpti Credits',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: accessMode == AiAccessMode.diptiCredits
                                      ? AtmaColors.onAction
                                      : AtmaColors.muted(context),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Manual AI (BYOK) tab commented out to hide it from the UI.
                /*
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() => accessMode = AiAccessMode.customKey);
                      widget.app.setAiAccessMode(AiAccessMode.customKey);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: accessMode == AiAccessMode.customKey
                            ? AtmaColors.actionFill(context)
                            : null,
                      ),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.key_rounded,
                              size: 16,
                              color: accessMode == AiAccessMode.customKey
                                  ? AtmaColors.onAction
                                  : AtmaColors.muted(context),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: AtmaText(
                                'Manual API Key',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: accessMode == AiAccessMode.customKey
                                      ? AtmaColors.onAction
                                      : AtmaColors.muted(context),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                */
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (accessMode == AiAccessMode.diptiCredits) ...[
            // === DĪPTI CREDIT SYSTEM VIEW ===
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: dark
                      ? const [Color(0x55E9783D), Color(0x22B94728)]
                      : const [Color(0x28E86A35), Color(0x10C84926)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AtmaColors.headingContrast(context)
                      .withValues(alpha: 0.35),
                  width: 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AtmaColors.headingContrast(context)
                              .withValues(alpha: 0.18),
                        ),
                        child: Icon(
                          Icons.local_fire_department_rounded,
                          color: AtmaColors.headingContrast(context),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AtmaText(
                              'Ātma-Dīpti Balance',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              children: [
                                Text(
                                  '${widget.app.diptiBalance}',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    color: AtmaColors.headingContrast(context),
                                  ),
                                ),
                                Text(
                                  'Dīpti (दीप्ति)',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AtmaColors.headingContrast(context),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AtmaText(
                    'Sacred lamps of inquiry offered in dialogue with Acharya. Initial welcome gift of 50 Dīpti granted.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      AtmaFilledButton.icon(
                        onPressed: () => widget.app.openDipaHub(),
                        icon: const DipaIcon(size: 18),
                        label: const AtmaText(
                          'Open Dipa Hub (Rewards & Offerings)',
                        ),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('dev_dipa_decrease_10'),
                        onPressed: () {
                          widget.app.decreaseDipti(10);
                          setState(() {});
                          showMessage(context, 'Decreased -10 Dīpti.');
                        },
                        icon: const Icon(
                          Icons.remove_circle_outline_rounded,
                          size: 18,
                        ),
                        label: const AtmaText('-10 Dīpti'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('dev_dipa_decrease_50'),
                        onPressed: () {
                          widget.app.decreaseDipti(50);
                          setState(() {});
                          showMessage(context, 'Decreased -50 Dīpti.');
                        },
                        icon: const Icon(
                          Icons.remove_circle_outline_rounded,
                          size: 18,
                        ),
                        label: const AtmaText('-50 Dīpti'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('dev_dipa_increase_10'),
                        onPressed: () {
                          widget.app.replenishDipti(10);
                          setState(() {});
                          showMessage(context, 'Increased +10 Dīpti!');
                        },
                        icon: const Icon(
                          Icons.add_circle_outline_rounded,
                          size: 18,
                        ),
                        label: const AtmaText('+10 Dīpti'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('dev_dipa_topup_50'),
                        onPressed: () {
                          widget.app.replenishDipti(50);
                          setState(() {});
                          showMessage(context, 'Replenished +50 Dīpti!');
                        },
                        icon: const Icon(
                          Icons.add_circle_outline_rounded,
                          size: 18,
                        ),
                        label: const AtmaText('Top Up +50 Dīpti'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('dev_dipa_increase_100'),
                        onPressed: () {
                          widget.app.replenishDipti(100);
                          setState(() {});
                          showMessage(context, 'Replenished +100 Dīpti!');
                        },
                        icon: const Icon(
                          Icons.add_circle_outline_rounded,
                          size: 18,
                        ),
                        label: const AtmaText('+100 Dīpti'),
                      ),
                      OutlinedButton(
                        key: const ValueKey('dev_dipa_reset_50'),
                        onPressed: () {
                          widget.app.resetDipti(50);
                          setState(() {});
                          showMessage(context, 'Reset to 50 Dīpti.');
                        },
                        child: const AtmaText('Reset to 50'),
                      ),
                      OutlinedButton(
                        key: const ValueKey('dev_dipa_reset_0'),
                        onPressed: () {
                          widget.app.resetDipti(0);
                          setState(() {});
                          showMessage(context, 'Set Dīpti balance to 0.');
                        },
                        child: const AtmaText('Set to 0'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                key: const PageStorageKey('ai-dipti-allocation-expanded'),
                tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                childrenPadding: EdgeInsets.zero,
                leading: const DipaIcon(size: 20),
                title: AtmaText(
                  'Dīpti Allocation & Analysis',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AtmaColors.headingContrast(context),
                  ),
                ),
                subtitle: AtmaText(
                  'Cost per inquiry, chant & reflection',
                  style: TextStyle(
                    fontSize: 12,
                    color: AtmaColors.muted(context),
                  ),
                ),
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 8, bottom: 12),
                    decoration: BoxDecoration(
                      color: dark
                          ? const Color(0x335B3B2B)
                          : const Color(0x18C5A58E),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AtmaColors.line(context)),
                    ),
                    child: Column(
                      children: [
                        _buildCostRow(
                          context,
                          icon: Icons.graphic_eq_rounded,
                          title: 'Divine AI Chanting',
                          sanskrit: 'मन्त्र गान',
                          cost: DiptiAction.shlokaRecitation.cost,
                          desc: DiptiAction.shlokaRecitation.description,
                        ),
                        Divider(color: AtmaColors.line(context), height: 1),
                        _buildCostRow(
                          context,
                          icon: Icons.chat_bubble_outline_rounded,
                          title: 'Acharya Dialogue',
                          sanskrit: 'आचार्य संवाद',
                          cost: DiptiAction.acharyaChat.cost,
                          desc: DiptiAction.acharyaChat.description,
                        ),
                        Divider(color: AtmaColors.line(context), height: 1),
                        _buildCostRow(
                          context,
                          icon: Icons.favorite_border_rounded,
                          title: 'Inner-State Guidance',
                          sanskrit: 'अन्तःस्थिति मार्गदर्शन',
                          cost: DiptiAction.innerGuidance.cost,
                          desc: DiptiAction.innerGuidance.description,
                        ),
                        Divider(color: AtmaColors.line(context), height: 1),
                        _buildCostRow(
                          context,
                          icon: Icons.menu_book_outlined,
                          title: 'Vedantic Commentary',
                          sanskrit: 'भाष्य विचार',
                          cost: DiptiAction.verseCommentary.cost,
                          desc:
                              'Short (${DiptiAction.verseCommentaryShort.cost}), Medium (${DiptiAction.verseCommentary.cost}), or In-Depth (${DiptiAction.verseCommentaryLong.cost}) verse & chapter study.',
                        ),
                        Divider(color: AtmaColors.line(context), height: 1),
                        _buildCostRow(
                          context,
                          icon: Icons.psychology_outlined,
                          title: 'Concept Dissection',
                          sanskrit: 'तत्त्व विवेचन',
                          cost: DiptiAction.conceptDissection.cost,
                          desc: DiptiAction.conceptDissection.description,
                        ),
                        Divider(color: AtmaColors.line(context), height: 1),
                        _buildCostRow(
                          context,
                          icon: Icons.self_improvement_rounded,
                          title: 'Guided Nididhyasana',
                          sanskrit: 'निदिध्यासनम्',
                          cost: DiptiAction.nididhyasana.cost,
                          desc: DiptiAction.nididhyasana.description,
                        ),
                        Divider(color: AtmaColors.line(context), height: 1),
                        _buildCostRow(
                          context,
                          icon: Icons.quiz_outlined,
                          title: 'Quiz AI Explanation',
                          sanskrit: 'प्रश्नोत्तरी विवेचन',
                          cost: DiptiAction.quizFollowUp.cost,
                          desc: DiptiAction.quizFollowUp.description,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: dark ? const Color(0x335B3B2B) : const Color(0x18C5A58E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AtmaColors.line(context)),
              ),
              child: Row(
                children: [
                  const DipaIcon(size: 20),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaText(
                          'Automatically Offer Dipas',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AtmaColors.headingContrast(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        AtmaText(
                          widget.app.autoOfferDipa
                              ? 'Proceed without offering prompt'
                              : 'Prompt for confirmation before offering',
                          style: TextStyle(
                            fontSize: 12,
                            color: AtmaColors.muted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  CapsuleSwitch(
                    value: widget.app.autoOfferDipa,
                    onChanged: (val) {
                      widget.app.setAutoOfferDipa(val);
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionLabel('Managed AI API Key (Developer Unlimited API)'),
            TextField(
              controller: managedKeyInput,
              obscureText: managedObscure,
              decoration: InputDecoration(
                labelText: 'Google Gemini Managed Key',
                hintText: 'AIzaSy...',
                suffixIcon: IconButton(
                  icon: Icon(
                    managedObscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => managedObscure = !managedObscure),
                ),
              ),
            ),
            const SizedBox(height: 10),
            AtmaFilledButton.icon(
              onPressed: () {
                widget.app.setManagedApiKey(managedKeyInput.text.trim());
                showMessage(context, 'Managed API key saved for Dīpti system!');
              },
              icon: const Icon(Icons.save_rounded, size: 18),
              label: const AtmaText('Save Managed Key'),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: dark ? const Color(0x22FFFFFF) : const Color(0x11000000),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.military_tech_outlined,
                    size: 20,
                    color: AtmaColors.headingContrast(context),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AtmaText(
                      'Milestones & Streaks: In future updates, seekers can earn Dīpti through Nitya Sadhana streaks and verse completions.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // === MANUAL API KEY (BYOK) VIEW ===
            // Provider Dropdown (without tier badge as tags are only for models)
            DropdownButtonFormField<String>(
              key: ValueKey('provider_dropdown_${provider.name}'),
              initialValue: provider.name,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: context.tr('AI Provider'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: AiProvider.all
                  .map(
                    (p) => DropdownMenuItem(
                      value: p.name,
                      child: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: saving || testing
                  ? null
                  : (name) {
                      if (name == null || name == provider.name) return;
                      drafts[provider.name] = keyInput.text;
                      setState(() {
                        provider = AiProvider.named(name);
                        model = '';
                        models = [];
                        keyInput.clear();
                        testStatus = ConnectionTestStatus.none;
                        testMessage = null;
                      });
                      _load(switchProvider: true);
                    },
            ),
            const SizedBox(height: 16),

            // Categorize and filter AI models under provider
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                AtmaText(
                  'AI Models',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final f in const ['All', 'Free Tier', 'Paid'])
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                        label: Text(f, style: const TextStyle(fontSize: 11)),
                        selected: modelFilter == f,
                        onSelected: (selected) {
                          if (busy || modelFilter == f) return;
                          setState(() {
                            modelFilter = f;
                            final newFiltered = models.where((m) {
                              if (f == 'Free Tier') return m.isFree;
                              if (f == 'Paid') return m.isPaid;
                              return true;
                            }).toList();
                            if (newFiltered.isNotEmpty &&
                                !newFiltered.any((m) => m.id == model)) {
                              model = newFiltered.any((m) => m.id == defaultId)
                                  ? defaultId
                                  : newFiltered.first.id;
                            }
                            testStatus = ConnectionTestStatus.none;
                            testMessage = null;
                          });
                        },
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Model Combobox Dropdown (filtered by category, default model first)
            DropdownButtonFormField<String>(
              key: ValueKey(
                'model_dropdown_${provider.name}_${modelFilter}_$activeModelId',
              ),
              initialValue: activeModelId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: context.tr('AI Model'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              disabledHint: Text(
                loading ? 'Loading models...' : 'No models in this category',
              ),
              selectedItemBuilder: sortedModels.isEmpty
                  ? null
                  : (context) => sortedModels.map((m) {
                      return Row(
                        children: [
                          Expanded(
                            child: Text(
                              m.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildTierBadge(m.isFree, m.isPaid),
                        ],
                      );
                    }).toList(),
              items: sortedModels.isEmpty
                  ? null
                  : sortedModels
                        .map(
                          (m) => DropdownMenuItem(
                            value: m.id,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              m.name,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: m.id == defaultId
                                                    ? FontWeight.bold
                                                    : FontWeight.w600,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                          if (m.id == defaultId) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 5,
                                                    vertical: 1,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary
                                                    .withValues(alpha: 0.15),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                'Default',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.bold,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .primary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      Text(
                                        m.id,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AtmaColors.muted(context),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _buildTierBadge(m.isFree, m.isPaid),
                              ],
                            ),
                          ),
                        )
                        .toList(),
              onChanged: busy || sortedModels.isEmpty
                  ? null
                  : (selectedId) {
                      if (selectedId != null && selectedId.isNotEmpty) {
                        setState(() {
                          model = selectedId;
                          testStatus = ConnectionTestStatus.none;
                          testMessage = null;
                        });
                      }
                    },
            ),
            const SizedBox(height: 14),

            // API Key Input Field
            TextField(
              controller: keyInput,
              obscureText: obscure,
              enabled: !busy,
              enableSuggestions: false,
              autocorrect: false,
              onChanged: (_) {
                if (testStatus != ConnectionTestStatus.none) {
                  setState(() {
                    testStatus = ConnectionTestStatus.none;
                    testMessage = null;
                  });
                }
              },
              decoration: InputDecoration(
                labelText: '${provider.name} ${context.tr('API key')}',
                helperText: context.tr(
                  'Stored securely on this device. Never included in cloud backup.',
                ),
                helperMaxLines: 3,
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: context.tr(
                        obscure ? 'Show API key' : 'Hide API key',
                      ),
                      onPressed: () => setState(() => obscure = !obscure),
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('Get API key'),
                      onPressed: _openKeyPage,
                      icon: const Icon(Icons.open_in_new_rounded),
                    ),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _openKeyPage,
                icon: const Icon(Icons.key_rounded, size: 18),
                label: const AtmaText('Get API key'),
              ),
            ),
            if (loading) const SizedBox(height: 4),
            const SizedBox(height: 4),

            // Test Connection Button - Center aligned
            Center(
              child: OutlinedButton.icon(
                onPressed: busy || model.isEmpty ? null : _test,
                icon: testing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.wifi_tethering_rounded),
                label: Text(
                  testing ? 'Testing connection...' : 'Test connection',
                ),
              ),
            ),

            // Test result shown only in below label (no status banner during testing)
            if (testStatus == ConnectionTestStatus.success) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xFF1B2E1E)
                      : const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: dark
                        ? const Color(0xFF4CAF50).withValues(alpha: 0.5)
                        : const Color(0xFF81C784),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: dark
                          ? const Color(0xFF81C784)
                          : const Color(0xFF2E7D32),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        testMessage ??
                            'AI connection is active and working properly.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: dark
                              ? const Color(0xFFA5D6A7)
                              : const Color(0xFF1B5E20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (testStatus == ConnectionTestStatus.failure) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: dark
                      ? AtmaColors.errorContainerDark
                      : AtmaColors.errorContainerLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: dark
                        ? AtmaColors.errorTextDark.withValues(alpha: 0.5)
                        : AtmaColors.errorTextLight.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.cancel_rounded,
                      color: dark
                          ? AtmaColors.errorTextDark
                          : AtmaColors.errorTextLight,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        testMessage ?? 'Connection failed. Please check your API key and model selection.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: dark
                              ? AtmaColors.errorTextDark
                              : AtmaColors.errorTextLight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 8),
            const AtmaText(
              'Test connection sends a small request to verify your API key and model access.',
            ),
            if (error != null && testStatus != ConnectionTestStatus.failure)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: AtmaText(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 12),
            AtmaFilledButton.icon(
              onPressed: busy ? null : _save,
              icon: const Icon(Icons.check_rounded),
              label: const AtmaText('Save AI configuration'),
            ),
            const SizedBox(height: 8),
            const AtmaText(
              'Initial catalog checked 19 October 2026. Free tiers have limits; pricing and availability are set by each provider.',
            ),
          ],
          if (widget.app.showDeveloperSettings) ...[
            const SizedBox(height: 22),
            const SectionLabel('Developer Sandbox & Diagnostics'),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: dark ? const Color(0x335B3B2B) : const Color(0x18C5A58E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AtmaColors.line(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AtmaText(
                    'Developer tools for testing daily rituals, startup stages, AI cache, and runtime state.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey('dev_reset_daily_practice'),
                        onPressed: () {
                          widget.app.resetDailyPracticeForDeveloper();
                          setState(() {});
                          showMessage(
                            context,
                            'Today\'s check-in, quiz, and Sankalpa reset for testing.',
                          );
                        },
                        icon: const Icon(Icons.restart_alt_rounded, size: 17),
                        label: const AtmaText('Reset Today\'s Practice & Quiz'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('dev_clear_ai_cache'),
                        onPressed: () {
                          widget.app.clearAiAndAudioCacheForDeveloper();
                          setState(() {});
                          showMessage(
                            context,
                            'Cleared cached AI commentary and chat sessions.',
                          );
                        },
                        icon: const Icon(
                          Icons.cleaning_services_outlined,
                          size: 17,
                        ),
                        label: const AtmaText('Clear AI & Chat Cache'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('dev_replay_onboarding'),
                        onPressed: () => widget.app.reopenStartupStage(
                          StartupStage.onboarding,
                        ),
                        icon: const Icon(Icons.auto_stories_outlined, size: 17),
                        label: const AtmaText('Test Onboarding'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('dev_test_welcome_stage'),
                        onPressed: () =>
                            widget.app.reopenStartupStage(StartupStage.welcome),
                        icon: const Icon(Icons.waving_hand_outlined, size: 17),
                        label: const AtmaText('Test Welcome Screen'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('dev_test_auth_stage'),
                        onPressed: () =>
                            widget.app.reopenStartupStage(StartupStage.auth),
                        icon: const Icon(Icons.login_rounded, size: 17),
                        label: const AtmaText('Test Auth Gate'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: AtmaColors.line(context), height: 1),
                  const SizedBox(height: 12),
                  VagdhenuDeveloperHostPanel(app: widget.app),
                  const SizedBox(height: 12),
                  Divider(color: AtmaColors.line(context), height: 1),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Tag(
                        'Mode: ${widget.app.aiAccessMode == AiAccessMode.diptiCredits ? "Dīpti" : "BYOK"}',
                      ),
                      Tag('Provider: ${widget.app.provider}'),
                      Tag('Model: ${widget.app.model}'),
                      Tag(
                        'Reciter: ${SanskritReciterVoice.byId(widget.app.speechVoice).id} (${SanskritReciterVoice.toGeminiVoice(widget.app.speechVoice)})',
                      ),
                      Tag(
                        'Vāgdhenu Host: ${widget.app.effectiveVagdhenuBaseUrl}',
                      ),
                      Tag('Pace: ${widget.app.pace}'),
                      Tag(
                        'Catalog: ${widget.app.catalog.scriptures.length} texts · ${widget.app.catalog.passages.length} verses',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCostRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String sanskrit,
    required int cost,
    required String desc,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AtmaColors.headingContrast(context)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 18,
              color: AtmaColors.headingContrast(context),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '· $sanskrit',
                      style: TextStyle(
                        fontSize: 12,
                        color: AtmaColors.muted(context),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 12,
                    color: AtmaColors.muted(context),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AtmaColors.headingContrast(context)
                  .withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AtmaColors.headingContrast(context)
                    .withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 13,
                  color: AtmaColors.headingContrast(context),
                ),
                const SizedBox(width: 4),
                Text(
                  '$cost Dīpti',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AtmaColors.headingContrast(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

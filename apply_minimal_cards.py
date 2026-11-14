import os

target_file = os.path.join('atmadeepa', 'lib', 'screens', 'study_screens.dart')

with open(target_file, 'r', encoding='utf-8') as f:
    text = f.read()

# 1. Ensure import of VedanticConceptArt
import_line = "import '../widgets/vedantic_concept_art.dart';\n"
if "vedantic_concept_art.dart" not in text:
    anchor = "import '../widgets/dipa_widgets.dart';\n"
    text = text.replace(anchor, anchor + import_line)

# 2. Minimal Card: picture + Sanskrit title + standard title + 1-line english meaning (NO clutter, NO borders)
old_card_start = text.find('  Widget _buildConceptCard(')
old_card_end = text.find('  /// --------------------------------------------------------------------------\n  /// 2. CLEAN & ELEGANT SACRED DETAIL VIEW')

new_card = '''  Widget _buildConceptCard(BuildContext context, VedanticConcept concept) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark ? const Color(0xFF1E1511) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedConceptId = concept.id;
            _dissectionResult = null;
            _dissectionError = null;
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Clean square concept illustration from assets/concepts
              VedanticConceptArt(
                conceptId: concept.id,
                width: 58,
                height: 58,
                borderRadius: 14,
              ),
              const SizedBox(width: 14),
              // Text details: Devanagari Sanskrit, Title, and 1-line short description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AtmaText(
                      concept.sanskritTitle,
                      translate: false,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AtmaColors.accent(context),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      concept.standardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: isDark
                            ? const Color(0xFFFAF5EE)
                            : const Color(0xFF1E1008),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      concept.englishMeaning,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AtmaColors.muted(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

'''

text = text[:old_card_start] + new_card + text[old_card_end:]

# 3. Replace Sacred Hero Header Card in _buildDetailView with Top Hero Art (matching scripture overview page)
old_detail_start = text.find('  Widget _buildDetailView(BuildContext context, VedanticConcept concept) {')
principle_card_start = text.find('          // 1. The Principle (तत्त्व-सिद्धान्त)', old_detail_start)
scroll_start = text.find('    return SingleChildScrollView(\n      padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),', old_detail_start)

new_detail_hero = '''    final canvasColor = isDark ? AtmaColors.canvasDark : AtmaColors.canvasLight;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Immersive Hero Art Header (matching scripture page style)
          LayoutBuilder(
            builder: (context, constraints) {
              final artworkHeight =
                  (constraints.maxWidth * 0.72).clamp(260.0, 380.0);
              return Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: artworkHeight,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        VedanticConceptArt(
                          conceptId: concept.id,
                          width: constraints.maxWidth,
                          height: artworkHeight,
                          borderRadius: 0,
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.15),
                                canvasColor.withValues(alpha: 0.0),
                                canvasColor.withValues(alpha: 0.5),
                                canvasColor,
                              ],
                              stops: const [0.0, 0.4, 0.75, 1.0],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: artworkHeight - 50),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4.5,
                            ),
                            decoration: BoxDecoration(
                              color: AtmaColors.accent(context)
                                  .withValues(alpha: isDark ? 0.22 : 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              concept.category.labelEn.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: AtmaColors.accent(context),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        AtmaText(
                          concept.sanskritTitle,
                          translate: false,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AtmaColors.accent(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          concept.standardTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                            color: headingColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          concept.englishMeaning,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontStyle: FontStyle.italic,
                            color: mutedColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // Content body container without harsh borders
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
'''

text = text[:scroll_start] + new_detail_hero + text[principle_card_start:]

# Close Column and Padding at the end of _buildDetailView
verses_marker = '  Widget _buildRelatedVersesSection('
dv_start = text.find('  Widget _buildDetailView(')
dv_end = text.find(verses_marker)

end_scroll = text.rfind('        ],\n      ),\n    );\n  }', dv_start, dv_end)
if end_scroll != -1:
    new_scroll_close = '''              ],
            ),
          ),
        ],
      ),
    );
  }'''
    text = text[:end_scroll] + new_scroll_close + text[end_scroll + len('        ],\n      ),\n    );\n  }'):]

# 4. Remove borders from container cards
text = text.replace('''              border: Border.all(
                color: isDark
                    ? const Color(0xFF3B271D)
                    : const Color(0xFFEFE4DA),
                width: 1.0,
              ),
''', '')

text = text.replace('''              border: Border.all(
                color: isDark
                    ? const Color(0xFF38251B)
                    : const Color(0xFFEBDDCF),
                width: 1.0,
              ),
''', '')

text = text.replace('''              border: Border.all(
                color: isDark
                    ? const Color(0xFF1E3A24)
                    : const Color(0xFFD3E8D6),
                width: 1.0,
              ),
''', '')

text = text.replace('''              border: Border.all(
                color: isDark
                    ? const Color(0xFF3D2518)
                    : const Color(0xFFEEDCD0),
                width: 1.0,
              ),
''', '')

with open(target_file, 'w', encoding='utf-8', newline='\n') as f:
    f.write(text)

print('Successfully applied all changes to study_screens.dart!')

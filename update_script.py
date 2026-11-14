import sys

path = 'atmadeepa/lib/screens/study_screens.dart'
with open(path, 'r', encoding='utf-8') as f:
    text = f.read()

# 1. Add import
import_stmt = "import '../widgets/vedantic_concept_art.dart';"
if import_stmt not in text:
    anchor = "import '../widgets/dipa_widgets.dart';"
    text = text.replace(anchor, anchor + "\n" + import_stmt)

# 2. Replace _buildConceptCard
card_marker = "  Widget _buildConceptCard(BuildContext context, VedanticConcept concept) {"
card_start = text.find(card_marker)
detail_comment = "  /// --------------------------------------------------------------------------\n  /// 2. CLEAN & ELEGANT SACRED DETAIL VIEW"
card_end = text.find(detail_comment, card_start)

new_card = """  Widget _buildConceptCard(BuildContext context, VedanticConcept concept) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1511) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              _selectedConceptId = concept.id;
              _dissectionResult = null;
              _dissectionError = null;
            });
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Square Artwork on Left, Sanskrit + Standard Title + English Meaning on Right
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    VedanticConceptArt(
                      conceptId: concept.id,
                      width: 58,
                      height: 58,
                      borderRadius: 14,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AtmaText(
                            concept.sanskritTitle,
                            translate: false,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AtmaColors.accent(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            concept.standardTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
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
                  ],
                ),
                const SizedBox(height: 12),

                // Short, uncluttered principle text (max 2 lines)
                Text(
                  concept.principle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.45,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.85)
                        : const Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 12),

                // Metaphor row with book icon and Explore button
                Row(
                  children: [
                    Icon(
                      Icons.auto_stories_outlined,
                      size: 16,
                      color: AtmaColors.accent(context),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        concept.metaphor,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? Colors.white70
                              : const Color(0xFF555555),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Explore →',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AtmaColors.accent(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

"""

if card_start != -1 and card_end != -1:
    text = text[:card_start] + new_card + text[card_end:]
    print("Updated _buildConceptCard successfully")
else:
    print(f"Error finding card markers: card_start={card_start}, card_end={card_end}")

# 3. Replace _buildDetailView header with Hero Artwork
detail_start = text.find("  Widget _buildDetailView(BuildContext context, VedanticConcept concept) {")
detail_scroll_start = text.find("    return SingleChildScrollView(\n      padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),", detail_start)
principle_comment = "          // 1. The Principle (तत्त्व-सिद्धान्त) - Orange Accent Border Card"
detail_principle_start = text.find(principle_comment, detail_start)

if detail_scroll_start != -1 and detail_principle_start != -1:
    new_detail_hero = """    final canvasColor = isDark ? AtmaColors.canvasDark : AtmaColors.canvasLight;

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
                          showGradientOverlay: false,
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

          // Content body container
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
"""
    text = text[:detail_scroll_start] + new_detail_hero + text[detail_principle_start:]
    print("Updated _buildDetailView hero successfully")
    
    # Now close the Padding and Column before _buildRelatedVersesSection
    related_marker = "  Widget _buildRelatedVersesSection("
    related_start = text.find(related_marker)
    # The end of detail view is just before related_marker
    # We need to ensure children: [ ... ] is properly closed
    # Let's inspect what is currently before related_marker
    end_of_detail = text.rfind("    );", 0, related_start)
    # replace the trailing closing with proper closures
    old_close = text[end_of_detail:related_start]
    new_close = """              ],
            ),
          ),
        ],
      ),
    );
  }

"""
    text = text[:end_of_detail] + new_close + text[related_start:]
    print("Updated closures successfully")
else:
    print(f"Error finding detail markers: detail_scroll_start={detail_scroll_start}, detail_principle_start={detail_principle_start}")

with open(path, 'w', encoding='utf-8') as f:
    f.write(text)

print("Saved file successfully!")


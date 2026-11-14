# Full-app dark glass and motion redesign

Date: 25 October 2026

**User correction, 1 November 2026:** the original Home button colors and
gradient are the app-wide reference. `AtmaColors.actionColors` stores both
original appearance variants: Dark `#E9783D → #B94728`, Light
`#E86A35 → #C84926`. `actionGradientPattern` defines the shared direction;
`actionFill(context)` applies it to primary buttons and floating actions.
Text and icon accents derive from that palette; hover and tonal variants
derive from the same colors. Subtle shadows provide restrained depth.
This supersedes the interim bright-orange replacement.

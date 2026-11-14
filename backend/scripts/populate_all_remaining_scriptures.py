#!/usr/bin/env python3
"""Retired unsafe corpus generator.

The former implementation sent English prose to an unofficial Google Translate
endpoint and marked every response as reviewed. That workflow cannot establish
textual accuracy, translation quality, provenance, or editorial review and must
never be used for release content.
"""

raise SystemExit(
    "Disabled: scripture content must come through the sourced editorial "
    "workflow. Run `node backend/scripts/audit_release.js` to see remaining "
    "coverage and review failures."
)

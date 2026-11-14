# AI Acharya — 19 October 2026

The Flutter app now sends live requests using the seeker's own provider key.
Settings supports Gemini, Groq, OpenRouter, DeepSeek, OpenAI, Anthropic, Mistral,
xAI and Together AI. OpenRouter additionally exposes its multi-provider catalog.
Only models suitable for text study are shown: embeddings, image/audio generation,
moderation and other incompatible workloads are excluded.

The searchable initial catalog includes the public OpenRouter snapshot plus
starting selections for direct providers. **Refresh models** loads the complete
text-model catalog exposed by the selected provider to that key, including
pagination on Gemini/Anthropic. Account permissions can still restrict inference.
Known deprecated models are excluded using the lifecycle rules in
`assets/content/ai_models.json`; provider lifecycle metadata is honored when
available. APIs do not consistently publish deprecation metadata: future lifecycle
announcements require updating these exclusions. Do not describe the initial
direct-provider selections as an exhaustive or permanently current catalog.

Free/paid labels use explicit OpenRouter inference pricing. Other free-tier labels
are qualified because eligibility depends on the model, region, plan and quota;
a free consumer chat subscription is not free API access. Models are never
silently switched to another provider or a paid fallback.

Keys use flutter_secure_storage (Android Keystore / iOS Keychain), are separate
per provider, and are excluded from app preferences and Firebase backup. Android
OS auto-backup is disabled to avoid copying encrypted credentials without their
device-bound wrapping keys. The existing authenticated in-app backup remains
available. iOS signing now includes the app's Keychain access group; its native
build still needs verification on macOS. Get API key opens the selected provider's
console in the external browser. Test connection explicitly sends a small request.

The commentary action supplies the exact original verse, meaning, reference and
published commentary, with short (120–180), medium (300–450) and long (650–900)
word targets. Nididhyasana requests a short contemplation, daily-life experiments
with concrete triggers/actions/inquiry questions, and an evening reflection.
Both always use the verse page's `readingLanguage`, independently of `uiLanguage`.
Generated text is marked as AI guidance and never replaces published text.
Session results are scoped by verse content, language, provider, model and length.
Pending responses cannot land on another verse or language after navigation.

The bottom reader action opens chat with verse context. Contextual chat starts
in the verse study language; general chat starts in the interface language, and
the seeker can request another language. Complete conversation history is sent
with each request. The app imposes no question-topic whitelist or message-count
cap; provider context, rate and output limits still apply. Failed questions remain
available to retry. Requests have a timeout; authentication, credits, permissions,
retired models, quota, network, unreadable/empty and truncated responses produce
actionable localized messages. Provider error bodies are never shown or logged.

The teaching prompt uses original, accessible Advaita explanations, clear
distinctions between practical and ultimate perspectives, ethics and self-inquiry.
It draws on the requested teaching influences without impersonation or claims
of endorsement. The model is instructed not to fabricate quotations, citations
or claims that it has retrieved a teacher's commentary. This implementation is
prompt-grounded generation with verse context, not a verified commentary retrieval
system. The instructions respect differences between Vedanta schools.

Official API/model references used:

- [OpenAI models](https://developers.openai.com/api/docs/models), [model listing](https://developers.openai.com/api/reference/resources/models/methods/list), [deprecations](https://developers.openai.com/api/docs/deprecations)
- [Gemini model listing](https://ai.google.dev/api/models), [generation](https://ai.google.dev/api/generate-content), [lifecycle](https://ai.google.dev/gemini-api/docs/deprecations)
- [Claude models](https://platform.claude.com/docs/en/models/overview), [Messages API](https://platform.claude.com/docs/en/api/messages/create), [lifecycle](https://platform.claude.com/docs/en/about-claude/model-deprecations)
- [Groq models](https://console.groq.com/docs/models), [lifecycle](https://console.groq.com/docs/deprecations)
- [OpenRouter model catalog](https://openrouter.ai/docs/api/api-reference/models/get-models)
- [DeepSeek model listing](https://api-docs.deepseek.com/api/list-models/)
- [Mistral models](https://docs.mistral.ai/api/endpoint/models)
- [xAI models](https://docs.x.ai/developers/models)
- [Together model listing](https://docs.together.ai/reference/models)

Teaching background researched:

- [Vedanta Society of New York: Ask Swami](https://www.vedantany.org/ask-swami-qa)
- [Upanishad study and Shankara commentary references](https://sarvapriyananda.org/upanishads)
- [Acharya Prashant: Vedanta introduction](https://apbooks.acharyaprashant.org/products/vedanta)
- [Acharya Prashant: Bhagavad Gita collection](https://acharyaprashant.org/en/video-modules/collection/course-coll-07ca04)

Verification:

`flutter test --no-pub test/acharya_test.dart` covers provider payloads and response
parsing, model pagination/filtering, secure key separation, multi-turn chat/failure
retry, all nine language/length combinations, practical contemplation prompts,
missing setup and a late response after changing verses. The final offline suite passed (104 tests; three opt-in live tests skipped),
and static analysis completed with no issues. The Android debug APK built
successfully. The opt-in public OpenRouter check returned 428 supported text models
with both free and paid options. Authenticated smoke results are recorded below;
mocked transport tests alone do not establish provider-account access or output
quality.

The authenticated Gemini smoke check passed for all three study languages using
`gemini-3.5-flash-lite`; the returned samples were reviewed and are saved without
credentials in `atmadeepa/artifacts/ai_live_smoke.json`. An earlier smoke attempt
timed out; automatic paid retries were not added. The explicit live check uses a
bounded connection timeout and the lightweight model. Other authenticated provider
accounts and iOS native compilation remain unverified.

The updated Android app was installed and opened on the connected device. Native
inspection confirmed the provider selector, model picker, adjacent API-key link,
refresh/test/save controls, and missing-key feedback.

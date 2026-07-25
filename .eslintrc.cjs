/* Path: .eslintrc.cjs | Owner: PLT + SEC
 * Hosts architecture-guardrail rules: no direct datastore access (Principle 6),
 * AI SDKs only in ai-gateway (ADR-004). TODO(PLT): full rule set in Phase 1. */
module.exports = {
  root: true,
  rules: {
    'no-restricted-imports': ['error', { patterns: [
      { group: ['@anthropic-ai/*','openai','@google/generative-ai'],
        message: 'AI SDKs only inside services/ai-gateway (ADR-004).' },
      { group: ['@google-cloud/firestore','firebase-admin/firestore'],
        message: 'No direct datastore access (Principle 6). Use the repository.' },
    ] }],
  },
  overrides: [
    { files: ['packages/platform-substrate/src/repository/**'], rules: { 'no-restricted-imports': 'off' } },
    { files: ['services/ai-gateway/src/providers/**'], rules: { 'no-restricted-imports': 'off' } },
  ],
};

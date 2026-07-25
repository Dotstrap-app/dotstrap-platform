/* Path: commitlint.config.cjs | Owner: PLT | Conventional Commits (Exec §19). */
module.exports = {
  extends: ['@commitlint/config-conventional'],
  rules: { 'scope-enum': [1, 'always', [
    'core','ai-gateway','conversation-engine','web','app',
    'platform','observability','logging','feature-flags','contracts',
    'identity','organization','workspace','profile','skill','conversation',
    'workitem','task','notification','analytics','search-indexer','integration',
    'billing','audit','infra','ci','docs','scripts','tokens','deps',
  ]] },
};

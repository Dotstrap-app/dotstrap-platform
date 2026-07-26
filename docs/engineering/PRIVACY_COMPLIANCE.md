# Privacy Engineering & Regulatory Compliance

## Metadata
| Field | Value |
|---|---|
| Purpose | Prevent PII sprawl and keep the platform compliant as it enters regulated regions |
| Owner | SEC |
| Applies To | `identity`, `organization`, `profile`, `conversation` modules; any module storing user data |
| When To Read | Before adding a new user-data field, before a regional launch |
| When To Update | When a new data category is introduced, or before entering a new regulatory region |
| Related ADRs | ADR-004 (residency-first AI routing) |
| Related Standards | SECURITY.md (encryption/access control), API_DATA_STANDARDS.md (schema) |
| Review Frequency | Before every regional launch; otherwise annually |

## Privacy Engineering
- **Data minimization by default**: only collect a field if a shipped feature
  reads or writes it. No speculative "might need it later" fields.
- **Data classification** — every stored field must be tagged as one of:

| Class | Examples | Handling |
|---|---|---|
| Public | Display name, public profile bio | No special handling |
| Internal | Workspace settings, task metadata | Standard access control (SECURITY.md) |
| Sensitive | Email, phone, billing details | Access-logged, encrypted at rest, minimal retention |
| Prohibited (until reviewed) | Government ID, health data, precise geolocation | Do not collect without a compliance + architecture review |

- Conversation transcripts (anonymous or authenticated) are **Sensitive by
  default** until a data-retention policy is explicitly set per region.

## Regulatory Compliance
- Dotstrap's residency-first architecture (ADR-004) is the primary compliance
  lever: data stays in its region (`eu`, `us`, `in`) by design, not by
  after-the-fact filtering.
- **Do not build a full GDPR operational runbook before it's needed.** If the
  first public launch is not EU-focused, defer the formal data-subject-request
  runbook until an EU rollout is actually planned (per Engineering Readiness
  Review refinement). The requirement that matters *now* is narrower:
  **avoid collecting or storing data in a way that would make later
  compliance difficult** — i.e., honor the data classification table above
  from day one, even before a formal runbook exists.
- When an EU (or other regulated-region) launch is scheduled, add here:
  a data-subject access/erasure request runbook, a data-processing-agreement
  checklist for any new AI provider, and a consent/cookie-notice standard for
  `apps/web`.

## Example: Pre-Launch Privacy Checklist (expand into a full runbook only when a regulated-region launch is scheduled)
```
- [ ] Every stored field classified per the table above
- [ ] No Prohibited-class data collected without a documented review
- [ ] Conversation transcript retention period explicitly set per region
- [ ] AI provider DPA confirmed for the region it serves (ties to ADR-004)
```

## Risks if Ignored
Retrofitting data classification after Profile/Conversation modules ship is
expensive (requires backfills and consent re-collection); launching in a
regulated region without a runbook risks legal exposure and delayed launch.

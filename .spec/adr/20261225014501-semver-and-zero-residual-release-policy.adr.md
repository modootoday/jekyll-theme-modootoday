---
id: adr:modootoday/20261225014501
title: Strict SemVer 2.0.0 bump mapping and zero-residual release completeness policy
status: active
created: 2026-12-25T01:45:01Z
updated: 2026-12-25T01:45:01Z
rel:
  governs: [.spec, AGENTS.md, CONTRIBUTING.md, RELEASING.md]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261029201115, sot:modootoday/governance-and-conventions]
---

# Strict SemVer 2.0.0 bump mapping and zero-residual release completeness policy

## Context

Rapid sequential minor releases (`v2.1.0`-`v2.4.0`) shipped cohesive batches quickly, yet partial in-flight migrations (such as `26/56` colocated components) carried across release boundaries. That creates extra release churn, starter-sync cycles, and avoidable residual debt.

## Decision

1. **Strict SemVer 2.0.0 mapping**:
   - `PATCH` (`x.y.Z`): bug fixes, regressions, and security patches only; zero new public config keys, layouts, or CLI flags.
   - `MINOR` (`x.Y.0`): one cohesive, non-breaking milestone release containing all planned additive features and completed migrations together.
   - `MAJOR` (`X.0.0`): breaking public API, default-behavior, or layout/shadowing removals, always paired with migration bridges and an upgrade guide.
2. **Zero-residual release completeness rule**:
   - Never cut fragmented or mid-wave releases for partially finished milestones.
   - Every planned milestone item and in-flight migration (starting with `56/56` component colocation in `v2.5.0`) must reach 100% completion, pass automated dual-stack CI and caps checks, and receive an independent verifier PASS with zero open P0/P1/P2 residuals before tagging.
3. **Governance alignment**: promote this ADR to `active` once `CONTRIBUTING.md`, `RELEASING.md`, and `AGENTS.md` mirror the rule in `sot:modootoday/governance-and-conventions`.

## Consequences

Fewer, higher-signal releases with zero half-migrated internal states and predictable version semantics for downstream starter and consumer sites.

---
id: adr:modootoday/20261227203503
title: "A2A Agent Card v1.0 supportedInterfaces and JWS signatures"
status: active
created: 2026-12-27T20:35:00Z
updated: 2026-12-27T20:45:00Z
rel:
  governs: [_layouts/agent-card.html, lib/modootoday/check/layouts/well_known/agent_card.rb, lib/modootoday/schema/standards.yml, .spec/sot/technical-standards.sot.md]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, adr:modootoday/20261225233501]
---

# A2A Agent Card v1.0 `supportedInterfaces` and JWS `signatures`

## Context

`_layouts/agent-card.html` defaults `protocolVersion` to `"0.3.0"` and does not emit or validate A2A v1.0 fields such as `supportedInterfaces` or optional RFC 7515/8785 JWS `signatures`.

## Decision

1. Keep explicit `protocolVersion: "0.3.0"` stubs backwards-compatible.
2. Extend `_layouts/agent-card.html` additively to emit `supportedInterfaces` (when provided via front matter `supportedInterfaces:` or `supported_interfaces:`) and `signatures` (when provided via front matter `signatures:`), serialized safely with `jsonify`.
3. Extend `Modootoday::Check::WellKnown::AgentCard` (`<= 150L`) to validate:
   - `supportedInterfaces`: array of mappings with valid `url` (site path or `https://` without userinfo/control chars) and non-empty `protocolBinding` string (optional `protocolVersion` string).
   - `signatures`: array of mappings with non-empty base64url `protected` and `signature` strings (optional `header` mapping).
4. Synchronize `lib/modootoday/schema/standards.yml` and `.spec/sot/technical-standards.sot.md` with OpenAPI 3.2 and A2A v1.0 support.

## Consequences

- Sites can publish signed A2A v1.0 Agent Cards on Track A and Track B while keeping existing `0.3.0` cards valid.

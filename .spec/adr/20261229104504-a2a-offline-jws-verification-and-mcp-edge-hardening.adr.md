---
id: adr:modootoday/20261229104504
title: Offline A2A OpenSSL JWS verification and strict MCP edge origin and protocol hardening
status: active
created: 2026-12-29T10:45:00Z
updated: 2026-12-29T11:10:00Z
rel:
  governs: [lib/modootoday/check/layouts/well_known, script/mcp/lib]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261229011504, sot:modootoday/governance-and-conventions]
---

# Decision

Add offline cryptographic JWS signature verification for A2A v1.0 Agent Cards using Ruby stdlib `OpenSSL` (zero `base64` require, zero external gems) and harden MCP Streamable HTTP edge adapters with strict `Origin`, `MCP-Protocol-Version`, and `MCP-Session-Id` validation.

## Changes

1. **Offline A2A JWS verification (`lib/modootoday/check/layouts/well_known/jcs/`):**
   - Move `agent_card_jcs_json.rb` into `jcs/json.rb` and add `jcs/verify.rb` (keeping `well_known/` at 11/12 direct files).
   - Verify `EdDSA` (Ed25519 OKP JWK via DER SPKI), `ES256` (P-256 EC JWK, IEEE P1363 64B `r||s` -> DER), `ES384` (P-384 EC JWK, 96B `r||s` -> DER), `RS256`, and `PS256` (`salt_length: :digest`, `mgf1_hash: "SHA256"`, RSA JWK `n`/`e` via `OpenSSL::ASN1`) using `unpack1("m0")`.
   - In `AgentCard#validate_built`, resolve public key from `protected["jwk"]` or same-site `bot-auth` JWKS matched by `kid`, compute detached RFC 8785 JCS signing input `protected_b64.b64url(JCS.canonicalize(card_without_signatures))`, and report an error on verification failure. Keep structural checks passing when no matching public key is present offline.
2. **MCP Edge hardening (`script/mcp/lib/origin.mjs`, `script/mcp/lib/http.mjs`):**
   - Extract strict `Origin` DNS-rebinding checks into `origin.mjs`: reject malformed origins, non-`http(s)` schemes, userinfo, control chars, and wildcard `*` in `ALLOWED_ORIGINS`; enforce exact origin match against `ALLOWED_ORIGINS` or request origin.
   - Reject explicitly sent unsupported `MCP-Protocol-Version` headers on HTTP POST `/mcp` with HTTP `400` JSON-RPC error instead of silent downgrade.
   - Validate optional `MCP-Session-Id` headers (reject control chars, non-ASCII, or `>128` bytes with HTTP `400`).

## Consequences

- Built A2A Agent Cards carrying verifiable public keys receive real cryptographic verification offline across Ruby 3.3–4.0.
- Edge MCP endpoints resist DNS-rebinding, protocol downgrade, and malformed session header injection.

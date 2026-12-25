---
nav_order: 100
title: Schemas, dev overlay, and federation
description: Validate configs with JSON Schema 2020-12, inspect issues in the loopback dev overlay, federate multi-repo docs, and snapshot versioned documentation trees.
last_modified_at: 2026-12-25T02:19:16+00:00
---
# Schemas, dev overlay, and federation

Four stdlib-only authoring tools streamline editor validation, local feedback, multi-repository docs aggregation, and version snapshotting with zero production runtime cost.

## 1. JSON Schema `2020-12` contracts

Generate and verify deterministic JSON Schema `2020-12` definitions (`schemas/config.schema.json` and `schemas/frontmatter.schema.json`) derived from repository rules:

```sh
ruby script/schema/generate.rb --write
ruby script/schema/generate.rb --check
```

Point your editor or YAML language server at `schemas/config.schema.json` and `schemas/frontmatter.schema.json` for autocompletion and inline validation alongside `modootoday-check`.

## 2. Local loopback check overlay

Start the local authoring wrapper with an opt-in diagnostic overlay:

```sh
ruby script/dev/serve.rb --overlay
```

`script/dev/overlay.rb` binds strictly to loopback (`127.0.0.1`), escapes all rendered text (zero `innerHTML`), and never injects anything into production `_site/` builds.

## 3. Multi-repo federation and version snapshots

Use `modootoday-stubs` to merge local documentation checkouts into a unified tree or freeze a versioned docs snapshot:

```sh
modootoday-stubs . --federate
modootoday-stubs . --federate --check
modootoday-stubs . --snapshot-version 2.5
```

- **Federation (`lib/modootoday/stubs/federation/runner.rb`)**: reads `_data/federation.yml`, enforces safe relative path and symlink/traversal guards, rewrites internal links deterministically, and tracks `source_rev` manifests using local checkouts (zero build-time SSRF).
- **Version snapshots (`lib/modootoday/stubs/versions/snapshot.rb`)**: copies the current docs tree into the configured version prefix with updated `version:` / `noindex` front matter and safe symlink/overwrite guards.

See [Multi-repo docs](../media/multi-repo.md), [Sveltia CMS setup](sveltia-cms.md), and [CLI reference](../../reference/cli.md).

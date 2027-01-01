---
nav_order: 30
title: Edge analytics report viewer
description: Inspect cookieless modootoday.edge-analytics.v1 JSON snapshots locally in your browser and export CSV or Markdown reports.
sections:
  - c: widget
    name: edge_report
    widget: edge-analytics-report
    props: {lang: en}
  - how
last_modified_at: 2027-01-01T01:00:00+00:00
---
# Edge analytics report viewer

Load a `modootoday.edge-analytics.v1` snapshot directly in your browser under a strict Content Security Policy. Bar widths update via CSSOM `--bar-pct` properties with zero inline style attributes, zero network calls, zero cookies, and zero local storage.

## Interactive report viewer

Enable JavaScript to inspect local snapshots, preview the built-in sample dataset, and export Markdown or CSV reports. CSV exports neutralize formula-injection prefixes (`=`, `+`, `-`, `@`, tab, carriage return). Without JavaScript, follow the [Edge AI, MCP, and search-zero analytics](../../recipes/system/edge-ai-analytics.md) recipe to download and inspect `report.json` with standard CLI tools.

## Load and export a snapshot

1. Fetch `/_analytics/report.json` using your `REPORT_TOKEN` Bearer header.
2. Paste the JSON or select the downloaded file to review KPI totals, agent classes, edge surfaces, status buckets, and top search-zero queries.
3. Copy the Markdown summary or formula-safe CSV export for reviews and documentation updates.

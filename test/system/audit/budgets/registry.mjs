// Rows of the domain-split asset registry (_includes/modootoday/assets/registry/{sheets,sections,scripts,fixed}.html),
// the owner of every theme CSS and JS file and its cap: name|kind|path|triggers|parts|cap|deps.
// test/support/asset_registry.rb reads the same format.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

export const REGISTRY = fileURLToPath(new URL("../../../../_includes/modootoday/assets/registry.html", import.meta.url));
export const REGISTRY_DIR = fileURLToPath(new URL("../../../../_includes/modootoday/assets/registry", import.meta.url));
const DOMAIN_FILES = ["sheets.html", "sections.html", "scripts.html", "fixed.html"];
const CAPTURES = ["_mta_rows", "_mta_sheets", "_mta_sections", "_mta_scripts", "_mta_fixed"];

const row = (line, fixed) => {
  const [name, kind, p, triggers = "", parts = "", cap = "", deps = ""] = line.split("|");
  return {
    name,
    kind,
    path: p,
    // assets/-relative, as pageAssets() names a loaded file
    file: p.replace(/^\/assets\//, ""),
    triggers: triggers.split("^").filter(Boolean),
    parts: parts.split(/\s+/).filter(Boolean),
    cap: cap === "" ? null : Number(cap),
    deps: deps.split(/\s+/).filter(Boolean),
    fixed,
  };
};

export function parseRegistry(text) {
  return CAPTURES.flatMap((c) => {
    const m = text.match(new RegExp(`capture ${c} -%}\\n([\\s\\S]*?)\\{%- endcapture`));
    if (!m) {
      return [];
    }
    return m[1].split("\n").filter(Boolean).map((l) => row(l, c === "_mta_fixed"));
  });
}

export const readRegistry = (file = REGISTRY) => {
  if (file === REGISTRY && fs.existsSync(REGISTRY_DIR)) {
    return DOMAIN_FILES.flatMap((name) => {
      const full = path.join(REGISTRY_DIR, name);
      return fs.existsSync(full) ? parseRegistry(fs.readFileSync(full, "utf8")) : [];
    });
  }
  return parseRegistry(fs.readFileSync(file, "utf8"));
};

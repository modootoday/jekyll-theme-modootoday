// Opt-in weighted ranking for header search (adr:modootoday/20261223091505). Pure scoring, deterministic tie-breaks.
export function scoreHit(item, words, normalize, opts) {
  const q = words.join(" ");
  const title = normalize(item.title || "");
  const parent = normalize(item.parent || "");
  const body = item.k || normalize(item.text || "");
  const hit = (s, w) => (opts?.fuzzy ? opts.fuzzy(s, w) : s.includes(w));
  const groups = opts?.groups || words.map((w) => [w]);
  let score = 0;
  if (title === q) { score += 20; }
  else if (title.startsWith(q)) { score += 10; }
  if (groups.every((g) => g.some((w) => hit(title, w)))) {
    score += 6;
    const first = title.split(/[^\p{L}\p{N}]+/u)[0] || "";
    if (groups[0] && groups[0].some((w) => hit(first, w))) { score += 4; }
  }
  if (parent && groups.some((g) => g.some((w) => hit(parent, w)))) { score += 3; }
  for (const w of words) {
    if (!w) { continue; }
    let idx = 0, seen = 0;
    while (seen < 5 && (idx = body.indexOf(w, idx)) !== -1) {
      seen++;
      idx += w.length;
    }
    score += seen;
  }
  return score;
}

export function rankHits(hits, words, normalize, opts) {
  return hits
    .map((item) => ({ item, score: scoreHit(item, words, normalize, opts), len: String(item.title || "").length }))
    .sort((a, b) => b.score - a.score || a.len - b.len || String(a.item.title || "").localeCompare(String(b.item.title || "")))
    .map((x) => x.item);
}

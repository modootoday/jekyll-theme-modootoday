// Opt-in fuzzy and synonym helpers for header search (adr:modootoday/20261223091505). Zero DOM/HTML sinks.
const CJK = /[\p{sc=Han}\p{sc=Hiragana}\p{sc=Katakana}\p{sc=Hangul}]/u;

export function editDistance(a, b, max = 1) {
  if (a === b) { return 0; }
  const al = a.length, bl = b.length;
  if (Math.abs(al - bl) > max) { return max + 1; }
  let prev2 = [], prev = Array.from({ length: bl + 1 }, (_, j) => j);
  for (let i = 1; i <= al; i++) {
    const cur = [i];
    let best = i;
    for (let j = 1; j <= bl; j++) {
      const cost = a[i - 1] === b[j - 1] ? 0 : 1;
      let v = Math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost);
      if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) {
        v = Math.min(v, prev2[j - 2] + 1);
      }
      cur[j] = v;
      if (v < best) { best = v; }
    }
    if (best > max) { return max + 1; }
    prev2 = prev;
    prev = cur;
  }
  return prev[bl];
}

export function fuzzyIncludes(hay, word, max = 1) {
  if (!word) { return true; }
  if (hay.includes(word)) { return true; }
  if (word.length < 3 || CJK.test(word)) { return false; }
  const dist = word.length >= 6 ? Math.max(max, 2) : max;
  const tokens = hay.split(/[^\p{L}\p{N}]+/u);
  return tokens.some((tok) => tok.length >= 2 && editDistance(tok, word, dist) <= dist);
}

export function expandTerms(words, synonyms) {
  if (!synonyms || typeof synonyms !== "object") { return words.map((w) => [w]); }
  return words.map((w) => {
    const alts = Object.hasOwn(synonyms, w) ? synonyms[w] : null;
    if (!Array.isArray(alts) || !alts.length) { return [w]; }
    return [w, ...alts.map((s) => String(s).toLowerCase().trim()).filter(Boolean)];
  });
}

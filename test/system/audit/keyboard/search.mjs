// Search shortcuts: / focuses the field, arrows reach the results, Esc returns and clears;
// Ctrl+K opens the command palette when data-palette is set, otherwise focuses the field.
export async function search(page, url, fails) {
  await page.goto(url, { waitUntil: "networkidle" });
  if (!(await page.locator(".mt-search input").count())) return;
  await page.locator("body").press("/");
  if (!(await page.evaluate(() => document.activeElement.matches(".mt-search input")))) { fails.push(`keyboard: "/" does not focus search ${url}`); return; }
  await page.keyboard.type("install");
  await page.waitForSelector(".mt-search-results a", { timeout: 5000 }).catch(() => {});
  await page.keyboard.press("ArrowDown");
  const onLink = await page.evaluate(() => !!document.activeElement.closest(".mt-search-results"));
  await page.keyboard.press("Escape");
  const back = await page.evaluate(() => document.activeElement.matches(".mt-search input"));
  await page.keyboard.press("Escape");
  const cleared = await page.evaluate(() => document.querySelector(".mt-search input").value === "");
  if (!onLink) fails.push(`keyboard: ArrowDown does not reach search results ${url}`);
  if (!back || !cleared) fails.push(`keyboard: Esc does not return to and clear search ${url}`);
  const hasPalette = await page.locator(".mt-search[data-palette]").count();
  await page.keyboard.press("Tab"); await page.keyboard.press("Control+k");
  if (hasPalette) {
    const opened = await page.waitForSelector("dialog.mt-palette[open]", { timeout: 5000 }).then(() => true, () => false);
    const focused = opened && await page.evaluate(() => document.activeElement?.matches("dialog.mt-palette input.mt-palette-input"));
    if (!focused) fails.push(`keyboard: Ctrl+K does not open and focus command palette ${url}`);
    if (opened) {
      await page.keyboard.press("Escape");
      const closed = await page.waitForFunction(() => !document.querySelector("dialog.mt-palette")?.open, null, { timeout: 5000 }).then(() => true, () => false);
      if (!closed) fails.push(`keyboard: Esc does not close command palette ${url}`);
    }
  } else if (!(await page.evaluate(() => document.activeElement.matches(".mt-search input")))) {
    fails.push(`keyboard: Ctrl+K does not focus search ${url}`);
  }
}

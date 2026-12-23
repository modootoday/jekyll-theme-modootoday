---
title: Build your first website
description: An example workbook that reads on the web and prints as a booklet.
print: workbook
sections:
  - {c: steps, name: ch1}
  - ch2
  - {name: wide, print: {page: landscape}}
  - {c: faq, name: faq}
  - {name: check, print: {break: none}}
  - {name: more, print: false}
  - {name: answers, print: only}
---
# Build your first website

An example workbook formatted for screen reading and A4 or Letter booklet printing.

[Start with the plan](#1-plan)

## 1. Plan

The page you read on a screen is the page you print, so one source serves both readers. Plan the outline before writing templates.

### Pick a topic

Decide who the document is for and keep each chapter focused on one practical outcome.

![Example page layout diagram](../../assets/images/diagram.svg)

### Sketch the page

```text
header
  title and navigation
main
  chapters and figures
footer
```

## 2. Write

Draft plain Markdown headings, lists, and code blocks. Standard horizontal rules stay dividers on screen and on GitHub.

---

On pages using the `workbook` or `paper` print style, a horizontal rule starts a new page when printed.

## 3. Compare

Wide comparison tables switch to a landscape page without affecting surrounding portrait chapters.

| Layout | Orientation | Cover | Counters | Break rule | Details | Notes |
|---|---|---|---|---|---|---|
| default | portrait | no | no | none | summary | inline |
| workbook | mixed | yes | no | section | expanded | inline |
| paper | portrait | no | yes | manual | expanded | endnotes |

## Questions

### Is it free?

Yes. The theme is MIT licensed and works on both GitHub Pages and Jekyll 4.

### Can I print it?

Yes. Open the page in a browser and choose Print or Save as PDF.

## Checklist

- [ ] Outline each chapter before adding styles.
- [ ] Review wide tables in print preview.
- [ ] Note that print-only sections stay visible in HTML and Markdown twins.

## Screen links

These links appear on screen and are omitted from print output.

- [Back to Example Press](../../index.md)
- [View the example paper](../../papers/reading-on-paper.md)

## Answers

Example answer key visible when printing. Because print-only sections remain in the HTML and Markdown twins, never store confidential material here.

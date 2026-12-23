---
title: Workbook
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
# Workbook

COVERLEAD intro.

## 1. Plan

Step text.

### One

![A plan](/assets/a.svg)

## 2. Write

BEFORECUT text.

---

AFTERCUT text.

## 3. Wide

| A | B | C | D | E | F |
|---|---|---|---|---|---|
| WIDECELL | 1 | 2 | 3 | 4 | 5 |

## Questions

### Q1?

FAQANSWER yes.

### Q2?

FAQANSWERTWO yes.

## Checklist

- [ ] RUNONCHECK item

## Screen

SCREENONLY text.

## Answers

PRINTONLY text.

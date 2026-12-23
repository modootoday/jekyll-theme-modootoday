---
title: Synthetic Guide
layout: guide
twin: false
print: workbook
edition: Second Edition
date: 2026-12-23
author: Alex Kim
tables:
  - {index: 1, caption: Wide comparison matrix}
  - {index: 2, caption: Checklist summary}
sections:
  - ch1
  - {name: wide, print: {page: landscape}}
  - {name: summary, print: {break: none}}
  - {name: screen, print: false}
  - {name: printonly, print: only}
  - cjk
---
# Synthetic Guide

GUIDECOVER intro.

## 1. Plan

PLANSTART text.

---

PLANAFTER text.

## 2. Matrix

| Key | Type | Default | Scope | Mode | Notes |
| --- | --- | --- | --- | --- | --- |
| size | string | A4 | site | paged | WIDEGUIDE |
| header | string | none | site | paged | Running header |
| pdf | bool | false | site | build | Two-pass PDF |

## 3. Checklist

| Step | Status |
| --- | --- |
| Configure print map | Done |
| Verify strict CSP | Done |

## Screen Only

GUIDESCREEN text.

## Print Only

GUIDEPRINT text.

## 안내 요약

CJKHEADING sample text.

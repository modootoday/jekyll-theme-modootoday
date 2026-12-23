---
title: Reading on paper
description: A fictional example paper (not real research) demonstrating the paper print style.
print: paper
author: Alex Kim
affiliations:
  - Example Press Research
keywords:
  - print media
  - typography
  - static web
sections: [intro, method, results, refs]
---
# Reading on paper

This fictional example paper (not real research) shows how a single Markdown document renders with section, figure, and equation numbering on both screen and print.

## Introduction

Single-source publishing keeps documentation readable in a browser while supporting clean paper pagination[^1]. Numbered headings and captions help readers follow references across formats.

This sample contains synthetic text solely to demonstrate layout and print behavior.

## Method

We pair a static SVG figure with a pre-rendered MathML equation so strict Content Security Policies remain intact[^2].

![Example layout setup diagram](../../assets/images/diagram.svg)

*The setup*

$$
E = mc^2
$$

## Results

Notice that Figure 2 follows Figure 1 without skipping a number for the equation above.

![Example outcome diagram](../../assets/images/diagram.svg)

*The outcome*

| Case | Value |
|---|---|
| One | 1 |
| Two | 2 |

The example table above remains unnumbered in this version.

## References

1. Example, A. (2026). *Fictional notes on static publishing*. Example Press.

[^1]: Example footnote collected into the endnotes block after the references section.
[^2]: Static math renders without client-side scripts or external network requests.

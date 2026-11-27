# Visual Template — Colors & Icons

Design system for the report: one palette, one icon style, applied consistently across every page. Kept coherent with the three-level architecture (Explorer → Power BI → GitHub): same institutional-civic language, different depth per level.

Colors weren't sampled from the live Explorer site — this is a proposed palette in the same register (institutional blue + civic-tech accent, distinct from the official EU blue/gold to avoid looking like an EU institutional product). Retint centrally in `powerbi_theme.json` if you want it closer to the live Explorer once you check it side by side.

## Color palette

| Role | Hex | Usage |
|---|---|---|
| Primary — Institutional Blue | `#1B3A6B` | Headers, primary bars, navigation, main KPI numbers |
| Primary Light | `#3B6E9E` | Secondary emphasis, hover/selected states |
| Accent — Gold | `#E8A33D` | Key KPI highlight, CTA, used sparingly |
| Accent — Teal | `#1D8A99` | Secondary series, civic-tech accent |
| Accent — Purple | `#6D5DA6` | Tertiary categorical series |
| Accent — Terracotta | `#B0763C` | Quaternary categorical series |
| Accent — Sage | `#4C8C7C` | Quinary categorical series |
| Text — Dark | `#1F2430` | Body text, titles |
| Text/Grid — Mid Gray | `#6B7280` | Secondary labels, gridlines, axis text |
| Border — Light Gray | `#E5E7EB` | Dividers, card borders |
| Background | `#F7F8FA` | Page background |
| White | `#FFFFFF` | Cards, panels |
| Good / Growth | `#2F9E6E` | Positive YoY, QA pass |
| Bad / Decline | `#C0392B` | Negative YoY, QA fail |
| Caution / Caveat | `#C2410C` | RRF / Member-State flag, methodology caveats — deliberately distinct from the decorative gold accent so it reads as "pay attention," not "highlight" |

Sequential ramp for choropleth / geographic heat (light → dark, same hue as primary):
`#EAF1FB → #C7DBF2 → #8FB8E3 → #4F86C6 → #1B3A6B`

## Power BI theme

[`powerbi_theme.json`](powerbi_theme.json) — import via **View → Themes → Browse for themes**. Sets the 8-color categorical palette, background/foreground, good/bad/neutral semantic colors, and base card/label styling. Re-running this import after edits keeps every page in sync without manual per-visual recoloring.

## Icon set

24×24 viewBox, 1.4–1.6px stroke, consistent line style, **monochrome primary blue** (`#1B3A6B`) — no per-icon accent colors. One icon per report page, so the same visual vocabulary can be reused on navigation buttons, page headers, and (later) on the Explorer/GitHub side for cross-linking.

Icons were originally drawn with a small gold/teal accent per icon, but once the real DataCivicLab brand mark (green dots, see below) went into the header and footer, that made five colors fighting on one page. Icons went monochrome so the DCL green stays reserved for the brand mark only — the one place it appears, it actually reads as a logo instead of blending into decoration.

| File | Page | Concept |
|---|---|---|
| [`exec-summary.svg`](exec-summary.svg) | Executive Summary | Gauge/dial — at-a-glance performance read |
| [`funding-landscape.svg`](funding-landscape.svg) | Funding Landscape | Ascending bars + coin — where the money goes |
| [`beneficiary-intelligence.svg`](beneficiary-intelligence.svg) | Beneficiary Intelligence | Node network — who receives funding and how concentrated it is |
| [`geographic-distribution.svg`](geographic-distribution.svg) | Geographic Distribution | Map pin + radius — declared beneficiary location |
| [`funding-evolution.svg`](funding-evolution.svg) | Funding Evolution | Rising line — trend over 2020-2024 |
| [`grant-explorer.svg`](grant-explorer.svg) | Grant Explorer | Magnifying glass over table rows — detail table |
| [`methodology.svg`](methodology.svg) | Methodology / About | Info circle — caveats, HHI/RRF explanation, sources |

`qa-checks.svg` was drawn for an internal QA_Checks page (shield + check, control-number validation) that was never actually built out and has since been removed from the report — the icon file is kept here for reference but isn't wired to any page or nav button.

## Brand mark

The DataCivicLab logotype and dot mark are **not distributed in this repository**: the original files (`dcl_logo.png/.svg`, `dcl_mark.png/.svg`, `logo_dashboard.png`) are listed in `.gitignore` and stay only in the local project and in the Power BI report, because no authorization or brand guideline for redistributing the DataCivicLab marks was found (see "Marchi incorporati" in the root README). Credit to DataCivicLab is given in text.

In the report the logotype sits in the page footer and the dot mark in the page header; both use DataCivicLab's brand green (`#1D9E75` / `#5DCAA5` / `#9FE1CB`), kept exclusive to the brand mark (not reused in charts, icons or KPIs).

## Usage notes

- Icons are static SVG with hardcoded colors (not `currentColor`) — Power BI's Image visual and button icons render raw SVG but don't reliably support CSS-variable recoloring, so each icon already carries its final palette.
- To use as a Power BI page-navigation button: Insert → Buttons → Blank, set the button image to the corresponding SVG, group with a text label.
- KPI-specific icons (funding, grants, beneficiaries, concentration) aren't built yet — add them here as a second batch once the Executive Summary card layout is finalized, so sizing matches what the cards actually need.

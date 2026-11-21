---
version: 1
slug: "lib-src-app-dart"
primary_target: "lib/src/app.dart"
related_targets: ["lib/src/screens"]
---

Scope: the whole Android app (home, My spending permissions, permission detail, Check a transaction, Settings). Mode: Operate.

Audience and job: Seeker owners, worried beginners and crypto regulars at once; a calm routine check and a stressed moment of doubt. Task: see what can spend my tokens, revoke it, check a transaction before signing. Constraints: never "safe"; verdicts always a word plus a colour; Material 3 navigation and controls; official Connect with Seeker button untouched; FR first.

## Direction contract

THESIS: The wallet read as a mountain risk bulletin: one level from 1 to 5 everyone understands at a glance, then the detail for those who want it. Refuses the category default of a neon crypto dashboard and of a grey list of cards.

OWN-WORLD: Cold white ground (#F4F7FA) under a deep slate-blue shell (#1D3550); the 1–5 danger scale is the only saturated colour (pale green-yellow, yellow, orange, red, red/slate hatching); one reserved violet (#5B2BD6) for the single action in progress (Revoke). Barlow Condensed for levels, amounts and verdict words; Roboto for everything else. Dark theme: slate becomes the ground, the scale keeps its colours.

STORY: The visitor sees the wallet's level first, understands which permission causes it, and revokes it in one tap with the wallet signing; on Check, the transaction gets the same 1–5 reading.

FIRST VIEWPORT: Slate top app bar with the screen title and wallet + freshness line; a white level card overlapping it: huge level numeral, verdict word, the 1–5 scale with the current step outlined, one plain sentence; below, "N autorisations ouvertes" and one row per permission: numbered level square, token, spender, amount in condensed caps, Revoke (filled violet on the worst, outlined on the others). Material navigation bar: Autorisations, Vérifier, Réglages.

FORM: assigned direction, position 5 of the grounded list (avalanche risk bulletin); raises: one reserved colour for the action in progress (from orienteering map), hierarchy by size contrast (from type specimen). seed: 32ebbbf04e2cf08f

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance

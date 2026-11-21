# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Owners of a Solana Seeker phone, French-speaking first (English provided). Two kinds at once, and the app must serve both on the same screens:

- **Worried beginners**: they heard about the SKR scams (fake "SKR Claim" app, fake airdrop sites) and do not know what a "spending permission" is. They want to be told plainly whether something is wrong and what to do.
- **Crypto regulars**: they use DeFi and know approvals and transactions. They want the details (addresses, amounts, programs) fast.

Two moments of use, equally important:

- **Routine check**, calm: opening the app now and then to clean up the wallet, like checking a bank statement.
- **Moment of doubt**, stressed and hurried: right after a suspicious link, or before signing something. The answer must be readable at a glance.

## Product Purpose

Show, in plain words, what can empty the wallet, and let the user close it. Success: a user sees every open spending permission of their wallet, understands which ones are dangerous, revokes one in a single tap with their Seeker Wallet signing, and can check a pasted or shared transaction before signing it.

## Positioning

An unofficial, open-source community tool built on the Seeker's own wallet (one-tap "Connect with Seeker") and on a transaction guard that reads every instruction in French or English. It never claims anything is safe: at best "nothing dangerous found among the known rules".

## Operating Context

- Android only, on the Solana Seeker (Seeker Wallet, Seed Vault). Mainnet by default, devnet for tests; the wallet and the app must be on the same network.
- The Seeker Wallet has no reject button: closing it means "not signed".
- Transactions to check arrive by paste or by Android "Share" from another app.
- Reads go to a public Solana RPC server by default (rate limited); the user can set their own.

## Capabilities and Constraints

- Screens: home (network, wallet, connect button), "My spending permissions" (list, levels INFO / UNCHECKED / WARNING / DANGER, "unlimited" amounts), permission detail with Revoke, "Check a transaction" (paste/share, example trap, verdict + per-instruction alerts), Settings (network, language, RPC, about).
- Verdict wording is fixed: never "safe" / "sûr" / "sans risque". Green verdict text: "Rien de dangereux détecté parmi les règles connues" / "Nothing dangerous found among the known rules".
- A high level does not mean scam; the detail screen says so.
- Every send happens once; no automatic resend.
- The official "Connect with Seeker" button comes from the seeker_connect_flutter module and keeps its official look.

## Brand Commitments

- Name: Seeker Wallet Guard. Always marked unofficial, not affiliated with Solana Mobile; no Solana Mobile logo except the official connect button.
- App icon (chosen by the user): teal shield with a white magnifying glass on very dark green (`docs/store/icon_512.png`).
- Voice: plain, direct French using "tu"; short sentences; no hype, no fear-mongering.

## Evidence on Hand

- Working app, tested on a real Seeker (`docs/SEEKER_TEST_CHECKLIST.md`).
- No users, testimonials, or audits yet: none may be invented.

## Product Principles

1. Clear at a glance in a moment of doubt; details one tap away for those who want them.
2. Never reassure falsely: unknown stays "unreadable", nothing is called safe.
3. The user signs everything in their own wallet; the app never acts alone.
4. Honest about limits: it cannot see other apps' signing requests.

## Accessibility & Inclusion

Readable in a stressful moment: verdicts must not rely on colour alone (always a word too), large touch targets, works in French and English.

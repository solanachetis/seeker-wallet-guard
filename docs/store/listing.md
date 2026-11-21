# dApp Store listing — draft

To fill in at https://publish.solanamobile.com (the portal asks the fields itself; this is the text to paste).

- **Name:** Seeker Wallet Guard
- **Package:** `io.github.solanachetis.seeker_wallet_guard` (must match the APK)
- **Version:** 0.1.0 (versionCode 1)
- **Category:** Tools / Utilities (pick the closest the portal offers)
- **Icon:** `docs/store/icon_512.png` (512×512, made by `tool/make_icon.py`)
- **Website / source:** https://github.com/solanachetis/seeker-wallet-guard
- **Privacy policy:** https://github.com/solanachetis/seeker-wallet-guard/blob/main/PRIVACY.md
- **Languages:** English, French
- **Screenshots:** from the Seeker, wallet address and .skr name blurred before upload (see "Screenshots" below)

## Short description (EN)

See and revoke what can spend your tokens, and check a transaction before signing. Unofficial, open source.

## Long description (EN)

Seeker Wallet Guard shows, in plain words, what can empty your wallet — and lets you close it.

• My spending permissions: every token account of your wallet (Token and Token-2022) that gave someone a spending permission, with the amount ("unlimited" when it is), who can spend it, and a level: information, check this, dangerous.
• Revoke in one tap: the app builds the transaction, your Seeker Wallet asks you to sign it, then the app sends it once and waits for the network.
• Check a transaction before signing: paste or share the base64 transaction a site asks you to sign and see what each instruction would do. An example "claim your airdrop" trap shows what a drainer looks like.

What it does not do:
• It never says "safe": at best, "nothing dangerous found among the known rules". Programs it cannot read are shown as unreadable.
• It cannot see other apps' signing requests — only the wallet can.
• It never touches your keys or seed phrase, has no account and no analytics, and only sends your public address to the Solana RPC server you choose.

French by default, English included. Unofficial community app, not affiliated with Solana Mobile. Source code: github.com/solanachetis/seeker-wallet-guard

## Description courte (FR)

Vois et révoque ce qui peut dépenser tes jetons, et vérifie une transaction avant de la signer. Non officiel, code ouvert.

## Description longue (FR)

Seeker Wallet Guard montre, en mots simples, ce qui peut vider ton wallet — et te permet de le fermer.

• Mes autorisations : chaque compte de jetons de ton wallet (Token et Token-2022) qui a donné une autorisation de dépense, avec le montant (« illimité » quand c'est le cas), qui peut dépenser, et un niveau : information, à vérifier, dangereux.
• Révoquer en un appui : l'app prépare la transaction, ton Seeker Wallet te demande de la signer, puis l'app l'envoie une seule fois et attend le réseau.
• Tester une transaction avant de la signer : colle ou partage la transaction (base64) qu'un site te demande de signer et vois ce que ferait chaque instruction. Un exemple de piège « claim your airdrop » montre à quoi ressemble un vol.

Ce qu'elle ne fait pas :
• Elle ne dit jamais « sûr » : au mieux, « rien de dangereux détecté parmi les règles connues ». Un programme qu'elle ne sait pas lire est signalé comme illisible.
• Elle ne voit pas les demandes de signature des autres apps : seul le wallet le peut.
• Elle ne touche jamais à tes clés ni à ta phrase secrète, n'a ni compte ni statistiques, et n'envoie ton adresse publique qu'au serveur RPC Solana que tu choisis.

Français par défaut, anglais inclus. Application communautaire non officielle, sans lien avec Solana Mobile. Code : github.com/solanachetis/seeker-wallet-guard

## What's new (0.1.0)

First release: spending permissions list and revoke, transaction check with an example trap, French and English.

## Screenshots

Take them on the Seeker (mainnet for the list, the example trap for the check screen), then blur the wallet address on every image before upload. Suggested set:
1. Home (connected, address blurred)
2. My spending permissions with a red "unlimited" line (devnet test permission, debug build)
3. A permission's detail with the Revoke button
4. Check a transaction: the example trap in red
5. Check a transaction: a plain transfer in green

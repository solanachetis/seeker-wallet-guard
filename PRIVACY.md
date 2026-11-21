# Privacy policy — Seeker Wallet Guard

*Last updated: 2026-11-21. Version française plus bas.*

Seeker Wallet Guard is an unofficial community app, not affiliated with Solana Mobile. Its source code is public: https://github.com/solanachetis/seeker-wallet-guard

## What the app never does

- It never reads, asks for, stores or sends your private keys, your seed phrase or your wallet's authorization token. Signing always happens in your wallet, which you approve yourself.
- It has no account, no analytics, no advertising, no tracking and no server of its own.
- It never sends funds or signs anything on its own.

## What leaves your phone

- **Your public wallet address, to the Solana RPC server you chose**, to read your token accounts and spending permissions. By default this is Solana's public server (`api.mainnet-beta.solana.com`, or `api.devnet.solana.com` on devnet). You can set your own server in Settings. That server's operator sees the requests, as with any Solana app.
- **Transactions you sign in your wallet to revoke a permission**, sent to that same RPC server so the network can process them.

Transactions you paste or share into the app to check them are read on your phone only; they are not sent anywhere.

## What stays on your phone

- Your settings (network, language, RPC address).
- The wallet authorization kept by the Seeker Connect SDK, so you stay connected. It is excluded from cloud backups and device transfers.

Uninstalling the app deletes both.

## Contact

Questions or concerns: open an issue at https://github.com/solanachetis/seeker-wallet-guard/issues

---

# Politique de confidentialité — Seeker Wallet Guard

*Mise à jour : 2026-11-21.*

Seeker Wallet Guard est une application communautaire non officielle, sans lien avec Solana Mobile. Son code est public : https://github.com/solanachetis/seeker-wallet-guard

## Ce que l'app ne fait jamais

- Elle ne lit, ne demande, ne stocke ni n'envoie jamais tes clés privées, ta phrase secrète ou le jeton d'autorisation de ton wallet. La signature se fait toujours dans ton wallet, que tu valides toi-même.
- Pas de compte, pas de statistiques, pas de publicité, pas de pistage, pas de serveur à elle.
- Elle n'envoie jamais de fonds et ne signe jamais rien seule.

## Ce qui quitte ton téléphone

- **Ton adresse publique de wallet, vers le serveur RPC Solana que tu as choisi**, pour lire tes comptes de jetons et tes autorisations de dépense. Par défaut, c'est le serveur public de Solana (`api.mainnet-beta.solana.com`, ou `api.devnet.solana.com` en devnet). Tu peux choisir ton propre serveur dans les Réglages. Celui qui gère ce serveur voit les requêtes, comme pour toute app Solana.
- **Les transactions que tu signes dans ton wallet pour révoquer une autorisation**, envoyées à ce même serveur pour que le réseau les traite.

Les transactions que tu colles ou partages dans l'app pour les vérifier sont lues sur ton téléphone uniquement ; elles ne sont envoyées nulle part.

## Ce qui reste sur ton téléphone

- Tes réglages (réseau, langue, adresse RPC).
- L'autorisation du wallet gardée par le SDK Seeker Connect, pour que tu restes connecté. Elle est exclue des sauvegardes dans le cloud et des transferts d'appareil.

Désinstaller l'app supprime les deux.

## Contact

Une question ou un souci : ouvre une issue sur https://github.com/solanachetis/seeker-wallet-guard/issues

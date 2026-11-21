# Liste de tests sur le Seeker — Seeker Wallet Guard v0.1

Installer l'APK de test : `build\app\outputs\flutter-apk\app-debug.apk` (ou `flutter run` avec le Seeker branché).
Pour chaque ligne : cocher, et noter ce qui s'affiche si quelque chose ne va pas.
**Avant toute capture d'écran partagée : flouter ton adresse et ton nom .skr.**

## Connexion (mainnet)
- [x] L'accueil affiche « Réseau : Mainnet » et le rappel de mettre le Seeker Wallet sur le même réseau.
- [x] « Connect with Seeker » ouvre directement le Seeker Wallet ; il affiche « Seeker Wallet Guard (unofficial) ».
- [x] Après acceptation, « Wallet : xxxx…xxxx » s'affiche.
- [x] Fermer l'app puis la relancer : toujours connecté, sans ouvrir le wallet.

## Mes autorisations (mainnet, lecture seule)
- [x] « Mes autorisations » affiche la liste (ou « Aucune autorisation de dépense ouverte. ») sans rien signer.
- [ ] Comparer avec une source indépendante (par exemple la page « Approvals » d'un explorateur ou de revoke.cash) : mêmes comptes, mêmes montants.
- [ ] Tirer vers le bas relit la liste.

## Révocation (devnet)
- [x] Seeker Wallet réglé sur **devnet** ; dans l'app, Réglages → Devnet (ça déconnecte), puis se reconnecter.
- [x] Avoir un peu de SOL devnet sur l'adresse (faucet).
- [x] « Mes autorisations » → « Créer une autorisation de test » → signer dans le wallet → « Autorisation de test créée. », la ligne apparaît en rouge, montant « illimité ».
- [x] Ouvrir la ligne → « Révoquer » → « Continuer » → **fermer le wallet avec la croix** → « Pas signé : rien n'a changé. », la ligne est toujours là.
- [x] Recommencer et signer → retour à la liste, « Autorisation révoquée. », la ligne a disparu.
- [ ] Vérifier sur un explorateur devnet que la transaction de révocation existe.

## Tester une transaction
- [x] « Voir un exemple de piège » → bandeau « Exemple : ne jamais signer ça. », verdict rouge, 3 alertes « Dangereux ».
- [x] Coller une transaction de simple transfert de SOL (base64) → verdict vert « Rien de dangereux détecté parmi les règles connues ».
- [x] Coller du texte quelconque → « Ce n'est pas une transaction que cette app sait lire. »
- [x] Depuis une autre app, « Partager » un texte base64 vers Seeker Wallet Guard → l'écran d'analyse s'ouvre avec le texte et l'analyse.

## Réglages
- [x] Langue « English » → tout passe en anglais, y compris les alertes du garde.
- [x] Une adresse RPC en `http://` est refusée ; « Par défaut » revient au serveur public.

## À noter
- Date du test : 2026-11-21 (APK debug)
- Version du Seeker Wallet : 1.22.0
- Version d'Android : 16
- Problèmes rencontrés :
  - Premier essai : « Mes autorisations » affichait « Erreur inattendue ». Cause : un motif de texte du garde (`\{(\d)}`) accepté par Java mais refusé par le moteur d'expressions régulières d'Android. Corrigé dans codama-kotlin (remplacement sans expression régulière), puis retesté : OK.
  - Mainnet : aucune autorisation ouverte sur le wallet de test, rien n'a été signé. Comparaison avec une source indépendante pas encore faite.
  - Devnet : autorisation de test créée (ligne rouge « illimité »), puis révoquée : la ligne a disparu après relecture du réseau.
  - Partage depuis une autre app (simulé avec `adb shell am start -a android.intent.action.SEND`) : ne faisait rien si l'écran « Mes autorisations » était ouvert. Corrigé (le partage est pris en charge à la racine de l'app) puis retesté : l'analyse s'ouvre depuis n'importe quel écran.
  - Vrai transfert de 0,25 SOL partagé : vert, avec la note « Les frais sont payés par …, pas par ce wallet ». Texte « bonjour » : « Ce n'est pas une transaction… ».
  - Refus avec la croix : « Pas signé : rien n'a changé. », la ligne reste, le bouton « Révoquer » reste. La carte officielle disait « Connexion perdue » : remplacée par « Seeker Wallet fermé — rien n'a été signé ni envoyé » (nouvelle carte pas encore revue sur l'appareil).
  - Anglais : écrans et alertes du garde en anglais. Adresse `http://x` refusée.
  - Restent : comparaison mainnet avec une source indépendante, transaction de révocation vue sur un explorateur devnet, actualisation en tirant (pas visible avec une liste vide).

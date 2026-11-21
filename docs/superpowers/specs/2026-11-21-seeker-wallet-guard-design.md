# Garde du wallet Seeker — conception

Date : 2026-11-21 · Statut : validée par l'utilisateur le 2026-11-21 · Nom de travail : `seeker-wallet-guard` (choix de Claude, changeable)

## 1. Pourquoi

Les arnaques au SKR sont le problème du moment pour les propriétaires de Seeker : le 1er novembre 2026, une fausse app « SKR Claim » est restée une heure dans le Spotlight du dApp Store pour voler des phrases secrètes ; des faux sites « airdrop SKR » vident des wallets. Les Guardians du dApp Store (Helius, Jito) ne vérifient que les apps au moment de leur publication : un faux site ou un faux lien reçu sur Telegram ne passe jamais devant eux.

Deux dangers reviennent sur Solana : (1) signer sans comprendre une transaction piégée (autorisation de dépense illimitée, compte donné, wallet confié à un programme) ; (2) oublier des autorisations de dépense ouvertes depuis longtemps. L'auteur en a trouvé une, quasi illimitée en USDC, sur son propre wallet avec son prototype `codama-kotlin`.

But : une app pour le Seeker qui **montre, en français simple, ce qui peut vider ton wallet, et permet de le fermer**. Elle prolonge deux travaux existants : le prototype `codama-kotlin` (garde de transactions + lecture/révocation des autorisations, en Kotlin, testé sur Seeker) et le module `seeker_connect_flutter` (bouton « Connect with Seeker »).

## 2. Objectifs, non-objectifs, anti-objectifs

**Objectifs (v0.1)**
1. **Connexion** avec `SeekerConnectButton` (module `seeker_connect_flutter`), réseau mainnet par défaut, devnet en option pour les tests.
2. **Audit des autorisations** : pour le wallet connecté, lister les comptes de jetons (Token et Token-2022) ayant une autorisation de dépense ouverte (délégué), avec le montant autorisé en clair (« illimité » si le montant est maximal), le jeton, le délégué, et un niveau (INFO / WARNING / DANGER) issu du garde.
3. **Révocation** : un bouton « Révoquer » par autorisation. L'app construit la transaction (instruction `revoke`), le wallet la signe (`SeekerConnect.signTransactions`), puis l'app l'envoie elle-même au réseau et suit son statut. L'utilisateur valide toujours dans le Seeker Wallet.
4. **Analyse d'une transaction avant signature** : écran où l'on colle ou partage une transaction (base64) ; l'app affiche ce qu'elle ferait, instruction par instruction, avec le verdict le plus grave (vert / orange / rouge), et dit « programme illisible » quand elle ne sait pas. Inclut un **exemple de fausse transaction « claim your airdrop »** pour montrer ce qu'un piège donne.
5. **Réglage du serveur de lecture (RPC)** : adresse modifiable ; défaut : le RPC public de Solana. Aucune clé d'API n'est incluse dans l'app.
6. Interface en **français par défaut, anglais fourni** (choix de Claude).

**Non-objectifs (v0.1)**
- Intercepter les demandes de signature d'**autres** apps : impossible pour une app tierce, seul le wallet le pourrait. Dire cette limite clairement dans l'app et le README.
- Surveillance en arrière-plan, notifications, alertes automatiques.
- Envoyer des fonds, échanger, afficher des prix ou des soldes en dollars.
- Interface de gestion de multisig Squads (les règles Squads du garde servent seulement à l'analyse).
- iOS ; publication sur le dApp Store (étape séparée, plus tard) ; backend ou compte utilisateur.

**Anti-objectifs (échec même si « ça marche »)**
- Afficher « sûr » ou « aucun risque » : le garde ne sait dire que « rien de dangereux détecté parmi les règles connues » ; un programme inconnu reste « illisible ».
- Signer, envoyer ou révoquer sans validation explicite de l'utilisateur dans le wallet.
- Toucher, stocker ou journaliser des clés privées, phrases secrètes ou jetons d'autorisation du wallet.
- Envoyer l'adresse du wallet ailleurs qu'au RPC choisi (pas d'analytics, pas de télémétrie).
- Réessayer automatiquement l'envoi d'une transaction signée sans vérifier d'abord son statut sur le réseau.
- Se faire passer pour une app officielle de Solana Mobile.

## 3. Contraintes

- **Réutilisation du garde Kotlin (approche B choisie par l'utilisateur)** : l'analyse, la lecture des comptes et la construction de la transaction restent en Kotlin, avec le code de `solanachetis/codama-kotlin` (MIT). État réel du dépôt (vérifié par la relecture) :
  - `kotlin-demo/src/main/kotlin/` contient le client généré Token/Squads, `safety/TransactionGuard.kt` et `squads/` : réutilisable tel quel (`srcDir`).
  - `SolanaRpc.kt`, `LegacyTransaction.kt` et la logique utile (`openPermissions`, `revokeFor`, `scanExampleScam` dans `SquadsDemo.kt`) sont dans `android-demo/.../codamademo/`, mélangés avec Compose et le Mobile Wallet Adapter : à extraire.
  - Rien ne transforme des octets de transaction (legacy ou v0) en liste d'instructions : `TransactionGuard.check` prend des instructions. Un **lecteur de transaction** est à écrire.
  - Où vit ce code extrait (**choix de l'utilisateur**) : dans `codama-kotlin`, sous forme d'un dossier `core` réutilisable (sans Compose ni MWA) contenant RPC, `LegacyTransaction`, lecture des autorisations, révocation, exemple de piège et le nouveau lecteur de transaction. La démo Android de `codama-kotlin` passe à ce `core` et doit continuer à fonctionner. L'app épingle le commit de `codama-kotlin` qui contient ce `core`. Ce travail sur `codama-kotlin` vient en premier dans le plan.
  Ne pas copier le code du garde à la main, pour éviter la dérive.
- **Bibliothèque Solana** : `com.solanamobile:web3-solana:0.3.1`. Elle écrit un mauvais en-tête quand un compte est modifiable dans une instruction et en lecture seule dans une autre (signalé : `solana-mobile/web3-core#47`) : conserver `LegacyTransaction.kt`, qui compile le message à la main.
- **Pont Flutter ↔ Kotlin** par Pigeon, comme dans `seeker_connect_flutter` ; le code Kotlin du pont vit dans le module Android de l'app.
- **Signature** : `SeekerConnect.signTransactions` (testé sur Seeker), puis envoi par RPC par l'app. On n'utilise pas `signAndSendTransactions` (non vérifié sur appareil, et le wallet annonce ne pas le gérer).
- **Réseau du wallet = réseau de l'app** : sinon le Seeker Wallet affiche « Network mismatch » et ferme la session (`sessionClosed`). L'app affiche le réseau et le rappelle.
- **Refus dans le wallet** = `sessionClosed` (pas de bouton refuser) : l'app le traite comme « pas signé » pour la révocation, et vérifie l'état réel des autorisations ensuite.
- Le RPC public de Solana est limité en débit : afficher une erreur claire en cas de limitation, et pouvoir changer l'adresse.
- Licence Apache-2.0 + `NOTICE` (attribution du code MIT de `codama-kotlin`) ; texte « non officiel » partout ; aucun logo Solana Mobile hors bouton officiel du module.
- Environnement de l'auteur : Windows 11, Flutter 3.50.1, Android Studio, un Seeker (Android 16, Seeker Wallet 1.22.0).

## 4. Approches envisagées

| | Approche | Avantages | Coûts |
|---|---|---|---|
| A | Tout réécrire en Dart | Une seule langue | Réécrire toute la logique de sécurité : risque d'erreur ; perd les tests et la validation sur 69 transactions réelles |
| **B (retenue)** | Interface Flutter ; analyse, lecture et construction de transaction en Kotlin via Pigeon | Réutilise du code éprouvé (14 tests du garde, validation mainnet, test sur Seeker) | Brancher le dépôt Kotlin au module Android de l'app |
| C | Version minimale en Dart (4-5 règles) | Rapide | Beaucoup moins complète que l'existant |

Choix : **B**, choisi par l'utilisateur (« au pire, oui, on fait la B »).

## 5. Conception

### 5.1 Structure
```
seeker-wallet-guard/
  lib/                 interface Flutter (écrans, état), pont Dart
  android/             module Android de l'app : pont Kotlin (Pigeon) + dépendance au code codama-kotlin
  pigeon/              schéma du pont
  third_party/         codama-kotlin épinglé sur un commit (sous-module git) — choix de Claude
  test/                tests Dart/widgets ; android/src/test : tests du pont
  docs/                conception, plan, check-list Seeker
```
Dépendance Flutter : `seeker_connect_flutter` via git sur le dépôt public, commit épinglé (chemin local `../seeker-connect-flutter` en développement) — choix de Claude.

### 5.2 Pont (Pigeon, async, Dart → Kotlin)
- `scanApprovals(String owner, String rpcUrl) → List<ApprovalMsg>` : lit les comptes de jetons (Token et Token-2022) du propriétaire, garde ceux ayant un délégué et un montant délégué > 0 ; `ApprovalMsg` = compte de jeton, mint, programme de jeton, délégué, montant brut, décimales, `unlimited` (montant ≥ 2^63 ou égal au maximum u64), niveau, texte d'alerte.
- `buildRevoke(String owner, String tokenAccount, String tokenProgram, String rpcUrl) → bytes` : transaction non signée (instruction `revoke` générée, blockhash récent, payeur = owner).
- `sendSigned(bytes signedTx, String rpcUrl) → String signature` puis `signatureStatus(String signature, String rpcUrl) → String?` (`null` si inconnue, sinon `processed`/`confirmed`/`finalized`/erreur). Aucune réémission automatique.
- `checkTransaction(bytes tx, String wallet) → CheckResultMsg` : liste d'alertes (niveau, message, numéro d'instruction) + verdict le plus grave ; accepte transaction legacy et v0 sans tables d'adresses résolues (les comptes en table sont signalés « non résolus » → `UNCHECKED`). Accepte une transaction complète (signatures + message, signatures vides comprises) ou le message seul, détecté automatiquement — choix de Claude. Si le payeur des frais n'est pas `wallet`, une ligne INFO le dit — choix de Claude.
- **Niveau d'une autorisation existante** : on fait passer au garde une instruction `approve` fictive avec le même délégué et le même montant, et on reprend son niveau — choix de Claude. Pas de liste de « délégués connus » en v0.1 : elle reviendrait à dire « sûr », ce qu'interdisent les anti-objectifs. Un protocole DeFi légitime avec une autorisation illimitée apparaîtra donc en DANGER ; le texte le dit : « Ce niveau ne veut pas dire arnaque : ce programme peut dépenser beaucoup sans te redemander. Si tu ne le reconnais pas, révoque. » — choix de Claude.
- `sampleScamTransaction(String wallet) → bytes` : transaction d'exemple « claim your airdrop » (jamais signable : non envoyée, affichée seulement).
- Erreurs : `FlutterError(code, message)` avec codes `rpcFailed`, `rpcRateLimited`, `invalidTransaction`, `unsupported`, `internal`.

### 5.3 Parcours
1. Écran d'accueil : réseau affiché (mainnet/devnet), état du wallet, `SeekerConnectButton`. Identité présentée au wallet (**choix de l'utilisateur**) : nom « Seeker Wallet Guard (unofficial) », adresse `https://github.com/solanachetis/seeker-wallet-guard`. Ce dépôt doit être créé et rendu public (avec l'accord de l'utilisateur) avant les tests avec le wallet.
2. Après connexion : « Mes autorisations » (liste triée du plus grave au moins grave ; vide → « aucune autorisation de dépense ouverte »), tirer pour actualiser.
3. Détail + « Révoquer » : explication en une phrase (« Ce programme peut dépenser jusqu'à … de ce jeton sans te redemander »), confirmation, signature dans le wallet, envoi, suivi ; au succès la liste est relue depuis le réseau (pas de mise à jour « optimiste »).
4. « Tester une transaction » : coller/partager du base64 → résultat ; bouton « Voir un exemple de piège ». Le wallet de référence est le wallet connecté ; sans connexion, un champ permet de taper une adresse — choix de Claude.
   - **Version de test seulement (build debug, réseau devnet)** : bouton « Créer une autorisation de test ». Une seule transaction, signée dans le wallet : crée un jeton de test, en crédite le wallet, et donne une autorisation à une adresse aléatoire. Demande un peu de SOL devnet (faucet). Absent de la version normale — choix de Claude, pour que le critère de réussite soit testable sans outil en ligne de commande.
5. Réglages : adresse RPC, langue, réseau (mainnet/devnet), à-propos (non officiel, limites).

### 5.4 Tests
- **Kotlin** : le pont contre de faux RPC/transactions ; les 14 tests du garde de `codama-kotlin` doivent continuer à passer dans l'environnement de l'app ; tests de non-régression des règles DANGER sur l'exemple de piège.
- **Dart/widgets** : liste vide, liste avec illimité, révocation réussie/refusée (`sessionClosed`)/échouée, RPC limité, analyse d'un exemple, textes FR/EN, messages « jamais sûr ».
- **Manuel sur Seeker** (par l'auteur, check-list dans `docs/`) : connexion ; en devnet, créer une autorisation de test et la voir puis la révoquer ; en mainnet, lecture seule du wallet réel et comparaison avec une source indépendante ; analyse de l'exemple de piège (rouge) et d'un simple transfert (vert/info).

## 6. Critère de réussite de la v0.1
Sur le Seeker de l'auteur : l'app se connecte en un appui ; en devnet, une autorisation créée pour le test apparaît dans la liste puis disparaît après révocation validée dans le wallet ; en mainnet, la liste du wallet réel est affichée sans erreur et sans rien signer ; l'exemple de piège donne un verdict rouge avec les 3 alertes dangereuses ; aucune clé ni jeton n'est stocké ; tous les tests automatiques passent ; un README clair dit ce que l'app fait et ne fait pas.

## 7. Laissé au constructeur
Câblage Gradle exact (sous-module, srcDir ou module inclus), versions (AGP, Kotlin, minSdk compatible avec web3-solana et le module), conception visuelle des écrans, organisation interne du code, contenu détaillé des textes, forme des tests.

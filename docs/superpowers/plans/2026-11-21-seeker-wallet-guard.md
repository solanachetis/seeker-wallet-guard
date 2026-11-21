# Garde du wallet Seeker — plan de construction

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Une app Flutter pour le Seeker qui liste les autorisations de dépense ouvertes du wallet, permet de les révoquer (signature dans le Seeker Wallet), et analyse une transaction collée avant signature, en français par défaut.

**Architecture:** Deux parties. (A) Dans le dépôt `codama-kotlin`, un paquet Kotlin/JVM `core` (RPC, compilation et lecture de transactions, autorisations, exemple de piège, autorisation de test) rejoint le garde existant, qui reçoit ses textes en français ; la démo Android passe à ce `core`. (B) L'app Flutter `seeker-wallet-guard` inclut ces sources par sous-module git + `srcDir`, les expose à Dart par un pont Pigeon, et signe avec `seeker_connect_flutter`.

**Tech Stack:** Kotlin 2.2 (JVM 21 pour `kotlin-demo`, JVM 17 dans Android), `com.solanamobile:web3-solana:0.3.1`, `kotlinx-serialization-json:1.9.0`, `kotlinx-coroutines`, Flutter 3.50.1 / Dart 3.14, Pigeon 29, `seeker_connect_flutter` (git), `shared_preferences`, `material_ui`.

**Spec:** `docs/superpowers/specs/2026-11-21-seeker-wallet-guard-design.md`

## Global Constraints

- Dépôts : `C:\Users\User\OneDrive\Bureau\Apprendre Solana\codama-kotlin` (clone de `solanachetis/codama-kotlin`, branche de travail `core-for-apps`) et `C:\Users\User\OneDrive\Bureau\Apprendre Solana\seeker-wallet-guard` (nouveau dépôt git, branche `main`).
- Les 14 tests existants de `TransactionGuardTest` et tous les autres tests de `kotlin-demo` passent **sans modification** ; la démo Android (`android-demo`, `./gradlew assembleDebug`) compile toujours.
- Le code du garde n'est jamais copié : l'app le compile depuis `third_party/codama-kotlin/kotlin-demo/src/main/kotlin` (sous-module épinglé).
- `core` est du Kotlin/JVM pur : pas d'`android.*`, pas d'`org.json` ; Base64 = `java.util.Base64` ; JSON = `kotlinx.serialization.json`.
- Transactions construites par `LegacyTransaction.compile` (contournement de `solana-mobile/web3-core#47`), jamais par `Message.Builder`.
- RPC par défaut : mainnet `https://api.mainnet-beta.solana.com`, devnet `https://api.devnet.solana.com`. Aucune clé d'API. Une adresse RPC personnalisée doit commencer par `https://`. Toutes les lectures utilisent `"commitment": "confirmed"`.
- Signature uniquement par `SeekerConnect.signTransactions`, puis envoi par `sendTransaction` RPC. Jamais `signAndSendTransactions`. Jamais de réémission automatique.
- Identité présentée au wallet : nom `Seeker Wallet Guard (unofficial)`, uri `https://github.com/solanachetis/seeker-wallet-guard`, icône `favicon.ico`.
- Chaîne Seeker Connect : `solana:mainnet` ou `solana:devnet` selon le réseau choisi (défaut mainnet).
- Aucun texte de l'app ne dit « sûr », « sans risque », « safe », « no risk ». Le verdict vert dit : « Rien de dangereux détecté parmi les règles connues » / « Nothing dangerous found among the known rules ».
- Aucune clé privée, phrase secrète ni jeton d'autorisation n'est lu, stocké ou journalisé ; l'adresse du wallet ne part qu'au RPC choisi ; pas d'analytics.
- Texte « non officiel » sur l'accueil et l'à-propos ; aucun logo Solana Mobile hors `SeekerConnectButton`.
- Licence de l'app : Apache-2.0 + `NOTICE` (attribution du code MIT de `codama-kotlin`).
- Codes d'erreur du pont : `rpcFailed`, `rpcRateLimited`, `invalidTransaction`, `unsupported`, `internal`.
- Toute action vers l'extérieur (push GitHub, création de dépôt public) attend l'accord explicite de l'utilisateur au moment de la faire.

## Review Focus

1. **RPC public limité pendant l'analyse du wallet** (beaucoup de jetons → beaucoup de lectures de mints) : on attend un message clair « serveur saturé, réessaie ou change de RPC », pas un plantage ni une liste vide trompeuse. → Task A4 (mints dédupliqués, un seul `getMultipleAccounts`) et Task B3 (`rpcRateLimited` → texte dédié).
2. **Révocation confirmée mais liste relue trop tôt** : avec la lecture par défaut (`finalized`), l'autorisation révoquée réapparaît. On attend qu'elle disparaisse. → Task A2 (`commitment: confirmed` dans chaque requête, testé).
3. **Texte collé sale** (espaces, retours à la ligne, base64 « url », vide) : on attend un nettoyage puis un message « ce n'est pas une transaction » si ça échoue, jamais une erreur technique. → Task B6.
4. **Changement de réseau alors que le wallet est connecté** : sinon « Network mismatch » + `sessionClosed`. On attend une déconnexion locale et un nouveau `configure` avec la bonne chaîne. → Task B4.
5. **Montants énormes** (u64 > 2^63, que Dart `int` ne tient pas) : on attend « illimité » et aucun débordement. → Task B2 (montant transmis en `String`) et Task B3 (formatage `BigInt`).

---

## Partie A — `codama-kotlin`

Avant la Task A1 : `cd codama-kotlin; git checkout -b core-for-apps`. Commandes de test : `cd kotlin-demo; ./gradlew test` (JDK 21) et `cd android-demo; ./gradlew assembleDebug`.

### Task A1: Textes du garde en français + seuil « illimité »

**Files:**
- Create: `kotlin-demo/src/main/kotlin/safety/GuardTexts.kt`
- Modify: `kotlin-demo/src/main/kotlin/safety/TransactionGuard.kt`
- Test: `kotlin-demo/src/test/kotlin/GuardTextsTest.kt`

**Interfaces:**
- Produces:
  - `class GuardTexts private constructor(val lang: String, private val templates: Map<String, String>) { fun t(key: String, vararg args: Any?): String; val keys: Set<String>; companion object { val EN: GuardTexts; val FR: GuardTexts; fun forLang(lang: String): GuardTexts /* "fr" → FR, sinon EN */ } }` — gabarits avec `{0}`, `{1}`…
  - `TransactionGuard.check(instructions: List<TransactionInstruction>, wallet: SolanaPublicKey, texts: GuardTexts = GuardTexts.EN): List<Alert>`
  - `TransactionGuard.UNLIMITED: ULong = 1uL shl 63` (public) : un `approve` d'un montant `>= UNLIMITED` est traité comme illimité (DANGER).

- [ ] **Step 1: Écrire les tests qui échouent**

```kotlin
class GuardTextsTest {
    private fun key(i: Int) = SolanaPublicKey(ByteArray(32) { i.toByte() })
    private val me = key(1)

    @Test fun frenchHasEveryEnglishKey() = assertEquals(GuardTexts.EN.keys, GuardTexts.FR.keys)

    @Test fun noPlaceholderLeftInAnyTemplate() {
        for (texts in listOf(GuardTexts.EN, GuardTexts.FR)) for (k in texts.keys) {
            val s = texts.t(k, "a", "b", "c", "d")
            assertFalse(Regex("\\{\\d}").containsMatchIn(s), "$k: $s")
        }
    }

    @Test fun frenchAlertsSameLevelsDifferentWords() {
        val ix = approveInstruction(key(2), key(66), me, amount = ULong.MAX_VALUE)
        val en = TransactionGuard.check(listOf(ix), me)
        val fr = TransactionGuard.check(listOf(ix), me, GuardTexts.FR)
        assertEquals(en.map { it.level }, fr.map { it.level })
        assertTrue(fr.single().message.contains("TOUS les jetons"), fr.single().message)
    }

    @Test fun nearMaxApprovalIsUnlimited() {
        val alerts = TransactionGuard.check(listOf(approveInstruction(key(2), key(66), me, amount = TransactionGuard.UNLIMITED)), me)
        assertEquals(Level.DANGER, alerts.single().level)
    }

    @Test fun neverSaysSafe() {
        val banned = Regex("\\b(safe|no risk|sûr|sans risque|aucun risque)\\b", RegexOption.IGNORE_CASE)
        for (texts in listOf(GuardTexts.EN, GuardTexts.FR)) for (k in texts.keys) assertFalse(banned.containsMatchIn(texts.t(k, "x", "x", "x", "x")), k)
    }
}
```

- [ ] **Step 2: Lancer `./gradlew test --tests GuardTextsTest`** — attendu : échec de compilation (`GuardTexts` inconnu).

- [ ] **Step 3: Implémenter `GuardTexts` et brancher le garde**

Chaque chaîne de `TransactionGuard` (messages, noms d'autorités de `authority()`, `"yours"`, `"the vault itself"`, le préfixe `"If approved, the vault: "`, `permissions()` « propose/vote/execute/no permissions », `short()` « (an address from a lookup table) ») devient une clé. Les gabarits `EN` reproduisent **exactement** les phrases actuelles (les 14 tests existants le vérifient). `texts` est passé à `checkOne` et aux fonctions privées. Le message DANGER illimité FR : « Permet à {0} de dépenser TOUS les jetons de {1}, sans limite, sans te redemander. » Les montants (`units`, `sol`) restent formatés avec un point décimal dans les deux langues. `approve()` : `amount >= UNLIMITED` → DANGER.

- [ ] **Step 4: Lancer `./gradlew test`** — attendu : tous les tests passent, dont les 14 de `TransactionGuardTest`, inchangés.

- [ ] **Step 5: Commit** — `git commit -am "Guard texts in French and English; approvals from 2^63 count as unlimited"` (ajouter les nouveaux fichiers).

### Task A2: `core` — RPC JVM et compilation de transaction

**Files:**
- Create: `kotlin-demo/src/main/kotlin/core/SolanaRpc.kt`, `kotlin-demo/src/main/kotlin/core/LegacyTransaction.kt` (contenu déplacé depuis `android-demo/.../LegacyTransaction.kt`, `LegacyTransaction` + `Base58`, paquet `core`)
- Delete: `android-demo/app/src/main/java/io/github/solanachetis/codamademo/LegacyTransaction.kt`, `.../SolanaRpc.kt`
- Modify: `kotlin-demo/build.gradle.kts` (`implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.9.0")` au lieu de `testImplementation`), `android-demo/app/build.gradle.kts` (même dépendance), `android-demo/.../SquadsDemo.kt` (imports `core.*` ; appels RPC enveloppés dans `withContext(Dispatchers.IO)`)
- Test: `kotlin-demo/src/test/kotlin/core/SolanaRpcTest.kt`

**Interfaces:**
- Produces:
  - `data class HttpReply(val status: Int, val body: String)`
  - `fun interface RpcTransport { fun post(url: String, jsonBody: String): HttpReply }` ; `object HttpTransport : RpcTransport` (HttpURLConnection, délais 15 s)
  - `class RpcException(message: String, val rateLimited: Boolean) : Exception(message)` — `rateLimited` vrai si HTTP 429 ou code JSON-RPC 429.
  - `class SolanaRpc(val endpoint: String, private val transport: RpcTransport = HttpTransport)`, fonctions **bloquantes** : `latestBlockhash(): SolanaPublicKey`, `accountData(address): ByteArray?`, `multipleAccountsData(addresses: List<SolanaPublicKey>): List<ByteArray?>` (par paquets de 100), `tokenAccounts(owner, tokenProgram): List<Pair<SolanaPublicKey, ByteArray>>`, `minimumBalanceForRentExemption(size: Int): Long`, `balance(address): Long`, `requestAirdrop(address, lamports): String`, `sendTransaction(signed: ByteArray): String` (base64, `skipPreflight=false`), `status(signature: String): String?` (« processed » | « confirmed » | « finalized » | « failed: … » | null).
  - `core.LegacyTransaction.compile(feePayer, blockhash, instructions): ByteArray`, `core.Base58.encode(bytes): String` — inchangés.

- [ ] **Step 1: Tests qui échouent** (`FakeTransport` enregistre les corps envoyés et renvoie des `HttpReply` programmées)

```kotlin
@Test fun rateLimitIsFlagged() {
    val rpc = SolanaRpc("https://x", FakeTransport(HttpReply(429, "Too many requests")))
    val e = assertFailsWith<RpcException> { rpc.latestBlockhash() }
    assertTrue(e.rateLimited)
}
@Test fun jsonRpcErrorIsNotRateLimit() {
    val e = assertFailsWith<RpcException> { rpc(reply = """{"jsonrpc":"2.0","id":1,"error":{"code":-32602,"message":"bad"}}""").latestBlockhash() }
    assertFalse(e.rateLimited); assertTrue(e.message!!.contains("bad"))
}
@Test fun readsUseConfirmedCommitment() {
    val t = FakeTransport(HttpReply(200, """{"jsonrpc":"2.0","id":1,"result":{"context":{"slot":1},"value":[]}}"""))
    SolanaRpc("https://x", t).tokenAccounts(key(1), key(2))
    assertTrue(t.bodies.single().contains("\"commitment\":\"confirmed\""))
}
@Test fun tokenAccountsDecodeBase64() { /* value: [{pubkey, account:{data:["AQID","base64"]}}] → [(pubkey, [1,2,3])] */ }
@Test fun statusMapping() { /* null value → null ; {"err":null,"confirmationStatus":"confirmed"} → "confirmed" ; {"err":{"InstructionError":[0,"Custom"]}} → startsWith("failed") */ }
@Test fun sendTransactionSendsBase64AndReturnsSignature() { /* corps contient Base64(signed) et "encoding":"base64" ; result "5abc" → "5abc" */ }
```

- [ ] **Step 2: `./gradlew test --tests 'core.*'`** — attendu : échec (paquet `core` absent).
- [ ] **Step 3: Implémenter `core/SolanaRpc.kt`, déplacer `LegacyTransaction.kt`, mettre à jour la démo Android.**
- [ ] **Step 4: `./gradlew test` (kotlin-demo) puis `./gradlew assembleDebug` (android-demo)** — attendu : tout passe, la démo compile.
- [ ] **Step 5: Commit** — « core: JVM Solana RPC with injectable transport; LegacyTransaction moved to core ».

### Task A3: `core` — lecteur de transaction (legacy et v0)

**Files:**
- Create: `kotlin-demo/src/main/kotlin/core/TransactionReader.kt`
- Test: `kotlin-demo/src/test/kotlin/core/TransactionReaderTest.kt`

**Interfaces:**
- Produces:
  - `data class ReadTransaction(val version: String /* "legacy" | "v0" */, val feePayer: SolanaPublicKey, val instructions: List<TransactionInstruction>, val usesLookupTables: Boolean)`
  - `object TransactionReader { fun read(bytes: ByteArray): ReadTransaction }` — lève `IllegalArgumentException` sur des octets invalides.

Algorithme (non déterminé par la signature) :
1. Essayer « transaction complète » : lire un shortvec `n` (1 ≤ n ≤ 127), sauter `64·n` octets, lire un message ; accepter si le message consomme exactement le reste **et** son `numRequiredSignatures == n`.
2. Sinon, lire les octets comme un message seul (doit consommer exactement tout).
3. Message : si le premier octet a le bit `0x80`, version = `octet & 0x7F` (seul 0 accepté → « v0 », sinon `IllegalArgumentException("unsupported version")`), puis en-tête ; sinon « legacy ». En-tête 3 octets, clés (shortvec + 32·k), blockhash 32, instructions (shortvec ; index programme u8, comptes shortvec + u8, données shortvec + octets), puis pour v0 les tables (shortvec ; clé 32, index écrits shortvec+u8, index lus shortvec+u8).
4. Comptes chargés depuis une table : `AccountMeta(VaultMessage.FROM_LOOKUP_TABLE, false, writable)` (écrits d'abord, puis lus, comme sur la chaîne) ; `usesLookupTables = true`. Index hors limites → `IllegalArgumentException`.
5. Drapeaux signer/writable des clés statiques calculés depuis l'en-tête.

- [ ] **Step 1: Tests qui échouent**

```kotlin
@Test fun legacyRoundTripFromCompile() {
    val ixs = listOf(revokeInstruction(key(2), me), approveInstruction(key(3), key(66), me, amount = 5uL))
    val bytes = LegacyTransaction.compile(me, key(9), ixs)
    val read = TransactionReader.read(bytes)
    assertEquals("legacy", read.version); assertEquals(me.base58(), read.feePayer.base58())
    assertEquals(ixs.map { it.data.toList() }, read.instructions.map { it.data.toList() })
    assertEquals(ixs.map { ix -> ix.accounts.map { it.publicKey.base58() } }, read.instructions.map { ix -> ix.accounts.map { it.publicKey.base58() } })
}
@Test fun messageAloneIsAccepted() { /* compile → retirer shortvec(1) + 64 octets → read() donne les mêmes instructions */ }
@Test fun guardSeesTheSameAlertsAfterReading() { /* check(read(compile(ixs)).instructions) == check(ixs) */ }
@Test fun v0WithLookupTableMarksUnresolvedAccounts() { /* message v0 écrit à la main : 1 instruction transfer dont la destination vient d'une table → usesLookupTables, compte == FROM_LOOKUP_TABLE, writable */ }
@Test fun garbageIsRejected() { assertFailsWith<IllegalArgumentException> { TransactionReader.read(byteArrayOf(1, 2, 3)) } }
@Test fun trailingBytesAreRejected() { assertFailsWith<IllegalArgumentException> { TransactionReader.read(LegacyTransaction.compile(me, key(9), listOf(revokeInstruction(key(2), me))) + byteArrayOf(0)) } }
@Test fun unknownVersionIsRejected() { /* premier octet du message 0x81 → IllegalArgumentException */ }
```

- [ ] **Step 2: Lancer** — échec attendu. **Step 3: Implémenter.** **Step 4: `./gradlew test`** — tout passe.
- [ ] **Step 5: Commit** — « core: TransactionReader reads legacy and v0 transactions or messages ».

### Task A4: `core` — autorisations, révocation, exemple de piège, autorisation de test

**Files:**
- Create: `kotlin-demo/src/main/kotlin/core/WalletHealth.kt`, `core/ExampleScam.kt`, `core/DevnetTestApproval.kt`
- Modify: `android-demo/.../SquadsDemo.kt` (`openPermissions`, `revokeFor`, `scanExampleScam` délèguent à `core` ; `OpenPermission` vient de `core`)
- Test: `kotlin-demo/src/test/kotlin/core/WalletHealthTest.kt`, `core/ExampleScamTest.kt`, `core/DevnetTestApprovalTest.kt`

**Interfaces:**
- Consumes: `SolanaRpc`, `LegacyTransaction`, `TransactionGuard.check(…, texts)`, `GuardTexts`.
- Produces:
  - `data class OpenPermission(val account: SolanaPublicKey, val tokenProgram: SolanaPublicKey, val mint: SolanaPublicKey, val delegate: SolanaPublicKey, val delegatedAmount: ULong, val decimals: Int?)` avec `val unlimited: Boolean get() = delegatedAmount >= TransactionGuard.UNLIMITED`
  - `class WalletHealth(private val rpc: SolanaRpc)` :
    - `fun openPermissions(owner: SolanaPublicKey): List<OpenPermission>` — Token puis Token-2022 ; garde seulement délégué non nul, `delegatedAmount > 0`, propriétaire == owner ; décimales lues en **un** `multipleAccountsData` sur les mints dédupliqués.
    - `fun rate(p: OpenPermission, owner: SolanaPublicKey, texts: GuardTexts): Alert` — garde appliqué à une instruction fictive : `approveCheckedInstruction(p.account, p.mint, p.delegate, owner, p.delegatedAmount, p.decimals)` si décimales connues, sinon `approveInstruction(...)`, `programId = p.tokenProgram` ; renvoie l'unique alerte.
    - `fun revokeTransaction(owner: SolanaPublicKey, tokenAccount: SolanaPublicKey, tokenProgram: SolanaPublicKey): ByteArray` — `revokeInstruction(source = tokenAccount, owner = owner, programId = tokenProgram)` compilée avec `rpc.latestBlockhash()`, payeur = owner, signatures vides.
  - `object ExampleScam { fun transaction(owner: SolanaPublicKey): ByteArray }` — les 4 instructions de l'actuel `scanExampleScam` (frais 0,001 SOL, `approve` illimité USDC, `setAuthority` ACCOUNT_OWNER, `assign`), compilées avec un blockhash nul (`SolanaPublicKey(ByteArray(32))`) : jamais envoyable.
  - `object DevnetTestApproval { fun instructions(owner: SolanaPublicKey, rentMint: Long, rentAccount: Long, suffix: String, delegate: SolanaPublicKey): List<TransactionInstruction>; fun transaction(rpc: SolanaRpc, owner: SolanaPublicKey): ByteArray }` — 6 instructions, seul `owner` signe :
    1. `createAccountWithSeed` système (index 3, encodé à la main : base, graine, lamports u64, taille u64, propriétaire) pour le mint, graine `"swg-mint-$suffix"`, taille 82, propriétaire Token ;
    2. `initializeMint2Instruction(mint, decimals = 6, mintAuthority = owner, freezeAuthority = null)` ;
    3. `createAccountWithSeed` pour le compte, graine `"swg-acct-$suffix"`, taille 165 ;
    4. `initializeAccount3Instruction(account, mint, owner)` ;
    5. `mintToInstruction(mint, account, owner, 1_000_000_000uL)` ;
    6. `approveInstruction(account, delegate, owner, ULong.MAX_VALUE)`.
    Adresse avec graine = `sha256(base ‖ graine ‖ programme)` (`MessageDigest`). `transaction()` : `suffix` = 8 caractères aléatoires `[a-z0-9]`, `delegate` = 32 octets `SecureRandom`, loyers via `minimumBalanceForRentExemption`.

- [ ] **Step 1: Tests qui échouent** (`FakeTransport` routé par méthode JSON-RPC)

```kotlin
@Test fun keepsOnlyOpenPermissionsOfTheOwner() { /* 4 comptes Token : sans délégué ; délégué montant 0 ; autre propriétaire ; délégué 2_500_000 → 1 résultat, decimals 6 */ }
@Test fun mintsAreReadOnceForAllAccounts() { /* 3 comptes du même mint → transport.bodies.count { "getMultipleAccounts" in it } == 1 et aucun getAccountInfo */ }
@Test fun unlimitedFlagAndDangerRating() { /* delegatedAmount = ULong.MAX_VALUE → unlimited && rate(...).level == DANGER ; 2_500_000 dec 6 → WARNING, message contient "2.5" */ }
@Test fun ratingIsInFrenchWhenAsked() { /* rate(p, owner, GuardTexts.FR).message contient "TOUS les jetons" */ }
@Test fun revokeTransactionReadsBackAsOneRevoke() {
    val tx = WalletHealth(rpcWithBlockhash).revokeTransaction(me, key(2), SolanaPublicKey.from("TokenzQdBNbLqP5VEhdkAS6EPFLC1PHnBqCXEpPxuEb"))
    val read = TransactionReader.read(tx)
    assertEquals(me.base58(), read.feePayer.base58())
    assertEquals(Level.INFO, TransactionGuard.check(read.instructions, me).single().level)
    assertEquals("TokenzQdBNbLqP5VEhdkAS6EPFLC1PHnBqCXEpPxuEb", read.instructions.single().programId.base58())
}
@Test fun exampleScamHasThreeDangers() {
    val alerts = TransactionGuard.check(TransactionReader.read(ExampleScam.transaction(me)).instructions, me)
    assertEquals(3, alerts.count { it.level == Level.DANGER }); assertEquals(Level.DANGER, TransactionGuard.verdict(alerts))
}
@Test fun testApprovalOnlyOwnerSigns() { /* instructions(...) : 6 ; seuls comptes signataires == owner ; dernière = approve MAX ; adresse du mint == createWithSeed attendu (vecteur calculé à la main dans le test) */ }
```

- [ ] **Step 2: Lancer** — échec attendu. **Step 3: Implémenter, puis brancher `SquadsDemo`.** **Step 4: `./gradlew test` puis `assembleDebug` de la démo** — tout passe.
- [ ] **Step 5: Commit** — « core: wallet health, revoke transaction, example scam and devnet test approval ».

### Task A5: Documentation, fusion, publication de `codama-kotlin`

**Files:** Modify: `README.md` (section « Reusable core » : contenu du paquet `core`, `GuardTexts.FR`, comment l'inclure par `srcDir`).

- [ ] **Step 1:** Écrire la section README.
- [ ] **Step 2:** `./gradlew test` (kotlin-demo) et `./gradlew assembleDebug` (android-demo) — tout passe.
- [ ] **Step 3:** Commit, `git checkout main; git merge --no-ff core-for-apps`.
- [ ] **Step 4:** **Demander l'accord de l'utilisateur**, puis `git push origin main`. Noter le hash du commit : c'est celui qu'épingle l'app (Task B1).

---

## Partie B — app `seeker-wallet-guard`

Commandes de test : `flutter test` (racine) ; `cd android; ./gradlew :app:testDebugUnitTest` ; `flutter build apk --debug`.

### Task B1: Squelette de l'app et câblage du garde

**Files:**
- Create: projet Flutter (`flutter create --org io.github.solanachetis --project-name seeker_wallet_guard --platforms android .`), `.gitmodules` + `third_party/codama-kotlin` (sous-module, commit de A5), `LICENSE` (Apache-2.0), `NOTICE`, `android/app/src/main/res/xml/data_extraction_rules.xml`, `backup_rules.xml` (exclusion de `SeekerConnectAuthorizationCache.xml`, comme le README du module), `android/app/src/test/kotlin/io/github/solanachetis/seeker_wallet_guard/GuardWiringTest.kt`
- Modify: `pubspec.yaml`, `android/app/build.gradle.kts`, `AndroidManifest.xml`, `MainActivity.kt`

Contenu :
- `pubspec.yaml` : `seeker_connect_flutter: {git: {url: https://github.com/solanachetis/seeker-connect-flutter.git, ref: 5cf3a18}}`, `shared_preferences`, `material_ui` ; dev : `pigeon: ^29.0.1`, `flutter_lints`.
- `build.gradle.kts` : `minSdk = 31`, `sourceSets["main"].java.srcDir("../../third_party/codama-kotlin/kotlin-demo/src/main/kotlin")`, dépendances `com.solanamobile:web3-solana:0.3.1`, `org.jetbrains.kotlinx:kotlinx-serialization-json:1.9.0`, `org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2` ; test : `junit:junit:4.13.2`, `org.jetbrains.kotlin:kotlin-test`, `kotlinx-coroutines-test`. `buildFeatures { buildConfig = true }`.
- Manifeste : `INTERNET`, `android:label="Seeker Wallet Guard (unofficial)"`, règles de sauvegarde, filtre d'intention `ACTION_SEND` `text/plain` sur `MainActivity`.
- `MainActivity : FlutterFragmentActivity()`.

- [ ] **Step 1:** Test `GuardWiringTest.exampleScamIsRedInsideTheApp()` : `TransactionGuard.verdict(TransactionGuard.check(TransactionReader.read(ExampleScam.transaction(key)).instructions, key)) == Level.DANGER`.
- [ ] **Step 2:** `./gradlew :app:testDebugUnitTest` — passe (prouve le `srcDir`). `flutter build apk --debug` — réussit.
- [ ] **Step 3:** `git init`, commit « Scaffold Seeker Wallet Guard with codama-kotlin core ».

### Task B2: Pont Pigeon et implémentation Kotlin

**Files:**
- Create: `pigeon/guard_api.dart` → génère `lib/src/bridge/guard_api.g.dart` et `android/app/src/main/kotlin/io/github/solanachetis/seeker_wallet_guard/GuardApi.g.kt` (paquet `io.github.solanachetis.seeker_wallet_guard`) ; `.../GuardBridge.kt` ; `.../SharedText.kt`
- Modify: `MainActivity.kt` (`configureFlutterEngine` : `GuardHostApi.setUp(messenger, GuardBridge(...))` ; `onCreate`/`onNewIntent` mémorisent `EXTRA_TEXT` d'un `ACTION_SEND`)
- Test: `android/app/src/test/kotlin/.../GuardBridgeTest.kt`

**Interfaces:**
- Produces (Pigeon, toutes `@async`, côté Kotlin `suspend`) :
  - `class ApprovalMsg { String tokenAccount, mint, tokenProgram, delegate; String amount /* u64 en décimal */; int? decimals; bool unlimited; String level /* INFO|UNCHECKED|WARNING|DANGER */; String message; }`
  - `class AlertMsg { String level; String message; int instruction; }`
  - `class CheckResultMsg { List<AlertMsg> alerts; String? verdict; String feePayer; String version; bool usesLookupTables; }`
  - `@HostApi() abstract class GuardHostApi`:
    - `List<ApprovalMsg> scanApprovals(String owner, String rpcUrl, String lang)` — trié DANGER → INFO ;
    - `Uint8List buildRevoke(String owner, String tokenAccount, String tokenProgram, String rpcUrl)` ;
    - `String sendSigned(Uint8List signedTx, String rpcUrl)` ;
    - `String? signatureStatus(String signature, String rpcUrl)` ;
    - `CheckResultMsg checkTransaction(Uint8List tx, String wallet, String lang)` — si `usesLookupTables`, ajoute une alerte `UNCHECKED` (instruction −1) « certains comptes viennent de tables d'adresses non lues » ; si `feePayer != wallet`, ajoute une alerte `INFO` (instruction −1) « payée par {adresse courte} » ;
    - `Uint8List sampleScamTransaction(String wallet)` ;
    - `Uint8List createTestApproval(String owner, String rpcUrl)` — `unsupported` si `!BuildConfig.DEBUG` ou si `rpcUrl` ne contient pas `devnet` ;
    - `String? takeSharedText()` — renvoie puis efface le texte partagé.
  - `class GuardBridge(rpcFactory: (String) -> SolanaRpc, isDebug: Boolean, sharedText: SharedText) : GuardHostApi` — travail sur `Dispatchers.IO` ; erreurs → `FlutterError` : `RpcException(rateLimited)` → `rpcRateLimited`, autre `RpcException`/`IOException` → `rpcFailed`, `IllegalArgumentException` (lecture) → `invalidTransaction`, adresse base58 invalide → `invalidTransaction`, sinon `internal` (message sans donnée privée).

- [ ] **Step 1: Tests qui échouent** (`GuardBridge` avec un `FakeTransport`, `runTest`)

```kotlin
@Test fun scanReturnsDecimalStringAmountsSortedBySeverity() { /* 2 autorisations : 5 (WARNING) puis MAX (DANGER) → [DANGER, WARNING] ; amount == "18446744073709551615" ; unlimited */ }
@Test fun rateLimitBecomesRpcRateLimited() { /* 429 → FlutterError.code == "rpcRateLimited" */ }
@Test fun invalidBytesBecomeInvalidTransaction() { /* checkTransaction(byteArrayOf(1,2,3)) → "invalidTransaction" */ }
@Test fun checkAddsFeePayerInfoWhenNotTheWallet() { /* tx payée par key(5), wallet key(1) → une alerte INFO instruction -1 */ }
@Test fun checkInFrench() { /* sampleScam + lang "fr" → verdict "DANGER", 3 messages DANGER en français */ }
@Test fun testApprovalRefusedOutsideDebugOrDevnet() { /* isDebug=false → "unsupported" ; isDebug=true + mainnet url → "unsupported" */ }
@Test fun sharedTextIsTakenOnce() { /* set("abc") → takeSharedText() == "abc", puis null */ }
```

- [ ] **Step 2:** `dart run pigeon --input pigeon/guard_api.dart`, lancer les tests — échec attendu. **Step 3:** Implémenter. **Step 4:** `./gradlew :app:testDebugUnitTest` — passe.
- [ ] **Step 5: Commit** — « Pigeon bridge to the codama-kotlin core ».

### Task B3: Couche Dart — dépôt, erreurs, montants, réglages, révocation

**Files:**
- Create: `lib/src/guard_repository.dart`, `lib/src/amounts.dart`, `lib/src/settings.dart`, `lib/src/wallet_signer.dart`, `lib/src/revoke_flow.dart`
- Test: `test/amounts_test.dart`, `test/settings_test.dart`, `test/revoke_flow_test.dart`, `test/guard_repository_test.dart`

**Interfaces:**
- Consumes: `GuardHostApi` (B2), `SeekerConnect` (module).
- Produces:
  - `enum GuardErrorCode { rpcFailed, rpcRateLimited, invalidTransaction, unsupported, internal }` ; `class GuardException implements Exception { final GuardErrorCode code; final String? message; }` (code inconnu → `internal`)
  - `class GuardRepository { GuardRepository([GuardHostApi? api]); … mêmes méthodes que GuardHostApi, PlatformException → GuardException }`
  - `String formatAmount(String raw, int? decimals, {required bool unlimited, required String lang})` — `unlimited` → « illimité »/« unlimited » ; sinon `BigInt`, point (EN) ou virgule (FR) décimale, zéros finaux retirés ; `decimals == null` → « {raw} unités de base »/« {raw} base units ».
  - `enum SolanaNetwork { mainnet, devnet }` avec `chain` (`solana:mainnet`/`solana:devnet`) et `defaultRpc` ; `class AppSettings { SolanaNetwork network; String? customRpc; String lang; String get rpcUrl; }` ; `class SettingsStore { Future<AppSettings> load(); Future<void> save(AppSettings); }` (`shared_preferences`, défauts mainnet / RPC public / `fr`) ; `bool isValidRpcUrl(String)` (`https://` + hôte non vide).
  - `abstract class WalletSigner { Future<Uint8List> signOne(Uint8List tx); }` ; `class SeekerConnectSigner implements WalletSigner` (appelle `SeekerConnect.signTransactions([tx]).first`).
  - `sealed class RevokeOutcome` : `RevokeConfirmed(signature)`, `RevokeNotSigned()`, `RevokeFailed(String reason)`, `RevokePending(signature)`.
  - `class RevokeFlow { RevokeFlow(repo, signer, {Duration poll = 1s, int maxPolls = 30, Future<void> Function(Duration)? sleep}); Future<RevokeOutcome> run({owner, tokenAccount, tokenProgram, rpcUrl}); }` — construit → signe → envoie une seule fois → interroge `signatureStatus` jusqu'à `confirmed`/`finalized` (→ `RevokeConfirmed`), `failed…` (→ `RevokeFailed`) ou `maxPolls` (→ `RevokePending`, jamais de renvoi). `SeekerConnectException` `sessionClosed`/`requestDeclined`/`cancelled` → `RevokeNotSigned` ; autre code → `RevokeFailed`.

- [ ] **Step 1: Tests qui échouent**

```dart
test('unlimited', () => expect(formatAmount('18446744073709551615', 6, unlimited: true, lang: 'fr'), 'illimité'));
test('french decimals', () => expect(formatAmount('2500000', 6, unlimited: false, lang: 'fr'), '2,5'));
test('english decimals', () => expect(formatAmount('2500000', 6, unlimited: false, lang: 'en'), '2.5'));
test('no decimals', () => expect(formatAmount('42', null, unlimited: false, lang: 'en'), '42 base units'));
test('rpc url must be https', () { expect(isValidRpcUrl('http://x'), isFalse); expect(isValidRpcUrl('https://'), isFalse); expect(isValidRpcUrl('https://rpc.example'), isTrue); });
test('defaults', () async { /* SharedPreferences.setMockInitialValues({}) → mainnet, rpcUrl == 'https://api.mainnet-beta.solana.com', lang 'fr' */ });
test('confirmed after polling', () async { /* statuts null, 'processed', 'confirmed' → RevokeConfirmed, sendSigned appelé 1 fois */ });
test('session closed means not signed and nothing sent', () async { /* signer lance SeekerConnectException(sessionClosed) → RevokeNotSigned ; sendSigned jamais appelé */ });
test('timeout is pending, never resent', () async { /* statuts toujours null, maxPolls 3 → RevokePending ; sendSigned appelé 1 fois */ });
test('on-chain failure', () async { /* 'failed: …' → RevokeFailed */ });
test('platform error mapped', () async { /* PlatformException(code: 'rpcRateLimited') → GuardException(rpcRateLimited) ; code 'zzz' → internal */ });
```

- [ ] **Step 2:** `flutter test` — échec. **Step 3:** Implémenter. **Step 4:** `flutter test` — passe. **Step 5:** Commit « Dart layer: repository, amounts, settings, revoke flow ».

### Task B4: Textes, accueil, réglages, réseau

**Files:**
- Create: `lib/src/strings.dart`, `lib/src/app.dart`, `lib/src/screens/home_screen.dart`, `lib/src/screens/settings_screen.dart`, `lib/main.dart`
- Test: `test/strings_test.dart`, `test/home_screen_test.dart`, `test/settings_screen_test.dart`

**Interfaces:**
- Produces:
  - `class AppStrings { static AppStrings of(String lang); … }` (FR et EN, mêmes champs) ; `SeekerConnectStrings.fr` pour les cartes du module quand `lang == 'fr'`.
  - `class AppController extends ChangeNotifier { AppSettings settings; SeekerAuthorization? authorization; Future<void> changeNetwork(SolanaNetwork); Future<void> changeLang(String); Future<void> setCustomRpc(String?); }` — `changeNetwork` : `SeekerConnect.disconnect()` (sans révocation) puis `SeekerConnect.configure` avec la nouvelle chaîne, puis sauvegarde.
  - `main()` : charge les réglages, `configure` (identité des Global Constraints), `restore()`, lance `SeekerWalletGuardApp`.
- Accueil : nom de l'app + « non officiel », réseau en cours (« Mainnet »/« Devnet ») avec le rappel « Mets ton Seeker Wallet sur le même réseau », `SeekerConnectButton` si non connecté, sinon adresse courte + boutons « Mes autorisations », « Tester une transaction », « Réglages », « Se déconnecter ».
- Réglages : réseau, langue, RPC (champ refusé si `!isValidRpcUrl`, bouton « Par défaut »), à-propos (non officiel, ce que l'app ne peut pas faire : voir les demandes de signature des autres apps).

- [ ] **Step 1: Tests qui échouent**

```dart
test('fr and en have no empty string and never say safe', () { /* toutes les valeurs non vides ; regex \b(sûr|sans risque|aucun risque|safe|no risk)\b absente */ });
testWidgets('home shows network, unofficial notice and connect button when disconnected', (t) async { ... });
testWidgets('changing network disconnects and reconfigures with the new chain', (t) async { /* FakeWalletSession : disconnect appelé, puis configure(SolanaNetwork.devnet) */ });
testWidgets('invalid rpc url is refused', (t) async { /* saisir 'http://x' → message d’erreur, réglage inchangé */ });
```

Le module n'exporte pas sa plateforme : `AppController` reçoit donc une interface `abstract class WalletSession { Future<void> configure(SolanaNetwork network); Future<SeekerAuthorization?> restore(); Future<SeekerAuthorization> connect(); Future<void> disconnect(); }` (fichier `lib/src/wallet_session.dart`), implémentée par `SeekerConnectSession` (appels `SeekerConnect.*`, identité des Global Constraints) et par un faux dans les tests. `main()` passe par `SeekerConnectSession`.

- [ ] **Step 2–4:** échec, implémenter, `flutter test` passe. **Step 5:** Commit « Home and settings screens, French by default ».

### Task B5: Autorisations et révocation

**Files:**
- Create: `lib/src/screens/approvals_screen.dart`, `lib/src/screens/approval_detail_screen.dart`, `lib/src/level_style.dart`
- Test: `test/approvals_screen_test.dart`, `test/approval_detail_screen_test.dart`

**Interfaces:**
- Consumes: `GuardRepository.scanApprovals`, `RevokeFlow`, `formatAmount`, `AppStrings`.
- Produces: `LevelStyle levelStyle(String? level)` — `null`/`INFO` vert, `UNCHECKED` orange (« illisible »), `WARNING` orange, `DANGER` rouge.
- Liste : tirer pour actualiser ; vide → « Aucune autorisation de dépense ouverte » ; chaque ligne : jeton (mint court), délégué court, montant (`formatAmount`), pastille de niveau ; erreurs : `rpcRateLimited` → « Le serveur est saturé. Réessaie dans un moment ou change de serveur dans les réglages. », `rpcFailed` → « Impossible de lire le réseau. »
- Détail : phrase « Ce programme peut dépenser jusqu'à {montant} de ce jeton sans te redemander. » + message du garde + phrase « Ce niveau ne veut pas dire arnaque… » ; bouton « Révoquer » → confirmation → `RevokeFlow.run` → selon le résultat : confirmé (« Autorisation révoquée ») puis relecture de la liste depuis le réseau ; `RevokeNotSigned` → « Pas signé : rien n'a changé » ; `RevokePending` → « Envoyée, pas encore confirmée. Vérifie plus tard avant de réessayer. » + signature ; `RevokeFailed` → raison. Pas de retrait « optimiste » de la ligne.

- [ ] **Step 1: Tests qui échouent** — `empty list message`, `unlimited row shows illimité and red`, `rate limited shows saturated message`, `revoke confirmed rescans from network` (faux dépôt : 2ᵉ scan vide → liste vide, `scanApprovals` appelé 2 fois), `revoke not signed keeps the row`, `revoke pending shows check-later and no retry button`.
- [ ] **Step 2–4:** échec, implémenter, `flutter test` passe. **Step 5:** Commit « Approvals list and revoke ».

### Task B6: Tester une transaction

**Files:**
- Create: `lib/src/screens/check_screen.dart`, `lib/src/paste.dart`
- Test: `test/paste_test.dart`, `test/check_screen_test.dart`

**Interfaces:**
- Produces: `Uint8List? decodePastedTransaction(String text)` — retire espaces et retours à la ligne, convertit `-`/`_` en `+`/`/`, complète le remplissage `=`, décode ; `null` si vide ou invalide.
- Écran : zone de texte + « Coller » ; au lancement et au retour au premier plan, `takeSharedText()` pré-remplit la zone et lance l'analyse ; wallet de référence = wallet connecté, sinon champ d'adresse ; bouton « Voir un exemple de piège » (`sampleScamTransaction` puis analyse, bandeau « Exemple : ne jamais signer ça ») ; résultat : verdict (couleur + phrase : DANGER « Dangereux », WARNING « À vérifier », UNCHECKED « Programme illisible : impossible de dire ce qu'il fait », INFO/aucune alerte « Rien de dangereux détecté parmi les règles connues »), puis alertes par instruction (« Instruction n », les alertes −1 en tête).

- [ ] **Step 1: Tests qui échouent** — `decode trims whitespace and newlines`, `decode accepts url-safe base64 without padding`, `decode returns null for empty or garbage`, `invalid paste shows not-a-transaction message without calling the bridge`, `sample scam shows red verdict and three dangers`, `no alerts shows nothing-dangerous wording, never safe`, `shared text is analysed on open`, `without wallet asks for an address`.
- [ ] **Step 2–4:** échec, implémenter, `flutter test` passe. **Step 5:** Commit « Transaction check screen with example scam and share intent ».

### Task B7: Autorisation de test (version debug, devnet)

**Files:**
- Modify: `lib/src/screens/approvals_screen.dart`
- Test: `test/approvals_screen_test.dart`

- [ ] **Step 1: Tests qui échouent** — `test approval button only in debug on devnet` (paramètre `showTestTools` = `kDebugMode && network == devnet` injecté ; absent en mainnet), `test approval flow signs, sends, then rescans` (faux dépôt + faux signataire : `createTestApproval` → `signOne` → `sendSigned` → statut confirmé → `scanApprovals` rappelé).
- [ ] **Step 2:** Implémenter : bouton « Créer une autorisation de test » avec la mention « Devnet seulement : demande un peu de SOL devnet ». Même suivi de statut que `RevokeFlow` (réutiliser sa boucle d'interrogation via une méthode `RevokeFlow.signSendAndWait(Uint8List unsigned, String rpcUrl)` extraite).
- [ ] **Step 3:** `flutter test` passe. **Step 4:** Commit « Debug-only devnet test approval ».

### Task B8: Documentation, vérification complète, tests sur le Seeker

**Files:**
- Create: `README.md` (ce que l'app fait et ne fait pas, non officiel, limites du garde, réseau à aligner, RPC public limité, licence), `docs/SEEKER_TEST_CHECKLIST.md`

- [ ] **Step 1:** README et check-list (connexion ; en devnet : SOL devnet, créer l'autorisation de test, la voir en rouge « illimité », la révoquer dans le wallet, la voir disparaître ; refuser une révocation avec la croix → « Pas signé » ; mainnet : liste du wallet réel sans rien signer, comparée à une source indépendante ; exemple de piège rouge avec 3 alertes dangereuses ; un simple transfert SOL collé → vert/info ; partage d'un texte depuis une autre app ; changement de réseau).
- [ ] **Step 2:** Vérification : `flutter analyze` (0 problème), `flutter test`, `./gradlew :app:testDebugUnitTest`, `flutter build apk --debug` — tout passe.
- [ ] **Step 3:** Commit « README and Seeker test checklist ».
- [ ] **Step 4:** **Avec l'accord de l'utilisateur** : créer le dépôt public `solanachetis/seeker-wallet-guard` et pousser `main` (l'adresse d'identité doit exister avant les tests avec le wallet). Vérifier avant l'envoi qu'aucune adresse de wallet, aucun nom `.skr` ni e-mail n'est dans le dépôt.
- [ ] **Step 5:** L'utilisateur installe l'APK debug sur son Seeker et suit la check-list ; consigner les résultats dans la check-list et commit.

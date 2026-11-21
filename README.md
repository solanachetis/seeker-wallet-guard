# Seeker Wallet Guard

> **Unofficial community app for the Solana Seeker.** Not affiliated with, endorsed by, or maintained by Solana Mobile.

See what can empty your wallet, in plain words, and close it. French by default, English included.

- **My spending permissions**: every token account of your wallet (Token and Token-2022) that gave someone a spending permission, with the allowed amount ("unlimited" when it is), the spender, and a level (information / check this / dangerous).
- **Revoke**: one button per permission. The app builds the transaction, your **Seeker Wallet asks you to sign it**, then the app sends it and waits for the network. It never resends on its own.
- **Check a transaction**: paste (or share from another app) the transaction a site asks you to sign, in base64, and see what each instruction would do. An example "claim your airdrop" trap shows what a drainer looks like.
- **Settings**: network (mainnet by default, devnet for tests), language, your own RPC server.

## What it does not do

- **It cannot see other apps' signing requests.** Only the wallet can. To check a transaction before signing, paste it into the app.
- **It never says "safe".** The best it says is "nothing dangerous found among the known rules". A program it cannot read is shown as unreadable, never as fine.
- A high level does **not** mean scam: a real DeFi protocol with an unlimited permission is shown as dangerous too, because it can spend everything without asking again. Revoke what you don't recognize.
- It never reads, stores or logs your keys, seed phrase or the wallet's authorization token. Your address is only sent to the RPC server you chose. No analytics.
- No background monitoring, no sending funds, no swaps, no prices.

## Good to know

- **Your Seeker Wallet must be on the same network as the app**, or it shows *Network mismatch* and closes the request. The home screen reminds you which network the app uses.
- The Seeker Wallet has no "reject" button: closing its sheet with × means "not signed", and nothing is sent.
- The default RPC server is Solana's public one: free, no key, but rate limited. If it says the server is busy, wait or set your own server in Settings.

## How it is built

- Flutter UI (`lib/`), Android only.
- The checks, the account reading and the transactions are Kotlin, from [codama-kotlin](https://github.com/solanachetis/codama-kotlin) (`third_party/codama-kotlin`, a pinned git submodule, compiled into the app as is): the transaction guard (`safety/`) and its reusable core (`core/`).
- Dart ↔ Kotlin through [Pigeon](https://pub.dev/packages/pigeon) (`pigeon/guard_api.dart`).
- Wallet connection and signing through [seeker_connect_flutter](https://github.com/solanachetis/seeker-connect-flutter) ("Connect with Seeker").

```sh
git clone --recurse-submodules https://github.com/solanachetis/seeker-wallet-guard.git
cd seeker-wallet-guard
flutter pub get
flutter test                                   # Dart and widget tests
cd android && ./gradlew :app:testDebugUnitTest # Kotlin bridge tests
cd .. && flutter build apk --debug
```

On Windows, `flutter pub get` may need Git long paths (`git config --global core.longpaths true`).

Debug builds on devnet show a **Create a test permission** button (needs a little devnet SOL): it creates a test token and an unlimited permission on it, so you can try revoking without touching real funds. Release builds never show it.

## License

Apache-2.0. See `LICENSE` and `NOTICE` (includes the MIT notice of codama-kotlin). "Seeker" and the Seeker marks are trademarks of Solana Mobile Inc.

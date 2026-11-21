package io.github.solanachetis.seeker_wallet_guard

import com.solana.publickey.SolanaPublicKey
import core.DevnetTestApproval
import core.ExampleScam
import core.RpcException
import core.SolanaRpc
import core.TransactionReader
import core.WalletHealth
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import safety.GuardTexts
import safety.Level
import safety.TransactionGuard
import java.io.IOException

/**
 * Implements the Pigeon host API with the codama-kotlin core. Every call runs on [io]; every failure reaches Dart
 * as a [FlutterError] whose code is one of: rpcFailed, rpcRateLimited, invalidTransaction, unsupported, internal.
 * Nothing here reads, stores or logs keys or wallet tokens; the wallet address only goes to the chosen RPC server.
 */
class GuardBridge(
    private val rpcFactory: (String) -> SolanaRpc,
    private val isDebug: Boolean,
    private val sharedText: SharedText,
    private val io: CoroutineDispatcher = Dispatchers.IO,
) : GuardHostApi {

    private suspend fun <T> guarded(block: suspend () -> T): T = try {
        withContext(io) { block() }
    } catch (e: FlutterError) {
        throw e
    } catch (e: CancellationException) {
        throw e
    } catch (e: RpcException) {
        throw FlutterError(if (e.rateLimited) "rpcRateLimited" else "rpcFailed", e.message)
    } catch (e: IOException) {
        throw FlutterError("rpcFailed", e::class.simpleName)
    } catch (e: IllegalArgumentException) {
        throw FlutterError("invalidTransaction", e.message)
    } catch (e: Throwable) {
        throw FlutterError("internal", e::class.simpleName)
    }

    private fun address(base58: String): SolanaPublicKey {
        val key = runCatching { SolanaPublicKey.from(base58.trim()) }.getOrNull()
        require(key != null && key.bytes.size == 32) { "not a Solana address" }
        return key
    }

    private fun short(k: SolanaPublicKey) = k.base58().let { "${it.take(4)}…${it.takeLast(4)}" }

    override suspend fun scanApprovals(owner: String, rpcUrl: String, lang: String): List<ApprovalMsg> = guarded {
        val me = address(owner)
        val health = WalletHealth(rpcFactory(rpcUrl))
        val texts = GuardTexts.forLang(lang)
        health.openPermissions(me)
            .map { p -> p to health.rate(p, me, texts) }
            .sortedByDescending { (_, alert) -> alert.level.ordinal }
            .map { (p, alert) ->
                ApprovalMsg(
                    tokenAccount = p.account.base58(),
                    mint = p.mint.base58(),
                    tokenProgram = p.tokenProgram.base58(),
                    delegate = p.delegate.base58(),
                    amount = p.delegatedAmount.toString(),
                    decimals = p.decimals?.toLong(),
                    unlimited = p.unlimited,
                    level = alert.level.name,
                    message = alert.message,
                )
            }
    }

    override suspend fun buildRevoke(owner: String, tokenAccount: String, tokenProgram: String, rpcUrl: String): ByteArray = guarded {
        WalletHealth(rpcFactory(rpcUrl)).revokeTransaction(address(owner), address(tokenAccount), address(tokenProgram))
    }

    override suspend fun sendSigned(signedTx: ByteArray, rpcUrl: String): String = guarded { rpcFactory(rpcUrl).sendTransaction(signedTx) }

    override suspend fun signatureStatus(signature: String, rpcUrl: String): String? = guarded { rpcFactory(rpcUrl).status(signature) }

    override suspend fun checkTransaction(tx: ByteArray, wallet: String, lang: String): CheckResultMsg = guarded {
        val me = address(wallet)
        val read = TransactionReader.read(tx)
        val texts = GuardTexts.forLang(lang)
        val fr = texts.lang == "fr"
        val notes = buildList {
            if (read.usesLookupTables) add(
                AlertMsg(
                    Level.UNCHECKED.name,
                    if (fr) "Certains comptes viennent de tables d'adresses que cette app ne lit pas : elle ne peut pas dire lesquels."
                    else "Some accounts come from address lookup tables this app does not read: it cannot tell which ones.",
                    -1,
                ),
            )
            if (!read.feePayer.bytes.contentEquals(me.bytes)) add(
                AlertMsg(
                    Level.INFO.name,
                    if (fr) "Les frais sont payés par ${short(read.feePayer)}, pas par ce wallet."
                    else "Fees are paid by ${short(read.feePayer)}, not by this wallet.",
                    -1,
                ),
            )
        }
        val alerts = TransactionGuard.check(read.instructions, me, texts)
        val all = notes + alerts.map { AlertMsg(it.level.name, it.message, it.instruction.toLong()) }
        CheckResultMsg(
            alerts = all,
            verdict = all.maxOfOrNull { Level.valueOf(it.level) }?.name,
            feePayer = read.feePayer.base58(),
            version = read.version,
            usesLookupTables = read.usesLookupTables,
        )
    }

    override suspend fun sampleScamTransaction(wallet: String): ByteArray = guarded { ExampleScam.transaction(address(wallet)) }

    override suspend fun createTestApproval(owner: String, rpcUrl: String): ByteArray = guarded {
        if (!isDebug || !rpcUrl.contains("devnet")) throw FlutterError("unsupported", "test approvals: debug builds on devnet only")
        DevnetTestApproval.transaction(rpcFactory(rpcUrl), address(owner))
    }

    override fun takeSharedText(): String? = sharedText.take()
}

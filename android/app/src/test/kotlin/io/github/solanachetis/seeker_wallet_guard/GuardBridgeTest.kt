package io.github.solanachetis.seeker_wallet_guard

import codama.generated.token.TokenProgram
import codama.generated.token.accounts.Mint
import codama.generated.token.accounts.Token
import codama.generated.token.instructions.revokeInstruction
import codama.generated.token.types.AccountState
import com.solana.publickey.SolanaPublicKey
import core.HttpReply
import core.LegacyTransaction
import core.RpcTransport
import core.SolanaRpc
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Base64
import kotlin.test.assertFailsWith

class GuardBridgeTest {
    private fun key(i: Int) = SolanaPublicKey(ByteArray(32) { i.toByte() })
    private val me = key(1)
    private val b64 = Base64.getEncoder()

    private fun ok(result: String) = HttpReply(200, """{"jsonrpc":"2.0","id":1,"result":$result}""")

    /** A chain with the given Token-program accounts; every mint has 6 decimals. */
    private class Chain(val reply: (String) -> HttpReply) : RpcTransport {
        override fun post(url: String, jsonBody: String) = reply(jsonBody)
    }

    private fun tokenAccount(delegated: ULong) =
        Token(key(3), me, 10uL, key(66), AccountState.INITIALIZED, null, delegated, null).encode()

    private fun chainWith(vararg accounts: Pair<SolanaPublicKey, ByteArray>) = Chain { body ->
        when {
            "getTokenAccountsByOwner" in body && TokenProgram.PROGRAM_ID.base58() in body -> ok(
                """{"context":{"slot":1},"value":[${accounts.joinToString(",") { (k, d) -> """{"pubkey":"${k.base58()}","account":{"data":["${b64.encodeToString(d)}","base64"]}}""" }}]}""",
            )
            "getTokenAccountsByOwner" in body -> ok("""{"context":{"slot":1},"value":[]}""")
            "getMultipleAccounts" in body -> ok("""{"context":{"slot":1},"value":[{"data":["${b64.encodeToString(Mint(me, 1uL, 6u, true, null).encode())}","base64"]}]}""")
            "getLatestBlockhash" in body -> ok("""{"context":{"slot":1},"value":{"blockhash":"${key(9).base58()}","lastValidBlockHeight":1}}""")
            "getMinimumBalanceForRentExemption" in body -> ok("1000")
            else -> error("unexpected $body")
        }
    }

    private fun bridge(transport: RpcTransport, isDebug: Boolean = true, shared: SharedText = SharedText()) =
        GuardBridge({ url -> SolanaRpc(url, transport) }, isDebug, shared, Dispatchers.Unconfined)

    private val devnet = "https://api.devnet.solana.com"
    private val mainnet = "https://api.mainnet-beta.solana.com"

    @Test
    fun scanReturnsDecimalStringAmountsSortedBySeverity() = runTest {
        val out = bridge(chainWith(key(10) to tokenAccount(5uL), key(11) to tokenAccount(ULong.MAX_VALUE))).scanApprovals(me.base58(), mainnet, "en")
        assertEquals(listOf("DANGER", "WARNING"), out.map { it.level })
        assertEquals("18446744073709551615", out[0].amount)
        assertTrue(out[0].unlimited)
        assertFalse(out[1].unlimited)
        assertEquals(6L, out[1].decimals)
        assertEquals(key(11).base58(), out[0].tokenAccount)
        assertEquals(TokenProgram.PROGRAM_ID.base58(), out[0].tokenProgram)
    }

    @Test
    fun scanInFrench() = runTest {
        val out = bridge(chainWith(key(11) to tokenAccount(ULong.MAX_VALUE))).scanApprovals(me.base58(), mainnet, "fr")
        assertTrue(out.single().message, out.single().message.contains("TOUS les jetons"))
    }

    @Test
    fun rateLimitBecomesRpcRateLimited() = runTest {
        val e = assertFailsWith<FlutterError> { bridge(Chain { HttpReply(429, "slow") }).scanApprovals(me.base58(), mainnet, "en") }
        assertEquals("rpcRateLimited", e.code)
    }

    @Test
    fun otherRpcFailureBecomesRpcFailed() = runTest {
        val e = assertFailsWith<FlutterError> { bridge(Chain { HttpReply(503, "down") }).sendSigned(byteArrayOf(1), mainnet) }
        assertEquals("rpcFailed", e.code)
        val io = assertFailsWith<FlutterError> { bridge(Chain { throw java.io.IOException("no network") }).signatureStatus("s", mainnet) }
        assertEquals("rpcFailed", io.code)
    }

    @Test
    fun invalidBytesBecomeInvalidTransaction() = runTest {
        val e = assertFailsWith<FlutterError> { bridge(chainWith()).checkTransaction(byteArrayOf(1, 2, 3), me.base58(), "en") }
        assertEquals("invalidTransaction", e.code)
    }

    @Test
    fun invalidAddressBecomesInvalidTransaction() = runTest {
        val e = assertFailsWith<FlutterError> { bridge(chainWith()).sampleScamTransaction("not-an-address") }
        assertEquals("invalidTransaction", e.code)
    }

    @Test
    fun checkAddsFeePayerInfoWhenNotTheWallet() = runTest {
        val tx = LegacyTransaction.compile(key(5), key(9), listOf(revokeInstruction(key(2), me)))
        val result = bridge(chainWith()).checkTransaction(tx, me.base58(), "en")
        val note = result.alerts.single { it.instruction == -1L }
        assertEquals("INFO", note.level)
        assertEquals(key(5).base58(), result.feePayer)
        assertEquals("legacy", result.version)
        assertEquals("INFO", result.verdict)
    }

    @Test
    fun checkWithoutAlertsHasNoVerdict() = runTest {
        val compute = com.solana.transaction.TransactionInstruction(SolanaPublicKey.from("ComputeBudget111111111111111111111111111111"), emptyList(), byteArrayOf(2, 0, 0, 0, 0))
        val result = bridge(chainWith()).checkTransaction(LegacyTransaction.compile(me, key(9), listOf(compute)), me.base58(), "en")
        assertTrue(result.alerts.isEmpty())
        assertNull(result.verdict)
    }

    @Test
    fun checkInFrench() = runTest {
        val b = bridge(chainWith())
        val result = b.checkTransaction(b.sampleScamTransaction(me.base58()), me.base58(), "fr")
        assertEquals("DANGER", result.verdict)
        val dangers = result.alerts.filter { it.level == "DANGER" }
        assertEquals(3, dangers.size)
        assertTrue(dangers.any { it.message.contains("TOUS les jetons") })
    }

    @Test
    fun buildRevokeIsAnUnsignedRevoke() = runTest {
        val tx = bridge(chainWith()).buildRevoke(me.base58(), key(2).base58(), TokenProgram.PROGRAM_ID.base58(), mainnet)
        val read = core.TransactionReader.read(tx)
        assertEquals(me.base58(), read.feePayer.base58())
        assertEquals(1, read.instructions.size)
    }

    @Test
    fun testApprovalRefusedOutsideDebugOrDevnet() = runTest {
        assertEquals("unsupported", assertFailsWith<FlutterError> { bridge(chainWith(), isDebug = false).createTestApproval(me.base58(), devnet) }.code)
        assertEquals("unsupported", assertFailsWith<FlutterError> { bridge(chainWith(), isDebug = true).createTestApproval(me.base58(), mainnet) }.code)
        val tx = bridge(chainWith(), isDebug = true).createTestApproval(me.base58(), devnet)
        assertEquals(6, core.TransactionReader.read(tx).instructions.size)
    }

    @Test
    fun sharedTextIsTakenOnce() {
        val shared = SharedText()
        val b = bridge(chainWith(), shared = shared)
        assertNull(b.takeSharedText())
        shared.set("abc")
        assertEquals("abc", b.takeSharedText())
        assertNull(b.takeSharedText())
    }
}

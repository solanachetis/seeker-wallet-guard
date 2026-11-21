package io.github.solanachetis.seeker_wallet_guard

import com.solana.publickey.SolanaPublicKey
import core.ExampleScam
import core.TransactionReader
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Test
import safety.Level
import safety.TransactionGuard

/** The guard and the core come from the codama-kotlin submodule, compiled into the app. */
class GuardWiringTest {
    @Test
    fun exampleScamIsRedInsideTheApp() = runBlocking {
        val key = SolanaPublicKey(ByteArray(32) { 1 })
        val alerts = TransactionGuard.check(TransactionReader.read(ExampleScam.transaction(key)).instructions, key)
        assertEquals(Level.DANGER, TransactionGuard.verdict(alerts))
    }
}

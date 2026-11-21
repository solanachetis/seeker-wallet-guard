package io.github.solanachetis.seeker_wallet_guard

/** The last text another app shared to this one ("Share" → Seeker Wallet Guard), handed to Dart once. */
class SharedText {
    @Volatile private var text: String? = null

    fun set(value: String?) {
        if (!value.isNullOrBlank()) text = value
    }

    fun take(): String? = text.also { text = null }
}

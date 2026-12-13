package dev.trafio.sample.integration

import dev.trafio.sample.BuildConfig
import dev.trafio.sdk.TrafioConfig
import dev.trafio.sdk.TrafioOkHttp
import okhttp3.OkHttpClient

/**
 * Debug-only OkHttp client for the sample.
 *
 * A real app calls `TrafioOkHttp.install` on its own configured client.
 */
object TrafioBootstrap {
    fun isEnabled(): Boolean = BuildConfig.DEBUG

    val client: OkHttpClient by lazy {
        TrafioOkHttp.install(OkHttpClient(), TrafioConfig(enabled = BuildConfig.DEBUG))
    }
}

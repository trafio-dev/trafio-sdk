package dev.trafio.sdk.internal

import dev.trafio.sdk.TrafioConfig
import dev.trafio.sdk.TrafioInternalApi
import java.net.HttpURLConnection
import java.net.URL

/** Reachability probe for the Desktop gateway. */
@TrafioInternalApi
public fun interface GatewayProbe {
    public fun isReachable(): Boolean
}

/**
 * Loopback health probe built on [HttpURLConnection].
 *
 * Core stays free of client dependencies so every adapter can share the same
 * probe. Any HTTP response means the gateway is up; connection errors mean it is
 * down.
 */
@TrafioInternalApi
public class HttpGatewayProbe(
    private val host: String,
    private val port: Int,
    private val timeoutMs: Long,
    private val path: String = "/__trafio/v1/health",
) : GatewayProbe {
    public constructor(config: TrafioConfig) : this(
        host = config.host,
        port = config.port,
        timeoutMs = config.probeTimeoutMs,
    )

    override fun isReachable(): Boolean =
        runCatching {
            val connection =
                (URL("http://$host:$port$path").openConnection() as HttpURLConnection).apply {
                    requestMethod = "GET"
                    connectTimeout = timeoutMs.toTimeoutMillis()
                    readTimeout = timeoutMs.toTimeoutMillis()
                    useCaches = false
                }
            try {
                connection.responseCode
                true
            } finally {
                connection.disconnect()
            }
        }.getOrDefault(false)
}

@TrafioInternalApi
public object AlwaysReachableProbe : GatewayProbe {
    override fun isReachable(): Boolean = true
}

@TrafioInternalApi
public object NeverReachableProbe : GatewayProbe {
    override fun isReachable(): Boolean = false
}

private fun Long.toTimeoutMillis(): Int =
    coerceAtLeast(1L).coerceAtMost(Int.MAX_VALUE.toLong()).toInt()

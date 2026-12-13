package dev.trafio.sdk.ktor

import dev.trafio.sdk.TrafioConfig

/** Installation-time options for [TrafioKtor]. */
public class TrafioKtorConfig {
    /**
     * SDK config for this client. Required: set it at installation so the app
     * names its build flag explicitly. The plugin fails at client construction
     * when it is missing.
     */
    public var config: TrafioConfig? = null
}

package dev.trafio.sdk

/**
 * Internal API shared between `trafio-core` and its client adapters.
 *
 * Client code should use an adapter facade (`TrafioOkHttp`, `TrafioKtor`)
 * instead. This API may change without notice.
 */
@RequiresOptIn(
    message = "Trafio adapter internal API; use TrafioOkHttp or TrafioKtor instead.",
    level = RequiresOptIn.Level.ERROR,
)
@Retention(AnnotationRetention.BINARY)
@Target(
    AnnotationTarget.CLASS,
    AnnotationTarget.FUNCTION,
    AnnotationTarget.PROPERTY,
    AnnotationTarget.CONSTRUCTOR,
)
public annotation class TrafioInternalApi

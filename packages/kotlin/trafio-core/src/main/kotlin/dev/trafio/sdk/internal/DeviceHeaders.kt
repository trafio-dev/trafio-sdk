package dev.trafio.sdk.internal

import dev.trafio.sdk.DeviceMetadata
import dev.trafio.sdk.TrafioInternalApi

/** Device labels attached to intercepted requests and SDK logs. */
@TrafioInternalApi
public object DeviceHeaders {
    public fun values(device: DeviceMetadata?): Map<String, String> {
        if (device == null) return emptyMap()
        val headers = LinkedHashMap<String, String>(4)
        device.deviceId?.let { headers["X-Trafio-Device-Id"] = it }
        device.deviceName?.let { headers["X-Trafio-Device-Name"] = it }
        device.os?.let { headers["X-Trafio-Os"] = it }
        device.appVersion?.let { headers["X-Trafio-App-Version"] = it }
        return headers
    }
}

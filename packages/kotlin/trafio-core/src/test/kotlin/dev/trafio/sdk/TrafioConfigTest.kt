package dev.trafio.sdk

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class TrafioConfigTest {
    @Test
    fun carriesEnabledFlag() {
        assertFalse(TrafioConfig(enabled = false).enabled)
        assertTrue(TrafioConfig(enabled = true).enabled)
    }

    @Test
    fun fillsMissingDeviceFields() {
        val config =
            TrafioConfig(
                device =
                    DeviceMetadata(
                        deviceName = "custom-name",
                        appVersion = "1.2.3",
                    ),
                enabled = false,
            ).withPlatformDefaults()

        val device = config.device!!
        assertEquals("custom-name", device.deviceName)
        assertEquals("1.2.3", device.appVersion)
        assertTrue(
            device.deviceId!!.startsWith("android:") || device.deviceId!!.startsWith("jvm:"),
        )
        assertFalse(device.os.isNullOrBlank())
    }

    @Test
    fun fillsDeviceWhenConfigHasNone() {
        val device = TrafioConfig(enabled = false).withPlatformDefaults().device!!
        assertTrue(
            device.deviceId!!.startsWith("android:") || device.deviceId!!.startsWith("jvm:"),
        )
        assertFalse(device.deviceName.isNullOrBlank())
    }

    @Test
    fun rejectsBlankHost() {
        assertFailsWith<IllegalArgumentException> {
            TrafioConfig(host = " ", enabled = false)
        }
    }

    @Test
    fun rejectsOutOfRangePort() {
        assertFailsWith<IllegalArgumentException> {
            TrafioConfig(port = 0, enabled = false)
        }
        assertFailsWith<IllegalArgumentException> {
            TrafioConfig(port = 65536, enabled = false)
        }
    }

    @Test
    fun rejectsNonPositiveProbeTimeout() {
        assertFailsWith<IllegalArgumentException> {
            TrafioConfig(probeTimeoutMs = 0, enabled = false)
        }
    }
}


package com.example.nexus_rc

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.wifi.WifiNetworkSpecifier
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName = "nexus_rc/network"

    private var connectivityManager: ConnectivityManager? = null
    private var wifiCallback: ConnectivityManager.NetworkCallback? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        connectivityManager =
            getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->

            when (call.method) {
                "bindWifi" -> bindEspWifi(result)

                "unbindNetwork" -> {
                    unbindEspWifi()
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun bindEspWifi(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.error(
                "UNSUPPORTED",
                "Koneksi otomatis memerlukan Android 10 atau lebih baru.",
                null
            )
            return
        }

        try {
            unbindEspWifi()

            val specifier = WifiNetworkSpecifier.Builder()
                .setSsid("NEXUS-RC")
                .setWpa2Passphrase("nexus123")
                .build()

            val request = NetworkRequest.Builder()
                .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
                .removeCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .setNetworkSpecifier(specifier)
                .build()

            val callback = object :
                ConnectivityManager.NetworkCallback() {

                override fun onAvailable(network: Network) {
                    super.onAvailable(network)

                    try {
                        connectivityManager?.bindProcessToNetwork(network)

                        runOnUiThread {
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        runOnUiThread {
                            result.error(
                                "BIND_ERROR",
                                e.message,
                                null
                            )
                        }
                    }
                }

                override fun onUnavailable() {
                    super.onUnavailable()

                    runOnUiThread {
                        result.error(
                            "WIFI_UNAVAILABLE",
                            "Jaringan NEXUS-RC tidak ditemukan atau koneksi ditolak.",
                            null
                        )
                    }
                }

                override fun onLost(network: Network) {
                    super.onLost(network)

                    connectivityManager?.bindProcessToNetwork(null)
                }
            }

            wifiCallback = callback

            connectivityManager?.requestNetwork(
                request,
                callback
            )

        } catch (e: Exception) {
            result.error(
                "WIFI_ERROR",
                e.message,
                null
            )
        }
    }

    private fun unbindEspWifi() {
        try {
            connectivityManager?.bindProcessToNetwork(null)

            wifiCallback?.let { callback ->
                connectivityManager?.unregisterNetworkCallback(callback)
            }

            wifiCallback = null

        } catch (e: Exception) {
            wifiCallback = null
        }
    }

    override fun onDestroy() {
        unbindEspWifi()
        super.onDestroy()
    }
}

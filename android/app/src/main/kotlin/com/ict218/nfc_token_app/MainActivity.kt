package com.ict218.nfc_token_app

import android.content.Intent
import android.net.wifi.p2p.WifiP2pManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var wifiDirectManager: WifiDirectManager? = null
    private lateinit var wifiP2pManager: WifiP2pManager
    private lateinit var channel: WifiP2pManager.Channel

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Initialize Wi-Fi P2P
        wifiP2pManager = getSystemService(android.content.Context.WIFI_P2P_SERVICE) as WifiP2pManager
        channel = wifiP2pManager.initialize(this, mainLooper) {}

        // Initialize MethodChannel and EventChannel
        val methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.ict218.nfc_token_app/wifi_direct")
        val eventChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.ict218.nfc_token_app/wifi_direct_events")

        wifiDirectManager = WifiDirectManager(this, channel, wifiP2pManager, methodChannel, eventChannel)

        // Set up MethodChannel handler
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "discoverPeers" -> wifiDirectManager?.discoverPeers(result)
                "connectToPeer" -> {
                    val address = call.argument<String>("address")
                    if (address != null) {
                        wifiDirectManager?.connectToPeer(address, result)
                    } else {
                        result.error("INVALID_ARGUMENT", "address is required", null)
                    }
                }
                "sendData" -> {
                    val data = call.argument<String>("data")
                    if (data != null) {
                        wifiDirectManager?.sendData(data, result)
                    } else {
                        result.error("INVALID_ARGUMENT", "data is required", null)
                    }
                }
                "disconnect" -> wifiDirectManager?.disconnect(result)
                else -> result.notImplemented()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        wifiDirectManager?.register()
    }

    override fun onPause() {
        super.onPause()
        wifiDirectManager?.unregister()
    }
}

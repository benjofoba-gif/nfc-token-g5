package com.ict218.nfc_token_app

import android.content.Context
import android.content.IntentFilter
import android.net.wifi.p2p.WifiP2pConfig
import android.net.wifi.p2p.WifiP2pDeviceList
import android.net.wifi.p2p.WifiP2pInfo
import android.net.wifi.p2p.WifiP2pManager
import android.util.Base64
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.OutputStream
import java.net.ServerSocket
import java.net.Socket
import java.net.InetSocketAddress

class WifiDirectManager(
    private val context: Context,
    private val channel: WifiP2pManager.Channel,
    private val manager: WifiP2pManager,
    private val methodChannel: MethodChannel,
    private val eventChannel: EventChannel
) {
    private var eventSink: EventChannel.EventSink? = null
    private var activeOutputStream: OutputStream? = null
    private var activeInputStream: java.io.InputStream? = null
    private var serverSocket: ServerSocket? = null
    private var clientSocket: Socket? = null

    private val receiver = WifiDirectReceiver(manager, channel, this)
    private val intentFilter = IntentFilter().apply {
        addAction(WifiP2pManager.WIFI_P2P_STATE_CHANGED_ACTION)
        addAction(WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION)
        addAction(WifiP2pManager.WIFI_P2P_CONNECTION_CHANGED_ACTION)
        addAction(WifiP2pManager.WIFI_P2P_THIS_DEVICE_CHANGED_ACTION)
    }

    init {
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }

    fun register() {
        context.registerReceiver(receiver, intentFilter)
    }

    fun unregister() {
        context.unregisterReceiver(receiver)
    }

    fun discoverPeers(result: MethodChannel.Result) {
        manager.discoverPeers(channel, object : WifiP2pManager.ActionListener {
            override fun onSuccess() {
                result.success("discovery_started")
            }
            override fun onFailure(reason: Int) {
                result.error("DISCOVERY_FAILED", "Reason: $reason", null)
            }
        })
    }

    fun onPeersAvailable(peers: WifiP2pDeviceList) {
        val peerList = peers.deviceList.map {
            mapOf("name" to it.deviceName, "address" to it.deviceAddress)
        }
        eventSink?.success(mapOf(
            "event" to "peers_found",
            "peers" to peerList
        ))
    }

    fun connectToPeer(deviceAddress: String, result: MethodChannel.Result) {
        val config = WifiP2pConfig().apply {
            this.deviceAddress = deviceAddress
            wps.setup = android.net.wifi.WpsInfo.PBC
        }
        manager.connect(channel, config, object : WifiP2pManager.ActionListener {
            override fun onSuccess() {
                result.success("connection_initiated")
            }
            override fun onFailure(reason: Int) {
                result.error("CONNECT_FAILED", "Reason: $reason", null)
            }
        })
    }

    fun onConnectionInfoAvailable(info: WifiP2pInfo) {
        if (info.groupFormed) {
            val isOwner = info.isGroupOwner
            val ownerIp = info.groupOwnerAddress?.hostAddress

            eventSink?.success(mapOf(
                "event" to "connected",
                "isGroupOwner" to isOwner,
                "groupOwnerIp" to ownerIp
            ))

            if (isOwner) {
                startServerSocket()
            } else {
                ownerIp?.let { connectToSocket(it) }
            }
        }
    }

    private fun startServerSocket() {
        Thread {
            try {
                serverSocket = ServerSocket(8888)
                val client = serverSocket?.accept()
                clientSocket = client
                val inputStream = client?.getInputStream()
                val outputStream = client?.getOutputStream()

                activeInputStream = inputStream
                activeOutputStream = outputStream

                val bytes = inputStream?.readBytes()

                if (bytes != null) {
                    eventSink?.success(mapOf(
                        "event" to "data_received",
                        "data" to Base64.encodeToString(bytes, Base64.DEFAULT)
                    ))
                }
            } catch (e: Exception) {
                eventSink?.error("SERVER_ERROR", e.message, null)
            }
        }.start()
    }

    private fun connectToSocket(ownerIp: String) {
        Thread {
            try {
                val socket = Socket()
                socket.connect(InetSocketAddress(ownerIp, 8888), 10000)
                clientSocket = socket
                activeOutputStream = socket.getOutputStream()
                activeInputStream = socket.getInputStream()

                eventSink?.success(mapOf(
                    "event" to "socket_ready",
                    "role" to "client"
                ))
            } catch (e: Exception) {
                eventSink?.error("CLIENT_ERROR", e.message, null)
            }
        }.start()
    }

    fun sendData(base64Data: String, result: MethodChannel.Result) {
        Thread {
            try {
                val bytes = Base64.decode(base64Data, Base64.DEFAULT)
                activeOutputStream?.write(bytes)
                activeOutputStream?.flush()
                result.success("data_sent")
            } catch (e: Exception) {
                result.error("SEND_ERROR", e.message, null)
            }
        }.start()
    }

    fun disconnect(result: MethodChannel.Result) {
        try {
            serverSocket?.close()
            clientSocket?.close()
            activeOutputStream?.close()
            activeInputStream?.close()
            serverSocket = null
            clientSocket = null
            activeOutputStream = null
            activeInputStream = null

            manager.removeGroup(channel, object : WifiP2pManager.ActionListener {
                override fun onSuccess() { result.success("disconnected") }
                override fun onFailure(reason: Int) { result.success("disconnected") }
            })
        } catch (e: Exception) {
            result.error("DISCONNECT_ERROR", e.message, null)
        }
    }
}

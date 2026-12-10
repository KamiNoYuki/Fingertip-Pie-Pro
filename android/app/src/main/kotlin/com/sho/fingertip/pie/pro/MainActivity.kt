package com.sho.fingertip.pie.pro

import android.os.Build
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var rootBackCallback: OnBackInvokedCallback? = null
    private var locationBridge: AmapLocationBridge? = null
    private var harBridge: NetworkHarBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val bridge = AmapLocationBridge(this)
        locationBridge = bridge
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sho.fingertip.pie.pro/location")
            .setMethodCallHandler(bridge)
        val archive = NetworkHarBridge(this)
        harBridge = archive
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sho.fingertip.pie.pro/har")
            .setMethodCallHandler(archive)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        locationBridge?.onPermissionsResult(requestCode)
        harBridge?.onPermissionsResult(requestCode, grantResults)
    }

    override fun onPause() {
        locationBridge?.cancel()
        super.onPause()
    }

    override fun setFrameworkHandlesBack(frameworkHandlesBack: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && frameworkHandlesBack) {
            unregisterRootBackCallback()
        }
        super.setFrameworkHandlesBack(frameworkHandlesBack)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && !frameworkHandlesBack) {
            if (rootBackCallback == null) {
                val callback = OnBackInvokedCallback {
                    if (!isTaskRoot || !moveTaskToBack(false)) finish()
                }
                onBackInvokedDispatcher.registerOnBackInvokedCallback(
                    OnBackInvokedDispatcher.PRIORITY_DEFAULT,
                    callback,
                )
                rootBackCallback = callback
            }
        }
    }

    override fun popSystemNavigator(): Boolean {
        // Keep the launcher task alive when Flutter has no route left to pop.
        return if (isTaskRoot) moveTaskToBack(false) else false
    }

    private fun unregisterRootBackCallback() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            rootBackCallback?.let { onBackInvokedDispatcher.unregisterOnBackInvokedCallback(it) }
            rootBackCallback = null
        }
    }

    override fun onDestroy() {
        locationBridge?.dispose()
        locationBridge = null
        harBridge?.dispose()
        harBridge = null
        unregisterRootBackCallback()
        super.onDestroy()
    }
}

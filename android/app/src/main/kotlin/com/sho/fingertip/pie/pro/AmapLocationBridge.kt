package com.sho.fingertip.pie.pro

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import com.amap.api.location.AMapLocation
import com.amap.api.location.AMapLocationClient
import com.amap.api.location.AMapLocationClientOption
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Android-only foreground, single-location bridge. Never starts without consent. */
class AmapLocationBridge(private val activity: MainActivity) : MethodChannel.MethodCallHandler {
    private val handler = Handler(Looper.getMainLooper())
    private var client: AMapLocationClient? = null
    private var pending: MethodChannel.Result? = null
    private var permissionResult: MethodChannel.Result? = null
    private var generation = 0
    private var sdkInitialized = false
    private var timeout: Runnable? = null
    private val permissionRequest = 18431

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> result.success(status())
            "requestPermission" -> requestPermission(result)
            "openAppSettings" -> {
                try {
                    activity.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.parse("package:${activity.packageName}")))
                    result.success(true)
                } catch (_: Exception) { result.success(false) }
            }
            "openLocationSettings" -> {
                try { activity.startActivity(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)); result.success(true) }
                catch (_: Exception) { result.success(false) }
            }
            "locate" -> {
                if (call.argument<Boolean>("consent") != true) {
                    result.error("consent", "尚未同意位置处理。", null)
                } else locate(result)
            }
            "cancel" -> { cancel("cancelled", "定位已取消。"); result.success(null) }
            "withdraw" -> {
                cancel("cancelled", "位置使用授权已撤回。")
                if (sdkInitialized) {
                    try {
                        AMapLocationClient.updatePrivacyAgree(activity.applicationContext, false)
                    } catch (_: Exception) {
                        result.error("withdraw", "无法更新定位服务授权状态。", null)
                        return
                    }
                    sdkInitialized = false
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun status(): Map<String, Any> {
        val fine = activity.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val coarse = activity.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val manager = activity.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val enabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) manager.isLocationEnabled else
            manager.isProviderEnabled(LocationManager.GPS_PROVIDER) || manager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        return mapOf("fine" to fine, "coarse" to coarse, "locationEnabled" to enabled)
    }

    private fun requestPermission(result: MethodChannel.Result) {
        if (permissionResult != null) { result.error("busy", "权限申请正在进行。", null); return }
        if (status()["fine"] == true) { result.success(status()); return }
        permissionResult = result
        activity.requestPermissions(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION,
            Manifest.permission.ACCESS_COARSE_LOCATION), permissionRequest)
    }

    fun onPermissionsResult(requestCode: Int) {
        if (requestCode != permissionRequest) return
        val result = permissionResult ?: return
        permissionResult = null
        result.success(status())
    }

    private fun locate(result: MethodChannel.Result) {
        if (pending != null) { result.error("busy", "定位正在进行。", null); return }
        val current = status()
        if (current["fine"] != true) { result.error("permission", "请先开启精确位置权限。", null); return }
        if (current["locationEnabled"] != true) { result.error("disabled", "请先开启系统定位服务。", null); return }
        val metadata = activity.packageManager.getApplicationInfo(activity.packageName, PackageManager.GET_META_DATA).metaData
        if (metadata?.getString("com.amap.api.v2.apikey").isNullOrBlank()) {
            result.error("key", "尚未配置高德定位 Key。", null); return
        }
        pending = result
        val requestGeneration = ++generation
        val startedAt = System.currentTimeMillis()
        try {
            AMapLocationClient.updatePrivacyShow(activity.applicationContext, true, true)
            AMapLocationClient.updatePrivacyAgree(activity.applicationContext, true)
            sdkInitialized = true
            val locationClient = AMapLocationClient(activity.applicationContext)
            client = locationClient
            val option = AMapLocationClientOption()
                .setLocationMode(AMapLocationClientOption.AMapLocationMode.Hight_Accuracy)
                .setOnceLocationLatest(true)
                .setLocationCacheEnable(false)
                .setNeedAddress(false)
                .setOffset(true)
            option.isNoLocReqCgiEnable = false
            option.isSelfStartServiceEnable = false
            locationClient.setLocationOption(option)
            locationClient.setLocationListener { location ->
                handler.post {
                    if (requestGeneration != generation || pending == null) return@post
                    if (location == null || location.errorCode != 0) {
                        finishError("location", "定位失败，请检查网络和定位设置后重试。")
                    } else if (location.coordType != AMapLocation.COORD_TYPE_GCJ02 ||
                        location.isFixLastLocation || location.locationType == AMapLocation.LOCATION_TYPE_FIX_CACHE ||
                        location.locationType == AMapLocation.LOCATION_TYPE_LAST_LOCATION_CACHE ||
                        location.time < startedAt - 3000 || location.time > System.currentTimeMillis() + 3000 ||
                        !location.latitude.isFinite() || !location.longitude.isFinite() ||
                        !location.accuracy.isFinite() || location.accuracy <= 0 ||
                        (location.latitude == 0.0 && location.longitude == 0.0)) {
                        finishError("invalid", "无法确认当前位置，请重试。")
                    } else {
                        val value = mapOf("latitude" to location.latitude, "longitude" to location.longitude)
                        val callback = pending
                        clear()
                        callback?.success(value)
                    }
                }
            }
            timeout = Runnable { if (requestGeneration == generation) finishError("timeout", "获取定位超时，请重试。") }
            handler.postDelayed(timeout!!, 9000)
            locationClient.startLocation()
        } catch (_: Exception) { finishError("location", "定位服务暂不可用，请稍后重试。") }
    }

    private fun finishError(code: String, message: String) {
        val callback = pending
        clear()
        callback?.error(code, message, null)
    }

    fun cancel(code: String = "cancelled", message: String = "定位已取消。") {
        if (pending != null) finishError(code, message) else clear()
    }

    private fun clear() {
        generation++
        timeout?.let(handler::removeCallbacks)
        timeout = null
        pending = null
        val previous = client
        client = null
        try { previous?.stopLocation(); previous?.onDestroy() } catch (_: Exception) { }
    }

    fun dispose() {
        cancel()
        permissionResult?.error("cancelled", "权限申请已取消。", null)
        permissionResult = null
    }
}

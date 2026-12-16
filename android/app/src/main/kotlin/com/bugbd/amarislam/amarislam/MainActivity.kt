package com.bugbd.amarislam.amarislam

import android.hardware.GeomagneticField
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

// AudioServiceActivity lets recitation continue with a media notification.
class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Tells which region's prayer time convention to start with.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "amarislam/device")
            .setMethodCallHandler { call, result ->
                if (call.method == "timeZone") {
                    result.success(TimeZone.getDefault().id)
                } else {
                    result.notImplemented()
                }
            }
        // The compass reads magnetic north; the Qibla bearing is from true north.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "amarislam/compass")
            .setMethodCallHandler { call, result ->
                if (call.method != "declination") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val latitude = call.argument<Double>("latitude")!!
                val longitude = call.argument<Double>("longitude")!!
                val field = GeomagneticField(
                    latitude.toFloat(),
                    longitude.toFloat(),
                    0f,
                    System.currentTimeMillis(),
                )
                result.success(field.declination.toDouble())
            }
    }
}

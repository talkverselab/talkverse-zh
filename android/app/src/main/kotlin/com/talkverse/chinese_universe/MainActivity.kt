package com.talkverse.chinese_universe

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// 앱 안 자체 업데이트(APK 설치)는 스토어 정책 때문에 뺐다(외부 리뷰 12-13) — 업데이트는 스토어·Zealot·TestFlight 가 맡는다.
// 남은 채널: 마이크 권한을 거절한 사람을 이 앱의 설정 화면으로 보내기.
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "talkverse/settings").setMethodCallHandler { call, result ->
            if (call.method == "openAppSettings") {
                startActivity(
                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                )
                result.success(true)
            } else {
                result.notImplemented()
            }
        }
    }
}

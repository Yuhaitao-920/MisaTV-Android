package com.yuhaitao.misatv.mobile

import com.yuhaitao.misatv.mobile.media3.Media3PlayerPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(Media3PlayerPlugin())
    }
}

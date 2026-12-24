package com.example.kalima

import io.flutter.plugin.common.EventChannel

object TrackingBridge {
    @Volatile
    var eventSink: EventChannel.EventSink? = null

    fun emit(point: Map<String, Any>, store: PendingPointStore) {
        val sink = eventSink
        if (sink != null) {
            sink.success(point)
        } else {
            store.add(point)
        }
    }
}

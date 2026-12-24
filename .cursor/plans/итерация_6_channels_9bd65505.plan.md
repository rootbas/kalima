---
name: Итерация 6 Channels
overview: "Следующий шаг — итерация 6: свой Android Platform Channel и foreground service, чтобы запись GPS продолжалась при свёрнутом UI. Geolocator на Android заменяется нативным слоем; iOS остаётся на geolocator, desktop — на demo."
todos:
  - id: android-service
    content: Kotlin MainActivity, MethodChannel/EventChannel, foreground service и permissions
    status: completed
  - id: channel-source
    content: "ChannelLocationSource и фабрика: Android channel, iOS geolocator, desktop demo"
    status: completed
  - id: cubit-lifecycle
    content: Не паузить Android-запись при сворачивании, drain очереди точек
    status: completed
  - id: ui-docs-tests
    content: UI фоновой записи, тесты, PROJECT.md/README и ADR
    status: completed
isProject: false
---

# Итерация 6 — Platform Channel + foreground service (Android)

## Контекст

Итерация 5 готова: пауза, lifecycle, GPS через [`GeolocatorLocationSource`](lib/features/tracking/data/location/geolocator_location_source.dart). Сейчас сворачивание ставит запись на паузу в [`TrackingCubit.onAppLifecycleChanged`](lib/features/tracking/presentation/cubit/tracking_cubit.dart). Для трекера это неправильно: маршрут должен писаться, пока пользователь идёт с выключенным экраном.

По [`docs/PROJECT.md`](docs/PROJECT.md) следующий шаг — свой нативный слой, а не ещё один плагин.

## Решение

На Android GPS идёт через свой channel + foreground service. `LocationSource` остаётся единственной точкой входа для Cubit.

- Android: `ChannelLocationSource` → MethodChannel / EventChannel → Kotlin service
- iOS: оставить `GeolocatorLocationSource`
- Windows/тесты: `DemoLocationSource` / Fake
- На Android при `paused`/`hidden` запись **не** ставится на паузу, если идёт foreground service
- Пауза пользователем по-прежнему останавливает GPS и сервис
- Точки, пришедшие пока Flutter UI не слушает поток, сервис кладёт в очередь; при возврате Cubit забирает их в Drift

```mermaid
flowchart LR
  Cubit[TrackingCubit] --> Source[LocationSource]
  Source --> Channel[ChannelLocationSource]
  Source --> Geo[Geolocator iOS]
  Source --> Demo[Demo desktop]
  Channel --> Method[MethodChannel start/stop]
  Channel --> Events[EventChannel points]
  Method --> Service[TrackingForegroundService]
  Service --> Gps[Fused Location]
  Service --> Queue[Pending points queue]
```

## Что сделать

1. **Android native**
   - Перевести [`MainActivity.java`](android/app/src/main/java/com/example/kalima/MainActivity.java) на Kotlin и зарегистрировать каналы:
     - `kalima/tracking` — `start`, `stop`, `pause`, `resume`, `drainPendingPoints`
     - `kalima/tracking_points` — поток `{latitude, longitude, recordedAt}`
   - `TrackingForegroundService`: notification channel, `foregroundServiceType=location`, fused location updates
   - Manifest: `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `POST_NOTIFICATIONS`, `<service>`
   - Runtime-запрос уведомлений на Android 13+

2. **Dart data слой**
   - `ChannelLocationSource` реализует [`LocationSource`](lib/features/tracking/domain/location/location_source.dart)
   - [`location_source_factory.dart`](lib/features/tracking/data/location/location_source_factory.dart): Android → channel, iOS → geolocator, иначе demo
   - Ошибки те же: нет разрешения / GPS выключен

3. **Cubit + lifecycle**
   - На Android не вызывать `pauseRecording()` при сворачивании
   - На iOS/desktop поведение итерации 5 сохранить
   - При старте/восстановлении `recording` на Android стартовать сервис и сделать drain очереди в `TrackRepository.addPoint`
   - Stop/pause останавливают сервис

4. **UI**
   - Chip/статус: на Android во время записи показывать, что идёт фоновая запись
   - Короткий текст: запись продолжается при свёрнутом приложении

5. **Тесты и docs**
   - Fake channel / Fake LocationSource без реального GPS
   - Тест: на Android lifecycle pause не переводит сессию в `paused`
   - Обновить [`docs/PROJECT.md`](docs/PROJECT.md) и [`README.md`](README.md)
   - Короткий ADR: зачем свой channel, а не foreground-режим geolocator

## Вне скоупа

- iOS background location / свой Swift channel
- REST / auth / Hive / isolates / CI
- Полная замена Drift на запись из Kotlin напрямую в SQLite

## Критерий готовности

- На Android «Старт» поднимает notification и пишет точки
- Сворачивание не останавливает запись
- Пауза/стоп убирают notification и поток GPS
- После возврата UI видит точки, записанные в фоне
- iOS/desktop/тесты не ломаются

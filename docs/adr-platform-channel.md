# ADR: свой Platform Channel вместо foreground-режима geolocator

## Контекст

На итерации 4 Android писал GPS через `geolocator`. Плагин умеет foreground notification, но скрывает MethodChannel, EventChannel и жизненный цикл сервиса.

Для портфолио нужно показать нативный слой: Kotlin foreground service, каналы Flutter и очередь точек, пока UI не слушает поток.

## Решение

- Android: `ChannelLocationSource` → `kalima/tracking` и `kalima/tracking_points` → `TrackingForegroundService`
- iOS: оставить `GeolocatorLocationSource`
- Desktop/тесты: `DemoLocationSource` / Fake
- Cubit по-прежнему зависит только от `LocationSource`

## Почему не только geolocator

- Видны границы Dart ↔ Kotlin
- Можно контролировать notification, pause/stop сервиса и drain очереди
- На собеседовании проще объяснить, где platform channel и зачем foreground service

## Последствия

- Нужны Android permissions: location, foreground service, notifications
- iOS background location остаётся отдельным этапом
- Запись точек в Drift по-прежнему делает Flutter после получения координат

---
name: Итерация 4 GPS
overview: "Следующий шаг — итерация 4: заменить демо-таймер реальным GPS в foreground, сохранив сессии Track/Drift и оставив demo-fallback для desktop/тестов. Platform channel и foreground service остаются на итерацию 6."
todos: []
isProject: false
---

# Итерация 4 — реальный GPS (foreground)

## Контекст

Сейчас запись идёт через демо-таймер в [`TrackingCubit`](lib/features/tracking/presentation/cubit/tracking_cubit.dart): каждую секунду вызывается `addDemoPoint()` с синтетическими координатами. Сессии `Track`, Drift и история уже готовы — менять их не нужно.

По [`docs/PROJECT.md`](docs/PROJECT.md) следующий шаг именно **foreground GPS**, без нативного foreground service.

## Решение по подходу

- Пакет: `geolocator` (+ при необходимости `permission_handler` только если без него неудобно; обычно хватает API geolocator).
- Абстракция в tracking-фиче, чтобы Cubit не знал про плагин:

```text
LocationSource (domain/data interface)
  ├── GeolocatorLocationSource  // Android / iOS
  └── DemoLocationSource        // Windows, тесты, fallback
```

- DI: создать источник в `main.dart` / `TrailLogApp` и передать в `TrackingCubit` через конструктор (как сейчас с `TrackRepository`), без get_it.
- На Windows/Chrome по умолчанию — `DemoLocationSource`; на Android/iOS — реальный GPS.
- Platform Channel / Kotlin service — **не** в этой итерации.

```mermaid
flowchart LR
  UI[TrackingPage] --> Cubit[TrackingCubit]
  Cubit --> Repo[TrackRepository]
  Cubit --> Loc[LocationSource]
  Repo --> Drift[(Drift)]
  Loc --> Geo[Geolocator]
  Loc --> Demo[Demo stream]
```

## Что сделать

1. **Domain/data слой локации**
   - Интерфейс вроде `Stream<TrackPoint> watchPositions()` / `Future<bool> ensurePermission()`.
   - Реализация на `geolocator` с настройкой accuracy / distanceFilter.
   - Demo-реализация — текущая математика из `addDemoPoint`.

2. **Переписать `TrackingCubit`**
   - При `startRecording` / восстановлении активного трека: запросить разрешение → подписаться на `LocationSource` → `repository.addPoint`.
   - Убрать `_recordingTimer` / прямую генерацию точек из Cubit.
   - Состояния ошибок: отказ в разрешении, GPS выключен, сбой потока.
   - Кнопку «Добавить точку» либо убрать, либо оставить только для demo-режима.

3. **Android permissions**
   - В [`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml): `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`.
   - Runtime-запрос при старте записи (через geolocator).
   - Background / `ACCESS_BACKGROUND_LOCATION` — не добавлять сейчас.

4. **UI**
   - В [`tracking_page.dart`](lib/features/tracking/presentation/pages/tracking_page.dart): статусы «нужно разрешение», «ожидание GPS», chip источника (`GPS` / `Demo`).
   - Тексты про «демо-точки» обновить под dual-mode.

5. **Тесты и docs**
   - Fake `LocationSource` в widget/unit тестах.
   - Обновить [`docs/PROJECT.md`](docs/PROJECT.md) и [`README.md`](README.md): итерация 4 в работе/готова, следующий шаг — lifecycle.

## Вне скоупа этой итерации

- Foreground service, MethodChannel/EventChannel
- Пауза записи и полный lifecycle (итерация 5)
- REST / auth / Hive / CI

## Критерий готовности

- На Android: «Старт» пишет реальные координаты в существующий `Track` в Drift.
- Отказ в разрешении / выключенный GPS — понятное сообщение, без падения.
- На Windows и в тестах приложение по-прежнему работает через demo-источник.
- История и восстановление активной сессии не ломаются.

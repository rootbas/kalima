# TrailLog — пет-проект для портфолио

## Зачем этот проект

Мобильное Flutter-приложение (в первую очередь Android), которое можно выложить на GitHub и показывать на собеседованиях.

Цель — не «ещё один трекер», а демонстрация навыков:

- Clean Architecture (`data` / `domain` / `presentation`)
- Feature-first / модульность
- Bloc / Cubit
- Drift (SQLite) + offline-first
- REST, авторизация, обновление токенов
- Platform Channels (GPS и др.)
- Android foreground service
- Жизненный цикл Flutter
- Isolates, event loop
- Производительность и лишние rebuild
- Обработка ошибок и offline-сценарии
- Тесты (unit, widget, integration)
- CI/CD (GitHub Actions)
- Базовая публикация iOS (документация / подготовка)

Рабочее название приложения: **TrailLog** (пакет в репозитории пока называется `kalima`).

## Что за продукт

Приложение для записи прогулок / поездок:

1. Пользователь нажимает «Старт».
2. Приложение пишет GPS-маршрут (позже — в фоне).
3. Данные сначала живут локально (Drift).
4. История треков доступна без сети.
5. Позже — синхронизация с сервером, авторизация, статистика, экспорт.

На Android/iOS используются реальные GPS-точки (foreground). На desktop и в тестах — demo-источник.

## Архитектурные правила

- Feature-first: крупные фичи в `lib/features/<feature>/`.
- Общая инфраструктура в `lib/core/` (например, `AppDatabase`).
- Зависимости: `presentation → domain ← data`.
- Единая точка доступа к трекам — `TrackRepository`.
- Реализация — `TrackRepositoryImpl` (сейчас поверх Drift).
- Координаты идут через `LocationSource` (Android channel / iOS Geolocator / Demo).
- Тяжёлый разбор трека и GPX — через `TrackAnalyzer` (isolate для длинного трека).
- Offline-first: UI читает локальную БД; сеть позже только обновляет БД.
- DI: ручной через конструкторы + `RepositoryProvider` / `BlocProvider` (без get_it).
- Не плодить репозитории «Remote / Cached» как отдельные точки входа для UI.

Пример структуры:

```text
lib/
  app/                 # MaterialApp, тема, DI верхнего уровня
  core/
    database/          # AppDatabase (Drift)
  features/
    tracking/          # запись активного трека
      data/
        location/      # Demo / Geolocator LocationSource
      domain/
        location/      # интерфейс LocationSource
      presentation/
    track_history/     # история и детали (пока presentation + общий TrackRepository)
  main.dart
```

## Где мы сейчас

**Текущий шаг: итерация 7 завершена.**

Сделано:

| Итерация | Что сделали |
|----------|-------------|
| 1 | Feature-first каркас, Cubit, demo-точки, in-memory repository |
| 2 | Drift вместо памяти, `watchPoints` / `getPoints`, тесты |
| 3 | Сессии `Track`, миграция Drift v1→v2, история, детали трека, восстановление активной записи |
| 4 | `LocationSource`, реальный GPS через geolocator, demo-fallback, разрешения Android |
| 5 | Пауза/продолжение, lifecycle при сворачивании, явные UI-состояния записи |
| 6 | Android Platform Channel, foreground service, запись при свёрнутом UI |
| 7 | Пакетная запись, throttle UI, `BlocSelector`, isolate для трека/GPX |

Работает сейчас:

- Старт / пауза / продолжение / стоп / удаление сессии
- На iOS/desktop сворачивание ставит запись на паузу
- На Android запись продолжается в foreground service
- На Android/iOS — реальные GPS-точки
- На Windows/desktop/тестах — demo-источник координат
- Сохранение в SQLite (`trail_log.sqlite`)
- История треков + просмотр маршрута
- Карта OpenStreetMap на экране записи и деталях трека (сдвиг, зум, север сверху)
- Восстановление незавершённого трека после перезапуска
- Обработка отказа в разрешении и выключенного GPS
- Тема в духе Dracula (тёмная)
- Cubit + `TrackRepository` + `LocationSource` + Drift
- Пакетная запись точек, throttle UI, точечные rebuild
- Дистанция и GPX на деталях трека, длинный трек считается в isolate
- Unit / widget тесты на репозиторий, Cubit и базовый сценарий

Ещё не сделано (сознательно отложено):

- REST / auth / sync
- Hive, CI/CD, iOS-публикация

## Следующие шаги (порядок)

Не прыгать через этапы: каждый шаг должен опираться на предыдущий.

### Итерация 4 — реальный GPS (foreground) — готово

- `LocationSource` + `GeolocatorLocationSource` / `DemoLocationSource`
- Разрешения Android (`ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION`)
- Запись реальных координат в существующий `Track`
- Обработка отказа / выключенного GPS
- Demo-fallback для desktop/тестов

### Итерация 5 — жизненный цикл Flutter — готово

- `TrackStatus.paused`, pause/resume в Repository, Drift schemaVersion 3
- Пауза / продолжение записи
- Сворачивание ставит запись на паузу; возврат не продолжает GPS сам
- Явные состояния UI: запись, пауза, ожидание GPS, нет разрешения, GPS выключен, нет сигнала

### Итерация 6 — Platform Channel + foreground service (Android) — готово

- MethodChannel / EventChannel
- Kotlin foreground service + notification
- Поток координат при свёрнутом UI, drain очереди в Drift
- ADR: [docs/adr-platform-channel.md](adr-platform-channel.md)

### Итерация 7 — производительность — готово

- Пакетная запись точек через `addPoints`
- UI обновляется не чаще 4 раз в секунду
- `BlocSelector` на статусе, preview, метриках и кнопках
- Isolate: дистанция, downsample preview, GPX
- ADR: [docs/adr-performance.md](adr-performance.md)
- DevTools: [docs/devtools-performance.md](devtools-performance.md)

### Итерация 8 — REST + auth + offline sync

- Access / refresh token
- `refreshPoints` / upload очереди через один `TrackRepositoryImpl`
- Offline-очередь статусов: pending / syncing / synced / failed
- Secure storage для токенов (не Hive)

### Итерация 9 — тесты и CI/CD

- Больше unit / widget / integration
- Fake GPS provider
- GitHub Actions: analyze, format, test, APK artifact

### Итерация 10 — iOS / портфолио

- Background location notes, Info.plist
- README с архитектурой, GIF, ADR
- Публичный репозиторий для собеседований

## Как быстро вспомнить проект

1. Открыть этот файл.
2. Запустить приложение: `flutter run`.
3. Нажать «Старт» → появляются точки (GPS или Demo) и линия на карте OSM.
4. «Остановить» → трек в истории (иконка часов в AppBar).
5. Перезапуск во время записи → активный трек восстанавливается.

Ключевые файлы:

- `lib/main.dart` — создание БД, `TrackRepositoryImpl`, `LocationSource`
- `lib/app/trail_log_app.dart` — `RepositoryProvider` + `TrackingCubit`
- `lib/features/tracking/domain/location/location_source.dart` — интерфейс источника координат
- `lib/features/tracking/data/location/channel_location_source.dart` — Android channel
- `android/app/src/main/kotlin/com/example/kalima/` — foreground service
- `lib/features/tracking/` — запись сессии
- `lib/features/tracking/presentation/widgets/track_map.dart` — карта OSM, линия трека
- `lib/features/track_history/` — список и детали
- `lib/features/tracking/domain/track_analysis.dart` — дистанция, downsample, GPX
- `lib/features/tracking/data/isolate_track_analyzer.dart` — `compute` для длинного трека
- `lib/core/database/app_database.dart` — Drift, schemaVersion = 3
- `lib/app/tracking_lifecycle_scope.dart` — WidgetsBindingObserver

## Принцип развития

Сначала рабочий сценарий «трек + локальная история», затем GPS, фон, сеть, тесты, CI.  
Каждая итерация должна оставлять приложение запускаемым и демонстрируемым.

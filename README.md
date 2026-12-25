# TrailLog (`kalima`)

Пет Flutter-приложение для портфолио: запись GPS-маршрутов, локальное хранение в Drift и история треков.

**Цель:** показать Clean Architecture, feature-first, Bloc, Drift, offline-first, platform channels, foreground service, а позже — REST/auth, тесты и CI/CD.

## Документация

Полное описание продукта, архитектуры, **текущего шага** и roadmap:

→ [docs/PROJECT.md](docs/PROJECT.md)

Почему свой channel, а не foreground-режим geolocator:

→ [docs/adr-platform-channel.md](docs/adr-platform-channel.md)

Почему пакетная запись, `BlocSelector` и isolate:

→ [docs/adr-performance.md](docs/adr-performance.md)

## Сейчас (кратко)

Итерация **7** готова:

- сессии треков (`recording` / `paused` / `finished`)
- Drift SQLite
- экран записи + история + детали
- карта OpenStreetMap на записи и деталях трека
- пауза / продолжение записи
- Android: свой MethodChannel/EventChannel + foreground service
- на Android запись продолжается при свёрнутом приложении
- iOS: GPS через `geolocator`
- demo-источник на desktop и в тестах
- пакетная запись точек, throttle UI, `BlocSelector`
- дистанция и GPX на деталях трека, isolate для длинного трека

**Следующий шаг:** итерация 8 — REST + auth + offline sync.

## Запуск

```bash
flutter pub get
dart run build_runner build   # если меняли Drift-таблицы
flutter run
```

На Android/iOS при первом «Старт» потребуется разрешение на геолокацию. На Android 13+ также нужно разрешение на уведомления.

## Структура

```text
lib/
  app/           # приложение, тема, DI через Provider
  core/          # общая БД
  features/
    tracking/        # активная запись + LocationSource
    track_history/   # история
android/.../kalima/  # foreground service и platform channels
```

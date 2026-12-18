# TrailLog (`kalima`)

Пет Flutter-приложение для портфолио: запись GPS-маршрутов, локальное хранение в Drift и история треков.

**Цель:** показать Clean Architecture, feature-first, Bloc, Drift, offline-first, а позже — platform channels, foreground service, REST/auth, тесты и CI/CD.

## Документация

Полное описание продукта, архитектуры, **текущего шага** и roadmap:

→ [docs/PROJECT.md](docs/PROJECT.md)

## Сейчас (кратко)

Итерация **5** готова:

- сессии треков (`recording` / `paused` / `finished`)
- Drift SQLite
- экран записи + история + детали
- пауза / продолжение записи
- сворачивание приложения ставит запись на паузу
- восстановление активной или paused-сессии после перезапуска
- реальный GPS на Android/iOS (`geolocator`)
- demo-источник на desktop и в тестах

**Следующий шаг:** итерация 6 — Platform Channel + foreground service (Android).

## Запуск

```bash
flutter pub get
dart run build_runner build   # если меняли Drift-таблицы
flutter run
```

На Android/iOS при первом «Старт» потребуется разрешение на геолокацию.

## Структура

```text
lib/
  app/           # приложение, тема, DI через Provider
  core/          # общая БД
  features/
    tracking/        # активная запись + LocationSource
    track_history/   # история
```

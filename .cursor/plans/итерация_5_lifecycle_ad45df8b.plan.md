---
name: Итерация 5 Lifecycle
overview: "Следующий шаг — итерация 5: жизненный цикл Flutter. Добавить паузу/продолжение записи, реакцию на сворачивание и возврат, и явные UI-состояния, не трогая platform channel и foreground service."
todos:
  - id: domain-pause
    content: TrackStatus.paused, pause/resume в Repository, Drift v3
    status: completed
  - id: lifecycle-cubit
    content: Lifecycle observer, pause/resume и locationIssue в TrackingCubit
    status: completed
  - id: ui-states
    content: "UI: Пауза/Продолжить и явные статусы записи"
    status: completed
  - id: tests-docs
    content: Тесты pause/lifecycle и обновление docs
    status: completed
isProject: false
---

# Итерация 5 — жизненный цикл Flutter

## Контекст

Итерация 4 готова: запись идёт через [`LocationSource`](lib/features/tracking/domain/location/location_source.dart), точки пишутся в Drift, активный трек восстанавливается после перезапуска.

Сейчас [`TrackingCubit`](lib/features/tracking/presentation/cubit/tracking_cubit.dart) знает только `isRecording`. Нет паузы, нет реакции на `AppLifecycleState`, нет явных состояний «нет разрешения / нет сигнала». Foreground service остаётся на итерацию 6.

## Решение

Пауза — отдельный статус сессии, не «стоп».

- `TrackStatus`: `recording`, `paused`, `finished`
- Drift schemaVersion `2 → 3` (миграция статуса, без новой таблицы)
- `getActiveTrack()` возвращает `recording` или `paused`
- Пользователь может поставить запись на паузу и продолжить
- При `paused` / `inactive` / `hidden` поток GPS останавливается, трек не завершается
- При `resumed`: если трек был `recording` — поток снова стартует; если `paused` — остаётся на паузе
- UI показывает: запись, пауза, ожидание GPS, нет разрешения, GPS выключен, нет сигнала

```mermaid
flowchart TD
  Start[Старт] --> Recording[recording]
  Recording --> PauseBtn[Пауза]
  Recording --> Background[App paused]
  PauseBtn --> Paused[paused]
  Background --> Paused
  Paused --> ResumeBtn[Продолжить]
  ResumeBtn --> Recording
  Recording --> Stop[Остановить]
  Paused --> Stop
  Stop --> Finished[finished]
```

## Что сделать

1. **Domain + Drift**
   - Добавить `TrackStatus.paused` в [`track.dart`](lib/features/tracking/domain/entities/track.dart)
   - Методы репозитория: `pauseTrack(String trackId)`, `resumeTrack(String trackId)`
   - [`TrackRepositoryImpl`](lib/features/tracking/data/repositories/track_repository_impl.dart): `getActiveTrack` ищет `recording` или `paused`
   - [`app_database.dart`](lib/core/database/app_database.dart): schemaVersion 3, миграция без потери данных
   - `dart run build_runner build`

2. **Lifecycle observer**
   - Виджет-обёртка в `lib/app/` с `WidgetsBindingObserver`
   - События передаются в `TrackingCubit.onAppLifecycleChanged`
   - Cubit не импортирует Flutter widgets сверх необходимого; lifecycle-логика живёт в Cubit

3. **TrackingCubit / TrackingState**
   - `isPaused`, `locationIssue` (`none`, `permissionDenied`, `serviceDisabled`, `noSignal`)
   - `pauseRecording()` / `resumeRecording()`
   - На паузе `_persistPoint` игнорирует новые точки
   - Если во время записи долго нет точек — `noSignal`
   - Восстановление: paused-трек поднимается без автостарта GPS

4. **UI**
   - [`tracking_page.dart`](lib/features/tracking/presentation/pages/tracking_page.dart): кнопки Пауза / Продолжить
   - Заголовки: «Запись идёт», «Пауза», «Ожидание GPS…», «Нет разрешения», «GPS выключен», «Нет сигнала»
   - История: paused-трек отображается как «На паузе»

5. **Тесты и docs**
   - Тесты Cubit: пауза не пишет точки, resume снова пишет, restore paused
   - Тест репозитория: pause/resume и `getActiveTrack`
   - Обновить [`docs/PROJECT.md`](docs/PROJECT.md) и [`README.md`](README.md): итерация 5, следующий шаг — platform channel

## Вне скоупа

- Foreground service, MethodChannel/EventChannel
- Background location permission
- REST / auth / Hive / CI

## Критерий готовности

- Пауза останавливает запись точек, трек не завершается
- После сворачивания запись не продолжает писать точки
- После возврата paused-сессия видна и может быть продолжена
- Перезапуск во время паузы восстанавливает paused-трек
- История и Drift-миграция не ломают старые треки

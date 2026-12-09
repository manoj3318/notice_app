# Notice 101

A small notice board on a single screen. Students see notices, unread ones stand
out, tapping a notice expands it in place and marks it read straight away, and a
failed save rolls back kindly with a Retry snackbar.

Stack: Flutter (Dart 3), flutter_riverpod + riverpod_annotation codegen,
go_router, dio (mock adapter), freezed, easy_localization (English and Bangla),
shared_preferences.

## How to run

This repo contains `lib/`, `assets/`, `test/` and config, but not the
`android/` and `ios/` folders or generated code. Do these once:

```bash
# 1. Create the platform folders around the existing code
flutter create --platforms=android,ios --project-name notice_board .
#    Check that lib/main.dart and pubspec.yaml are still ours (git diff), and
#    delete test/widget_test.dart if flutter create added it.

# 2. Dependencies and code generation (riverpod + freezed)
flutter pub get
dart run build_runner build --delete-conflicting-outputs

# 3. Checks
dart format .
flutter analyze
flutter test

# 4. Run
flutter run
```

If `flutter pub get` cannot resolve the versions in `pubspec.yaml`, run
`flutter pub upgrade --major-versions`.

For iOS, add `en` and `bn` to `CFBundleLocalizations` in `ios/Runner/Info.plist`
so the system knows the app supports Bangla.

## Seeing every state

Tap the three-dot menu, then **Debug switches** (debug builds only):

| To see | Do this |
| --- | --- |
| Loading (skeletons) | Open the app, or tap **Reload now**. The mock `GET /notices` answers after 5 seconds. |
| Empty | Turn on **Return an empty list**, then **Reload now**. |
| Error + Retry | Turn on **Fail the next load once**, then **Reload now**. Tap **Retry**: it succeeds, because the switch fires once. |
| Save rollback | Turn on **Fail the next save once**, then tap an unread notice. It opens, turns read, then goes back to unread with a "Couldn't mark as read" snackbar. Tap **Retry** in the snackbar. |
| "You're all caught up" | Mark everything read, then choose the **Unread** chip. |

The brief says to turn off the internet to see the error state. The mock API
never touches the network, so that does not do anything here; the debug switch
replaces it. The mock returns a real 503/500 response, so the app exercises the
same `DioException` path a real failure would.

## Architecture

```
lib/
  core/            theme, spacing, router, l10n keys, debug switch
  features/notices/
    domain/        Notice, NoticeFailure, NoticeRepository (interface + provider)
    data/          DTOs, Dio mock adapter, API, local read-state store, repository impl
    presentation/  controllers (Riverpod), screen, widgets
```

- **Screens never import the data layer.** `domain/notice_repository.dart`
  exposes `noticeRepositoryProvider`, which throws until it is overridden in
  `main.dart` by `noticeDataOverrides(...)` in `data/`. `main.dart` is the one
  composition root that knows about both sides. Tests override the same
  provider with a fake.
- **Mock API.** `MockNoticeAdapter` is a Dio `HttpClientAdapter` that implements
  the four endpoints in the brief with the same JSON shapes. It keeps read flags
  in memory. `GET` answers after 5 seconds; `POST` answers after 0.5 seconds.
- **Relative times.** The sample data has a time of day with no date, but the UI
  needs "2 h ago" and "Yesterday". The seed file stores `minutes_ago`, and the
  mock turns that into an ISO `published_at` plus a `server_time` on every
  request, so the demo data never goes stale.
- **Optimistic read with rollback.** `NoticesController.markRead` flips the item
  to read and lowers the badge at once, then calls the repository. On failure it
  restores the item to unread, collapses it (as in the wireframe) and emits a
  one-shot `SaveFailureEvent`; the screen shows a snackbar with Retry. No raw
  error text is shown anywhere.
- **Double tap protection.** A `savingIds` set ignores a second tap on an item
  whose save is still in flight. `markingAll` does the same for Mark all read.
- **Persistence.** After a successful save the repository stores the read ids in
  `shared_preferences`. On every fetch it merges them in (`serverIsRead OR
  locallyRead`), so read state survives a restart even though the mock server's
  memory is reset.
- **Unread is not colour alone.** Unread items have a bold title, a "New" text
  badge with a dot, a thicker border and a tinted background. Read items use a
  lighter weight and a muted colour. Screen readers hear "Unread" or "Read"
  first, and the body text when the card is expanded.
- **Unread filter and expanding.** Filtering is done on the client. If it were
  done by the server, opening a notice in the Unread view would make it vanish
  while you read it. Notices opened in the current view stay visible until you
  change the filter or refresh.
- **Theme.** All colours come from the `ColorScheme` (light and dark) built from
  the suggested palette. Chip fill and "New" text use a darker teal
  (`#0E7490`) because `#0891B2` is too light for small text on white. All
  spacing comes from `AppSpacing`.
- **Localisation.** No user-facing text is hard-coded. `LocaleKeys` is written
  by hand, not generated. Numbers in relative times use the locale's digits.

## What I cut

- Swipe to mark read/unread with undo, and the attachment chip. The sample data
  has no link field, and a chip that does nothing is worse than none.
- Widget and golden tests. The tests cover the repository, the mock adapter and
  the controller (optimistic update, rollback, double tap).
- Mark-as-unread: nothing in the UI needs it without swipe.

## What I would do with more time

- Widget tests for the three states and the snackbar Retry, and a golden test
  per theme.
- Let the server own the filter (`?filter=unread`, already supported by the mock)
  and keep a pinned item through a refetch.
- Retry with back-off for transient failures, and a "stale" banner on a failed
  background refresh.
- Swipe actions with undo, and attachment chips that open the link.

## AI usage log

See [`docs/AI_PROMPTS.md`](docs/AI_PROMPTS.md).

## Known gaps

- Screenshots and the 30-second screen recording are not in the repo; record
  them from a device or emulator.
- Generated files (`*.g.dart`, `*.freezed.dart`) are created by `build_runner`.
  Run it, then commit them so the repo builds from a fresh clone.

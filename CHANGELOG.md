# Async-tester changelog

## Unreleased

### Fixed

- `wait` and the release wait inside `call` no longer trap with "Iteration
  limit reached" when the awaited condition is met in the last allowed
  iteration (or already met with an iteration limit of `0`).
- `[requirements] moc` is `1.6.0`, which `core` `2.6.2` requires. It was
  `1.4.0`.

### Changed

- All errors name the method and the index. This includes calls without a staged
  response, `call_result` without a result, and wrong indices. If the tester has
  no name then the index is still shown.
- `dispose` also traps if a response was not released.

### Added

- `dispose` for `CallTester` and `ReleaseTester`.

## 0.1.0

### Changed

- Updated `core` from `2.5.0` to `2.6.2`.
- Lowered `[requirements] moc` from `1.6.0` to `1.4.0`.
- Migrated to moc 2.0.0: removed redundant `async*` in function bodies
  (M0277) and applied dot notation (M0236).

## 0.0.4

### Changed

- Updated `core` from `2.0.0` to `2.5.0`.
- Updated `[requirements] moc` from `1.0.0` to `1.6.0`.

### Fixed

- Resolved compiler warning in `src/lib.mo`.

## 0.0.3

- Add code documentation

## 0.0.2

- Switch from base to core 2.0.0

## 0.0.1

- Initial version

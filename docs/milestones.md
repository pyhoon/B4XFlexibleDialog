# B4XFlexibleDialog Milestones

The library is being developed incrementally. Planned features below are not claims of current platform support. Current implementation status is summarized in [`TODO.md`](TODO.md) and [`README.md`](../README.md).

## Product direction

Build a reusable JSON-first preferences framework with definitions independent of values, localization, presentation, and persistence. Keep controller/model logic independent of UI controls; isolate platform renderers and file providers. Validate each B4X platform separately.

## M0 — Definition contract and B4J model — complete

Version-1 JSON schema and B4J parser/validator for the initial four preference types. The model checks required fields, IDs, duplicate IDs, supported types, defaults, number bounds, and choice items. The source and demo JSON are included.

## M1 — B4J core and basic preferences dialog — complete

Implemented and manually exercised in the B4J demo:

- `text`, `number`, `switch`, and `choice` controls.
- Controller-owned committed values and draft values; validate before Save/commit; Cancel and window close discard edits.
- Programmatic typed get/set and `GetValues` snapshots.
- Before-save, after-save, and dialog-closed callbacks.
- English/Malay runtime localization and basic light/dark theme.
- Demo/core assertions and API/schema documentation.

This milestone has in-memory state only. Values surviving dialog close/reopen is supported; restoration after application restart is intentionally not supported yet.

## M2 — B4J full-page renderer — complete

The B4J `PrefsPage` mounts in a caller-provided `AnchorPane`, keeps caller navigation and unrelated children intact, and shares the model/controller with the modal dialog. It supports the same four controls and explicit Save/Cancel semantics; the demo has a mount/remove page action. Programmatic values and language/theme changes refresh the mounted view. It compiled with B4JBuilder 10.70 and interactive page sizing, scrolling, save/cancel, theme/language refresh, and repeated mount/dispose checks were reported passing.

## M3 — Additional preference types and validation — complete

The B4J model/controller and both renderers include multiline, password, checkbox, multichoice, date, time, datetime, slider, label, and action alongside text, number, switch, and choice. Dates use ISO `yyyy-MM-dd` strings; time/datetime use timezone-free 24-hour strings; sliders use numeric min/max values. `label` and `action` are non-value preferences excluded from value maps; actions raise the `<prefix>_Action` callback. Required/minLength/maxLength string validation and defensive multichoice list values are implemented. `ResetToDefaults` and `ResetPreference` value operations and draft-reset Reset buttons are implemented in both presentations. All controls and behaviors are build-verified and were reported passing in the demo, including label/action localization, the action callback, and Reset semantics. `file`, `directory`, and `custom` remain in later milestones (M5/M7).

## M4 — Persistence and migrations — complete

`PrefsStore` provides map-backed persistence with JSON import/export, independent of controller state. When a store is set, committed values persist after Save/commit, programmatic `SetValue`, and reset. Saving merges committed values into the stored map so unknown keys are preserved; loading applies only known, valid value preferences. `ExportValues`/`ImportValues` support JSON round-tripping, and the store exposes its own schema version separately from library versioning. The B4J demo persists to an application-owned file under `File.DirApp` and restores it at startup; a full close-and-relaunch restored the saved values (`Restored 12 value(s)`).

## M5 — File and directory preferences — complete

`PrefsFileProvider` defines the picker contract and `PrefsFileResult` normalizes selections (success/cancelled, path, URI, display name, MIME type, access). The B4J implementation uses JavaFX `FileChooser`/`DirectoryChooser` with optional extension filters; applications may supply their own picker via `SetCustomHandler`, so no external picker is mandatory. `file` and `directory` preference types are integrated into the schema, model, controller, and both presentations, with cancel-preserves-value, optional Clear, and optional copy-to-app-storage. URI/path/access limitations are documented. Browse/Clear and extension filtering were verified in both presentations. Copy-to-app-storage is implemented but was not exercised because the demo definition disables it.

## M6 — B4A adapter — complete (B4i not planned)

The shared modules (`PrefsModel`, `PrefsController`, `PrefsLocalization`, `PrefsTheme`, `PrefsStore`, `PrefsFileResult`) avoid JavaFX and compile unchanged on B4A (verified with B4ABuilder 14.20 through code, resource, and dex steps). A `PrefsSelfTest` class runs the core assertions without any UI, and a minimal B4A project reuses the same sources via relative module references and displays the result at startup. The B4A self-test reported `passed=29 failed=0` on device. The facade (`B4XFlexibleDialog`), the modal dialog (`PrefsDialog`), and the embeddable page (`PrefsPage`) were then ported to branch per platform with `#If` and now compile on both B4J and B4A (verified with both builders; the B4J demo also runs clean headlessly), retiring the separate B4A `PrefsRenderer`. `PrefsFileProvider`'s built-in pickers stay B4J-only; non-B4J callers use `SetCustomHandler`. Both B4A presentations were then exercised on the Android emulator: the overlay dialog is themed from the active `PrefsTheme` (card, labels, inputs, and all five footer buttons), its Language button toggles to Malay and its Theme button toggles to dark, the footer buttons keep full labels with even gaps, and the embedded page renders the same form sharing committed values with the dialog. The B4A IDE now compiles with no warnings (B4J-only members are guarded and unused stub parameters are annotated), and `PrefsDirPicker` was consolidated into one guarded cross-platform source file staged under both `B4A/` and `B4i/`. B4i is **not planned for the near term** (it needs a Mac/hosted builder and has no scheduled work); its project and facade/page/picker branches are kept only so the shared source compiles and should be treated as unverified, compile-only stubs. B4J and B4A are the implemented, exercised targets for this release.

## M7 — Extensibility and release — complete

The `custom` type is implemented end to end on B4J: schema/model require `options.renderer`, the controller passes values through untouched (with deep-cloned snapshots), and `RegisterCustomRenderer` binds renderer names to module-hosted lifecycle subs (create/read/validate/refresh/dispose). Both the dialog and page renderers drive the same lifecycle, fail fast on unregistered names, and dispose handles on close. A sample 1–5 rating renderer ships in the B4J demo and library-test example, with theme-aware styling verified in both presentations. A demo-only spike then drove third-party controls through the same lifecycle: a code-built XUI Views `B4XFloatTextField` and a MediaChooser-backed image picker with an XUI Views thumbnail, both re-themed from `_Refresh`. Those libraries are referenced by the demo projects only; the shipped renderers keep no MediaChooser or XUI Views dependency. The custom lifecycle is ported to the cross-platform dialog/page and the B4A demo registers the same rating sample. API compatibility is verified: the facade, dialog, and page compile against B4JBuilder 10.70 and B4ABuilder 14.20, and the public API and callback contracts are documented in the README. The shared, UI-free `PrefsSelfTest` now also runs on B4J (29 passed, 0 failed), matching the B4A/B4i validation projects, and `tools/run-b4j-tests.ps1` builds and runs the B4J harness headlessly for repeatable checks. The `.b4xlib` packages the full cross-platform module set and was verified from a fresh project; the cross-platform port was documented as 0.2.0 with build/test instructions in the README. The B4A `Show` overlay and the custom renderer were then verified on the Android emulator: the card is hosted inside the B4XPages root via `SetDialogHost` and raised above elevated host buttons, all five footer buttons keep working after a language toggle, and the `satisfaction` rating renderer recreated at its stored value, accepted a tap (3→5), committed on Save, and re-rendered 5 on reopen.

## 1.0 — Stable release — complete

Version 1.0.0 freezes the B4J/B4A public facade and theme API for the 1.x line. `PrefsTheme` now controls focus behaviour (`FocusEnabled`, `FocusRingVisible`, `SwitchFocusRingVisible`), the modal frame (`DialogBorderVisible`, `DialogBorderWidth`, `DialogBorderColor`, `DialogCornerRadius`), and the B4J header close button (`HeaderCloseFocusRingVisible`, `HeaderCloseText`, `HeaderCloseFontFamily`, `HeaderCloseFontSize`). The B4J example and library harness both exercise the border, rounded corners, and Material Icons close glyph. The shared self-test reports 37/37 on B4J and the inline harness reports 88 checks, and the B4A project builds with B4ABuilder 14.20. B4i remains out of scope with compile-only stubs.

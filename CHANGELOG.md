# Changelog

## 1.21.0 - B4A switch renderer

- B4A now renders `switch` preferences with the same classic track/thumb control as B4J in both the dialog and the embedded page; `checkbox` stays a checkbox. The switch uses the normal draft/Save/Cancel flow and follows `SwitchTrackColor` when off.
- Fixed B4A compilation of `PrefsPage` after the 1.20.0 switch renderer change: the switch-only maps are initialized on both platforms and `ReadBoolControl` / `SetBoolControl` are shared instead of being B4J-only.

## 1.20.0 - page switches, date picker and header polish

- `PrefsPage` (B4J) now renders `switch` preferences with the same classic track/thumb control as the dialog; `checkbox` stays a checkbox. Removed the unused `SwitchCheckCss`.
- DatePicker: 1 px rounded border, transparent editor/arrow borders, themed calendar button and month/year navigation arrows in light and dark mode.
- ComboBox arrow buttons follow the input palette in light/dark mode (normal and searchable lists).
- Header X stays transparent in normal/focused/pressed states and across theme switches; hover still shows the red state. Its glyph now uses `HeaderTextColor` explicitly, so it is light on dark headers instead of falling back to the JavaFX default dark text.
- `CheckboxFocusRingVisible` independently controls checkbox focus rings (default True).
- Added `PrefsTheme.SwitchTrackColor` for the switch off-state track; fixes the track blending into a dark dialog background when `InputBorderColor` matches it.
- Added optional `<prefix>_ThemeToggle` plus live `SetTheme` refresh for open dialogs. The built-in Theme button now updates the header colours with the mode, and `IsDark` tracks the selected mode even when the host overrides `BackgroundColor`.
- `SetTheme` only refreshes a visible dialog; `Initialize` clears the previous dialog reference, so reusing one facade across editors cannot call a closed instance.

## 1.1.0 - header, focus, switch, search polish

- `PrefsTheme`: added `HeaderBackgroundColor` / `HeaderTextColor` (default secondary button colours) and filled out `DialogBorder*`, focus flags and `HeaderClose*` fields.
- The B4J dialog is undecorated with a custom header: theme background, top/side border only, rounded top corners, X close, and drag support.
- Custom classic switch (track + thumb) with configurable focus ring; no ToggleButton pressed-state flash.
- All choice lists are editable and filter on key release; navigation keys (arrows/Enter/Tab/Esc) bypass filtering; Save resolves exact or unique-contains values.
- Required preferences append a ` *` marker to their title.
- Added `CheckboxFocusRingVisible` (default True), mirroring `SwitchFocusRingVisible`, so checkbox focus rings can be disabled independently.
- `password` preferences now show an inline eye icon inside the field on B4J and B4A (dialog and page) to toggle reveal; the localized `ui.show_password` / `ui.hide_password` keys are used for the desktop tooltip and fall back to defaults.
- Added `GetPageItem` / `GetPageTitle` and `GetDialogItem` / `GetDialogTitle` view accessors, plus the optional `<prefix>_DialogReady` event for styling a B4J modal before it appears.
- Added `PrefsTheme.UiFont` / `UiFontSize` for custom UI fonts (including custom Chinese fonts) and `ButtonBold` for bottom action buttons on B4J and B4A.
- The B4J header close button shows a red hover background with a white glyph; the configurable focus ring stays visible.

## 1.0.0 - stable release

- First stable release for B4J and B4A; the public facade and theme API are frozen for 1.x. B4i remains out of scope with compile-only stubs.
- Added `PrefsTheme.FocusEnabled` and `PrefsTheme.FocusRingVisible`, both `True` by default. `FocusEnabled = False` removes keyboard focusability from the B4J dialog/page controls; `FocusRingVisible = False` suppresses the accent focus border and faint halo while focus still works. B4A keeps native Android focus behaviour.
- Added `PrefsTheme.SwitchFocusRingVisible` (`True` by default). Set it to `False` to hide the focus ring on `switch` preferences only while inputs, choices, checkboxes and buttons keep theirs.
- Added `PrefsTheme.DialogBorderVisible`, `DialogBorderWidth`, and `DialogBorderColor` for an optional outer modal border on B4J and B4A (hidden by default).
- Added `PrefsTheme.DialogCornerRadius` for rounded modal corners on B4J (transparent stage + clipped content) and B4A (rounded card); `0` keeps square corners.
- Added `PrefsTheme.HeaderCloseFocusRingVisible`, `HeaderCloseText`, `HeaderCloseFontFamily`, and `HeaderCloseFontSize` so the B4J header X can use Material Icons/FontAwesome glyphs and optionally show a focus ring. The ring uses the header text color so it contrasts with the accent header. The button is sized from the font and uses zero padding, so icon glyphs are not collapsed to an ellipsis.
- The B4J B4XPages demo and the B4J library harness enable the dialog border, rounded corners, and Material Icons close button with the focus ring.

## 0.9.0 - classic switch

- B4J `switch` preferences use a small custom classic switch (rounded accent track, white thumb, title label) instead of a ToggleButton, so there is no pressed-state corner flash.

## 0.8.0 - switches and searchable choices

- B4J `switch` preferences now render as a custom rounded **ON/OFF button** (accent when on, theme background when off) instead of a ToggleButton pill, avoiding the pressed-state corner flash; `checkbox` preferences keep the checkbox.
- **All** choice lists are editable and filter while typing (no 8-option threshold); Save resolves the typed display text back to the option value (and reports the normal choice-validation error if nothing matches).
- The B4J dialog is undecorated and draws its own header (title + X close, draggable); Cancel/Esc still close. The header has an input-background fill and a 1px divider so it is visible.
- Typed choice text filters on key release and resolves to a unique contains match on Save (autocomplete), not only an exact display match.

## 0.7.0 - checkbox focus padding

- Checkbox/switch focus rings use `-fx-border-insets: -4 -4 -4 -12` and a 6px radius: the accent border sits 12px to the left of the box, so it no longer hugs the checkbox and label. Other controls keep the 2px border at their bounds.

## 0.6.0 - theme toggle keeps the accent

- `PrefsTheme.Toggle` (the dialog's Theme button) now preserves the active `AccentColor` and `PrimaryButtonTextColor` across light/dark switches, so host branding (e.g. an orange accent) no longer reverts to the library default blue.

## 0.5.0 - Esc cancels

- The modal dialog installs a `KEY_PRESSED` filter on its root: **Esc** closes it exactly like the Cancel button (`Saved = False`, draft discarded). Works while focus is inside any control.

## 0.4.0 - focus accent border

- Focused inputs/choices/checkboxes/buttons keep the faint focus halo from 0.3.0 and also get a **2px accent border** through a focus listener, because inline styles override JavaFX pseudo-class focus rules.
- B4J manifest now declares the `JavaObject` dependency used by the focus listener.
- Applies to both the modal `PrefsDialog` and the embedded `PrefsPage`.

## 0.3.0 - focus visibility

- Inputs, choices, date fields, checkboxes/check buttons and action/secondary buttons now draw the JavaFX **faint focus halo** (`rgba(accent, 0.45)`) instead of suppressing it (`transparent`). Tab focus is clearly visible on both light and dark themes.
- Applies to both the modal `PrefsDialog` and the embedded `PrefsPage`.

## 0.2.0 - cross-platform port

- Made the facade `B4XFlexibleDialog` cross-platform: `Show` drives `PrefsDialog` on B4J (blocking) and B4A (async overlay) and fires exactly one `_DialogClosed`; `CreatePage`/`RefreshPage`/`DisposePage` work on B4J+B4A; added `SetDirectoryValue` for host-driven directory picks.
- Rewrote `PrefsDialog` with B4J/B4A/B4i branches so the modal dialog runs on B4A (previously B4J-only); first pass at the shared `MultiValues` state, per-slider min/max, and `B4XView`-based overlay teardown.
- Added a cross-platform `PrefsPage` (B4J JavaFX scroll pane; B4A `ScrollView` of native controls; B4i stub) so `CreatePage` works on B4A.
- Guarded `PrefsFileProvider`'s B4J `FileChooser`/`DirectoryChooser` behind `#If B4J`; non-B4J callers now get a clear "call `SetCustomHandler`" failure.
- Retired the separate B4A `PrefsRenderer` (and its B4i stub) in favour of the shared dialog/page; updated the `.b4xlib` packaging so `PrefsDialog`, `PrefsPage`, `PrefsFileProvider`, and the facade ship as shared modules.
- Reworked the shared demo `B4XMainPage` to drive the library through the facade on every platform (drops the hand-built B4A overlay and Save/Cancel chrome).
- Fixed the B4J `PrefsDialog` failing on show (`Object should first be initialized (B4XView)`) by creating the inner content `Pane` before assigning it to the `B4XView`, mirroring `PrefsPage`.
- Finalized the cross-platform facade API and callback contracts; verified compiling against B4JBuilder 10.70 and B4ABuilder 14.20.
- Ran the shared, UI-free `PrefsSelfTest` on B4J (29 passed, 0 failed) for parity with the B4A/B4i validation projects, alongside the B4J harness's inline assertions (80 passed, 0 failed).
- Added `tools/run-b4j-tests.ps1`, a repeatable headless runner that builds the B4J harness and fails on any `FAIL:` line or non-zero self-test failure count.

## Unreleased — Milestone 3 progress

- Added `multiline`, `password`, and `checkbox` to the B4J model, dialog, page, and demo.
- Added `required`, `minLength`, and `maxLength` string validation to the version-1 schema, model, and controller.
- Added multi-select ListView preferences with list-value snapshot copying.
- Added ISO date preferences using B4J DatePicker and numeric slider preferences.
- Added validated `HH:mm` time and timezone-free `yyyy-MM-dd'T'HH:mm` datetime preferences.
- Added non-value `label` and `action` preferences; action buttons raise a `<prefix>_Action` callback.
- Added `ResetToDefaults` / `ResetPreference` value operations and draft-reset Reset buttons in both presentations.
- Added `PrefsStore` persistence: map-backed storage, JSON import/export, unknown-key preservation, and auto-persist after commit/set/reset.
- Added the `custom` preference type with `RegisterCustomRenderer` and a create/read/validate/refresh/dispose lifecycle in both B4J presentations, plus a sample rating renderer.
- Added `GetTheme` so custom renderers can follow the active theme; the sample rating buttons use theme accent/button colors.
- Ported the custom renderer contract to the B4A renderer (create/read/validate/dispose, fail-fast registration) with a matching rating sample (on-device verification pending).
- Added `file` and `directory` preference types with a `PrefsFileProvider`/`PrefsFileResult` picker abstraction, extension filters, optional Clear, and optional copy-to-app-storage.
- Added a shared `PrefsSelfTest` class and B4A/B4i validation projects; the B4A project reuses the shared sources and compiles with B4ABuilder (runtime self-test pending on device).
- Added a B4A activity-form renderer (`PrefsRenderer`) with the same controller Save/Cancel semantics; compiles with B4ABuilder (on-device verification pending).
- Added B4A `file` selection via `ContentChooser` with MIME filtering and optional copy to app-internal storage (on-device verification pending); directory picking remains unimplemented.
- Added B4A `directory` selection via `ExternalStorage` with persistable tree URIs (on-device verification pending).
- Replaced the B4A directory flow with a dependency-free `PrefsDirPicker` (SAF tree URIs, no `DocumentFile` requirement) after `ExternalStorage` crashed on a missing legacy class.
- Added a `.b4xlib` packaging script and generated `dist/B4XFlexibleDialog.b4xlib` (shared modules at root, B4J modules under `B4J/`).
- Added startup assertions for the new value types and validation cases.
- Cast the public view API to `B4XView` and added a B4A B4XPages example; later collapsed the example's `AppHost` dispatcher and per-platform `PrefsHost` classes into the single shared `B4XMainPage`.
- Set the B4J manifest dependency to `Json, jXUI` and the B4A one to `Phone, XUI, JavaObject` (dropped `jFX`/`Core`).
- Added documented B4i stubs (`B4i/PrefsRenderer`, `B4i/PrefsDirPicker`), shipped them in the `.b4xlib` under `B4i/`, and made the B4i project a self-consistent self-test harness.

## 0.1.0 — Milestone 1 foundation

- Added the B4J JSON definition model, committed/draft controller, four basic controls, modal Save/Cancel flow, runtime language dictionaries, and light/dark theme.
- Defined JSON schema version 1 and a runnable four-control demo.
- Initialize themes through `PrefsTheme.Initialize(Dark As Boolean)` and show the current demo language/theme state visibly.
- No cross-platform API is claimed as implemented.

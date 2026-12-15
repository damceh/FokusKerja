---
status: accepted
---

# A fixed global shortcut registered with Carbon

A menu-bar timer is most useful when it can be opened without reaching for the mouse. ⌃⌥F toggles the popover from any app, registered with Carbon's `RegisterEventHotKey`. The combination is fixed; there is no recorder in the app.

## Considered options

- **An `NSEvent` global monitor or a `CGEvent` tap.** Both can see every key press in every app, which needs the Accessibility or Input Monitoring permission, and a permission prompt that reads "FokusKerja wants to watch your keyboard" is out of proportion for one shortcut.
- **A shortcut library** (for example KeyboardShortcuts or MASShortcut). Adds a recorder and storage, but the project has no third-party dependencies.
- **A user-recorded shortcut.** More flexible, and more UI, storage and conflict handling for a feature most people would leave on the default.
- **Carbon `RegisterEventHotKey` (chosen).** Old, but still the supported way to register one global hot key, and the system only tells the app about that one combination. No permission is needed and no other key press is ever seen.

## Consequences

- Carbon does not detect a conflict with another app. If another app registers ⌃⌥F too, both registrations can succeed and both apps may react to the key press (a second process registered the same combination without an error when this was tried). Registration fails only when the system itself refuses, for example for a reserved combination; the app then logs it and carries on without the shortcut, and the menu and the status item still work. ⌃⌥F was picked because few apps use it.
- The shortcut cannot be changed in the app. A recorder can be added later without changing this decision.
- Carbon is a legacy framework. If Apple removes `RegisterEventHotKey`, this is the only place to change (`GlobalHotKey`, behind the `HotKeyBackend` protocol).
- The shortcuts inside the popover (Space, ⌘↩, ⌘P) are not global. They are handled by the popover's own key monitor, and Space is ignored while the user types in the task field.

---
status: accepted
---

# A hand-kept string catalog, compiled into the bundle by the build scripts

FokusKerja speaks English and Indonesian, following the system language. The strings live in one Xcode String Catalog, `Resources/Localizable.xcstrings`, with English as the source language and Indonesian as the translation. `run.sh` and `make-release.sh` compile it with `xcrun xcstringstool compile` into `Contents/Resources/en.lproj` and `id.lproj`, and `Info.plist` lists both in `CFBundleLocalizations`.

## Considered options

- **SwiftPM resources (`resources: [.process("Localizable.xcstrings")]`).** The usual way in a package, but SwiftPM puts the result in a separate `FokusKerja_FokusKerja.bundle` that the code finds through `Bundle.module`. For an executable that bundle sits next to the binary, not inside the `.app`, so the app either crashes at launch when it is missing or ships unsealed content that breaks `codesign`. SwiftUI's `Text("…")` also looks in `Bundle.main`, not `Bundle.module`.
- **Let the compiler extract the strings** (`-emit-localized-strings`, then `xcstringstool sync`). This is what Xcode does, but in this toolchain it wrote output for only some source files per build, so the catalog would silently miss strings. It was tried and dropped.
- **A third-party localization tool.** Adds a dependency for 140 strings.
- **A catalog kept by hand, compiled by the scripts (chosen).** Plain files, no dependency, and the layout in the `.app` is exactly what macOS expects, so `Text("…")`, `String(localized:)` and AppKit all find the strings in `Bundle.main`.

## Consequences

- A hand-kept catalog can drift from the code, so tests guard it (`LocalizationCatalogTests`): every key has a translated Indonesian value with the same placeholders, no key is left over from deleted code, every literal the code localizes has a key, and the catalog is compiled and the interpolated keys are looked up in the result. A new user-facing string without a catalog entry fails `swift test`, for the forms the scan understands: literals given to `Text`, `Button`, `Label`, `Toggle`, `TextField`, `.help`, `.accessibilityLabel/Value/Hint` and `String(localized:)`. Text built any other way, for example a plain `String` in a model that never goes through `String(localized:)`, is not seen, so the rule below still has to be followed by hand.
- A string only localizes by itself when it is a literal handed to SwiftUI (`Text`, `Button`, `.help`, …). Anything that goes through a `String` parameter, a ternary or a model, and everything shown by AppKit (alerts, menu items, notifications), must use `String(localized:)`.
- Interpolations become `%@` (text) and `%lld` (whole numbers) in the key. Types such as `AppVersion` are passed as `.description`.
- Adding a language means translating every key in the catalog and listing the language in `CFBundleLocalizations`. The completeness, placeholder and compile tests read that list, so they then cover the new language; the lookup assertions for interpolated keys name Indonesian values and need a few lines for it. Plural forms are not used: Indonesian has none, and English "1 days" is a known, small flaw.

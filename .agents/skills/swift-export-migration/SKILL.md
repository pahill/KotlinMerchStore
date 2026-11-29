---
name: swift-export-migration
description: Migrate a Kotlin Multiplatform project's iOS/Apple integration from Objective-C export (binaries.framework, embedAndSignAppleFrameworkForXcode, CocoaPods, SKIE, KMP-NativeCoroutines) to Kotlin Swift Export with the `kotlin { export { swift { } } }` Gradle DSL, and rewrite the Swift call sites. Use when the user asks to adopt, migrate to, or troubleshoot Swift Export, to drop SKIE/KMP-NativeCoroutines in favor of Swift Export, or when Swift code needs to be updated from ObjC-export names (FileKt, KotlinInt, companion, doCopy, completionHandler, onEnum(of:)) to Swift Export names.
---

# Migrating a KMP project from Objective-C export to Swift Export

Swift Export generates a real Swift API (Swift modules, enums, `async` functions, typed flows, native
collections) directly from Kotlin, instead of an Objective-C header that Swift imports. Migrating means:
(1) switching the Gradle build and the Xcode project, (2) shaping the Kotlin public API so it exports well,
and (3) rewriting every Swift call site. This skill gives you a phased workflow; details live in `references/`.

Swift Export is **Alpha/experimental**. Behavior changes between Kotlin builds. The **generated Swift file is
the ground truth** — always read it instead of guessing an API shape (see Phase 3).

## Reference files — load as needed

| File | Read it when |
|---|---|
| `references/gradle-and-xcode.md` | Writing the Gradle DSL, multi-module export, Xcode build settings, SwiftPM output, Gradle errors |
| `references/kotlin-to-swift-mapping.md` | You need to know what a Kotlin construct becomes in Swift (classes, enums, sealed, generics, coroutines, ...) |
| `references/swift-call-site-rewrites.md` | Rewriting existing Swift code (ObjC-export spelling → Swift Export spelling), incl. SKIE / KMP-NativeCoroutines replacements |
| `references/kotlin-api-preparation.md` | Shrinking/reshaping the exported Kotlin surface, removing SKIE/KMP-NC/compiler plugins, DI entry points |
| `references/wrapping-generics.md` | Swift-facing API uses generic classes/interfaces/sealed states (`ScreenState<T>`, `Result<T>`, `Repository<T>`): erased payloads, functions not exported, collections of generic types breaking the build, Swift needing to create Kotlin flows |
| `references/hiding-broken-dependencies.md` | The Swift Export build fails inside a **dependency's** generated code — hide it (`SwiftExportVisibility.HIDDEN`) and wrap it |
| `references/limitations-and-workarounds.md` | Something is missing from the generated Swift, doesn't compile, or crashes at runtime |
| `scripts/scan-objc-export-usages.sh` | Inventory of what must change (Gradle, Kotlin, Swift, Xcode) before you start |
| `scripts/find-generated-swift.sh` | Locate/grep the generated Swift API after a build; lists declarations that are `fatalError()` stubs |

## Hard requirements (check first — they decide whether migration is possible now)

- **Kotlin 2.5.0-Beta2 or newer** (a release or pre-release published to Maven Central / the Gradle Plugin
  Portal — never a dev/snapshot build). It provides the `export { swift { } }` DSL. Older versions only have the
  deprecated `swiftExport { }` DSL — upgrade Kotlin instead of using it. Prefer the newest stable/pre-release 2.5.x
  available: Swift Export fixes land in every release.
  Also upgrade every Kotlin compiler plugin / KSP processor to versions compatible with that Kotlin.
- **Gradle ≥ 8.14**, **AGP ≥ 8.8.2** (if Android is present) — enforced by KGP.
- **Deployment target ≥ iOS 18 / macOS 15 / tvOS 18 / watchOS 11** (the generated coroutine support uses
  `Synchronization.Mutex`). KGP fails `embedSwiftExportForXcode` if the Xcode target is lower. Xcode 16+.
- **Direct Xcode integration only** (Run Script build phase). CocoaPods (`kotlin("native.cocoapods")`) is not
  supported — the project must move to a Run Script phase, or to the SwiftPM integration.
- macOS host; `ENABLE_USER_SCRIPT_SANDBOXING = NO` on the app target.

If a requirement can't be met (e.g. the app must support iOS 16), stop and tell the user — don't half-migrate.

## Workflow

### Phase 0 — Inventory (no edits yet)

1. Run `scripts/scan-objc-export-usages.sh <repo-root>` and read its output. It lists: framework/cocoapods
   configuration, SKIE / KMP-NativeCoroutines / XCFramework-packaging plugins, Kotlin annotations
   (`@NativeCoroutines`, `@ObjCName`, `@ShouldRefineInSwift`, `@HiddenFromObjC`, `@Throws`), risky public
   signatures (mutable collections, generics, default args, varargs), Xcode build phases/settings, and the
   ObjC-export idioms used in Swift (`XxxKt.`, `KotlinInt`, `.companion`, `doCopy`, `completionHandler:`,
   `onEnum(of:)`, `asyncFunction(for:)`, `Observing`, ...).
2. Identify: the **umbrella Kotlin module** that the iOS app consumes (the one with `binaries.framework` /
   `cocoapods { framework { } }`), the framework `baseName`, the Xcode project/targets that link it, the
   Kotlin dependencies that were `export(...)`-ed to ObjC, and the common root package of the Kotlin code.
3. Note the toolchain versions (Kotlin, Gradle, AGP, KSP, compiler plugins, iOS deployment target).
4. Tell the user the plan and the blockers you found (deployment target bump, CocoaPods, SKIE features in use).

### Phase 1 — Toolchain

Upgrade Kotlin (≥ 2.5.0-Beta2), Gradle, AGP, KSP and compiler plugins to meet the requirements above, using the
project's normal repositories (Maven Central, Google, Gradle Plugin Portal) — don't add dev, snapshot or local
repositories. Keep the ObjC build working at this step if possible (build once) so later failures are attributable
to the migration. If a library or plugin has no version compatible with the chosen Kotlin version, report it to the
user instead of switching to a dev build.

### Phase 2 — Gradle + Xcode switch (see `references/gradle-and-xcode.md`)

In the umbrella module:

```kotlin
import org.jetbrains.kotlin.gradle.swiftexport.ExperimentalSwiftExportDsl

kotlin {
    iosArm64()
    iosSimulatorArm64()
    // iosX64() only if you still build for Intel simulators

    @OptIn(ExperimentalSwiftExportDsl::class)
    export {
        swift {
            moduleName = "Shared"                 // Swift `import Shared`; keep the old framework baseName to keep imports unchanged
            rootPackage = "com.example.shared"    // declarations in this package are available unqualified in Swift
            xcodeIntegration()                    // REQUIRED, otherwise embedSwiftExportForXcode does nothing/not registered
        }
    }
}
```

- Remove `binaries.framework { }` blocks used for the app (Swift Export builds its own static library);
  remove `export(...)`/`transitiveExport` of the framework — exported dependencies are now `api(...)` deps
  (fully exported) plus whatever is reachable from the public API (exported transitively). Per-dependency names
  and visibility go in `xcodeIntegration { configure(dep) { ... } }`.
- Remove the `cocoapods { }` block/plugin, SKIE, KMP-NativeCoroutines (Gradle plugin + KSP + annotations),
  XCFramework/SwiftPM packaging plugins (e.g. `multiplatform-swiftpackage`, KMMBridge) for this module.
- Never combine with the deprecated `swiftExport { }` block (build ERROR). Blog posts/samples using
  `swiftExport { flattenPackage = ... }` are the old DSL: `flattenPackage` → `rootPackage` + `xcodeIntegration()`.

In Xcode (every app/extension target that linked the framework):

- Run Script phase: `./gradlew :shared:embedAndSignAppleFrameworkForXcode` → `./gradlew :shared:embedSwiftExportForXcode`
  (keep the `OVERRIDE_KOTLIN_BUILD_IDE_SUPPORTED` guard if present; the phase must run before "Compile Sources").
- `IPHONEOS_DEPLOYMENT_TARGET = 18.0` (or higher), `ENABLE_USER_SCRIPT_SANDBOXING = NO`.
- Remove `-framework <baseName>` from `OTHER_LDFLAGS` and the `.../build/xcode-frameworks/...` entry from
  `FRAMEWORK_SEARCH_PATHS`; nothing replaces them (outputs land in `BUILT_PRODUCTS_DIR` and are autolinked).
  Keep/add system libraries a Kotlin dependency needs (e.g. `-lsqlite3` for SQLDelight's native driver) if
  you get undefined-symbol link errors.
- Remove KMP-NativeCoroutines / SKIE-related Swift packages once nothing uses them.

Edit `project.pbxproj` with care (it's plain text; change both Debug and Release configurations, all targets).
If the project uses old-style groups (no file-system-synchronized folders), every **new** Swift file must be
registered in `PBXFileReference`, `PBXBuildFile`, the group, and the target's Sources phase. Projects with
file-system-synchronized folders (`PBXFileSystemSynchronizedRootGroup`, Xcode 16+) pick new files up automatically.

### Phase 3 — First build, then read the generated Swift

Swift Export tasks only exist under Xcode's environment, so build through Xcode/xcodebuild, e.g.:

```sh
xcodebuild -project iosApp/iosApp.xcodeproj -scheme iosApp -configuration Debug \
  -destination 'platform=iOS Simulator,name=<an available iPhone>' \
  -derivedDataPath /tmp/se-dd CODE_SIGNING_ALLOWED=NO build 2>&1 | tee /tmp/se-build.log
grep -E '^e: |error:|FAILURE|What went wrong' /tmp/se-build.log | sort -u
```
(`xcrun simctl list devices available` for simulator names; Gradle needs a JDK on PATH/`JAVA_HOME` inside the script phase.)

Then run `scripts/find-generated-swift.sh <umbrella-module-dir>` and **read** `<Module>.swift`
(`build/SwiftExport/<target>/files/<Module>/<Module>.swift`). Every Swift rewrite must match what is there:
names, namespaces (`ExportedKotlinPackages.…` + generated typealiases), labels, optionality, `any` protocols,
`sealedType()`, flows. Search it before writing any Swift. Library modules (e.g. `KotlinStdlib`,
`OrgJetbrainsKotlinxKotlinxCoroutinesCore`) and `KotlinCoroutineSupport.swift` are next to it.

Failure triage (details in `references/limitations-and-workarounds.md` and `gradle-and-xcode.md`):
- Fails in `compileSwiftExportMainKotlin<Target>` with `e: .../SwiftExport/.../<Module>.kt: Argument type mismatch`
  → Swift Export generated a broken Kotlin bridge. Known case: parameters whose type inherits from
  `List`/`Set`/`Map` (`MutableList`, `MutableSet`, `MutableMap`, custom collection classes). Change the Kotlin
  signature (read-only `List`/`Set`/`Map`) or hide the declaration with `@HiddenFromObjC`.
- Fails in a **dependency's** generated code (error path is `files/<DepModule>/<DepModule>.kt` or
  `Sources/<DepModule>/<DepModule>.swift`, `<DepModule>` ≠ your module) → **hide that dependency** with
  `xcodeIntegration { configure(<dep>, SwiftExportVisibility.HIDDEN) }` and **write wrappers in the user's module**
  so no Swift-facing declaration mentions its types. Follow `references/hiding-broken-dependencies.md` — hiding
  alone turns every user API that mentions the hidden types into a runtime `fatalError()`.
- Fails compiling the generated Swift package (`<target>DebugBuildSPMPackage`) in the user's own module → a
  construct the exporter can't express. Shrink/reshape the exported surface (Phase 4).
- Swift compile errors in the app → expected; that's Phase 5.

### Phase 4 — Shape the Kotlin API (see `references/kotlin-api-preparation.md`)

Swift Export exports **every public declaration of the exported modules**, plus the parts of dependencies
reachable from them. Large accidental surfaces (Ktor, SQLDelight, Koin, serialization types leaking through
public signatures) cause most exporter failures and huge generated code. Make non-Swift-facing code `internal`,
consider `explicitApi()`, keep library types out of public signatures (internal constructors, Unit-returning iOS
entry points, interfaces + factory functions), move generated public code (SQLDelight) into a module that is not
exported. Replace KMP-NativeCoroutines/SKIE-specific Kotlin (annotations, `@NativeCoroutinesState`
properties). **Wrap generics:** generic classes/interfaces/sealed states in the Swift-facing API give Swift
erased payloads and casts, unexported functions (`fun f(s: ScreenState<Profile>)`), and even build breaks
(`List<Box<Profile>>` parameters) — expose non-generic wrappers mapped in Kotlin (`references/wrapping-generics.md`).
Give Kotlin access to Swift-only APIs either via **closures** (function-typed parameters) or via a **Kotlin
interface implemented in Swift** and passed back to Kotlin (`references/kotlin-api-preparation.md` Step 4).
Rename Kotlin types that clash with Swift/SwiftUI names (`Shape`, `Color`, `Text`, `Image`, `Hasher`, `Result`, ...)
or they become ambiguous in Swift files. For dependencies whose export breaks the build: hide them (`SwiftExportVisibility.HIDDEN`) and
expose user-code wrappers instead (`references/hiding-broken-dependencies.md`). Remove ObjC-export hacks (dummy `@Throws` functions to force exporting a type, `@ObjCName` used only
to dodge ObjC name mangling — `@ObjCName(swiftName=)` still works and still renames in Swift).

Iterate Phase 3 ↔ 4 until the Kotlin side and the generated Swift package build.

### Phase 5 — Rewrite Swift call sites (see `references/swift-call-site-rewrites.md`)

Work file by file, guided by the compiler errors **and** the generated Swift. The most common rewrites:

| ObjC export | Swift Export |
|---|---|
| `import shared` (framework) | `import <moduleName>` (+ `KotlinRuntime` for `KotlinBase`, `KotlinCoroutineSupport`, dependency modules as needed) |
| `Foo` (any package) | `Foo` only if in `rootPackage`; else `subpkg.Foo` / `ExportedKotlinPackages.com.x.subpkg.Foo` |
| `FileNameKt.topLevelFn()` | `topLevelFn()` (root package) or `subpkg.topLevelFn()` |
| `Obj.shared`, `Foo.companion.x` | `Obj.shared`, `Foo.Companion.shared.x` |
| `KotlinInt(value: 1)`, `[KotlinInt]`, `KotlinUnit()` | `Int32(1)`/`1`, `[Int32]`, `()` |
| `MyEnum.entryOne`, `.name` | `MyEnum.ENTRY_ONE` (Kotlin spelling), `.description` |
| `data.doCopy(...)`, `doInit` | `data.copy(...)`, real Kotlin name |
| `onEnum(of: x)` (SKIE) / `as?` chains on sealed types | `switch x.sealedType() { case .a(let t): t.value ... }` |
| `fn(completionHandler:)` / `asyncFunction(for:)` | `try await fn()` |
| `asyncSequence(for: flow)`, SKIE `for await`, collectors | `for try await v in flow.asAsyncSequence()`; StateFlow `.value` |
| Swift class conforming to a Kotlin interface | `class X: KotlinBase, pkg.Iface` (`import KotlinRuntime`); or pass Swift closures to function-typed Kotlin params |
| `receiver.extFn()` (extension) | `receiver.extFn()` only for root-package extensions; else `pkg.extFn(receiver)` / `pkg.getProp(receiver)` |
| `catch let e as NSError` | `catch let e as MyKotlinException` (`kotlin.Throwable` is a `Swift.Error`) |

Replace SKIE's `Observing`/`onEnum`/flow bridging and KMP-NativeCoroutines with the small Swift helpers in
`references/swift-call-site-rewrites.md`. Prefer the generated package typealiases (`remote.Assignment`) over
hand-written typealiases; add your own `typealias` only to minimize a large diff.

### Phase 6 — Verify

1. Clean-ish build via xcodebuild (as in Phase 3) with zero errors; review warnings that indicate wrong casts
   (`cast from ... to unrelated type ... always fails`, `forced cast ... has no effect`) — they are usually runtime
   crashes waiting to happen (e.g. Swift `Int` literal passed where Kotlin expects `Any`; it becomes `Double`).
2. **Run the app** (simulator) and exercise every screen/feature that touches Kotlin: `xcrun simctl install` +
   `xcrun simctl launch --console-pty <device> <bundle-id>` to see stdout and Kotlin/Swift fatal errors.
   Swift Export failures are often runtime-only: missing abstract overrides (`fatalError`), bad `as!` casts,
   undeclared Kotlin exceptions, flows that throw `CancellationError`.
3. Build other Apple targets that consumed the framework (macOS app, extensions, widgets) and other platforms
   (Android/JVM) — `internal`/visibility changes in Kotlin affect them too.
4. Report to the user: what changed, what was removed, Kotlin declarations that were hidden or reshaped and
   why, dependencies hidden with `SwiftExportVisibility.HIDDEN` (with the error that forced it) and their wrappers, features with no Swift Export equivalent, and anything verified only by compiling vs. by running.

## Rules of thumb

- Generated Swift beats documentation, blog posts and this skill. Search it.
- Generic types stay in shared Kotlin; Swift gets non-generic wrappers (`ProfileState`, `ProfileRepository`).
- A dependency that breaks Swift Export gets hidden (`SwiftExportVisibility.HIDDEN`) and wrapped in user code —
  never patch or post-process generated files.
- Change the Kotlin API instead of fighting the generated Swift when the API was ObjC-shaped (completion
  handlers, `doInit`, KMP-NC property suffixes) — but remember other platforms use the same API.
- Keep `moduleName` equal to the old framework `baseName` when you want to keep `import` lines unchanged.
- Swift Export and ObjC export can coexist in one Gradle module, but don't link both into the same Xcode
  target (two Kotlin runtimes). Migrate a target at a time.
- Don't commit generated output; `build/` already contains it.

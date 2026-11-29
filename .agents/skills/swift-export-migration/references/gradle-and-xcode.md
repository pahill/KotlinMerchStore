# Gradle DSL, Xcode integration, SwiftPM output

Applies to Kotlin 2.5.0-Beta2 and newer. Paths are KGP sources under
`libraries/tools/kotlin-gradle-plugin/src/common/kotlin/org/jetbrains/kotlin/gradle/`.

## 1. From ObjC export to `export { swift { } }`

### Before (typical ObjC export setups)

```kotlin
// A) direct integration
kotlin {
    listOf(iosX64(), iosArm64(), iosSimulatorArm64()).forEach {
        it.binaries.framework {
            baseName = "shared"
            isStatic = true
            export(project(":models"))          // re-export a dependency to ObjC
            export(libs.kotlinx.datetime)
        }
    }
}
// B) CocoaPods
plugins { kotlin("native.cocoapods") }
kotlin { cocoapods { summary = "..."; ios.deploymentTarget = "15.0"; framework { baseName = "shared" } } }
// plus often: id("co.touchlab.skie"), id("com.rickclephas.kmp.nativecoroutines"), com.google.devtools.ksp,
// io.github.luca992.multiplatform-swiftpackage / co.touchlab.kmmbridge for XCFramework/SPM distribution
```

### After

```kotlin
import org.jetbrains.kotlin.gradle.swiftexport.ExperimentalSwiftExportDsl
import org.jetbrains.kotlin.gradle.plugin.mpp.export.SwiftExportVisibility   // only if you use visibility

kotlin {
    iosArm64()
    iosSimulatorArm64()

    @OptIn(ExperimentalSwiftExportDsl::class)
    export {
        swift {
            moduleName = "Shared"
            rootPackage = "com.example.shared"
            xcodeIntegration {
                configure(project(":models")) { moduleName = "Models"; rootPackage = "com.example.models" }
                configure(libs.kotlinx.datetime, SwiftExportVisibility.EXPOSED)
            }
        }
    }

    sourceSets {
        commonMain.dependencies {
            api(project(":models"))          // direct `api` deps are fully exported
            implementation(libs.kotlinx.datetime)
        }
    }
}
```

- Opt-in: `@OptIn(org.jetbrains.kotlin.gradle.swiftexport.ExperimentalSwiftExportDsl::class)` (warning-level; can
  also be `@file:OptIn(...)`).
- `kotlin { export { } }` is a Gradle extension (`kotlin.extensions["export"]`), accessed through generated
  accessors in `build.gradle.kts`. In a precompiled convention plugin without accessors use
  `the<KotlinMultiplatformExtension>().extensions.getByType<org.jetbrains.kotlin.gradle.plugin.mpp.export.ExportExtension>()`.
- `binaries.framework {}` is **not needed** for Swift Export; it builds its own static library (`lib<Module>.a`,
  e.g. `libShared.a`) on a dedicated compilation. `baseName`/`isStatic`/`export()`/`transitiveExport`/
  `linkerOpts` of the framework have no effect on Swift Export. Delete the framework block if no other
  consumer (e.g. another Xcode target still on ObjC export) needs it.
- `-Xexport-kdoc` is not needed — KDoc is exported as `///` DocC comments by default.
- No `freeCompilerArgs`, `linkTask {}`, or `export(dep)` exist in the new DSL. Put compiler flags in normal
  `compilerOptions {}`.

## 2. DSL reference (`plugin/mpp/export/ExportExtension.kt`)

```kotlin
export {
  swift {
    moduleName = "Shared"                     // Property<String>; default: project name in UpperCamelCase (":shared:core-api" → "SharedCoreApi")
                                              // must match ^[A-Za-z0-9_]+$
    rootPackage = "com.example.shared"        // Property<String>; unset by default

    xcodeIntegration()                        // activates the Run Script integration (embedSwiftExportForXcode)
    xcodeIntegration {                        // same, with options (repeated calls configure one object)
      settings.put("key", "value")            // raw settings passthrough (currently no documented keys)
      configure(dependency) {                 // override options of a dependency already in the graph
        moduleName = "Utils"
        rootPackage = "com.example.utils"
        visibility = SwiftExportVisibility.EXPOSED   // or HIDDEN
      }
      configure(dependency, SwiftExportVisibility.HIDDEN)   // shorthand
    }

    swiftPackageIntegration()                 // activates SwiftPM package output (export<BuildType>SwiftPackage)
    swiftPackageIntegration {
      outputDirectory = layout.projectDirectory.dir("SwiftPackage")   // default <projectDir>/SwiftPackage
      configure(dependency) { ... }           // separate overrides: repeat them here if you use both integrations
    }
  }
}
```

- `dependency` accepts anything `dependencies {}` accepts: `project(":x")`, `projects.x`, `"group:name:version"`
  (version ignored), `libs.foo`, a `Provider`. Coordinates without a group are rejected. `configure` does **not**
  add a dependency; an override that matches nothing is an error.
- `configure(...)` exists only inside `xcodeIntegration {}` / `swiftPackageIntegration {}` — not directly in
  `swift {}` (some draft docs show it there; that does not compile).
- `rootPackage`: declarations of exactly that package get root-level aliases in the Swift module
  (`public typealias Foo = ExportedKotlinPackages.com.example.shared.Foo`, root-level funcs/vars, and Swift
  `extension`s for its extension functions). Sub-packages become namespaces: `com.example.shared.remote.Assignment`
  → `remote.Assignment` (also via a generated `public typealias remote = ExportedKotlinPackages.com.example.shared.remote`).
  Pick the deepest package that contains most Swift-facing declarations.

### Dependencies and visibility

- Direct `api(...)` dependencies of the exported module: **fully exported** (whole public API, own Swift module).
- Everything else (direct `implementation`, transitive deps, stdlib): **transitively exported** — only the
  declarations reachable from exported API, in their own Swift modules.
- `SwiftExportVisibility.EXPOSED`: force a full export (e.g. an `implementation` dep). `HIDDEN`: the module is
  not translated — only empty stub types other modules refer to; members dropped. Works for direct **and
  transitive** dependencies. Use it to keep a big library out of Swift and, above all, **to hide a dependency whose
  generated code breaks the build**. User declarations that mention hidden types compile but `fatalError()` at
  runtime, so pair hiding with user-code wrappers: `hiding-broken-dependencies.md`.
- Precedence: consumer `configure(...)` > the dependency's own published `export { swift { moduleName; rootPackage } }`
  > derived default. A library module can declare its own `export { swift { moduleName; rootPackage } }`
  (no `xcodeIntegration()` needed there); consumers pick it up automatically. Only the umbrella module calls
  `xcodeIntegration()`.
- Swift module names of dependencies: project deps → project path in UpperCamelCase (`:models` → `Models`);
  external deps → `group` + `name` (`org.jetbrains.kotlinx:kotlinx-coroutines-core` →
  `OrgJetbrainsKotlinxKotlinxCoroutinesCore`). Transitively exported project deps get coordinate-based names.
  Two modules mapping to the same name (case-insensitively) is FATAL — rename one with `configure { moduleName }`.
- Hand-written cinterop klibs are not exported; API exposing their types won't be available in Swift.
- Compared to ObjC export: you don't list deps with `export(...)`; *all* public API of the module and its `api`
  deps is exported. Use `internal`, `HIDDEN`, or `implementation` to shrink.

## 3. Xcode integration (Run Script)

```sh
if [ "YES" = "$OVERRIDE_KOTLIN_BUILD_IDE_SUPPORTED" ]; then
  echo "Skipping Gradle build task invocation due to OVERRIDE_KOTLIN_BUILD_IDE_SUPPORTED environment variable set to \"YES\""
  exit 0
fi
cd "$SRCROOT/.."
./gradlew :shared:embedSwiftExportForXcode
```

- Replaces `embedAndSign<...>AppleFrameworkForXcode` (or the CocoaPods `[CP-User] Build shared` phase /
  `syncFramework`). Must run before "Compile Sources" of the target.
- Requires `xcodeIntegration()` in the DSL; run outside Xcode it fails with "Please run the
  embedSwiftExportForXcode task from Xcode ('SDK_NAME', 'CONFIGURATION', ... not provided)".
  The per-target Swift Export tasks (`<target>SwiftExport`, `compileSwiftExportMainKotlin<Target>`, ...) are
  only registered when Xcode environment variables are present — build via Xcode/xcodebuild to run them.
- Reads `CONFIGURATION` (custom configuration names: set `KOTLIN_FRAMEWORK_BUILD_TYPE=debug|release`),
  `SDK_NAME`, `ARCHS`, `BUILT_PRODUCTS_DIR`, `TARGET_BUILD_DIR`, deployment target setting.
  `ARCHS`/SDK must match declared Kotlin targets (`iosSimulatorArm64` for Apple-silicon simulators, `iosX64`
  for Intel simulators, `iosArm64` for devices).
- Output copied into `BUILT_PRODUCTS_DIR`: `lib<Module>.a`, `<Module>.swiftmodule`, one `.swiftmodule` per
  exported dependency, `ExportedKotlinPackages`, `KotlinRuntime`, `KotlinRuntimeSupport`,
  `KotlinCoroutineSupport`, bridge headers. Linked via Swift autolinking.

Build settings for every target that consumed the framework (Debug **and** Release):

| Setting | Value |
|---|---|
| `IPHONEOS_DEPLOYMENT_TARGET` | ≥ `18.0` (macOS ≥ 15.0, tvOS ≥ 18.0, watchOS ≥ 11.0); also bump `platforms` in local `Package.swift` files |
| `ENABLE_USER_SCRIPT_SANDBOXING` | `NO` |
| `OTHER_LDFLAGS` | remove `-framework <baseName>`; add system libs required by Kotlin deps only if linking fails (e.g. `-lsqlite3` for SQLDelight's native driver) |
| `FRAMEWORK_SEARCH_PATHS` | remove `$(SRCROOT)/../shared/build/xcode-frameworks/$(CONFIGURATION)/$(SDK_NAME)` |
| `SWIFT_INCLUDE_PATHS`, `LIBRARY_SEARCH_PATHS` | nothing needed |

Swift `import`s:
- `import Shared` (= `moduleName`, case-sensitive). The module `@_exported`-imports `ExportedKotlinPackages`
  and (if coroutines are used) `KotlinCoroutineSupport`.
- `import KotlinRuntime` when you subclass/name `KotlinBase`; `import KotlinRuntimeSupport` when you name
  `_KotlinBridgeable`; `import KotlinCoroutineSupport` in files that name `KotlinTypedFlow` & co. explicitly if
  not re-exported; `import <DependencyModule>` (e.g. `OrgJetbrainsKotlinxKotlinxCoroutinesCore`) when you use
  or conform to its types.
- Swift 6 language mode: `@preconcurrency import Shared` avoids Sendable diagnostics on Kotlin types.

Local Swift packages (in the app repo) that `import` Swift Export modules: Xcode may compile them before the
Run Script phase. Run Gradle as a **scheme Pre-Action** too, and filter excluded archs there (pre-actions don't
apply `EXCLUDED_ARCHS`):
```sh
cd "$SRCROOT/.."
for arch in $EXCLUDED_ARCHS; do ARCHS="${ARCHS//$arch/}"; done
export ARCHS="$(echo $ARCHS | xargs)"
./gradlew :shared:embedSwiftExportForXcode
```

## 4. SwiftPM integration (replaces XCFramework / KMMBridge / multiplatform-swiftpackage distribution)

`swiftPackageIntegration()` registers, per build type: `generate<BuildType>SwiftPackage`,
`assemble<BuildType>SwiftPackageBinary` (`<Module>Kotlin.xcframework`), `export<BuildType>SwiftPackage`
(writes `outputDirectory/<Debug|Release>`). No Xcode environment needed:

```sh
./gradlew :shared:exportReleaseSwiftPackage
```

Consume the subdirectory (not `outputDirectory` itself) as a local package; product is `<Module>Library`:
```swift
dependencies: [.package(name: "Shared", path: "../shared/SwiftPackage/Release")],
targets: [.target(name: "App", dependencies: [.product(name: "SharedLibrary", package: "Shared")])]
```
In Xcode: File ▸ Add Package Dependencies ▸ Add Local… ▸ select `SwiftPackage/Debug`. With this approach no Run
Script phase is needed (re-run the export task after Kotlin changes). The export deletes unknown files in the
subdirectory. All Apple targets must export the same module set.

## 5. Gradle properties

| Property | Effect |
|---|---|
| `kotlin.swift-export.experimental.nowarn=true` | silence the "Swift Export is experimental" warning |
| `kotlin.swift-export.jvmArgs=-Xmx4g` | JVM args of the Swift Export worker (default `-Xmx1g`); raise for large APIs / OOM |

Remove leftovers: `kotlin.native.cocoapods.*`, SKIE properties, `SWIFT_EXPORT_COROUTINES_SUPPORT_TURNED_ON`
settings (coroutine support turns on automatically when kotlinx-coroutines is in the graph),
`kotlin.mpp.androidSourceSetLayoutVersion` (deprecated).

## 6. Diagnostics and fixes

| Message / ID | Fix |
|---|---|
| `Task 'embedSwiftExportForXcode' not found` | add `xcodeIntegration()` in `export { swift { } }` of that module |
| `ConflictingSwiftExportDsls` (ERROR) | remove the old `swiftExport { }` block |
| `DeprecatedSwiftExportDsl` (WARNING) | old `swiftExport {}`: move to `export { swift {} }`, `flattenPackage` → `rootPackage`, add `xcodeIntegration()` |
| `SwiftExportMinimumDeployTargetError`: "Swift Export needs IPHONEOS_DEPLOYMENT_TARGET to be 18.0 or newer" | raise the deployment target of the Xcode target |
| `XcodeUserScriptSandboxingDiagnostic` | `ENABLE_USER_SCRIPT_SANDBOXING = NO` |
| `SwiftExportInvalidModuleName` | only `[A-Za-z0-9_]` in `moduleName` |
| `SwiftExportModuleResolutionError` "... specified in export { swift { xcodeIntegration { configure() } } } were not found" | the dep isn't in the graph — add it to `dependencies {}`; check coordinates |
| `SwiftExportDuplicateModuleNames` (FATAL) | `configure(dep) { moduleName = "..." }` or rename the root module |
| `SwiftExportWithoutAppleTargets` | declare Apple targets |
| `SwiftExportPackageModulesMismatch` | SwiftPM: make all Apple targets export the same modules |
| "Please run the embedSwiftExportForXcode task from Xcode" | run through Xcode/xcodebuild |
| `validateXcodeArchitectures` failure | add the Kotlin target for the Xcode SDK/arch (`iosSimulatorArm64()`, `iosX64()`, `iosArm64()`) |
| Unknown configuration name warning | `KOTLIN_FRAMEWORK_BUILD_TYPE=debug` (or release) in Xcode build settings |
| `e:` errors in `compileSwiftExportMainKotlin<Target>` pointing into `build/SwiftExport/**/<Module>.kt` | exporter generated an invalid Kotlin bridge — see `limitations-and-workarounds.md` (e.g. List/Set/Map inheritors as parameters) |
| `e:` errors in `compileSwiftExportMainKotlin<Target>` pointing into `build/SwiftExport/**/files/<DepModule>/<DepModule>.kt` (a dependency) | `configure(<dep>, SwiftExportVisibility.HIDDEN)` + wrappers — `hiding-broken-dependencies.md` |
| Swift errors in `<target><Config>BuildSPMPackage` (`invalid redeclaration`, type not found) | in a dependency's `<DepModule>.swift`: hide that dependency + wrappers (`hiding-broken-dependencies.md`); in the user's module: reshape/hide the offending declaration |
| Out of memory in the Swift Export worker | `kotlin.swift-export.jvmArgs=-Xmx4g` |
| KSP/compiler-plugin `NoSuchMethodError` after the Kotlin bump | upgrade KSP/plugin to a version built for that Kotlin; pin transitive KSP (e.g. via `buildscript { configurations.classpath { resolutionStrategy.eachDependency { if (requested.group == "com.google.devtools.ksp") useVersion("...") } } }`) |

## 7. Pipeline (for reading logs)

`<target>SwiftExport` (generates Swift + Kotlin bridges) → `compileSwiftExportMainKotlin<Target>` (compiles
bridges) → `linkSwiftExportBinaryDebugStatic<Target>` → `<target>DebugGenerateSPMPackage` →
`<target>DebugBuildSPMPackage` (xcodebuild of a synthetic package compiling the generated Swift) →
`merge<Platform>DebugSwiftExportLibraries` → `copyDebugSPMIntermediates` → `embedSwiftExportForXcode`.
Generated sources: `build/SwiftExport/<target>/files/<Module>/<Module>.{swift,kt,h}` and
`build/SPMPackage/<target>/<Config>/Sources/<Module>/`.

# Limitations, known breakages, workarounds (Kotlin 2.5.0-Beta2+)

Swift Export is Alpha; re-check items against the generated Swift of the Kotlin version in use. When something
is missing or broken: (1) find the declaration in `build/SwiftExport/<target>/files/<Module>/<Module>.{swift,kt}`,
(2) look for `@available(*, unavailable, message: ...)` / `fatalError()` / missing symbols, (3) reshape the
Kotlin API (preferred) or hide the declaration, (4) tell the user what was hidden/changed and why.

## Build breaks

| Symptom | Cause | Workaround |
|---|---|---|
| `compileSwiftExportMainKotlin<Target>`: `e: .../SwiftExport/<target>/files/<Module>/<Module>.kt: Argument type mismatch: actual type is 'MutableList<Any?>', but 'MutableList<Int>' was expected` (also `MutableMap<Any?, Any?>`, `MutableSet<Any?>`) | **Inheritors of List/Set/Map are broken**: a parameter typed `MutableList<T>`/`MutableSet<T>`/`MutableMap<K,V>` (or another subtype of `List`/`Set`/`Map`) gets a bridge that casts to `<Any?>` | change the parameter to read-only `List`/`Set`/`Map`; if the API must stay, add `@HiddenFromObjC` (`kotlin.native.HiddenFromObjC`, opt-in `kotlin.experimental.ExperimentalObjCRefinement`) with a comment so Swift doesn't see it |
| same error with a generic element: `actual type is 'List<Box<Any?>>', but 'List<Box<Profile>>' was expected` | a collection parameter whose element (or value) type is a generic class with a concrete type argument | take `List<OwnType>` and map in Kotlin, or a non-generic wrapper type — `wrapping-generics.md` |
| **Any build error inside a dependency's generated code** (`files/<DepModule>/<DepModule>.kt` or `.swift`, `<DepModule>` ≠ user module), e.g. kotlinx-serialization duplicate `@_spi` members, SQLDelight `SqlSchema<T : QueryResult<Unit>>` bridges, Koin types | exporter bug in translating that library | **hide the dependency** (`xcodeIntegration { configure(<dep>, SwiftExportVisibility.HIDDEN) }`) and expose user-code wrappers so no Swift-facing API mentions its types — `hiding-broken-dependencies.md` |
| Generated Swift of the **user's** module fails: `invalid redeclaration of '<name>'` | duplicates from compiler-plugin-generated public declarations (e.g. Koin compiler plugin `module()` extensions) | replace generated public API with internal hand-written code; upgrade Kotlin |
| Kotlin/Native backend crash while compiling Swift Export binary (e.g. `addCloseable is not found in vtable of CLASS ViewModel`, seen on 2.4.x) | compiler defect, version-specific | upgrade to the newest released 2.5.x first; otherwise stop exposing that class (internal + a Swift-facing interface/factory) |
| `NoSuchMethodError`/`ClassNotFound` from KSP or a compiler plugin | plugin built for older Kotlin | upgrade/pin plugin versions |
| Gradle configuration errors | see `gradle-and-xcode.md` §6 | |

## Not exported / limited (no build error — the API is just missing or different)

1. **Default argument values** — callers must pass all args; add overloads.
2. **Parameters of generic classes with concrete type arguments** (`Box<String>`, `ScreenState<Profile>`, also in
   function types) — callable missing. `Box<*>`/upper-bound parameters and all return types are fine. Wrap:
   `wrapping-generics.md`.
3. **Generics erased** — no Swift type parameters; cast results (`as!`). F-bounded / multi-bound generics not exported.
4. **`inline` + `reified`** — not exported.
5. **`protected`** — not visible to Swift (incl. Swift subclasses).
6. **`@ShouldRefineInSwift`** — ignored; member exported normally.
7. **Mutable collection return types** — opaque `any kotlin.collections.MutableList` protocols, not Swift arrays.
8. **Map/Set with interface-typed keys** — unavailable.
9. **`kotlin.Array`/primitive arrays** — not generic in Swift and not constructible from Swift (`init` traps);
   create on the Kotlin side or use `List`.
10. **Generic sealed interfaces** — no `sealedType()`; enum classes in sealed hierarchies aren't cases.
11. **Enum classes** lose Kotlin interface conformances in Swift.
12. **Extensions in non-root packages** — static functions with receiver argument, not Swift extensions; extension
    operators are plain functions.
13. **Companion blocks/static extensions (new Kotlin feature)**, `Enum.values()` — not exported (`allCases` works).
14. **Kotlin subclasses of NSObject / Kotlin implementations of ObjC protocols** — not exported.
15. **C structs, C enums, platform typealiases, posix/darwin types** — unavailable.
16. **Members whose names clash with NSObject** (`hash`, `description`, `release`, `superclass`, `forwardingTarget`,
    `mutableCopy`, ...) — dropped; rename with `@ObjCName(swiftName=)`.
17. **Undeclared exceptions** from non-suspend functions crash the app — add `@Throws`.
18. **No completion-handler variants** of suspend functions.
19. **Hand-written cinterop klib types** are not exported (SwiftPM-import cinterops are).
20. **CocoaPods integration** — not supported.
21. **Deployment target** iOS 18+ / macOS 15+ (coroutine support uses `Synchronization`).
22. **Swift can't create Kotlin flows** (or `kotlin.Array`, generic containers) — export typed Kotlin builders
    (`fun mutableStateFlow(initial: String): MutableStateFlow<String>`).
23. **Name clashes with Swift/SwiftUI types**: with `rootPackage`, Kotlin `Shape`, `Color`, `Text`, `Image`, `View`,
    `Hasher`, `Result`, `Error`, `Data`, `Date`, `URL`, `Task`, `Set`... become module-level names and are ambiguous in
    files that also import SwiftUI/Foundation. Rename in Kotlin (or `@ObjCName(swiftName=)`), or qualify in Swift
    (`Shared.Shape`).
24. Swift **structs/enums can't conform** to Kotlin interfaces (protocols require `KotlinBase`).

## Runtime traps to test for

| Symptom (console) | Cause | Fix |
|---|---|---|
| `Fatal error: Cannot invoke the inherited implementation of abstract member '...': a Swift subclass must override it` | Swift subclass of a Kotlin abstract class misses an override (compiles fine) | implement every abstract member |
| `... is an abstract class and cannot be instantiated directly` | `AbstractBase()` called | instantiate a subclass |
| `Could not cast value of type 'Swift.Double' to 'Swift.Int'` | Swift integer literal passed to a Kotlin `Any`/`T` parameter becomes `Double` | pass `Int32(x)`; cast back to `Int32` |
| `Could not cast value of type ... to ...` after `as!` on erased generics | wrong assumption about the erased type | use `as?` and inspect; check the Kotlin type (`Int` is `Int32`, `Long` is `Int64`) |
| Kotlin `kotlin.Exception` uncaught / app terminates | exception from non-`@Throws` function | add `@Throws(...)` in Kotlin, handle `catch` in Swift |
| `CancellationError` thrown from `for try await` / `try await` | the Swift Task was cancelled (view disappeared) | `catch is CancellationError {}` — normal |
| `Fatal error` in a user-module function/property that mentions a type of a `HIDDEN` dependency | hidden types make such declarations `fatalError()` stubs | replace with a wrapper that doesn't expose the hidden type (`hiding-broken-dependencies.md` §4) |
| `missing sealedType for ...` | a subclass not covered by the generated enum | make the subclass public/exported or handle with casts |

## Obsolete workarounds you may find in older samples (don't copy them)

- `swiftExport { moduleName; flattenPackage; export(...) }` — deprecated DSL; use `export { swift { rootPackage; xcodeIntegration() } }`.
- `(nil as X?)!` placeholders / "Swift can't instantiate KotlinBase subclasses" / `open class SwiftBase` donor
  classes — Swift classes can now subclass `KotlinBase` directly and be instantiated.
- `settings.put(SWIFT_EXPORT_COROUTINES_SUPPORT_TURNED_ON, "true")` — coroutine support is automatic.
- `flow._flow` — use `flow.wrapped` (or better, `asAsyncSequence()`).
- `-Xexport-kdoc` free compiler arg — not needed.
- Post-processing generated Swift in a Gradle `doLast` to delete duplicate stubs — hide the broken dependency
  (`SwiftExportVisibility.HIDDEN`) and wrap it, or fix the Kotlin side.
- Manual `OTHER_LDFLAGS = -l<Module>` — not needed (autolinked); only system libs may be needed.

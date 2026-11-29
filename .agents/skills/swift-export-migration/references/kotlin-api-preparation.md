# Preparing the Kotlin side for Swift Export

## Core rule

Swift Export exports **every public declaration** of the exported module(s) — referenced from Swift or not —
and pulls in dependency libraries as far as they are reachable from that public API (plus everything of direct
`api` dependencies). Unlike ObjC export, there's no "only what's referenced" pruning and no `export()` list.

Consequences: a large public surface means long Swift Export runs, huge generated code, more exporter bugs
from third-party libraries (serialization, SQLDelight, Ktor, Koin...), and a confusing Swift API.
Real-world result (PeopleInSpace): making DI/HTTP/DB code internal and splitting out the DB module took the
export from 17 Swift modules / 18k lines to 7 modules / 6.7k lines and removed every exporter failure.

## Step 1 — remove ObjC-export-era tooling

| Tool | Action |
|---|---|
| SKIE (`co.touchlab.skie`) | remove plugin + `skie {}` config (or `skie { isEnabled = false }` temporarily). Replace its Swift helpers (`onEnum`, `Observing`, flows/suspend bridging) per `swift-call-site-rewrites.md` R24–R27. SKIE often pins the Kotlin version — removing it unblocks upgrades. |
| KMP-NativeCoroutines | remove Gradle plugin, KSP processor, `@NativeCoroutines`, `@NativeCoroutinesState`, `@NativeCoroutineScope`, `@NativeCoroutinesIgnore`; remove the Swift packages after call sites are migrated. |
| `kotlin("native.cocoapods")` | remove plugin and `cocoapods {}`; remove the pod from the Podfile (`pod install` afterwards if other pods remain) and add the Run Script phase. |
| XCFramework / SPM packaging (`multiplatform-swiftpackage`, KMMBridge, custom `assembleXCFramework` publishing) | replace with `swiftPackageIntegration()` (see `gradle-and-xcode.md` §4) or the Xcode integration. |
| Hacks for ObjC: dummy `@Throws` functions to force a type into the header, `@ObjCName` only to fix ObjC mangling, `doInit`-avoiding renames, `@HiddenFromObjC` on Kotlin-only API | review: dummy exporters can go (all public types are exported); `@ObjCName(swiftName=)` still renames in Swift; `@HiddenFromObjC` still hides from Swift Export. |
| Compiler plugins that generate **public** declarations (Koin annotations/compiler plugin `module()` extensions, some serialization/DI/codegen) | check the generated Swift for `invalid redeclaration` or unavailable stubs; replace with hand-written internal code (e.g. Koin DSL `internal val appModule = module { ... }`) or make the generated API non-public. |
| KSP processors | upgrade to a version compatible with the new Kotlin; pin transitive KSP versions if a plugin drags an old one. |

## Step 2 — shrink the exported surface

1. **Make non-Swift-facing code `internal`**: DI modules, repositories implementations, HTTP clients, mappers,
   DB wrappers, utility extensions. `internal` is module-wide, so other platforms in the same module still see
   it; code in *other* modules (Android app, desktop) that used those types must switch to public interfaces.
2. **Turn on `explicitApi()`** in exported modules (`kotlin { explicitApi() }`) so every public declaration is a
   deliberate choice; it also forces explicit return types (good: typed `StateFlow<UiState>` instead of an
   inferred chain).
3. **Keep library types out of public signatures**:
   - public type + `internal constructor(client: HttpClient)` when Swift needs the type but not its construction;
   - return `Unit`/own types from Swift-facing entry points (`fun initKoin()` instead of returning
     `KoinApplication`); put library-typed overloads in non-Apple source sets
     (`androidMain`/`jvmMain`) or mark them `@HiddenFromObjC`;
   - drop library supertypes from public classes (`: KoinComponent`) — inject via constructor instead;
   - expose an interface + top-level factory, keep the implementation `internal`:
     ```kotlin
     interface FeatureApi { fun state(): StateFlow<State>; suspend fun refresh() }
     fun featureApi(): FeatureApi = DefaultFeatureApi()       // internal class DefaultFeatureApi
     ```
4. **Generated public code you can't annotate** (SQLDelight `Database`, `*Queries`) → move into a separate
   module consumed with `implementation(...)` only from internal code, so it's not part of the exported API.
5. **Hide dependencies** you don't want in Swift — and **any dependency whose export breaks the build** — with
   `xcodeIntegration { configure(libs.x, SwiftExportVisibility.HIDDEN) }` (direct or transitive), then wrap them:
   no public declaration of the user module may mention the hidden module's types (they'd become runtime
   `fatalError()` stubs). Full procedure and wrapper patterns: `hiding-broken-dependencies.md`.

## Step 3 — reshape constructs Swift Export can't express well

| Kotlin pattern | Problem in Swift Export | Do this |
|---|---|---|
| `fun f(list: MutableList<T>)`, `MutableSet`/`MutableMap` params, params of custom classes implementing `List`/`Set`/`Map` | **Inheritors of List/Set/Map are broken**: generated bridge doesn't compile | use read-only `List`/`Set`/`Map` params; or hide with `@HiddenFromObjC`; don't expose custom collection classes |
| params typed `Box<String>` (generic class with concrete type arg) | function silently not exported | take `Box<*>`/the upper bound, or a non-generic wrapper type |
| default arguments used from Swift | not exported | add explicit overloads / secondary constructors for the Swift call shapes |
| `inline fun <reified T>` | not exported | add a non-reified variant (`KClass<T>` parameter) |
| `vararg` called with dynamic arrays from Swift | Swift variadic can't take an array | add a `List<T>` overload |
| `protected` members needed by Swift subclasses | invisible | make them public (or a public accessor) |
| `@ShouldRefineInSwift` | ignored | rename/hide: make it internal + public Swift-friendly variant, or accept it's visible |
| `suspend` + `@NativeCoroutines`/completion-handler-shaped API (`fun load(callback: (Result) -> Unit)`) | redundant | expose plain `suspend fun` / `Flow` — Swift gets `async throws` / `asAsyncSequence()` |
| KMP-NC `@NativeCoroutinesState val state: StateFlow<T>` | fine without annotation | keep `val state: StateFlow<T>` (typed `KotlinTypedStateFlow<T>`, `.value`); explicit type |
| `Flow<T>` built through generic helpers | element type may erase to `_KotlinBridgeable` | declare the property/function type explicitly (`val items: Flow<List<Item>>`) |
| `object`/top-level function named `init`, members clashing with NSObject (`hash`, `description`, `release`, `superclass`, ...) | dropped | rename in Kotlin (`start`, `hashValue`...) or `@ObjCName(swiftName=)` |
| Generic sealed interface consumed by `switch` in Swift | no `sealedType()` | make it a sealed class, or non-generic, or accept `as?` casts |
| `class X : NSObject()` / Kotlin implementing ObjC protocols, consumed by Swift | not exported | expose a Kotlin interface instead, or return the platform type (`UIViewController`) |
| C structs / CEnum / `NSTimeInterval`-typed API | unavailable | wrap in Kotlin types/primitives |
| generic classes / interfaces / sealed states in the Swift-facing API (`ScreenState<T>`, `Result<T>`, `Repository<T>`) | erased payloads (casts), functions taking `X<Concrete>` not exported, `List<X<Concrete>>` params break the build, generic sealed interfaces have no `sealedType()` | non-generic wrappers mapped in Kotlin: mirror sealed class (`ProfileState`), concrete subclass/sub-interface with `override`s (`ProfileRepository : Repository<Profile>`), concrete facade functions — `wrapping-generics.md` |
| Kotlin types named like Swift/SwiftUI types (`Shape`, `Color`, `Text`, `Hasher`, `Result`, `Error`, `Task`) | ambiguous in Swift files importing SwiftUI/Foundation (worse with `rootPackage`) | rename (`Figure`, `TextHasher`) or `@ObjCName(swiftName=)` |
| Swift must create a Kotlin `Flow`/`MutableStateFlow` (Swift implements an interface with flow members) | Swift can't construct Kotlin flows; kotlinx factories are generic/erased | export typed builders: `fun mutableStateFlow(initial: String): MutableStateFlow<String>` |
| Kotlin interface implemented in Swift | now supported (Swift class must inherit `KotlinBase`) | keep, update Swift (R28). Kotlin must not rely on the impl being a particular Kotlin class |
| Kotlin `Any`/`T` params called from Swift with numbers | Swift `Int` literal becomes `Double` | prefer concrete types in Swift-facing API |
| `internal` types in public `sealed` hierarchies | `.unknown` case in `sealedType()` | make the Swift-relevant subclasses public |
| Opt-in (`@RequiresOptIn`) API needed in Swift | exported as `@_spi(...)` | `@_spi(Marker) import Shared` in Swift, or a non-opt-in wrapper |

## Step 4 — giving Kotlin access to Swift-only APIs (two options)

Swift-only capabilities (CryptoKit, Keychain/Security, StoreKit, HealthKit, SwiftUI views, Swift packages without
ObjC API) can't be called from Kotlin directly. Under ObjC export this was usually an interface implemented in Swift;
with Swift Export there are two supported options. Both pass a Swift implementation into the Kotlin world, and Kotlin
calls it back.

**Option A — function types (closures).** Kotlin declares a function-typed parameter or a small class holding
function-typed properties; Swift passes closures.
```kotlin
class TextHasher(val hash: (String) -> String)
fun fingerprint(text: String, hasher: TextHasher): String = "$text#${hasher.hash(text)}"
// suspend variant: class TokenProvider(val fetch: suspend () -> String)   → Swift: { () async throws -> String in ... }
```
```swift
import CryptoKit
let md5 = TextHasher(hash: { input in
    Insecure.MD5.hash(data: Data(input.utf8)).map { String(format: "%02x", $0) }.joined()
})
fingerprint(text: "kotlin", hasher: md5)
```
Best for one or a few operations, stateless helpers, and DI-style "platform services" built in one place. No
`KotlinBase` subclass and no `import KotlinRuntime` needed.

**Option B — Kotlin interface implemented in Swift.** Kotlin declares an interface (it can have `suspend` functions,
`Flow`/`StateFlow` properties and default methods); Swift implements it with a class inheriting `KotlinBase` and
passes the instance back; Kotlin code depends only on the interface.
```kotlin
interface SecureStorage { fun read(key: String): String?; fun write(key: String, value: String); suspend fun wipe() }
class SessionManager(private val storage: SecureStorage) { fun token(): String? = storage.read("token") }
// iOS entry point that receives the Swift implementation:
fun createSessionManager(storage: SecureStorage): SessionManager = SessionManager(storage)
```
```swift
import KotlinRuntime
final class KeychainStorage: KotlinBase, SecureStorage {
    func read(key: String) -> String? { /* Keychain */ }
    func write(key: String, value: String) { /* Keychain */ }
    func wipe() async throws { /* ... */ }
}
let session = createSessionManager(storage: KeychainStorage())
```
Best for stateful services, several related operations, APIs that the Android side implements the same way
(`expect`-free platform abstraction), and anything with flows. Rules: the Swift class must inherit `KotlinBase`
(Swift structs/enums can't conform); `suspend` → `async throws`; `Flow<T>` members return `any KotlinTypedFlow<T>`,
obtained from a typed Kotlin builder because Swift can't create flows (`wrapping-generics.md` Pattern 5); keep the
interface non-generic (or give Swift a concrete sub-interface) so signatures are typed.

Pick A for a handful of functions, B for a real service object. Both replace ObjC-era protocol implementations and
SKIE/KMP-NC callback adapters. If the project wires platform services through DI (Koin), register the Swift-provided
instance at startup from an iOS entry point (`fun initKoin(storage: SecureStorage)`), keeping Koin types internal.

## Step 5 — DI / app entry points (common pattern)

```kotlin
// commonMain
internal fun initKoinInternal(appDeclaration: KoinAppDeclaration? = null) = startKoin {
    appDeclaration?.invoke(this); modules(commonModule, platformModule)
}
internal val commonModule = module { singleOf(::RepoImpl) bind Repo::class; viewModelOf(::ItemsViewModel) }

// iosMain — Swift-facing, no Koin types
fun initKoin() { initKoinInternal() }
fun itemsViewModel(): ItemsViewModel = KoinPlatform.getKoin().get()

// androidMain / jvmMain — keep the rich overloads for other platforms
fun initKoin(appDeclaration: KoinAppDeclaration? = null) = initKoinInternal(appDeclaration)
```
Swift: `di.initKoin()`; `let vm = di.itemsViewModel()`. Alternatively an `object KmpProvider { fun repo(): Repo }`
→ `KmpProvider.shared.repo()`.

## Step 6 — check after each change

Rebuild (Phase 3 of SKILL.md) and grep the generated `<Module>.swift` for:
- dependency modules you didn't intend to export (`import IoKtor...`, `AppCashSqldelight...`),
- `@available(*, unavailable` stubs ("Declaration uses unsupported types") on things Swift needs,
- `fatalError()` bodies, `Swift.Never` parameters,
- `_KotlinBridgeable` where you expected a concrete type.

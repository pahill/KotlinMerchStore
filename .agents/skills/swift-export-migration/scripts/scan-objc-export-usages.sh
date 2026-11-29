#!/usr/bin/env bash
# Inventory of everything that typically changes when migrating a KMP project from
# Objective-C export (+ SKIE / KMP-NativeCoroutines / CocoaPods) to Swift Export.
# Read-only. Usage: scan-objc-export-usages.sh [repo-root]   (default: current directory)
set -uo pipefail

ROOT="${1:-.}"
EXCLUDES=(--exclude-dir=build --exclude-dir=.gradle --exclude-dir=.kotlin --exclude-dir=.git
          --exclude-dir=Pods --exclude-dir=DerivedData --exclude-dir=.build --exclude-dir=node_modules
          --exclude-dir=SwiftPackage --exclude-dir=xcuserdata)
MAX="${MAX_HITS:-40}"

section() { printf '\n=== %s ===\n' "$1"; }
# scan <title> <regex> <include-glob>...
scan() {
  local title="$1" regex="$2"; shift 2
  local includes=()
  for g in "$@"; do includes+=(--include="$g"); done
  local out
  out=$(grep -rnE "${EXCLUDES[@]}" "${includes[@]}" -- "$regex" "$ROOT" 2>/dev/null)
  if [ -n "${SKIP:-}" ] && [ -n "$out" ]; then out=$(printf '%s\n' "$out" | grep -vE -- "$SKIP"); fi
  if [ -n "$out" ]; then
    local n; n=$(printf '%s\n' "$out" | wc -l | tr -d ' ')
    printf -- '--- %s (%s hits)\n' "$title" "$n"
    printf '%s\n' "$out" | head -n "$MAX"
    [ "$n" -gt "$MAX" ] && printf '    ... %s more (MAX_HITS=%s)\n' "$((n - MAX))" "$MAX"
  fi
}

GRADLE=("*.gradle.kts" "*.gradle" "*.toml" "gradle.properties" "gradle-wrapper.properties")
KT=("*.kt")
SWIFT=("*.swift")
XCODE=("*.pbxproj" "*.xcconfig" "Podfile" "Package.swift" "*.xcscheme")

section "Toolchain versions"
scan "Kotlin / KSP / AGP / SKIE / NativeCoroutines versions" '^(kotlin|ksp|agp|android-gradle-plugin|skie|kmp-?nativecoroutines|nativeCoroutines|kotlinx-coroutines|coroutines)[A-Za-z0-9_-]* *=' "*.toml"
scan "Gradle wrapper" 'distributionUrl' "gradle-wrapper.properties"
scan "Plugin versions in build scripts" 'kotlin\("multiplatform"\) version|id\("org.jetbrains.kotlin[^"]*"\) version|co.touchlab.skie|com.rickclephas.kmp.nativecoroutines|com.google.devtools.ksp' "${GRADLE[@]}"

section "Gradle: ObjC export / packaging to replace"
scan "binaries.framework / XCFramework / framework export" 'binaries\.framework|XCFramework|xcframework|transitiveExport|\bexport\((project|projects\.|libs\.)|baseName *=' "${GRADLE[@]}"
scan "CocoaPods" 'native\.cocoapods|cocoapods *\{|pod\(' "${GRADLE[@]}"
scan "SKIE / KMP-NativeCoroutines / packaging plugins" 'skie|nativecoroutines|NativeCoroutines|multiplatform-swiftpackage|multiplatformSwiftPackage|kmmbridge|KMMBridge' "${GRADLE[@]}"
scan "Existing Swift Export config (old swiftExport{} or new export{swift{}})" 'swiftExport|flattenPackage|export *\{|swift *\{|xcodeIntegration|swiftPackageIntegration|ExperimentalSwiftExportDsl' "${GRADLE[@]}"
scan "Apple targets" 'ios(X64|Arm64|SimulatorArm64)\(|macos(X64|Arm64)\(|tvos|watchos|applyDefaultHierarchyTemplate' "${GRADLE[@]}"
scan "Compiler plugins that may generate public API (check generated Swift)" 'koin.*compiler|koin-annotations|io.insert-koin.compiler|sqldelight|ksp\(|kspIos|kotlin\("plugin\.serialization"\)|parcelize|kotlinx-rpc|ktorfit' "${GRADLE[@]}"
scan "Free compiler args / export-kdoc" 'freeCompilerArgs|Xexport-kdoc|explicitApi' "${GRADLE[@]}"

section "Kotlin: annotations and ObjC-shaped API"
scan "KMP-NativeCoroutines annotations" '@NativeCoroutines|@NativeCoroutinesState|@NativeCoroutineScope|@NativeCoroutinesIgnore|@NativeCoroutinesRefined' "${KT[@]}"
scan "ObjC interop annotations" '@ObjCName|@ShouldRefineInSwift|@HiddenFromObjC|@HidesFromObjC|@Throws' "${KT[@]}"
scan "Mutable collection / List-Set-Map inheritor parameters (BROKEN as params in Swift Export)" '(fun|constructor)[^=]*\([^)]*: *(Mutable(List|Set|Map|Collection)|ArrayList|HashMap|HashSet|LinkedHashMap|LinkedHashSet)<' "${KT[@]}"
scan "Classes implementing List/Set/Map/Collection" '(class|object) [^{]*: *[^{]*\b(List|Set|Map|Collection|MutableList|MutableSet|MutableMap|AbstractList|AbstractSet|AbstractMap)<' "${KT[@]}"
scan "Kotlin types named like Swift/SwiftUI/Foundation types (ambiguous in Swift files)" '^(public )?(data |sealed |open |abstract |enum |value |fun )?(class|interface|object) (Shape|Color|Text|Image|View|Hasher|Result|Error|Data|Date|URL|Task|Set|Array|Dictionary|Character|Button|Section|Label|Font|Animation|Timer|Notification|Locale|Calendar|Range|Optional|Identifiable|Group|Form|Toggle|Picker|Menu|Link|Path|Angle|Edge|Alignment|Binding|State|Environment|Published|Observable|Codable|UUID|Decimal)\b' "${KT[@]}"
# Parameters of generic classes with concrete type arguments: not exported; inside List/Set/Map they break the build.
generic_params=$(grep -rnE "${EXCLUDES[@]}" --include="*.kt" -- '(fun|constructor)[^=]*\([^)]*: *[A-Z][A-Za-z0-9_.]*<[A-Z]' "$ROOT" 2>/dev/null \
  | grep -vE '^[^:]+:[0-9]+:[[:space:]]*(private|internal|protected)' \
  | grep -E ': *(List|Set|Map|Collection|Iterable)<[^>]*<[A-Z]|: *[A-Z][A-Za-z0-9_.]*<[A-Z]' \
  | grep -vE ': *(List|Set|Map|Collection|Iterable|Flow|StateFlow|SharedFlow|MutableStateFlow|MutableSharedFlow|Array|Pair|Triple|Comparable|KClass|Function[0-9]*|Lazy|Sequence)<[A-Za-z0-9_.?*, ]*>' )
if [ -n "$generic_params" ]; then
  n=$(printf '%s\n' "$generic_params" | wc -l | tr -d ' ')
  printf -- '--- Parameters typed as generic classes with concrete type args (not exported; in List/Set/Map: build break) -> references/wrapping-generics.md (%s hits)\n' "$n"
  printf '%s\n' "$generic_params" | head -n "$MAX"
fi
scan "Generic sealed/interface declarations in the API (erased in Swift; consider wrappers)" '^[[:space:]]*(public )?(sealed (class|interface)|interface|open class|abstract class|class|data class) [A-Z][A-Za-z0-9_]*<' "${KT[@]}"
scan "Reified inline functions (not exported)" 'inline fun *<[^>]*reified' "${KT[@]}"
scan "protected members (not visible in Swift)" '^\s*protected ' "${KT[@]}"
scan "Kotlin classes extending NSObject / ObjC protocols (not exported)" ': *(platform\.[A-Za-z.]+\.)?NSObject\(\)|Protocol\b.*\{' "${KT[@]}"
scan "Functions named init / Swift-ObjC sensitive names" 'fun (init|copy|hash|description|release|superclass)\(' "${KT[@]}"
scan "Callback-style async API (consider suspend/Flow)" '(callback|completion|onResult|onSuccess) *: *\(' "${KT[@]}"

section "Swift: ObjC-export idioms to rewrite"
scan "File facades (XxxKt.)" '\b[A-Z][A-Za-z0-9_]*Kt\.' "${SWIFT[@]}"
scan "Boxed Kotlin primitives / Unit / Nothing / KotlinArray" '\bKotlin(Int|Long|Short|Byte|UInt|ULong|UShort|UByte|Float|Double|Boolean|Char|Number|Unit|Nothing|Array|MutableSet|MutableDictionary|Throwable|Exception|Enum|Pair|Triple)\b' "${SWIFT[@]}"
scan "Unboxing accessors" '\.(intValue|int32Value|int64Value|boolValue|doubleValue|floatValue|stringValue)\b' "${SWIFT[@]}"
scan "Companion via .companion" '\.companion\b' "${SWIFT[@]}"
scan "ObjC 'do' renames (doCopy/doInit/...)" '\bdo(Copy|Init|[A-Z][a-z]+)\(' "${SWIFT[@]}"
scan "Completion handlers (suspend via ObjC)" 'completionHandler' "${SWIFT[@]}"
scan "KMP-NativeCoroutines Swift API" 'asyncFunction\(for:|asyncSequence\(for:|asyncResult\(for:|createPublisher|createFuture|createObservable|createSingle|KMPNativeCoroutines' "${SWIFT[@]}"
scan "SKIE Swift API" 'onEnum\(of:|Observing\(|collect\(flow:|SkieSwift|SkieKotlin|\.toAsyncSequence' "${SWIFT[@]}"
SKIP='outer__:' scan "ObjC-mangled overload labels (param_:) / @ShouldRefineInSwift __members" '\b[a-z][A-Za-z0-9]*_+:|\b__[a-z][A-Za-z0-9]*' "${SWIFT[@]}"
scan "Flow collectors / Kotlinx_coroutines_core" 'Kotlinx_coroutines_core|FlowCollector|\.collect\(collector:' "${SWIFT[@]}"
scan "NS bridging wrappers passed to Kotlin" 'NSMutableArray|NSMutableDictionary|NSMutableSet|NSString\(|as NSString|NSNumber\(|as! NSArray|as NSArray' "${SWIFT[@]}"
scan "Generic Kotlin type args in Swift (e.g. Foo<NSString>)" '<(NSString|NSNumber|AnyObject|NSArray|KotlinInt)[^>]*>' "${SWIFT[@]}"
scan "NSError handling of Kotlin exceptions" 'as NSError|as\? NSError|kotlinException|KotlinException' "${SWIFT[@]}"
scan "Imports" '^(@preconcurrency )?import ' "${SWIFT[@]}"

section "Xcode project"
scan "Gradle build phase tasks" 'embedAndSign[A-Za-z]*ForXcode|embedSwiftExportForXcode|syncFramework|podInstall|gradlew' "${XCODE[@]}"
scan "Framework linking / search paths" 'OTHER_LDFLAGS|FRAMEWORK_SEARCH_PATHS|xcode-frameworks|"-framework"' "*.pbxproj" "*.xcconfig"
scan "Deployment targets (must be >= iOS 18 / macOS 15)" 'IPHONEOS_DEPLOYMENT_TARGET|MACOSX_DEPLOYMENT_TARGET|TVOS_DEPLOYMENT_TARGET|WATCHOS_DEPLOYMENT_TARGET|\.iOS\(|\.macOS\(' "${XCODE[@]}"
scan "User script sandboxing (must be NO)" 'ENABLE_USER_SCRIPT_SANDBOXING' "*.pbxproj" "*.xcconfig"
scan "Swift packages referenced (KMP-NativeCoroutines, SKIE, ...)" 'repositoryURL|XCRemoteSwiftPackageReference|productName' "*.pbxproj"
scan "CocoaPods files" 'pod ' "Podfile"

printf '\nDone. Generated Swift API (after a Swift Export build): scripts/find-generated-swift.sh <module-dir>\n'

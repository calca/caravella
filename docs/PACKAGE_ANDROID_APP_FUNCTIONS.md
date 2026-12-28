# Package: `android_app_functions`

Exposes app capabilities to Android AI agents (e.g. Gemini) as [App Functions](https://developer.android.com/reference/androidx/appfunctions), on Android 16 (API 36) and later. The functions themselves are native Kotlin in `android/app`; this Dart package is only the bridge that opens the group when an agent's link is opened. Depends only on `flutter` + local `caravella_core`.

Barrel: `android_app_functions.dart` exports `src/app_functions_service.dart`, `src/platform_app_functions_manager.dart` and `src/models/add_expense_function_params.dart` (`AddExpenseFunctionParams`: the group, and the category and note an agent's link carries; no amount, since a link is only made without one). The channel carries two calls from `MainActivity`: `onAddExpense` (open the group) and `onExpenseAdded` (reload it). The read functions' Dart handlers and result models (`ExpenseBalanceResult`, `RecentExpensesResult`, `TodayTotalResult`) were removed in 2.5: the functions answer natively.

## Exposed functions

Declared in `android/app/src/main/kotlin/io/caravella/egm/appfunctions/CaravellaAppFunctionService.kt`, on `BaseCaravellaAppFunctionService` (an `androidx.appfunctions.AppFunctionService`), each with `@AppFunctionDeclaration(isDescribedByKDoc = true)`: the KDoc is what the agent reads, so keep it accurate. Results are `@AppFunctionSerializable` classes in the same file.

They follow Android's [AppFunctions quality guidelines](https://developer.android.com/ai/appfunctions/quality-guidelines) (#819): each KDoc says what the function does and returns and never mentions another function; what the functions share (the domain, "call `listGroups` for the `groupId`", amounts in the group's currency symbol, only active groups, nothing is edited or deleted) is in the **app description**, `android/app/src/main/res/xml/app_metadata.xml` (`AppFunctionAppMetadata`: `appfn:instructions`, plus a short `appfn:description` for agents and `appfn:displayDescription`, a localized string in `res/values*/strings.xml` shown to the user; Google Play refuses an upload whose metadata lacks either description), which `AndroidManifest.xml` points to with the `<application>`-level property `android.app.appfunctions.app_metadata`. Update it when a function is added or changes what it shares with the others.

| Function | Kind | Returns |
|---|---|---|
| `listGroups()` | read | `List<ExpenseGroupInfo>` (`groupId`, `title`, `currency`) — the active groups, so the agent has the ids the others need |
| `addExpense(groupId, amount?, categoryName?, description?)` | write | `AddedExpense` (`expenseId`, `groupId`, `amount`, `intentToOpen`). With an amount (> 0) the expense is saved at once (category matched by name, else the first; paid by the first participant). Without one nothing is saved and `intentToOpen` is a `PendingIntent` that opens the group in Caravella, where the user adds it, for the agent to open (a service can't start an activity from the background) |
| `getGroupTotal(groupId)` | read | `GroupTotal` (`total`, the sum of all the group's expenses; not who owes whom — named so since #819, it was `getGroupBalance`) |
| `getRecentExpenses(groupId)` | read | `RecentExpenses` (the last 3 `ExpenseInfo`, newest first; `date` is a `LocalDate` in the device's time zone) |
| `getTodayTotal(groupId)` | read | `TodayTotal` |

Errors are `AppFunctionException`s, chosen by cause: `AppFunctionInvalidArgumentException` (blank `groupId`; amount ≤ 0, NaN or infinite), `AppFunctionElementNotFoundException` (no active group with that id, or a group without a category or participant for `addExpense`), `AppFunctionAppUnknownException` (the database couldn't be read or written: `AppFunctionStorageReader` throws `StorageException` on its App Functions reads instead of reporting "not found"; the widget keeps the lenient reads, which show nothing), `AppFunctionDisabledException` (see below). Blank `categoryName`/`description` count as not given; the description becomes the expense's name (the category's when missing), not also its note. They are returned from the I/O dispatcher as a value and thrown on the service's coroutine (`io { }`), because an `AppFunctionException` thrown across `withContext` is copied by kotlinx.coroutines through reflection, which fails fatally where the system's App Functions extension classes are missing.

All data access is native, without starting Flutter: `AppFunctionStorageReader.kt` reads (and, for `addExpense`, writes) the app's SQLite database (`expense_groups.db`; the old JSON-file fallback was removed in 2.5, with the JSON backend) through two views it creates on demand (`group_summary_view_v2` — today's and this week's totals count spending only, money in (#877, a negative amount) is in the group total alone, as in the app; the 2.6 `group_summary_view` is dropped —, `expense_details_view`; re-created whenever missing, since the database file can be replaced while the process lives, e.g. by a backup restore). The same reader serves the home widget.

`addExpense` writes as the app does: in one transaction it inserts the expense, stamped with this device's sync id and the user's name (`flutter.sync_device_id`, `flutter.user_name`), and moves the group's `updated_at` / `device_id`. It is split as the group usually does (`GroupSplit.kt`, the same rules as `GroupSplit` in `caravella_core`). Without that, sync never sends the expense and the next incoming copy of the group drops it. Then it refreshes the home widget and, through `AppFunctionEvents` → `MainActivity` → `onExpenseAdded` on the method channel, tells a running app to reload the group (`AppFunctionsInitialization._handleExpenseAdded` → `ExpenseGroupNotifier.notifyGroupUpdated`).

## Privacy toggle

Settings › Privacy has the App Functions toggle (`PreferencesService.instance.appFunctions`, off by default). It works at two levels:

- **In the system.** The functions are declared disabled (`@AppFunctionDeclaration(isEnabled = false)`, `enabledByDefault` false in the generated XML), so after an install agents don't offer them. `AppFunctionsState` (`appfunctions/AppFunctionsState.kt`) sets each one to `APP_FUNCTION_STATE_ENABLED` or `APP_FUNCTION_STATE_DISABLED` with `AppFunctionManager.setAppFunctionEnabled`, following the toggle. `MainActivity.onCreate` calls `AppFunctionsState.watch`: it syncs once (the preference can change without the app running, e.g. a backup restore) and then listens to the preference, which Flutter writes when the user flips the toggle. No Dart code is involved. Android 16+ only.
- **On every call.** The Kotlin side reads the toggle from Flutter's `SharedPreferences` (`flutter.app_functions_enabled`); when off, every function returns `AppFunctionDisabledException` and touches no data, in case the system state ever drifts.

Check the system state on a device with `adb shell dumpsys app_function` (`"enabled": [1]` enabled, `[2]` disabled).

## How it is wired

- `androidx.appfunctions:appfunctions` and its KSP compiler `appfunctions-compiler` (same version, `android/app/build.gradle.kts`; KSP plugin in `android/settings.gradle.kts`). From `@AppFunctionServiceEntryPoint(serviceName = "CaravellaAppFunctionService", appFunctionXmlFileName = "caravella_app_functions")` the compiler generates the concrete `CaravellaAppFunctionService` and `assets/caravella_app_functions.xml` (ids `io.caravella.egm.appfunctions.BaseCaravellaAppFunctionService#<name>`).
- The compiler also writes `assets/caravella_app_functions-v1.xml` (KSP arg `appfunctions:generateV1Xml`, in `android/app/build.gradle.kts`): the older index format, which is the only one the system indexer on Android 16 reads (AppSearch module 36). Without it the system has no record of the functions: they can't be found, called or enabled (`dumpsys app_function` lists nothing for Caravella, and `setAppFunctionEnabled` fails with "Function … does not exist").
- `AndroidManifest.xml` declares the generated service: exported, `android:permission="android.permission.BIND_APP_FUNCTION_SERVICE"` (only the system binds it), action `android.app.appfunctions.AppFunctionService`, properties `android.app.appfunctions.schema` → `app_functions_schema.xsd`, `android.app.appfunctions.v2` → `caravella_app_functions.xml` and `android.app.appfunctions` → `caravella_app_functions-v1.xml`.
- The link: the `PendingIntent` targets `MainActivity` with action `io.caravella.egm.ADD_EXPENSE` and the group (plus category and note when given). `MainActivity` forwards it on `MethodChannel('io.caravella.egm/app_functions')` as `onAddExpense` (with a category or note; with neither, it takes the shortcuts' `onShortcutTapped` path, which also opens the group), which `PlatformAppFunctionsManager.initialize({required onAddExpense, onExpenseAdded})` (a no-op off Android) hands to `AppFunctionsInitialization._handleAddExpense` (`lib/home/services/app_functions_initialization.dart`, called at startup): it checks the privacy toggle and opens `ExpenseGroupDetailPage` via the global `navigatorKey`. Before 2.5, `AddExpenseFunctionParams.fromMap` required an amount, which the link never carries, so a link with a category or note opened nothing.
- Release builds keep what the library loads by name (the `@AppFunctionSerializable` classes and their generated `$…Factory`) through the library's own R8 rules; the inventory is created directly by the generated service.

## Tests

`android/app/src/test/kotlin/io/caravella/egm/appfunctions/CaravellaAppFunctionsTest.kt` runs on Robolectric (SDK 36) with `appfunctions-testing`'s `AppFunctionTestRule`: functions are found by search and executed through the generated service as declared in the manifest, over a small SQLite database shaped like the app's (search, each function, the invalid amount, the unknown group, the toggle off, the functions declared disabled and enabled in the system only with the toggle on). Run with `cd android && ./gradlew :app:testDevDebugUnitTest`. A real call from an agent needs an Android 16 device with one; the emulator images have no `cmd app_function`.

## See also

- [App: Home](APP_HOME.md) — where `AppFunctionsInitialization` and `ShortcutsInitialization` are invoked
- [App: Settings](APP_SETTINGS.md) — the privacy toggle that gates App Functions
- [Architecture Overview](ARCHITECTURE.md)

package io.caravella.egm.appfunctions

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.annotation.RequiresApi
import androidx.appfunctions.AppFunctionAppUnknownException
import androidx.appfunctions.AppFunctionDeclaration
import androidx.appfunctions.AppFunctionDisabledException
import androidx.appfunctions.AppFunctionElementNotFoundException
import androidx.appfunctions.AppFunctionInvalidArgumentException
import androidx.appfunctions.AppFunctionSerializable
import androidx.appfunctions.AppFunctionService
import androidx.appfunctions.AppFunctionServiceEntryPoint
import io.caravella.egm.HomeWidgetProvider
import io.caravella.egm.MainActivity
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.time.LocalDate

/**
 * Caravella's App Functions: what Android AI agents (e.g. Gemini) can do in
 * the app on the user's behalf.
 *
 * Built on `androidx.appfunctions` 1.0: the functions below are declared with
 * [AppFunctionDeclaration], and the library's compiler (KSP) generates from
 * this class the concrete [CaravellaAppFunctionService] the system binds to
 * (action `android.app.appfunctions.AppFunctionService`, permission
 * `BIND_APP_FUNCTION_SERVICE`, see AndroidManifest.xml) and the XML that
 * describes them (`assets/caravella_app_functions.xml`). Their descriptions
 * for the agent are the KDoc below; what they have in common (the call order,
 * the currency) is in the app description, `res/xml/app_metadata.xml`.
 * Written to Android's AppFunctions quality guidelines: say what each
 * function does and returns, don't refer to the other functions, and throw
 * the AppFunctionException that names the failure.
 *
 * Data is read and written natively by [AppFunctionStorageReader], without
 * starting Flutter. Every function is gated by the user's toggle in Settings →
 * Privacy (`app_functions_enabled`, off by default): the functions are
 * declared disabled and [AppFunctionsState] enables them in the system only
 * while the toggle is on; each call checks it too, and when off the agent
 * gets [AppFunctionDisabledException] and nothing is read.
 *
 * Runs on Android 16 (API 36) and later, where the platform provides App
 * Functions.
 */
@RequiresApi(Build.VERSION_CODES.BAKLAVA)
@AppFunctionServiceEntryPoint(
    serviceName = "CaravellaAppFunctionService",
    appFunctionXmlFileName = "caravella_app_functions",
)
abstract class BaseCaravellaAppFunctionService : AppFunctionService() {

    /**
     * Lists the user's active expense groups (trips, households, events…),
     * with each group's id, name and currency. Archived groups are left out.
     *
     * @return The active groups, most recently used first; empty when there
     *   are none.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true, isEnabled = false)
    suspend fun listGroups(): List<ExpenseGroupInfo> = io {
        storage { AppFunctionStorageReader.readActiveGroups(this) }.map {
            ExpenseGroupInfo(groupId = it.id, title = it.title, currency = it.currency)
        }
    }

    /**
     * Adds an expense, dated now, to an expense group. If amount is given,
     * the expense is saved at once, paid by the group's first participant. If
     * amount is null, nothing is saved and the result's intentToOpen opens
     * the group in Caravella, where the user adds the expense.
     *
     * @param groupId The id of the group.
     * @param amount The amount in the group's currency, greater than 0; null
     *   to let the user type it in the app.
     * @param categoryName The category, matched by name ignoring case; the
     *   group's first category when null or not found.
     * @param description What the expense was for, such as "Dinner"; it
     *   becomes the expense's name. The category's name when null.
     * @return The saved expense, or, without an amount, the group to open.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true, isEnabled = false)
    suspend fun addExpense(
        groupId: String,
        amount: Double?,
        categoryName: String?,
        description: String?,
    ): AddedExpense = io {
        requireGroupId(groupId)
        val category = categoryName?.trim()?.takeIf { it.isNotEmpty() }
        val name = description?.trim()?.takeIf { it.isNotEmpty() }
        if (amount != null) {
            if (amount.isNaN() || amount.isInfinite() || amount <= 0.0) {
                throw AppFunctionInvalidArgumentException("'amount' must be a number greater than 0.")
            }
            when (
                val result = AppFunctionStorageReader.saveExpense(
                    this, groupId, amount, category, name,
                )
            ) {
                is AppFunctionStorageReader.SaveExpenseResult.Success -> {
                    // Show it: the home widget, and the app if it is open.
                    HomeWidgetProvider.updateAllWidgets(this)
                    AppFunctionEvents.expenseAdded(groupId)
                    AddedExpense(
                        expenseId = result.expenseId,
                        groupId = groupId,
                        amount = amount,
                        intentToOpen = null,
                    )
                }
                AppFunctionStorageReader.SaveExpenseResult.GroupNotFound ->
                    throw groupNotFound(groupId)
                is AppFunctionStorageReader.SaveExpenseResult.Incomplete ->
                    throw AppFunctionElementNotFoundException(result.reason)
                AppFunctionStorageReader.SaveExpenseResult.StorageFailure ->
                    throw AppFunctionAppUnknownException(STORAGE_ERROR)
            }
        } else {
            val group = storage { AppFunctionStorageReader.readActiveGroups(this) }
                .firstOrNull { it.id == groupId }
                ?: throw groupNotFound(groupId)
            // A PendingIntent for the agent to open (it is in the
            // foreground), rather than startActivity from this service, which
            // Android blocks from the background.
            val form = Intent(this, MainActivity::class.java).apply {
                action = ACTION_ADD_EXPENSE
                putExtra("groupId", groupId)
                putExtra("groupTitle", group.title)
                category?.let { putExtra("categoryName", it) }
                // The extra keeps its old name, "note" (MainActivity, Dart side).
                name?.let { putExtra("note", it) }
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            }
            AddedExpense(
                expenseId = null,
                groupId = groupId,
                amount = null,
                intentToOpen = PendingIntent.getActivity(
                    this,
                    groupId.hashCode(),
                    form,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                ),
            )
        }
    }

    /**
     * Gets the total spent by an expense group: the sum of all its expenses.
     * It doesn't say who owes whom.
     *
     * @param groupId The id of the group.
     * @return The group's total and its currency.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true, isEnabled = false)
    suspend fun getGroupTotal(groupId: String): GroupTotal = io {
        requireGroupId(groupId)
        val r = storage { AppFunctionStorageReader.getGroupTotal(this, groupId) }
            ?: throw groupNotFound(groupId)
        GroupTotal(r.groupId, r.groupTitle, r.total, r.currency)
    }

    /**
     * Gets the three newest expenses of an expense group.
     *
     * @param groupId The id of the group.
     * @return Up to three expenses, newest first, with their amount, day,
     *   category and who paid; empty when the group has none.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true, isEnabled = false)
    suspend fun getRecentExpenses(groupId: String): RecentExpenses = io {
        requireGroupId(groupId)
        val r = storage {
            AppFunctionStorageReader.getRecentExpenses(this, groupId, count = RECENT_COUNT)
        } ?: throw groupNotFound(groupId)
        RecentExpenses(
            groupId = r.groupId,
            groupTitle = r.groupTitle,
            currency = r.currency,
            expenses = r.expenses.map {
                ExpenseInfo(
                    expenseId = it.id,
                    name = it.name,
                    categoryName = it.categoryName,
                    amount = it.amount,
                    paidByName = it.paidByName,
                    date = it.date,
                    note = it.note,
                )
            },
        )
    }

    /**
     * Gets how much an expense group has spent today, in this device's time
     * zone.
     *
     * @param groupId The id of the group.
     * @return Today's total and the group's currency; 0 when nothing was
     *   spent today.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true, isEnabled = false)
    suspend fun getTodayTotal(groupId: String): TodayTotal = io {
        requireGroupId(groupId)
        val r = storage { AppFunctionStorageReader.getTodayTotal(this, groupId) }
            ?: throw groupNotFound(groupId)
        TodayTotal(r.groupId, r.groupTitle, r.todayTotal, r.currency)
    }

    /** A blank id can't name a group: say so rather than "not found". */
    private fun requireGroupId(groupId: String) {
        if (groupId.isBlank()) {
            throw AppFunctionInvalidArgumentException("'groupId' is empty.")
        }
    }

    private fun groupNotFound(groupId: String) =
        AppFunctionElementNotFoundException("No active group has the id '$groupId'.")

    /** A read whose database failed: an app error, not a missing group. */
    private inline fun <T> storage(read: () -> T): T =
        try {
            read()
        } catch (e: AppFunctionStorageReader.StorageException) {
            throw AppFunctionAppUnknownException(STORAGE_ERROR)
        }

    /**
     * Runs [block] off the main thread (the reader does disk I/O), after
     * checking the user's privacy toggle.
     *
     * Errors come back as a value and are thrown here, on the service's own
     * coroutine: an AppFunctionException thrown across the switch back from
     * [Dispatchers.IO] makes kotlinx.coroutines copy it by reflection, which
     * fails (fatally) where the system's App Functions extension classes it
     * refers to are missing.
     */
    private suspend fun <T> io(block: () -> T): T {
        if (!isEnabled(this)) {
            throw AppFunctionDisabledException(
                "App Functions are off. Turn them on in Caravella › Settings › Privacy.",
            )
        }
        return withContext(Dispatchers.IO) { runCatching(block) }.getOrThrow()
    }

    companion object {
        /** Opens the new-expense form on MainActivity (handled in Flutter). */
        const val ACTION_ADD_EXPENSE = "io.caravella.egm.ADD_EXPENSE"

        private const val RECENT_COUNT = 3

        private const val STORAGE_ERROR =
            "Caravella couldn't read or save its data. Opening the app may fix it."

        // Flutter's SharedPreferences file and key (Flutter adds "flutter.").
        private const val FLUTTER_PREFS_NAME = "FlutterSharedPreferences"
        const val PREF_KEY_ENABLED = "flutter.app_functions_enabled"

        /** Flutter's SharedPreferences, where the privacy toggle lives. */
        fun prefs(context: Context) =
            context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)

        /** The privacy toggle; off by default, as `_PreferenceDefaults`. */
        fun isEnabled(context: Context): Boolean = prefs(context).getBoolean(PREF_KEY_ENABLED, false)
    }
}

/** An expense group. */
@AppFunctionSerializable(isDescribedByKDoc = true)
class ExpenseGroupInfo(
    /** The group's id. */
    val groupId: String,
    /** The group's name. */
    val title: String,
    /** The symbol of the group's currency, such as "€" or "$". */
    val currency: String,
)

/** A new expense, or the group to open to add it. */
@AppFunctionSerializable(isDescribedByKDoc = true)
class AddedExpense(
    /** The new expense's id; null when nothing was saved (no amount given). */
    val expenseId: String?,
    /** The group's id. */
    val groupId: String,
    /** The saved amount; null when nothing was saved. */
    val amount: Double?,
    /**
     * Without an amount: opens the group in Caravella, where the user adds
     * the expense. Null when the expense was saved.
     */
    val intentToOpen: PendingIntent?,
)

/** How much a group has spent in all. */
@AppFunctionSerializable(isDescribedByKDoc = true)
class GroupTotal(
    /** The group's id. */
    val groupId: String,
    /** The group's name. */
    val groupTitle: String,
    /** The sum of all the group's expenses. */
    val total: Double,
    /** The currency symbol. */
    val currency: String,
)

/** An expense. */
@AppFunctionSerializable(isDescribedByKDoc = true)
class ExpenseInfo(
    /** The expense's id. */
    val expenseId: String,
    /** What the expense was for. */
    val name: String?,
    /** Its category. */
    val categoryName: String,
    /** The amount; null when none was recorded. */
    val amount: Double?,
    /** Who paid. */
    val paidByName: String,
    /** The day of the expense. */
    val date: LocalDate,
    /** A note, if any. */
    val note: String?,
)

/** A group's latest expenses. */
@AppFunctionSerializable(isDescribedByKDoc = true)
class RecentExpenses(
    /** The group's id. */
    val groupId: String,
    /** The group's name. */
    val groupTitle: String,
    /** The currency symbol. */
    val currency: String,
    /** The expenses, newest first. */
    val expenses: List<ExpenseInfo>,
)

/** How much a group has spent today. */
@AppFunctionSerializable(isDescribedByKDoc = true)
class TodayTotal(
    /** The group's id. */
    val groupId: String,
    /** The group's name. */
    val groupTitle: String,
    /** The sum of today's expenses. */
    val todayTotal: Double,
    /** The currency symbol. */
    val currency: String,
)

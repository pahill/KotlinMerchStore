package com.jetbrains.kotlincinema.inventory

import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import kotlin.time.Duration.Companion.seconds

data class SnackItem(val name: String, val symbol: String, val initialStock: Int, val unitPrice: Double)

val snackItems = listOf(
    SnackItem("Popcorn", "popcorn.fill", 48, 5.00),
    SnackItem("Soda", "waterbottle.fill", 42, 3.00),
    SnackItem("Chocolate cake", "birthday.cake.fill", 36, 4.00),
    SnackItem("Hot dog", "fork.knife", 24, 5.00),
    SnackItem("Ice cream", "snowflake", 30, 3.50)
)

val snacks = snackItems.map { it.name }

data class SnackSale(val id: Int, val snack: String, val quantity: Int, val paidByCard: Boolean)

fun getSnacksSold(): Flow<SnackSale> = flow {
    repeat(100) { index ->
        val snack = snacks.random()
        val quantity = (1..3).random()
        val paidByCard = listOf(true, false).random()

        delay(2.seconds)
        emit(SnackSale(index, snack, quantity, paidByCard))
    }
}

data class SnackStock(val item: SnackItem, val remaining: Int) {
    val isSoldOut: Boolean get() = remaining == 0
    val isLowStock: Boolean get() = !isSoldOut && remaining <= item.initialStock / 4
}

data class SnackInventory(
    val stock: List<SnackStock>,
    val recentSales: List<SnackSale>,
    val totalSnacksSold: Int,
    val snackRevenue: Double,
    val cardSalesCount: Int,
    val cashSalesCount: Int
) {
    fun remainingFor(snack: String): Int = stock.firstOrNull { it.item.name == snack }?.remaining ?: 0

    fun symbolFor(snack: String): String? = snackItems.firstOrNull { it.name == snack }?.symbol

    internal fun record(sale: SnackSale): SnackInventory {
        val current = stock.firstOrNull { it.item.name == sale.snack } ?: return this
        val sold = minOf(sale.quantity, current.remaining)
        if (sold == 0) return this
        val recorded = sale.copy(quantity = sold)
        return copy(
            stock = stock.map { if (it === current) it.copy(remaining = it.remaining - sold) else it },
            recentSales = (listOf(recorded) + recentSales).take(MAX_RECENT_SNACK_SALES),
            totalSnacksSold = totalSnacksSold + sold,
            snackRevenue = snackRevenue + sold * current.item.unitPrice,
            cardSalesCount = cardSalesCount + if (sale.paidByCard) 1 else 0,
            cashSalesCount = cashSalesCount + if (sale.paidByCard) 0 else 1
        )
    }
}

private const val MAX_RECENT_SNACK_SALES = 10

fun getInitialSnackInventory(): SnackInventory = SnackInventory(
    stock = snackItems.map { SnackStock(it, it.initialStock) },
    recentSales = emptyList(),
    totalSnacksSold = 0,
    snackRevenue = 0.0,
    cardSalesCount = 0,
    cashSalesCount = 0
)

fun getSnackInventoryUpdates(): Flow<SnackInventory> = flow {
    var inventory = getInitialSnackInventory()
    getSnacksSold().collect { sale ->
        val updated = inventory.record(sale)
        if (updated !== inventory) {
            inventory = updated
            emit(inventory)
        }
    }
}

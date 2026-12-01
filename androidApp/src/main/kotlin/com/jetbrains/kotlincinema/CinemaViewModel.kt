package com.jetbrains.kotlincinema

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.jetbrains.kotlincinema.inventory.SnackInventory
import com.jetbrains.kotlincinema.inventory.getInitialSnackInventory
import com.jetbrains.kotlincinema.inventory.getSnackInventoryUpdates
import com.jetbrains.kotlincinema.runningfilms.getRunningFilms
import com.jetbrains.kotlincinema.staff.StaffActivity
import com.jetbrains.kotlincinema.staff.getInitialStaffActivities
import com.jetbrains.kotlincinema.staff.getStaffActivityUpdates
import com.jetbrains.kotlincinema.ticketsales.TicketSale
import com.jetbrains.kotlincinema.ticketsales.getTicketsSold
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

data class TicketSaleEntry(val id: Long, val film: String, val ticketCount: Int)

data class SalesTimelinePoint(val timestampMillis: Long, val ticketRevenue: Double, val snackRevenue: Double)

data class CinemaUiState(
    val films: List<String> = emptyList(),
    val sales: List<TicketSaleEntry> = emptyList(),
    val snackInventory: SnackInventory = getInitialSnackInventory(),
    val staffActivities: Map<String, StaffActivity> =
        getInitialStaffActivities().associate { it.staffMember to it.activity },
    val salesTimeline: List<SalesTimelinePoint> = emptyList(),
    val isLoadingFilms: Boolean = true,
    val isLoadingSales: Boolean = true,
    val isLoadingSnackSales: Boolean = true,
    val filmError: String? = null,
    val salesError: String? = null,
    val snackSalesError: String? = null,
) {
    val totalTicketsSold: Int get() = sales.sumOf { it.ticketCount }
    val ticketRevenue: Double get() = totalTicketsSold * TICKET_PRICE
    val snackRevenue: Double get() = snackInventory.snackRevenue
    val estimatedRevenue: Double get() = ticketRevenue + snackRevenue

    fun ticketsSold(film: String): Int = sales.filter { it.film == film }.sumOf { it.ticketCount }

    companion object {
        const val TICKET_PRICE = 12.00
    }
}

class CinemaViewModel : ViewModel() {
    private val _state = MutableStateFlow(CinemaUiState())
    val state: StateFlow<CinemaUiState> = _state.asStateFlow()

    private var nextSaleId = 0L

    init {
        viewModelScope.launch {
            try {
                val films = getRunningFilms()
                _state.update { it.copy(films = films) }
            } catch (e: Exception) {
                _state.update { it.copy(filmError = e.message ?: "Unknown error") }
            }
            _state.update { it.copy(isLoadingFilms = false) }
        }
        viewModelScope.launch {
            try {
                getTicketsSold().collect { sale: TicketSale ->
                    if (sale.film.isEmpty() || sale.tickets <= 0) return@collect
                    _state.update {
                        it.copy(sales = listOf(TicketSaleEntry(nextSaleId++, sale.film, sale.tickets)) + it.sales)
                            .withTimelinePoint()
                    }
                }
            } catch (e: Exception) {
                _state.update { it.copy(salesError = e.message ?: "Unknown error") }
            }
            _state.update { it.copy(isLoadingSales = false) }
        }
        viewModelScope.launch {
            try {
                getSnackInventoryUpdates().collect { inventory ->
                    _state.update { it.copy(snackInventory = inventory).withTimelinePoint() }
                }
            } catch (e: Exception) {
                _state.update { it.copy(snackSalesError = e.message ?: "Unknown error") }
            }
            _state.update { it.copy(isLoadingSnackSales = false) }
        }
        viewModelScope.launch {
            try {
                getStaffActivityUpdates().collect { updates ->
                    _state.update { s -> s.copy(staffActivities = updates.associate { it.staffMember to it.activity }) }
                }
            } catch (_: Exception) {
            }
        }
    }

    private fun CinemaUiState.withTimelinePoint() = copy(
        salesTimeline = salesTimeline + SalesTimelinePoint(System.currentTimeMillis(), ticketRevenue, snackRevenue)
    )
}

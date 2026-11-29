package com.jetbrains.kotlincinema.ticketsales

import com.jetbrains.kotlincinema.runningfilms.films
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.flow
import kotlin.time.Duration.Companion.seconds

data class TicketSale(val film: String, val tickets: Int)

fun getTicketsSold(times: Int) = flow {
    repeat(times) {
        val film = films.random()
        val tickets = (1..5).random()

        delay(3.seconds)
        emit(TicketSale(film, tickets))
    }
}

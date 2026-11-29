package com.jetbrains.kotlincinema.staff

import com.jetbrains.kotlincinema.runningfilms.films
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import kotlin.time.Duration.Companion.seconds

val staffMembers = listOf("Svetlana", "Seb", "Marton", "Pamela", "Frederik", "Simon", "Ksenia", "Wout")

data class StaffActivityUpdate(val staffMember: String, val activity: StaffActivity)

private fun randomActivityFor(staffMember: String): StaffActivity =
    if (staffMember == "Svetlana") {
        StaffActivity.ManagingCinema
    } else {
        listOf(
            StaffActivity.WatchingFilm(films.random()),
            StaffActivity.GreetingCustomers,
            StaffActivity.SellingTickets,
            StaffActivity.SellingSnacks
        ).random()
    }

fun getInitialStaffActivities(): List<StaffActivityUpdate> = staffMembers.map { staffMember ->
    StaffActivityUpdate(
        staffMember,
        if (staffMember == "Svetlana") StaffActivity.ManagingCinema else StaffActivity.GreetingCustomers
    )
}

fun getStaffActivityUpdates(): Flow<List<StaffActivityUpdate>> = flow {
    repeat (100) {
        delay(3.seconds)
        emit(staffMembers.map { StaffActivityUpdate(it, randomActivityFor(it)) })
    }
}

sealed class StaffActivity {
    data class WatchingFilm(val film: String) : StaffActivity()
    object GreetingCustomers : StaffActivity()
    object SellingTickets : StaffActivity()
    object SellingSnacks : StaffActivity()
    object ManagingCinema : StaffActivity()
}

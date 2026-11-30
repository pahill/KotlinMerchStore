package com.jetbrains.kotlincinema.runningfilms

import kotlinx.coroutines.delay
import kotlin.time.Duration.Companion.seconds

suspend fun getRunningFilms(): List<String> {
    delay(1.seconds)
    return films
}

fun getNumberOfRunningFilms(): Int? = films.size

val films = listOf("Kotlinrunner", "Run, Kodee, Run", "Three Kodee Problem")

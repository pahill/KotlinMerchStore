package com.jetbrains.kotlincinema

interface Platform {
    val name: String
}

expect fun getPlatform(): Platform
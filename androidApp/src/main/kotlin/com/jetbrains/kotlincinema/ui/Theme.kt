package com.jetbrains.kotlincinema.ui

import android.os.Build
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import java.text.NumberFormat
import java.util.Currency
import java.util.Locale

val Indigo = Color(0xFF5856D6)
val Purple = Color(0xFFAF52DE)
val Orange = Color(0xFFFF9500)
val SuccessGreen = Color(0xFF34C759)

private val LightColors = lightColorScheme(
    primary = Indigo,
    secondary = Purple,
    tertiary = Orange,
)

private val DarkColors = darkColorScheme(
    primary = Color(0xFFBEC2FF),
    secondary = Color(0xFFE8B6FF),
    tertiary = Color(0xFFFFB870),
)

@Composable
fun KotlinCinemaTheme(content: @Composable () -> Unit) {
    val dark = isSystemInDarkTheme()
    val colors = when {
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
            val context = LocalContext.current
            if (dark) dynamicDarkColorScheme(context) else dynamicLightColorScheme(context)
        }
        dark -> DarkColors
        else -> LightColors
    }
    MaterialTheme(colorScheme = colors, content = content)
}

private val euroFormat: NumberFormat = NumberFormat.getCurrencyInstance(Locale.getDefault()).apply {
    currency = Currency.getInstance("EUR")
}

fun Double.formatEuro(fractionDigits: Int = 2): String = euroFormat.apply {
    minimumFractionDigits = fractionDigits
    maximumFractionDigits = fractionDigits
}.format(this)

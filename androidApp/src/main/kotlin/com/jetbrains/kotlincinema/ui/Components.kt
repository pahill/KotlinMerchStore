package com.jetbrains.kotlincinema.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Cake
import androidx.compose.material.icons.filled.Fastfood
import androidx.compose.material.icons.filled.Icecream
import androidx.compose.material.icons.filled.LocalDrink
import androidx.compose.material.icons.filled.ShoppingBasket
import androidx.compose.material.icons.outlined.Fastfood
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.foundation.Image
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import com.jetbrains.kotlincinema.R
import com.jetbrains.kotlincinema.SalesTimelinePoint

/** Maps the SF Symbol names used by the shared inventory module to Material icons. */
fun snackIcon(symbol: String?): ImageVector = when (symbol) {
    "popcorn.fill" -> Icons.Outlined.Fastfood
    "waterbottle.fill" -> Icons.Filled.LocalDrink
    "birthday.cake.fill" -> Icons.Filled.Cake
    "fork.knife" -> Icons.Filled.Fastfood
    "snowflake" -> Icons.Filled.Icecream
    else -> Icons.Filled.ShoppingBasket
}

@Composable
fun IconTile(icon: ImageVector, tint: Color, size: Dp = 44.dp) {
    Box(
        Modifier.size(size).clip(RoundedCornerShape(12.dp)).background(tint.copy(alpha = 0.12f)),
        contentAlignment = Alignment.Center
    ) {
        Icon(icon, contentDescription = null, tint = tint, modifier = Modifier.size(size * 0.55f))
    }
}

@Composable
fun SectionHeader(title: String, modifier: Modifier = Modifier) {
    Text(
        title,
        style = MaterialTheme.typography.titleMedium,
        fontWeight = FontWeight.Bold,
        modifier = modifier
    )
}

private data class PosterStyle(val colors: List<Color>, val eyebrow: String)

private fun posterStyle(film: String) = when (film.lowercase()) {
    "run, kodee, run", "run kodee run" ->
        PosterStyle(listOf(Color(0xFFFF7A3D), Color(0xFFB8336A), Color(0xFF3A1C71)), "A RACE AGAINST THE CLOCK")
    "three kodee problem" ->
        PosterStyle(listOf(Color(0xFF0F2027), Color(0xFF203A43), Color(0xFFE0A84B)), "THREE SUNS. ONE KODEE.")
    else ->
        PosterStyle(listOf(Color(0xFF12002E), Color(0xFF5B2C9F), Color(0xFF00D4FF)), "MORE HUMAN THAN JAVA")
}

private fun posterImage(film: String): Int? = when (film.lowercase()) {
    "kotlinrunner" -> R.drawable.poster_kotlinrunner
    "run, kodee, run", "run kodee run" -> R.drawable.poster_run_kodee_run
    "three kodee problem" -> R.drawable.poster_three_kodee_problem
    else -> null
}

@Composable
fun FilmPoster(film: String, width: Dp) {
    val image = posterImage(film)
    if (image != null) {
        Image(
            painterResource(image),
            contentDescription = "$film poster",
            contentScale = ContentScale.Crop,
            modifier = Modifier
                .size(width, width * 1.5f)
                .clip(RoundedCornerShape(12.dp))
                .border(1.dp, Color.White.copy(alpha = 0.24f), RoundedCornerShape(12.dp))
        )
        return
    }
    val style = posterStyle(film)
    val height = width * 1.5f
    val scale = width.value / 150f
    Box(
        Modifier
            .size(width, height)
            .clip(RoundedCornerShape(12.dp))
            .background(Brush.linearGradient(style.colors))
            .border(1.dp, Color.White.copy(alpha = 0.24f), RoundedCornerShape(12.dp))
    ) {
        Canvas(Modifier.fillMaxSize()) {
            drawCircle(Color.White.copy(alpha = 0.18f), radius = size.minDimension * 0.32f, center = Offset(size.width * 0.7f, size.height * 0.32f))
            drawCircle(Color.White.copy(alpha = 0.10f), radius = size.minDimension * 0.18f, center = Offset(size.width * 0.25f, size.height * 0.22f))
        }
        Box(Modifier.fillMaxSize().background(Brush.verticalGradient(0.4f to Color.Transparent, 1f to Color.Black.copy(alpha = 0.8f))))
        if (scale >= 0.6f) {
            Column(Modifier.fillMaxSize().padding(10.dp * scale)) {
                Text("KOTLIN CINEMA NOUVEAU", color = Color.White.copy(alpha = 0.8f), fontSize = (6 * scale).sp, fontWeight = FontWeight.Bold, maxLines = 1)
                Spacer(Modifier.weight(1f))
                Text(style.eyebrow, color = Color.White.copy(alpha = 0.78f), fontSize = (6 * scale).sp, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Text(film.uppercase(), color = Color.White, fontSize = (15 * scale).sp, lineHeight = (16 * scale).sp, fontWeight = FontWeight.Black, maxLines = 3)
            }
        }
    }
}

@Composable
fun RevenueChart(points: List<SalesTimelinePoint>, ticketColor: Color, snackColor: Color, modifier: Modifier = Modifier) {
    val gridColor = MaterialTheme.colorScheme.outlineVariant
    val labelColor = MaterialTheme.colorScheme.onSurfaceVariant
    val maxValue = (points.maxOfOrNull { maxOf(it.ticketRevenue, it.snackRevenue) } ?: 0.0).coerceAtLeast(1.0)
    Column(modifier) {
        Row(Modifier.fillMaxWidth().height(170.dp)) {
            Column(Modifier.fillMaxSize().weight(0.18f), verticalArrangement = androidx.compose.foundation.layout.Arrangement.SpaceBetween) {
                Text(maxValue.formatEuro(0), style = MaterialTheme.typography.labelSmall, color = labelColor)
                Text((maxValue / 2).formatEuro(0), style = MaterialTheme.typography.labelSmall, color = labelColor)
                Text(0.0.formatEuro(0), style = MaterialTheme.typography.labelSmall, color = labelColor)
            }
            Canvas(Modifier.fillMaxSize().weight(0.82f).padding(vertical = 6.dp)) {
                for (i in 0..2) {
                    val y = size.height * i / 2f
                    drawLine(gridColor, Offset(0f, y), Offset(size.width, y), strokeWidth = 1f)
                }
                if (points.isEmpty()) return@Canvas
                val start = points.first().timestampMillis
                val span = (points.last().timestampMillis - start).coerceAtLeast(1L).toFloat()
                fun line(value: (SalesTimelinePoint) -> Double, color: Color) {
                    val path = Path()
                    points.forEachIndexed { index, p ->
                        val x = if (points.size == 1) 0f else (p.timestampMillis - start) / span * size.width
                        val y = size.height - (value(p) / maxValue).toFloat() * size.height
                        if (index == 0) path.moveTo(x, y) else path.lineTo(x, y)
                    }
                    drawPath(path, color, style = Stroke(width = 3.dp.toPx()))
                }
                line({ it.ticketRevenue }, ticketColor)
                line({ it.snackRevenue }, snackColor)
            }
        }
        Row(Modifier.padding(top = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            LegendDot(ticketColor, "Tickets")
            Spacer(Modifier.width(16.dp))
            LegendDot(snackColor, "Snacks")
        }
    }
}

@Composable
private fun LegendDot(color: Color, label: String) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(8.dp).clip(RoundedCornerShape(4.dp)).background(color))
        Spacer(Modifier.width(6.dp))
        Text(label, style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

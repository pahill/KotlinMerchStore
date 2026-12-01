package com.jetbrains.kotlincinema.ui

import androidx.compose.animation.animateContentSize
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.BarChart
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.CreditCard
import androidx.compose.material.icons.filled.Movie
import androidx.compose.material.icons.filled.Payments
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.SlowMotionVideo
import androidx.compose.material.icons.filled.Work
import androidx.compose.material.icons.filled.WavingHand
import androidx.compose.material.icons.outlined.ConfirmationNumber
import androidx.compose.material.icons.outlined.Fastfood
import androidx.compose.material.icons.outlined.ShoppingBasket
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ElevatedCard
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.blur
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.jetbrains.kotlincinema.CinemaUiState
import com.jetbrains.kotlincinema.R
import com.jetbrains.kotlincinema.getCinemaName
import com.jetbrains.kotlincinema.inventory.SnackSale
import com.jetbrains.kotlincinema.inventory.SnackStock
import com.jetbrains.kotlincinema.runningfilms.getNumberOfRunningFilms
import com.jetbrains.kotlincinema.staff.StaffActivity


// region Home

@Composable
fun HomeScreen(state: CinemaUiState, contentPadding: PaddingValues) {
    LazyColumn(
        contentPadding = contentPadding,
        verticalArrangement = Arrangement.spacedBy(20.dp),
        modifier = Modifier.fillMaxSize()
    ) {
        item { HeroCard(Modifier.padding(horizontal = 16.dp)) }
        item {
            Row(Modifier.padding(horizontal = 16.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                MetricCard("Films showing", "${getNumberOfRunningFilms() ?: 0}", Icons.Filled.Movie, Modifier.weight(1f))
                MetricCard("Tickets sold", "${state.totalTicketsSold}", Icons.Filled.ConfirmationNumber, Modifier.weight(1f))
            }
        }
        item { SalesDashboard(state, Modifier.padding(horizontal = 16.dp)) }
        item {
            Column(Modifier.padding(horizontal = 16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                SectionHeader("Now showing")
                when {
                    state.isLoadingFilms && state.films.isEmpty() -> Row(verticalAlignment = Alignment.CenterVertically) {
                        CircularProgressIndicator(Modifier.size(20.dp), strokeWidth = 2.dp)
                        Spacer(Modifier.width(12.dp))
                        Text("Finding your next favorite…", color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                    state.films.isEmpty() -> Text(
                        state.filmError ?: "Check back soon for the latest films.",
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    else -> state.films.take(3).forEach { film ->
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            IconTile(Icons.Filled.SlowMotionVideo, MaterialTheme.colorScheme.primary, 42.dp)
                            Spacer(Modifier.width(12.dp))
                            Text(film, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.Medium)
                        }
                    }
                }
            }
        }
        item {
            Column(Modifier.padding(horizontal = 16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                SectionHeader("Latest sale")
                val sale = state.sales.firstOrNull()
                if (sale != null) {
                    ElevatedCard(Modifier.fillMaxWidth()) {
                        ListItem(
                            leadingContent = { IconTile(Icons.Filled.ConfirmationNumber, Orange, 46.dp) },
                            headlineContent = { Text(sale.film, fontWeight = FontWeight.SemiBold) },
                            supportingContent = { Text("${sale.ticketCount} ${if (sale.ticketCount == 1) "ticket" else "tickets"}") },
                        )
                    }
                } else {
                    Text("The next ticket sale will appear here.", color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
            }
        }
        item { Spacer(Modifier.height(8.dp)) }
    }
}

@Composable
private fun HeroCard(modifier: Modifier = Modifier) {
    Box(modifier.fillMaxWidth()) {
        Box(
            Modifier
                .fillMaxWidth()
                .heightIn(min = 170.dp)
                .padding(top = 24.dp)
                .clip(RoundedCornerShape(28.dp))
                .background(Brush.linearGradient(listOf(Indigo, Color(0xFF5740A8), Color(0xFF8A52B3))))
                .padding(22.dp),
            contentAlignment = Alignment.CenterStart
        ) {
            Column(Modifier.padding(end = 90.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("COMPILED FOR THE BIG SCREEN", color = Color.White.copy(alpha = 0.82f), style = MaterialTheme.typography.labelSmall, fontWeight = FontWeight.Bold, letterSpacing = 1.1.sp, maxLines = 1)
                Text(getCinemaName(), color = Color.White, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold)
                Text("Your Favourite Films. Written in Kotlin.", color = Color.White.copy(alpha = 0.82f), style = MaterialTheme.typography.bodyMedium)
            }
        }
        Box(
            Modifier.align(Alignment.TopEnd).offset(x = 14.dp, y = (-6).dp).size(124.dp),
            contentAlignment = Alignment.Center
        ) {
            Image(
                painterResource(R.drawable.kodee_jumping),
                contentDescription = null,
                colorFilter = androidx.compose.ui.graphics.ColorFilter.tint(Color.Black.copy(alpha = 0.45f)),
                modifier = Modifier.fillMaxSize().offset(x = (-4).dp, y = 8.dp).blur(6.dp, androidx.compose.ui.draw.BlurredEdgeTreatment.Unbounded)
            )
            Image(painterResource(R.drawable.kodee_jumping), contentDescription = null, modifier = Modifier.fillMaxSize())
        }
    }
}

@Composable
private fun MetricCard(title: String, value: String, icon: ImageVector, modifier: Modifier = Modifier) {
    ElevatedCard(modifier) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            IconTile(icon, MaterialTheme.colorScheme.primary, 38.dp)
            Text(value, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold)
            Text(title, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
    }
}

@Composable
private fun SalesDashboard(state: CinemaUiState, modifier: Modifier = Modifier) {
    val ticketColor = MaterialTheme.colorScheme.primary
    val snackColor = Purple
    Column(modifier, verticalArrangement = Arrangement.spacedBy(8.dp)) {
        SectionHeader("Sales dashboard")
        ElevatedCard(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                Column {
                    Text("Estimated revenue", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    Text(state.estimatedRevenue.formatEuro(), style = MaterialTheme.typography.displaySmall, fontWeight = FontWeight.Bold)
                }
                Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    DashboardMetric("Tickets", state.ticketRevenue.formatEuro(), Icons.Filled.ConfirmationNumber, ticketColor, Modifier.weight(1f))
                    DashboardMetric("Snacks", state.snackRevenue.formatEuro(), Icons.Outlined.Fastfood, snackColor, Modifier.weight(1f))
                }
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("Revenue over time", style = MaterialTheme.typography.titleSmall)
                    if (state.salesTimeline.isEmpty()) {
                        Box(Modifier.fillMaxWidth().height(150.dp), contentAlignment = Alignment.Center) {
                            Text("Revenue trends will appear as sales arrive.", style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                    } else {
                        RevenueChart(state.salesTimeline, ticketColor, snackColor)
                    }
                }
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("Snack payment mix", style = MaterialTheme.typography.titleSmall)
                    val card = state.snackInventory.cardSalesCount
                    val cash = state.snackInventory.cashSalesCount
                    val total = card + cash
                    LinearProgressIndicator(
                        progress = { if (total == 0) 0f else card.toFloat() / total },
                        modifier = Modifier.fillMaxWidth().height(10.dp),
                        color = ticketColor,
                        trackColor = if (total == 0) MaterialTheme.colorScheme.surfaceVariant else Orange,
                        gapSize = 0.dp,
                        drawStopIndicator = {},
                    )
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                        PaymentLabel(Icons.Filled.CreditCard, "Card · $card", ticketColor)
                        PaymentLabel(Icons.Filled.Payments, "Cash · $cash", Orange)
                    }
                }
            }
        }
    }
}

@Composable
private fun PaymentLabel(icon: ImageVector, text: String, color: Color) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Icon(icon, null, tint = color, modifier = Modifier.size(16.dp))
        Spacer(Modifier.width(4.dp))
        Text(text, color = color, style = MaterialTheme.typography.labelMedium)
    }
}

@Composable
private fun DashboardMetric(title: String, value: String, icon: ImageVector, color: Color, modifier: Modifier = Modifier) {
    Surface(modifier, shape = RoundedCornerShape(16.dp), color = color.copy(alpha = 0.08f)) {
        Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Icon(icon, null, tint = color, modifier = Modifier.size(20.dp))
            Text(value, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold, maxLines = 1)
            Text(title, style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
    }
}

// endregion

// region Films

@Composable
fun RunningFilmsScreen(state: CinemaUiState, contentPadding: PaddingValues) {
    when {
        state.isLoadingFilms && state.films.isEmpty() -> CenteredMessage(contentPadding) {
            CircularProgressIndicator()
            Spacer(Modifier.height(12.dp))
            Text("Loading films…")
        }
        state.filmError != null && state.films.isEmpty() ->
            EmptyState(Icons.Filled.Movie, "Couldn't load films", state.filmError, contentPadding)
        state.films.isEmpty() ->
            EmptyState(Icons.Filled.Movie, "No films right now", "Check back soon to see what's playing.", contentPadding)
        else -> LazyColumn(contentPadding = contentPadding, modifier = Modifier.fillMaxSize()) {
            item { SectionHeader("Featured", Modifier.padding(start = 16.dp, top = 12.dp, bottom = 8.dp)) }
            item {
                LazyRow(contentPadding = PaddingValues(horizontal = 16.dp), horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                    items(state.films) { film ->
                        Column(Modifier.width(150.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            FilmPoster(film, 150.dp)
                            Text(film, style = MaterialTheme.typography.labelLarge, maxLines = 1)
                        }
                    }
                }
            }
            item { SectionHeader("Currently showing", Modifier.padding(start = 16.dp, top = 20.dp, bottom = 4.dp)) }
            items(state.films) { film ->
                ListItem(
                    leadingContent = { FilmPoster(film, 48.dp) },
                    headlineContent = { Text(film, fontWeight = FontWeight.SemiBold) },
                    supportingContent = {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Outlined.ConfirmationNumber, null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(16.dp))
                            Spacer(Modifier.width(4.dp))
                            Text("${state.ticketsSold(film)} tickets sold", color = MaterialTheme.colorScheme.primary)
                        }
                    }
                )
            }
        }
    }
}

// endregion

// region Tickets

@Composable
fun TicketSalesScreen(state: CinemaUiState, contentPadding: PaddingValues) {
    LazyColumn(contentPadding = contentPadding, modifier = Modifier.fillMaxSize()) {
        item { SectionHeader("At a glance", Modifier.padding(start = 16.dp, top = 12.dp, bottom = 8.dp)) }
        item {
            Row(Modifier.padding(horizontal = 16.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                SummaryCard("Tickets sold", state.totalTicketsSold, Icons.Filled.ConfirmationNumber, Orange, Modifier.weight(1f))
                SummaryCard("# Sales today", state.sales.size, Icons.Filled.BarChart, MaterialTheme.colorScheme.primary, Modifier.weight(1f))
            }
        }
        item { SectionHeader("Recent sales", Modifier.padding(start = 16.dp, top = 20.dp, bottom = 4.dp)) }
        if (state.sales.isEmpty()) {
            item {
                val (title, message) = when {
                    state.isLoadingSales -> "Waiting for ticket sales" to "New sales will appear here as they come in."
                    state.salesError != null -> "Couldn't load sales" to state.salesError
                    else -> "No sales yet" to "Ticket sales will show up here."
                }
                EmptyStateContent(Icons.Outlined.ConfirmationNumber, title, message, Modifier.fillMaxWidth().padding(vertical = 48.dp))
            }
        } else {
            items(state.sales, key = { it.id }) { sale ->
                ListItem(
                    modifier = Modifier.animateItem(),
                    leadingContent = { IconTile(Icons.Filled.ConfirmationNumber, Orange, 42.dp) },
                    headlineContent = { Text(sale.film, fontWeight = FontWeight.SemiBold) },
                    trailingContent = { Pill("+${sale.ticketCount}", SuccessGreen) }
                )
            }
        }
    }
}

@Composable
private fun SummaryCard(title: String, value: Int, icon: ImageVector, color: Color, modifier: Modifier = Modifier) {
    Card(modifier, colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerHigh)) {
        Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Icon(icon, null, tint = color)
            Text("$value", style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold)
            Text(title, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1)
        }
    }
}

// endregion

// region Staff

@Composable
fun StaffScreen(state: CinemaUiState, contentPadding: PaddingValues) {
    val members = state.staffActivities.toList()
    LazyVerticalGrid(
        columns = GridCells.Adaptive(minSize = 160.dp),
        contentPadding = PaddingValues(
            start = 16.dp, end = 16.dp,
            top = contentPadding.calculateTopPadding() + 12.dp,
            bottom = contentPadding.calculateBottomPadding() + 12.dp
        ),
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
        modifier = Modifier.fillMaxSize()
    ) {
        items(members, key = { it.first }) { (name, activity) -> StaffCard(name, activity) }
    }
}

@Composable
private fun StaffCard(name: String, activity: StaffActivity) {
    val color = activity.color
    ElevatedCard(Modifier.fillMaxWidth().animateContentSize()) {
        Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Box(
                Modifier.fillMaxWidth().height(92.dp).clip(RoundedCornerShape(16.dp))
                    .background(Brush.linearGradient(listOf(color.copy(alpha = 0.85f), color))),
                contentAlignment = Alignment.Center
            ) {
                Icon(activity.icon, contentDescription = activity.displayTitle, tint = Color.White, modifier = Modifier.size(36.dp))
            }
            Text(name, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold, maxLines = 1)
            Text(activity.displayTitle, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            if (activity is StaffActivity.WatchingFilm) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Filled.PlayArrow, null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(16.dp))
                    Spacer(Modifier.width(4.dp))
                    Text(activity.film, style = MaterialTheme.typography.labelMedium, fontWeight = FontWeight.SemiBold, color = MaterialTheme.colorScheme.primary, maxLines = 1)
                }
            }
        }
    }
}

private val StaffActivity.displayTitle: String
    get() = when (this) {
        is StaffActivity.WatchingFilm -> "Watching film"
        StaffActivity.GreetingCustomers -> "Greeting customers"
        StaffActivity.SellingTickets -> "Selling tickets"
        StaffActivity.ManagingCinema -> "Managing cinema"
        StaffActivity.SellingSnacks -> "Selling snacks"
    }

private val StaffActivity.icon: ImageVector
    get() = when (this) {
        is StaffActivity.WatchingFilm -> Icons.Filled.Movie
        StaffActivity.GreetingCustomers -> Icons.Filled.WavingHand
        StaffActivity.SellingTickets -> Icons.Filled.ConfirmationNumber
        StaffActivity.ManagingCinema -> Icons.Filled.Work
        StaffActivity.SellingSnacks -> Icons.Outlined.Fastfood
    }

private val StaffActivity.color: Color
    get() = when (this) {
        is StaffActivity.WatchingFilm -> Indigo
        StaffActivity.GreetingCustomers -> Color(0xFF9E6BDB)
        StaffActivity.SellingTickets -> Purple
        StaffActivity.ManagingCinema -> Color(0xFF5C2E8F)
        StaffActivity.SellingSnacks -> Color(0xFFB854D1)
    }

// endregion

// region Inventory

@Composable
fun InventoryScreen(state: CinemaUiState, contentPadding: PaddingValues) {
    LazyColumn(contentPadding = contentPadding, modifier = Modifier.fillMaxSize()) {
        item { SectionHeader("In stock", Modifier.padding(start = 16.dp, top = 12.dp, bottom = 4.dp)) }
        items(state.snackInventory.stock, key = { it.item.name }) { StockRow(it) }
        item { SectionHeader("Last 10 sales", Modifier.padding(start = 16.dp, top = 20.dp, bottom = 4.dp)) }
        val sales = state.snackInventory.recentSales
        if (sales.isEmpty()) {
            item {
                when {
                    state.isLoadingSnackSales -> Row(Modifier.padding(16.dp), verticalAlignment = Alignment.CenterVertically) {
                        CircularProgressIndicator(Modifier.size(20.dp), strokeWidth = 2.dp)
                        Spacer(Modifier.width(12.dp))
                        Text("Waiting for the first snack sale…", color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                    state.snackSalesError != null -> Text(state.snackSalesError, Modifier.padding(16.dp), color = MaterialTheme.colorScheme.onSurfaceVariant)
                    else -> EmptyStateContent(Icons.Outlined.ShoppingBasket, "No snack sales yet", "Recent snack purchases will appear here.", Modifier.fillMaxWidth().padding(vertical = 32.dp))
                }
            }
        } else {
            items(sales, key = { it.id }) { SnackSaleRow(it, state, Modifier.animateItem()) }
        }
    }
}

@Composable
private fun StockRow(stock: SnackStock) {
    val color = when {
        stock.isSoldOut -> MaterialTheme.colorScheme.error
        stock.isLowStock -> Orange
        else -> MaterialTheme.colorScheme.onSurface
    }
    ListItem(
        leadingContent = { IconTile(snackIcon(stock.item.symbol), color) },
        headlineContent = { Text(stock.item.name, fontWeight = FontWeight.Medium) },
        trailingContent = {
            Column(horizontalAlignment = Alignment.End) {
                Text("${stock.remaining}", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold, color = color)
                Text(
                    when {
                        stock.isSoldOut -> "Sold out"
                        stock.isLowStock -> "Low stock"
                        else -> "remaining"
                    },
                    style = MaterialTheme.typography.labelSmall,
                    color = if (stock.isSoldOut || stock.isLowStock) color else MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
    )
}

@Composable
private fun SnackSaleRow(sale: SnackSale, state: CinemaUiState, modifier: Modifier = Modifier) {
    val primary = MaterialTheme.colorScheme.primary
    ListItem(
        modifier = modifier,
        leadingContent = { IconTile(snackIcon(state.snackInventory.symbolFor(sale.snack)), primary, 38.dp) },
        headlineContent = { Text(sale.snack, fontWeight = FontWeight.SemiBold) },
        supportingContent = {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(if (sale.paidByCard) Icons.Filled.CreditCard else Icons.Filled.Payments, null, Modifier.size(14.dp))
                Spacer(Modifier.width(4.dp))
                Text(if (sale.paidByCard) "Card" else "Cash")
            }
        },
        trailingContent = { Pill("×${sale.quantity}", primary) }
    )
}

// endregion

// region Shared bits

@Composable
private fun Pill(text: String, color: Color) {
    Surface(shape = CircleShape, color = color.copy(alpha = 0.12f)) {
        Text(text, Modifier.padding(horizontal = 10.dp, vertical = 6.dp), color = color, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
    }
}

@Composable
private fun CenteredMessage(contentPadding: PaddingValues, content: @Composable () -> Unit) {
    Column(
        Modifier.fillMaxSize().padding(contentPadding),
        verticalArrangement = Arrangement.Center,
        horizontalAlignment = Alignment.CenterHorizontally
    ) { content() }
}

@Composable
private fun EmptyState(icon: ImageVector, title: String, message: String, contentPadding: PaddingValues) {
    CenteredMessage(contentPadding) { EmptyStateContent(icon, title, message) }
}

@Composable
private fun EmptyStateContent(icon: ImageVector, title: String, message: String, modifier: Modifier = Modifier) {
    Column(modifier.padding(horizontal = 32.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Icon(icon, null, Modifier.size(48.dp), tint = MaterialTheme.colorScheme.onSurfaceVariant)
        Spacer(Modifier.height(12.dp))
        Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
        Spacer(Modifier.height(4.dp))
        Text(message, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
    }
}

// endregion

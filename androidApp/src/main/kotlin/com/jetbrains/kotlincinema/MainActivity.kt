package com.jetbrains.kotlincinema

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.compose.animation.Crossfade
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.Groups
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Inventory2
import androidx.compose.material.icons.filled.Movie
import androidx.compose.material.icons.outlined.ConfirmationNumber
import androidx.compose.material.icons.outlined.Groups
import androidx.compose.material.icons.outlined.Home
import androidx.compose.material.icons.outlined.Inventory2
import androidx.compose.material.icons.outlined.Movie
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.tooling.preview.Preview
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.jetbrains.kotlincinema.ui.HomeScreen
import com.jetbrains.kotlincinema.ui.InventoryScreen
import com.jetbrains.kotlincinema.ui.KotlinCinemaTheme
import com.jetbrains.kotlincinema.ui.RunningFilmsScreen
import com.jetbrains.kotlincinema.ui.StaffScreen
import com.jetbrains.kotlincinema.ui.TicketSalesScreen

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)

        setContent {
            KotlinCinemaTheme {
                CinemaApp()
            }
        }
    }
}

private enum class Tab(val label: String, val title: String, val selectedIcon: ImageVector, val icon: ImageVector) {
    Home("Home", "Home", Icons.Filled.Home, Icons.Outlined.Home),
    Films("Films", "Running films", Icons.Filled.Movie, Icons.Outlined.Movie),
    Tickets("Tickets", "Ticket sales", Icons.Filled.ConfirmationNumber, Icons.Outlined.ConfirmationNumber),
    Staff("Staff", "Staff", Icons.Filled.Groups, Icons.Outlined.Groups),
    Inventory("Inventory", "Inventory", Icons.Filled.Inventory2, Icons.Outlined.Inventory2),
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun CinemaApp(viewModel: CinemaViewModel = viewModel()) {
    val state by viewModel.state.collectAsStateWithLifecycle()
    var selected by rememberSaveable { mutableStateOf(Tab.Home) }
    val scrollBehavior = TopAppBarDefaults.pinnedScrollBehavior()

    Scaffold(
        modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection),
        topBar = { TopAppBar(title = { Text(selected.title) }, scrollBehavior = scrollBehavior) },
        bottomBar = {
            NavigationBar {
                Tab.entries.forEach { tab ->
                    NavigationBarItem(
                        selected = tab == selected,
                        onClick = { selected = tab },
                        label = { Text(tab.label) },
                        icon = {
                            val icon = if (tab == selected) tab.selectedIcon else tab.icon
                            if (tab == Tab.Tickets && state.sales.isNotEmpty()) {
                                BadgedBox(badge = { Badge { Text("${state.sales.size}") } }) { Icon(icon, null) }
                            } else {
                                Icon(icon, null)
                            }
                        }
                    )
                }
            }
        }
    ) { padding ->
        Crossfade(selected, label = "tab") { tab ->
            when (tab) {
                Tab.Home -> HomeScreen(state, padding)
                Tab.Films -> RunningFilmsScreen(state, padding)
                Tab.Tickets -> TicketSalesScreen(state, padding)
                Tab.Staff -> StaffScreen(state, padding)
                Tab.Inventory -> InventoryScreen(state, padding)
            }
        }
    }
}

@Preview
@Composable
fun AppAndroidPreview() {
    KotlinCinemaTheme { CinemaApp() }
}

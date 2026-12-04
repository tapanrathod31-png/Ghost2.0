package com.ghostai.assistant.ui

import androidx.compose.runtime.Composable
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController

@Composable
fun GhostApp(
    startListening: Boolean = false,
    vm: GhostViewModel = viewModel()
) {
    val nav = rememberNavController()
    NavHost(nav, startDestination = if (vm.store.onboarded) "home" else "onboarding") {
        composable("onboarding") {
            OnboardingScreen {
                vm.store.onboarded = true
                nav.navigate("home") { popUpTo("onboarding") { inclusive = true } }
                nav.navigate("settings")
            }
        }
        composable("home") {
            HomeScreen(vm, { nav.navigate("history") }, { nav.navigate("settings") }, startListening)
        }
        composable("history") { HistoryScreen(vm) { nav.popBackStack() } }
        composable("settings") { SettingsScreen(vm) { nav.popBackStack() } }
    }
}

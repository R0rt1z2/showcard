package com.showcard.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Palette
import androidx.compose.material.icons.filled.Style
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.launch

import com.showcard.app.ui.theme.KanitFont

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsScreen(vm: MainViewModel, contentPadding: PaddingValues = PaddingValues(0.dp)) {
    val isMaterialYou by vm.isMaterialYouEnabled.collectAsState()
    val changelog by vm.changelog.collectAsState()
    val lastFmUser by vm.lastFmUsername.collectAsState()
    val lbUser by vm.listenBrainzUsername.collectAsState()

    var showLastFmDialog by remember { mutableStateOf(false) }
    var showLbDialog by remember { mutableStateOf(false) }
    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()

    if (showLastFmDialog) {
        UsernameDialog(
            title = "Connect Last.fm",
            initialValue = lastFmUser ?: "",
            onDismiss = { showLastFmDialog = false },
            onConfirm = { 
                vm.setLastFmUsername(it)
                showLastFmDialog = false
                scope.launch { snackbarHostState.showSnackbar("Username set successfully") }
            }
        )
    }

    if (showLbDialog) {
        UsernameDialog(
            title = "Connect ListenBrainz",
            initialValue = lbUser ?: "",
            onDismiss = { showLbDialog = false },
            onConfirm = { 
                vm.setListenBrainzUsername(it)
                showLbDialog = false
                scope.launch { snackbarHostState.showSnackbar("Username set successfully") }
            }
        )
    }

    Box(modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .statusBarsPadding()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 24.dp)
                .padding(bottom = contentPadding.calculateBottomPadding() + 24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Top
        ) {
            Spacer(modifier = Modifier.height(80.dp))
            
            Text(
                text = "SHOWCARD",
                style = MaterialTheme.typography.displayMedium.copy(
                    fontFamily = KanitFont,
                    fontWeight = FontWeight.ExtraBold,
                    fontStyle = FontStyle.Italic
                )
            )
            Text(
                text = "version 0.1",
                style = MaterialTheme.typography.titleMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f)
            )
            
            Spacer(modifier = Modifier.height(64.dp))
            
            Text(
                text = "Material You Theme",
                style = MaterialTheme.typography.titleMedium,
                modifier = Modifier.fillMaxWidth(),
                textAlign = TextAlign.Center
            )
            
            Spacer(modifier = Modifier.height(16.dp))
            
            SingleChoiceSegmentedButtonRow(
                modifier = Modifier.fillMaxWidth()
            ) {
                SegmentedButton(
                    selected = isMaterialYou,
                    onClick = { vm.setMaterialYouEnabled(true) },
                    shape = SegmentedButtonDefaults.itemShape(index = 0, count = 2)
                ) {
                    Text("On")
                }
                SegmentedButton(
                    selected = !isMaterialYou,
                    onClick = { vm.setMaterialYouEnabled(false) },
                    shape = SegmentedButtonDefaults.itemShape(index = 1, count = 2)
                ) {
                    Text("Off")
                }
            }
            
            Spacer(modifier = Modifier.height(32.dp))

            Text(
                text = "Theme",
                style = MaterialTheme.typography.titleMedium,
                modifier = Modifier.fillMaxWidth(),
                textAlign = TextAlign.Center
            )

            Spacer(modifier = Modifier.height(16.dp))

            val themeMode by vm.themeMode.collectAsState()
            SingleChoiceSegmentedButtonRow(
                modifier = Modifier.fillMaxWidth()
            ) {
                SegmentedButton(
                    selected = themeMode == "light",
                    onClick = { vm.setThemeMode("light") },
                    shape = SegmentedButtonDefaults.itemShape(index = 0, count = 3)
                ) {
                    Text("Light")
                }
                SegmentedButton(
                    selected = themeMode == "dark",
                    onClick = { vm.setThemeMode("dark") },
                    shape = SegmentedButtonDefaults.itemShape(index = 1, count = 3)
                ) {
                    Text("Dark")
                }
                SegmentedButton(
                    selected = themeMode == "system",
                    onClick = { vm.setThemeMode("system") },
                    shape = SegmentedButtonDefaults.itemShape(index = 2, count = 3)
                ) {
                    Text("System")
                }
            }

            Spacer(modifier = Modifier.height(32.dp))

            val homeGlowEnabled by vm.isHomeGlowEnabled.collectAsState()
            Surface(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(16.dp),
                color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f),
                onClick = { vm.setHomeGlowEnabled(!homeGlowEnabled) }
            ) {
                Row(
                    modifier = Modifier.padding(16.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text("Home Screen Glow", style = MaterialTheme.typography.labelLarge)
                        Text(
                            "Animated background glow blobs",
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.7f)
                        )
                    }
                    Switch(
                        checked = homeGlowEnabled,
                        onCheckedChange = { vm.setHomeGlowEnabled(it) }
                    )
                }
            }

            Spacer(modifier = Modifier.height(48.dp))

            Text(
                text = "Music Services",
                style = MaterialTheme.typography.titleMedium,
                modifier = Modifier.fillMaxWidth(),
                textAlign = TextAlign.Center
            )

            Spacer(modifier = Modifier.height(16.dp))

            SettingsButton(
                label = "Last.fm",
                subtitle = if (lastFmUser.isNullOrBlank()) "Not connected" else lastFmUser!!,
                onClick = { showLastFmDialog = true }
            )

            Spacer(modifier = Modifier.height(12.dp))

            SettingsButton(
                label = "ListenBrainz",
                subtitle = if (lbUser.isNullOrBlank()) "Not connected" else lbUser!!,
                onClick = { showLbDialog = true }
            )
            
            Spacer(modifier = Modifier.height(48.dp))
            
            changelog?.let { entry ->
                Surface(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(28.dp),
                    color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f)
                ) {
                    Column(modifier = Modifier.padding(24.dp)) {
                        entry.title?.let { title ->
                            Text(
                                title,
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold
                            )
                        }
                        entry.items?.filterNotNull()?.takeIf { it.isNotEmpty() }?.let { items ->
                            if (entry.title != null) {
                                Spacer(modifier = Modifier.height(12.dp))
                            }
                            items.forEach { item ->
                                BulletPoint(item)
                            }
                        }
                    }
                }
            }
            
            Spacer(modifier = Modifier.height(100.dp))
        }

        SnackbarHost(
            hostState = snackbarHostState,
            modifier = Modifier.align(Alignment.BottomCenter).padding(bottom = contentPadding.calculateBottomPadding() + 16.dp)
        )
    }
}

@Composable
fun SettingsButton(label: String, subtitle: String, onClick: () -> Unit) {
    Surface(
        onClick = onClick,
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f)
    ) {
        Column(modifier = Modifier.padding(16.dp)) {
            Text(label, style = MaterialTheme.typography.labelLarge)
            Text(
                subtitle, 
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.7f)
            )
        }
    }
}

@Composable
fun UsernameDialog(title: String, initialValue: String, onDismiss: () -> Unit, onConfirm: (String) -> Unit) {
    var text by remember { mutableStateOf(initialValue) }
    
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(title) },
        text = {
            OutlinedTextField(
                value = text,
                onValueChange = { text = it },
                label = { Text("Username") },
                modifier = Modifier.fillMaxWidth(),
                singleLine = true,
                shape = RoundedCornerShape(12.dp)
            )
        },
        confirmButton = {
            TextButton(onClick = { onConfirm(text) }) {
                Text("Confirm")
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("Cancel")
            }
        }
    )
}

@Composable
fun BulletPoint(text: String) {
    Row(modifier = Modifier.padding(vertical = 4.dp)) {
        Text("• ", style = MaterialTheme.typography.bodyMedium)
        Text(text, style = MaterialTheme.typography.bodyMedium)
    }
}

package com.showcard.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.material3.ExperimentalMaterial3ExpressiveApi
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.BiasAlignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.animation.*
import androidx.compose.animation.core.*
import coil.compose.AsyncImage
import com.showcard.app.model.ResultItem

import com.showcard.app.ui.theme.KanitFont

import androidx.activity.compose.BackHandler
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.KeyboardActions


@OptIn(ExperimentalMaterial3Api::class, ExperimentalMaterial3ExpressiveApi::class)
@Composable
fun HomeScreen(
    vm: MainViewModel,
    mode: String,
    contentPadding: PaddingValues = PaddingValues(0.dp),
    onItemSelected: (ResultItem) -> Unit
) {
    val query by vm.query.collectAsState()
    val results by vm.results.collectAsState()
    val isLoading by vm.isLoading.collectAsState()
    val lastFmUser by vm.lastFmUsername.collectAsState()
    val lbUser by vm.listenBrainzUsername.collectAsState()
    val importedResult by vm.importedResult.collectAsState()
    val importSource by vm.importSource.collectAsState()
    val importError by vm.importError.collectAsState()
    val searchError by vm.searchError.collectAsState()
    val homeGlowEnabled by vm.isHomeGlowEnabled.collectAsState()
    val themeMode by vm.themeMode.collectAsState()

    var showServicePicker by remember { mutableStateOf(false) }

    val showResults = results.isNotEmpty() || isLoading
    val listState = rememberLazyListState()
    val focusManager = LocalFocusManager.current
    val isKeyboardVisible = WindowInsets.ime.getBottom(LocalDensity.current) > 0

    BackHandler(enabled = showResults) {
        if (isKeyboardVisible) {
            focusManager.clearFocus()
        } else {
            vm.setQuery("")
        }
    }

    val searchHints = remember(mode) {
        when (mode) {
            "movie" -> listOf(
                "Search movies...",
                "Find something to share...",
            )
            "music" -> listOf(
                "Search music...",
                "Find something to share...",
                "Search for a title or artist...",
            )
            "game" -> listOf(
                "Search games...",
                "Find something to share...",
                "Search..",
            )
            else -> listOf("Search your thing...")
        }
    }
    val placeholderText = remember(mode) { searchHints.random() }

    if (importedResult != null) {
        val title = when (importSource) {
            "link" -> "Found from provided link"
            "lastfm" -> "Import from Last.fm"
            "listenbrainz" -> "Import from ListenBrainz"
            else -> "Found result"
        }
        AlertDialog(
            onDismissRequest = { vm.clearImportedResult() },
            title = { Text(title) },
            text = {
                Column {
                    Surface(
                        color = MaterialTheme.colorScheme.surfaceVariant,
                        shape = RoundedCornerShape(12.dp),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        ListItem(
                            headlineContent = { Text(importedResult!!.title, fontWeight = FontWeight.Bold) },
                            supportingContent = { 
                                Column {
                                    Text(importedResult!!.subtitle)
                                    if (importedResult!!.genres.isNotEmpty()) {
                                        Spacer(modifier = Modifier.height(4.dp))
                                        SuggestionChip(
                                            onClick = { },
                                            label = { Text(importedResult!!.genres, fontSize = 10.sp) },
                                            enabled = false
                                        )
                                    }
                                }
                            },
                            leadingContent = {
                                Box(
                                    modifier = Modifier
                                        .size(48.dp)
                                        .clip(CircleShape)
                                        .background(MaterialTheme.colorScheme.surfaceVariant),
                                    contentAlignment = Alignment.Center
                                ) {
                                    if (!importedResult!!.image.isNullOrBlank()) {
                                        AsyncImage(
                                            model = importedResult!!.image,
                                            contentDescription = null,
                                            modifier = Modifier.fillMaxSize(),
                                            contentScale = ContentScale.Crop
                                        )
                                    } else {
                                        val icon = when (importedResult!!.typeLabel) {
                                            "Movie" -> Icons.Default.Movie
                                            "Game" -> Icons.Default.SportsEsports
                                            else -> Icons.Default.MusicNote
                                        }
                                        Icon(
                                            imageVector = icon,
                                            contentDescription = null,
                                            tint = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.5f)
                                        )
                                    }
                                }
                            },
                            colors = ListItemDefaults.colors(containerColor = Color.Transparent)
                        )
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = {
                    val item = importedResult!!
                    vm.selected = item
                    vm.clearImportedResult()
                    onItemSelected(item)
                }) {
                    Text("Import")
                }
            },
            dismissButton = {
                TextButton(onClick = { vm.clearImportedResult() }) {
                    Text("Cancel")
                }
            }
        )
    }

    if (importError != null || searchError != null) {
        AlertDialog(
            onDismissRequest = { vm.clearImportedResult() },
            title = { Text(if (searchError != null) "Search Error" else "Import Error") },
            text = { Text(searchError ?: importError!!) },
            confirmButton = {
                TextButton(onClick = { vm.clearImportedResult() }) {
                    Text("OK")
                }
            }
        )
    }

    if (showServicePicker) {
        ModalBottomSheet(onDismissRequest = { showServicePicker = false }) {
            Column(modifier = Modifier.padding(16.dp).padding(bottom = 32.dp)) {
                Text("Select Service", style = MaterialTheme.typography.titleLarge)
                Spacer(modifier = Modifier.height(16.dp))
                if (!lastFmUser.isNullOrBlank()) {
                    ListItem(
                        headlineContent = { Text("Last.fm") },
                        modifier = Modifier.clickable {
                            showServicePicker = false
                            vm.fetchRecentTrack("lastfm")
                        }
                    )
                }
                if (!lbUser.isNullOrBlank()) {
                    ListItem(
                        headlineContent = { Text("ListenBrainz") },
                        modifier = Modifier.clickable {
                            showServicePicker = false
                            vm.fetchRecentTrack("listenbrainz")
                        }
                    )
                }
            }
        }
    }

    // Reset scroll to top whenever a fresh result set comes in, so we never
    // inherit a stale/mid-list scroll offset from a previous search.
    LaunchedEffect(results) {
        if (results.isNotEmpty()) {
            listState.scrollToItem(0)
        }
    }

    val bias by animateFloatAsState(
        targetValue = if (showResults) -1f else 0f,
        animationSpec = spring(stiffness = Spring.StiffnessHigh),
        label = "homeAlignmentBias"
    )

    Box(
        modifier = Modifier
            .fillMaxSize()
            .statusBarsPadding()
            .imePadding()
    ) {
        if (homeGlowEnabled) {
            HomeGlowBackdrop(
                modifier = Modifier.matchParentSize(),
                themeMode = themeMode
            )
        }

        Column(
            modifier = Modifier
                .fillMaxWidth()
                .wrapContentHeight()
                .align(BiasAlignment(0f, bias))
                .animateContentSize(spring(stiffness = Spring.StiffnessHigh))
                .padding(horizontal = 24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Top
        ) {
            if (showResults) {
                Spacer(modifier = Modifier.height(48.dp))
            }
            // Brand Title
            Text(
                text = "SHOWCARD",
                style = MaterialTheme.typography.headlineLarge.copy(
                    fontFamily = KanitFont,
                    fontWeight = FontWeight.ExtraBold,
                    fontStyle = FontStyle.Italic,
                    letterSpacing = 2.sp
                )
            )

            Text(
                text = when (mode) {
                    "movie" -> "Movies"
                    "music" -> "Music"
                    "game" -> "Games"
                    else -> ""
                },
                style = MaterialTheme.typography.titleMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f)
            )

            Spacer(modifier = Modifier.height(if (showResults) 24.dp else 48.dp))

            // Custom Expressive Search Bar (Non-expanding)
            OutlinedTextField(
                value = query,
                onValueChange = { vm.setQuery(it) },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(56.dp),
                placeholder = {
                    Text(
                        placeholderText,
                        color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f)
                    )
                },
                leadingIcon = {
                    Icon(
                        Icons.Default.Search,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f)
                    )
                },
                trailingIcon = {
                    if (query.isNotEmpty()) {
                        IconButton(onClick = { vm.setQuery("") }) {
                            Icon(Icons.Default.Close, contentDescription = null)
                        }
                    }
                },
                colors = OutlinedTextFieldDefaults.colors(
                    focusedTextColor = MaterialTheme.colorScheme.onSurface,
                    unfocusedTextColor = MaterialTheme.colorScheme.onSurface,
                    focusedContainerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f),
                    unfocusedContainerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f),
                    focusedBorderColor = Color.Transparent,
                    unfocusedBorderColor = Color.Transparent,
                    cursorColor = MaterialTheme.colorScheme.primary
                ),
                singleLine = true,
                shape = CircleShape,
                keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                keyboardActions = KeyboardActions(onSearch = { vm.search(query) })
            )

            if (mode == "music" && (!lastFmUser.isNullOrBlank() || !lbUser.isNullOrBlank())) {
                Spacer(modifier = Modifier.height(16.dp))
                Button(
                    onClick = {
                        if (!lastFmUser.isNullOrBlank() && !lbUser.isNullOrBlank()) {
                            showServicePicker = true
                        } else if (!lastFmUser.isNullOrBlank()) {
                            vm.fetchRecentTrack("lastfm")
                        } else {
                            vm.fetchRecentTrack("listenbrainz")
                        }
                    },
                    colors = ButtonDefaults.buttonColors(
                        containerColor = MaterialTheme.colorScheme.surfaceVariant,
                        contentColor = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                ) {
                    Icon(Icons.Default.MusicNote, contentDescription = null, modifier = Modifier.size(18.dp))
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Fetch from Music Services")
                }
            }

            Spacer(modifier = Modifier.height(24.dp))

            if (showResults) {
                Box(modifier = Modifier.weight(1f)) {
                    if (isLoading) {
                        LoadingIndicator(
                            modifier = Modifier.align(Alignment.Center)
                        )
                    } else {
                        LazyColumn(
                            state = listState,
                            modifier = Modifier.fillMaxWidth(),
                            verticalArrangement = Arrangement.spacedBy(8.dp),
                            contentPadding = PaddingValues(bottom = 100.dp)
                        ) {
                            items(results) { item ->
                                ListItem(
                                    headlineContent = { Text(item.title, fontWeight = FontWeight.Bold) },
                                    supportingContent = { Text("${item.typeLabel} • ${item.releaseYear}") },
                                    leadingContent = {
                                        Box(
                                            modifier = Modifier
                                                .size(48.dp)
                                                .clip(CircleShape)
                                                .background(MaterialTheme.colorScheme.surfaceVariant),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            if (!item.image.isNullOrBlank()) {
                                                AsyncImage(
                                                    model = item.image,
                                                    contentDescription = null,
                                                    modifier = Modifier.fillMaxSize(),
                                                    contentScale = ContentScale.Crop
                                                )
                                            } else {
                                                val icon = when (item.typeLabel) {
                                                    "Movie" -> Icons.Default.Movie
                                                    "Game" -> Icons.Default.SportsEsports
                                                    else -> Icons.Default.MusicNote
                                                }
                                                Icon(
                                                    imageVector = icon,
                                                    contentDescription = null,
                                                    tint = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.5f)
                                                )
                                            }
                                        }
                                    },
                                    modifier = Modifier
                                        .clip(MaterialTheme.shapes.medium)
                                        .clickable {
                                            vm.selected = item
                                            onItemSelected(item)
                                        },
                                    colors = ListItemDefaults.colors(containerColor = Color.Transparent)
                                )
                            }

                            item {
                                // Manual Entry at the end of list
                                ListItem(
                                    headlineContent = {
                                        Text("Manual Entry", color = MaterialTheme.colorScheme.onSurfaceVariant)
                                    },
                                    leadingContent = {
                                        Icon(
                                            Icons.Default.Add,
                                            contentDescription = null,
                                            modifier = Modifier
                                                .size(48.dp)
                                                .clip(CircleShape)
                                                .background(MaterialTheme.colorScheme.surfaceVariant),
                                            tint = MaterialTheme.colorScheme.onSurfaceVariant
                                        )
                                    },
                                    modifier = Modifier
                                        .clip(MaterialTheme.shapes.medium)
                                        .clickable {
                                            vm.selected = null
                                            onItemSelected(ResultItem(id = "manual", title = "New Card"))
                                        },
                                    colors = ListItemDefaults.colors(containerColor = Color.Transparent)
                                )
                            }
                        }
                    }
                }
            } else {
                Spacer(modifier = Modifier.height(24.dp))
                // Show Manual Entry in center when no results
                ListItem(
                    headlineContent = {
                        Text("Manual Entry", color = MaterialTheme.colorScheme.onSurfaceVariant)
                    },
                    leadingContent = {
                        Icon(
                            Icons.Default.Add,
                            contentDescription = null,
                            modifier = Modifier
                                            .size(48.dp)
                                            .clip(CircleShape)
                                            .background(MaterialTheme.colorScheme.surfaceVariant),
                            tint = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    },
                    modifier = Modifier
                        .clip(MaterialTheme.shapes.medium)
                        .clickable {
                            vm.selected = null
                            onItemSelected(ResultItem(id = "manual", title = "New Card"))
                        },
                    colors = ListItemDefaults.colors(containerColor = Color.Transparent)
                )
            }
        }
    }
}

@Composable
fun HomeGlowBackdrop(
    modifier: Modifier = Modifier,
    themeMode: String = "system"
) {
    val infiniteTransition = rememberInfiniteTransition(label = "glow")
    val alpha by infiniteTransition.animateFloat(
        initialValue = 0.3f,
        targetValue = 0.6f,
        animationSpec = infiniteRepeatable(
            animation = tween(3500, easing = LinearEasing),
            repeatMode = RepeatMode.Reverse
        ),
        label = "glowAlpha"
    )
    val angleA by infiniteTransition.animateFloat(
        initialValue = 0f,
        targetValue = (2 * PI).toFloat(),
        animationSpec = infiniteRepeatable(
            animation = tween(9000, easing = LinearEasing),
            repeatMode = RepeatMode.Restart
        ),
        label = "angleA"
    )
    val angleB by infiniteTransition.animateFloat(
        initialValue = 0f,
        targetValue = (2 * PI).toFloat(),
        animationSpec = infiniteRepeatable(
            animation = tween(12000, easing = LinearEasing),
            repeatMode = RepeatMode.Restart
        ),
        label = "angleB"
    )

    val isDark = when (themeMode) {
        "dark" -> true
        "light" -> false
        else -> isSystemInDarkTheme()
    }
    
    val color = if (isDark) {
        MaterialTheme.colorScheme.primary
    } else {
        MaterialTheme.colorScheme.primaryContainer
    }

    Box(modifier = modifier.fillMaxSize()) {
        // Top Center Glow - Elliptical Orbit
        Box(
            modifier = Modifier
                .size(300.dp)
                .align(Alignment.TopCenter)
                .offset {
                    IntOffset(
                        x = (60 * cos(angleA)).dp.roundToPx(),
                        y = (-80 + 40 * sin(angleA)).dp.roundToPx()
                    )
                }
                .background(
                    Brush.radialGradient(
                        colors = listOf(color.copy(alpha = alpha), Color.Transparent)
                    )
                )
        )

        // Bottom Center Glow - Elliptical Orbit
        Box(
            modifier = Modifier
                .size(400.dp)
                .align(Alignment.BottomCenter)
                .offset {
                    IntOffset(
                        x = (80 * cos(angleB + 1f)).dp.roundToPx(),
                        y = (100 + 50 * sin(angleB + 1f)).dp.roundToPx()
                    )
                }
                .background(
                    Brush.radialGradient(
                        colors = listOf(color.copy(alpha = alpha * 0.6f), Color.Transparent)
                    )
                )
        )
    }
}

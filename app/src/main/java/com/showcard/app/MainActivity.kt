package com.showcard.app

import android.content.Intent
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import com.showcard.app.utils.CreateDocContract
import com.showcard.app.utils.GetContentContract
import androidx.activity.viewModels
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.ComposeView
import android.view.View.MeasureSpec
import android.view.ViewGroup
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.view.drawToBitmap
import android.Manifest
import androidx.core.content.ContextCompat
import androidx.core.app.ActivityCompat
import android.content.pm.PackageManager
import com.showcard.app.ui.MainViewModel
import com.showcard.app.ui.CardPreview
import com.showcard.app.ui.HomeScreen
import com.showcard.app.ui.EditorScreen
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.font.FontFamily
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import androidx.navigation.compose.currentBackStackEntryAsState
import com.showcard.app.utils.FontUtils
import androidx.lifecycle.setViewTreeLifecycleOwner
import androidx.lifecycle.setViewTreeViewModelStoreOwner
import androidx.savedstate.setViewTreeSavedStateRegistryOwner
import androidx.lifecycle.lifecycleScope
import kotlinx.coroutines.launch
import coil.imageLoader
import coil.request.ImageRequest
import coil.request.SuccessResult
import androidx.compose.ui.unit.Density
import androidx.compose.ui.platform.LocalDensity
import androidx.core.graphics.drawable.toBitmap
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.animation.*
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import com.showcard.app.ui.theme.ShowCardTheme
import com.showcard.app.ui.SettingsScreen

import com.showcard.app.data.Constants
import com.showcard.app.data.model.ChangelogEntry
import androidx.compose.ui.graphics.graphicsLayer
import dev.chrisbanes.haze.HazeState
import dev.chrisbanes.haze.HazeStyle
import dev.chrisbanes.haze.HazeTint
import dev.chrisbanes.haze.hazeEffect
import dev.chrisbanes.haze.hazeSource
import dev.chrisbanes.haze.materials.HazeMaterials
import dev.chrisbanes.haze.materials.ExperimentalHazeMaterialsApi

class MainActivity : ComponentActivity() {
    private val viewModel: MainViewModel by viewModels()
    private val REQUEST_WRITE = 1001
    private var pendingBitmap: Bitmap? = null
    private val snackbarHostState = SnackbarHostState()

    private var onImagePicked: ((String) -> Unit)? = null

    private val pickFontLauncher = registerForActivityResult(GetContentContract()) { uri ->
        uri?.let { viewModel.setCustomFont(FontUtils.loadFontFromUri(this, it)) }
    }

    private val pickImageLauncher = registerForActivityResult(GetContentContract()) { uri ->
        uri?.let { onImagePicked?.invoke(it.toString()) }
    }

    private val createDocumentLauncher = registerForActivityResult(CreateDocContract("image/png")) { uri ->
        uri?.let { saveBitmapToUri(it) }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), REQUEST_WRITE)
            }
        }

        setContent {
            val isMaterialYou by viewModel.isMaterialYouEnabled.collectAsState()
            val themeMode by viewModel.themeMode.collectAsState()
            val hazeState = remember { HazeState() }
            var updateEntry by remember { mutableStateOf<ChangelogEntry?>(null) }

            LaunchedEffect(Unit) {
                viewModel.checkForUpdates { entry -> updateEntry = entry }
            }
            
            ShowCardTheme(
                isMaterialYou = isMaterialYou,
                themeMode = themeMode
            ) {
                val navController = rememberNavController()
                val navBackStackEntry by navController.currentBackStackEntryAsState()
                val currentRoute = navBackStackEntry?.destination?.route
                
                Scaffold(
                    modifier = Modifier.fillMaxSize(),
                    bottomBar = {
                        if (currentRoute != "editor") {
                            AppBottomNavigation(navController, viewModel, hazeState)
                        }
                    },
                    snackbarHost = { SnackbarHost(snackbarHostState) },
                    contentWindowInsets = WindowInsets(0, 0, 0, 0)
                ) { innerPadding ->
                    NavHost(
                        navController = navController,
                        startDestination = "movies",
                        modifier = Modifier.fillMaxSize().hazeSource(state = hazeState),
                        enterTransition = { fadeIn(spring(stiffness = Spring.StiffnessHigh)) },
                        exitTransition = { fadeOut(spring(stiffness = Spring.StiffnessHigh)) },
                        popEnterTransition = { fadeIn(spring(stiffness = Spring.StiffnessHigh)) },
                        popExitTransition = { fadeOut(spring(stiffness = Spring.StiffnessHigh)) }
                    ) {
                        composable("movies") {
                            HomeScreen(viewModel, "movie", innerPadding) {
                                navController.navigate("editor")
                            }
                        }
                        composable("music") {
                            HomeScreen(viewModel, "music", innerPadding) {
                                navController.navigate("editor")
                            }
                        }
                        composable("games") {
                            HomeScreen(viewModel, "game", innerPadding) {
                                navController.navigate("editor")
                            }
                        }
                        composable("settings") {
                            SettingsScreen(viewModel, innerPadding)
                        }
                        composable("editor") {
                            EditorScreen(viewModel, onBack = {
                                navController.popBackStack()
                            }, onPickFont = {
                                pickFontLauncher.launch("*/*")
                            }, onPickImage = { callback ->
                                onImagePicked = callback
                                pickImageLauncher.launch("image/*")
                            })
                        }
                    }
                }

                updateEntry?.let { entry ->
                    AlertDialog(
                        onDismissRequest = { updateEntry = null },
                        title = { Text("Update available") },
                        text = { Text(entry.versionName ?: "") },
                        confirmButton = {
                            TextButton(onClick = {
                                val intent = Intent(Intent.ACTION_VIEW, Uri.parse(Constants.TELEGRAM_CHANNEL_URL))
                                startActivity(intent)
                                updateEntry = null
                            }) {
                                Text("Update")
                            }
                        },
                        dismissButton = {
                            TextButton(onClick = { updateEntry = null }) {
                                Text("Later")
                            }
                        }
                    )
                }
            }
        }
    }

    private fun saveBitmapToUri(uri: Uri) {
        val bitmap = pendingBitmap ?: return
        try {
            contentResolver.openOutputStream(uri)?.use { out ->
                bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
            }
            pendingBitmap = null
            lifecycleScope.launch { snackbarHostState.showSnackbar("Card saved") }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    @Composable
    private fun AppBottomNavigation(
        navController: androidx.navigation.NavHostController, 
        vm: MainViewModel,
        hazeState: HazeState
    ) {
        val activeMode by vm.activeMode.collectAsState()
        
        // Navigation items matching the reference
        val items = listOf(
            Triple("movies", Icons.Default.Movie, "movie"),
            Triple("music", Icons.Default.MusicNote, "music"),
            Triple("games", Icons.Default.SportsEsports, "game"),
            Triple("settings", Icons.Default.Settings, "settings")
        )

        Box(
            modifier = Modifier
                .fillMaxWidth()
                .hazeEffect(
                    state = hazeState,
                    style = HazeStyle(
                        backgroundColor = MaterialTheme.colorScheme.surface,
                        blurRadius = 30.dp,
                        tint = HazeTint(MaterialTheme.colorScheme.surface.copy(alpha = 0.6f))
                    )
                )
        ) {
            // The Navigation Bar (sharp icons)
            NavigationBar(
                containerColor = Color.Transparent,
                tonalElevation = 0.dp,
                modifier = Modifier.windowInsetsPadding(WindowInsets.navigationBars)
            ) {
                items.forEach { (route, icon, mode) ->
                    val isSelected = activeMode == mode || (route == "settings" && activeMode == "settings")
                    NavigationBarItem(
                        selected = isSelected,
                        onClick = {
                            if (route == "settings") {
                                vm.setActiveMode("settings")
                            } else {
                                vm.setActiveMode(mode)
                            }
                            navController.navigate(route) {
                                popUpTo(navController.graph.startDestinationId) { saveState = true }
                                launchSingleTop = true
                                restoreState = true
                            }
                        },
                        icon = { Icon(icon, contentDescription = null) },
                        colors = NavigationBarItemDefaults.colors(
                            indicatorColor = MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.20f)
                        )
                    )
                }
            }
        }
    }

    internal fun renderOffscreenCardAndSave(
        title: String, category: String, genres: String, subtitle: String, imageUrl: String?,
        aspectRatio: Float, widthPx: Int, heightPx: Int, referenceWidthDp: Float,
        cardCorner: Float, posterCorner: Float, windowCorner: Float, posterScale: Float,
        posterX: Float, posterY: Float, frameHeight: Float,
        bgType: String, bgBlur: Float, bgZoom: Float, bgOpacity: Float,
        titleSize: Float, subtitleSize: Float, categorySize: Float, genresSize: Float,
        titleColor: Color, fontFamily: FontFamily, textAlign: TextAlign,
        categoryAlign: TextAlign, genresAlign: TextAlign,
        titleLetterSpacing: Float, subtitleLetterSpacing: Float,
        categoryLetterSpacing: Float, genresLetterSpacing: Float,
        textPos: String, useGradientText: Boolean,
        solidBgColor: Color, showText: Boolean, showDesc: Boolean,
        overview: String, descSize: Float,
        bgGradientStart: Color, bgGradientEnd: Color,
        textGradientStart: Color, textGradientEnd: Color,
        showCategoryLine: Boolean, applyFontToAll: Boolean,
        blurredBitmap: Bitmap?
    ) {
        lifecycleScope.launch {
            val root = findViewById<ViewGroup>(android.R.id.content)
            val composeView = ComposeView(this@MainActivity)
            
            // Pre-load poster image if exists
            var loadedImage: Any? = imageUrl
            if (imageUrl != null) {
                val request = ImageRequest.Builder(this@MainActivity)
                    .data(imageUrl)
                    .allowHardware(false)
                    .build()
                val requestResult = imageLoader.execute(request)
                if (requestResult is SuccessResult) {
                    loadedImage = requestResult.drawable.toBitmap()
                }
            }

            // Set necessary owners for Compose to work off-screen
            composeView.setViewTreeLifecycleOwner(this@MainActivity)
            composeView.setViewTreeViewModelStoreOwner(this@MainActivity)
            composeView.setViewTreeSavedStateRegistryOwner(this@MainActivity)

            composeView.setContent {
                val targetDensity = widthPx / referenceWidthDp
                CompositionLocalProvider(
                    LocalDensity provides Density(density = targetDensity, fontScale = resources.configuration.fontScale)
                ) {
                    CardPreview(
                        title = title,
                        category = category,
                        genres = genres,
                        subtitle = subtitle,
                        imageModel = loadedImage,
                        blurredBitmap = blurredBitmap,
                        modifier = Modifier.size(referenceWidthDp.dp, (referenceWidthDp / aspectRatio).dp),
                        aspectRatio = aspectRatio,
                        cardCorner = cardCorner,
                        posterCorner = posterCorner,
                        windowCorner = windowCorner,
                        posterScale = posterScale,
                        posterX = posterX,
                        posterY = posterY,
                        frameHeight = frameHeight,
                        bgType = bgType,
                        bgBlur = bgBlur,
                        bgZoom = bgZoom,
                        bgOpacity = bgOpacity,
                        titleSize = titleSize,
                        subtitleSize = subtitleSize,
                        categorySize = categorySize,
                        genresSize = genresSize,
                        titleColor = titleColor,
                        fontFamily = fontFamily,
                        textAlign = textAlign,
                        categoryAlign = categoryAlign,
                        genresAlign = genresAlign,
                        titleLetterSpacing = titleLetterSpacing,
                        subtitleLetterSpacing = subtitleLetterSpacing,
                        categoryLetterSpacing = categoryLetterSpacing,
                        genresLetterSpacing = genresLetterSpacing,
                        textPos = textPos,
                        useGradientText = useGradientText,
                        solidBgColor = solidBgColor,
                        showText = showText,
                        showDesc = showDesc,
                        overview = overview,
                        descSize = descSize,
                        bgGradientStart = bgGradientStart,
                        bgGradientEnd = bgGradientEnd,
                        gradientStart = textGradientStart,
                        gradientEnd = textGradientEnd,
                        showCategoryLine = showCategoryLine,
                        applyFontToAll = applyFontToAll,
                        allowHardware = false
                    )
                }
            }

            // Temporarily attach to the window to ensure a Recomposer is available
            root.addView(composeView)

            try {
                val widthSpec = MeasureSpec.makeMeasureSpec(widthPx, MeasureSpec.EXACTLY)
                val heightSpec = MeasureSpec.makeMeasureSpec(heightPx, MeasureSpec.EXACTLY)
                composeView.measure(widthSpec, heightSpec)
                composeView.layout(0, 0, widthPx, heightPx)

                pendingBitmap = composeView.drawToBitmap()
                createDocumentLauncher.launch("ShowCard_${System.currentTimeMillis()}.png")
            } catch (e: Exception) {
                e.printStackTrace()
            } finally {
                root.removeView(composeView)
            }
        }
    }
}

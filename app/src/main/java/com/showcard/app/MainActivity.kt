package com.showcard.app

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
import com.showcard.app.ui.LibraryScreen
import com.showcard.app.ui.liquidglass.LiquidBottomTabs
import com.showcard.app.ui.liquidglass.LocalLiquidBottomTabScale
import com.showcard.app.ui.liquidglass.LocalLiquidGlassEnabled
import com.showcard.app.ui.liquidglass.appBackdropHost
import com.showcard.app.ui.liquidglass.rememberAppBackdrop
import com.kyant.backdrop.backdrops.LayerBackdrop

import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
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
            val isLiquidGlassSettingEnabled by viewModel.isLiquidGlassEnabled.collectAsState()
            val isLiquidGlassEnabled = isLiquidGlassSettingEnabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU
            
            val hazeState = remember { HazeState() }
            val backdrop = rememberAppBackdrop()

            ShowCardTheme(
                isMaterialYou = isMaterialYou,
                themeMode = themeMode
            ) {
                CompositionLocalProvider(
                    LocalLiquidGlassEnabled provides isLiquidGlassEnabled
                ) {
                    val navController = rememberNavController()
                    val navBackStackEntry by navController.currentBackStackEntryAsState()
                    val currentRoute = navBackStackEntry?.destination?.route

                    Scaffold(
                        modifier = Modifier.fillMaxSize(),
                        bottomBar = {
                            if (currentRoute != "editor" && currentRoute != "library") {
                                AppBottomNavigation(navController, viewModel, hazeState, backdrop)
                            }
                        },
                        snackbarHost = { SnackbarHost(snackbarHostState) },
                        contentWindowInsets = WindowInsets(0, 0, 0, 0)
                    ) { innerPadding ->
                        NavHost(
                            navController = navController,
                            startDestination = "movies",
                            modifier = Modifier
                                .fillMaxSize()
                                .then(
                                    if (isLiquidGlassEnabled) {
                                        Modifier.appBackdropHost(backdrop)
                                    } else {
                                        Modifier
                                    }
                                )
                                .hazeSource(state = hazeState),
                            enterTransition = { fadeIn(spring(stiffness = Spring.StiffnessHigh)) },
                            exitTransition = { fadeOut(spring(stiffness = Spring.StiffnessHigh)) },
                            popEnterTransition = { fadeIn(spring(stiffness = Spring.StiffnessHigh)) },
                            popExitTransition = { fadeOut(spring(stiffness = Spring.StiffnessHigh)) }
                        ) {
                            composable("movies") {
                                HomeScreen(viewModel, "movie", innerPadding, onLibraryClick = {
                                    navController.navigate("library")
                                }) {
                                    navController.navigate("editor")
                                }
                            }
                            composable("music") {
                                HomeScreen(viewModel, "music", innerPadding, onLibraryClick = {
                                    navController.navigate("library")
                                }) {
                                    navController.navigate("editor")
                                }
                            }
                            composable("games") {
                                HomeScreen(viewModel, "game", innerPadding, onLibraryClick = {
                                    navController.navigate("library")
                                }) {
                                    navController.navigate("editor")
                                }
                            }
                            composable("settings") {
                                SettingsScreen(viewModel, innerPadding)
                            }
                            composable("library") {
                                LibraryScreen(viewModel, onBack = {
                                    navController.popBackStack()
                                }, onEditCard = { _ ->
                                    navController.navigate("editor")
                                })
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
        hazeState: HazeState,
        backdrop: LayerBackdrop
    ) {
        val activeMode by vm.activeMode.collectAsState()
        val isLiquidGlassEnabled = LocalLiquidGlassEnabled.current
        
        // Navigation items matching the reference
        val items = listOf(
            Triple("movies", Icons.Default.Movie, "movie"),
            Triple("music", Icons.Default.MusicNote, "music"),
            Triple("games", Icons.Default.SportsEsports, "game"),
            Triple("settings", Icons.Default.Settings, "settings")
        )

        if (isLiquidGlassEnabled) {
            LiquidBottomTabs(
                selectedTabIndex = { 
                    items.indexOfFirst { it.third == activeMode }.coerceAtLeast(0)
                },
                onTabSelected = { index ->
                    val (route, _, mode) = items[index]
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
                backdrop = backdrop,
                tabsCount = items.size,
                modifier = Modifier
                    .fillMaxWidth()
                    .windowInsetsPadding(WindowInsets.navigationBars)
                    .padding(horizontal = 16.dp, vertical = 8.dp)
            ) {
                items.forEach { (route, icon, mode) ->
                    val isSelected = activeMode == mode || (route == "settings" && activeMode == "settings")
                    Box(
                        modifier = Modifier.weight(1f).fillMaxHeight(),
                        contentAlignment = Alignment.Center
                    ) {
                        val scale = LocalLiquidBottomTabScale.current()
                        Icon(
                            icon,
                            contentDescription = null,
                            modifier = Modifier.graphicsLayer {
                                scaleX = scale
                                scaleY = scale
                            },
                            tint = if (isSelected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }
        } else {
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

    internal fun captureThumbnail(
        card: com.showcard.app.model.CardData,
        blurredBitmap: Bitmap?,
        onCaptured: (String) -> Unit
    ) {
        lifecycleScope.launch {
            val root = findViewById<ViewGroup>(android.R.id.content)
            val composeView = ComposeView(this@MainActivity)
            
            val thumbWidth = 400
            val thumbHeight = (thumbWidth / card.aspectRatio).toInt()
            val referenceWidthDp = 380f

            var loadedImage: Any? = card.imageUrl
            if (card.imageUrl != null) {
                val request = ImageRequest.Builder(this@MainActivity)
                    .data(card.imageUrl)
                    .allowHardware(false)
                    .build()
                val requestResult = imageLoader.execute(request)
                if (requestResult is SuccessResult) {
                    loadedImage = requestResult.drawable.toBitmap()
                }
            }

            composeView.setViewTreeLifecycleOwner(this@MainActivity)
            composeView.setViewTreeViewModelStoreOwner(this@MainActivity)
            composeView.setViewTreeSavedStateRegistryOwner(this@MainActivity)

            composeView.setContent {
                val targetDensity = thumbWidth / referenceWidthDp
                CompositionLocalProvider(
                    LocalDensity provides Density(density = targetDensity, fontScale = resources.configuration.fontScale)
                ) {
                    CardPreview(
                        title = card.title,
                        category = card.category,
                        genres = card.genres,
                        subtitle = card.subtitle,
                        imageModel = loadedImage,
                        blurredBitmap = blurredBitmap,
                        modifier = Modifier.size(referenceWidthDp.dp, (referenceWidthDp / card.aspectRatio).dp),
                        aspectRatio = card.aspectRatio,
                        cardCorner = card.cardCorner,
                        posterCorner = card.posterCorner,
                        windowCorner = card.windowCorner,
                        posterScale = card.posterScale,
                        posterX = card.posterX,
                        posterY = card.posterY,
                        frameHeight = card.frameHeight,
                        bgType = card.bgType,
                        bgBlur = card.bgBlur,
                        bgZoom = card.bgZoom,
                        bgOpacity = card.bgOpacity,
                        titleSize = card.titleSize,
                        subtitleSize = card.subtitleSize,
                        categorySize = card.categorySize,
                        genresSize = card.genresSize,
                        titleColor = Color(card.titleColor.toULong()),
                        fontFamily = when(card.fontType) {
                            "Sans" -> FontFamily.SansSerif
                            "Serif" -> FontFamily.Serif
                            "Mono" -> FontFamily.Monospace
                            else -> FontFamily.Default
                        },
                        textAlign = when(card.titleAlign) {
                            "Center" -> TextAlign.Center
                            "End" -> TextAlign.End
                            else -> TextAlign.Start
                        },
                        categoryAlign = when(card.categoryAlign) {
                            "Center" -> TextAlign.Center
                            "End" -> TextAlign.End
                            else -> TextAlign.Start
                        },
                        genresAlign = when(card.genresAlign) {
                            "Center" -> TextAlign.Center
                            "End" -> TextAlign.End
                            else -> TextAlign.Start
                        },
                        titleLetterSpacing = card.titleSpacing,
                        subtitleLetterSpacing = card.subtitleSpacing,
                        categoryLetterSpacing = card.categorySpacing,
                        genresLetterSpacing = card.genresSpacing,
                        textPos = card.textPos,
                        useGradientText = card.useGradientText,
                        solidBgColor = Color(card.solidBgColor.toULong()),
                        showText = true,
                        showDesc = card.showDesc,
                        overview = card.overview,
                        descSize = card.descSize,
                        bgGradientStart = Color(card.bgGradientStart.toULong()),
                        bgGradientEnd = Color(card.bgGradientEnd.toULong()),
                        gradientStart = Color(card.textGradientStart.toULong()),
                        gradientEnd = Color(card.textGradientEnd.toULong()),
                        showCategoryLine = card.showCategoryLine,
                        applyFontToAll = card.applyFontToAll,
                        allowHardware = false
                    )
                }
            }

            root.addView(composeView)

            try {
                val widthSpec = MeasureSpec.makeMeasureSpec(thumbWidth, MeasureSpec.EXACTLY)
                val heightSpec = MeasureSpec.makeMeasureSpec(thumbHeight, MeasureSpec.EXACTLY)
                composeView.measure(widthSpec, heightSpec)
                composeView.layout(0, 0, thumbWidth, thumbHeight)

                val bitmap = composeView.drawToBitmap()
                val file = java.io.File(filesDir, "thumb_${System.currentTimeMillis()}.png")
                java.io.FileOutputStream(file).use { out ->
                    bitmap.compress(Bitmap.CompressFormat.PNG, 90, out)
                }
                onCaptured(file.absolutePath)
            } catch (e: Exception) {
                e.printStackTrace()
            } finally {
                root.removeView(composeView)
            }
        }
    }
}

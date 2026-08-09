package com.showcard.app.ui

import androidx.activity.compose.BackHandler
import android.app.Activity
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.BorderStroke
import androidx.compose.material3.*
import androidx.compose.material3.TabRowDefaults.tabIndicatorOffset
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.*
import androidx.compose.material.icons.filled.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.showcard.app.MainActivity
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.palette.graphics.Palette
import coil.imageLoader
import coil.request.ImageRequest
import coil.request.SuccessResult
import androidx.core.graphics.drawable.toBitmap
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlin.math.min

@Composable
fun EditorScreen(
    vm: MainViewModel, 
    onBack: () -> Unit, 
    onPickFont: () -> Unit, 
    onPickImage: ((String) -> Unit) -> Unit
) {
    val context = LocalContext.current as Activity
    val selectedItem = vm.selected
    val density = LocalDensity.current
    val customFont by vm.customFont.collectAsState()
    val blurredBitmap by vm.blurredBitmap.collectAsState()
    
    var title by remember { mutableStateOf(selectedItem?.title ?: "") }
    var subtitle by remember { mutableStateOf(selectedItem?.subtitle ?: "") }
    var category by remember { mutableStateOf(selectedItem?.typeLabel ?: "") }
    var genres by remember { mutableStateOf(selectedItem?.genres ?: "") }
    var imageUrl by remember { mutableStateOf(selectedItem?.image) }
    var overview by remember { mutableStateOf(selectedItem?.overview ?: "") }
    
    var aspectRatio by remember { mutableFloatStateOf(9f / 16f) }
    var canvasW by remember { mutableFloatStateOf(380f) }
    var canvasH by remember { mutableFloatStateOf(675f) }
    var frameHeight by remember { mutableFloatStateOf(350f) }
    var posterScale by remember { mutableFloatStateOf(1.3f) }
    var posterX by remember { mutableFloatStateOf(0f) }
    var posterY by remember { mutableFloatStateOf(0f) }
    var textPos by remember { mutableStateOf("bottom") }
    var cardCorner by remember { mutableFloatStateOf(40f) }
    var posterCorner by remember { mutableFloatStateOf(24f) }
    var windowCorner by remember { mutableFloatStateOf(30f) }

    var bgType by remember { mutableStateOf("blur") }
    var bgBlur by remember { mutableFloatStateOf(60f) }
    var bgZoom by remember { mutableFloatStateOf(1.5f) }
    var bgOpacity by remember { mutableFloatStateOf(0.4f) }
    
    var solidBgColor by remember { mutableStateOf(Color(0xFF121212)) }
    var bgGradientStart by remember { mutableStateOf(Color.Black) }
    var bgGradientEnd by remember { mutableStateOf(Color(0xFF2C2C2C)) }
    
    var titleSize by remember { mutableFloatStateOf(30f) }
    var subtitleSize by remember { mutableFloatStateOf(14f) }
    var categorySize by remember { mutableFloatStateOf(10f) }
    var genresSize by remember { mutableFloatStateOf(10f) }
    var descSize by remember { mutableFloatStateOf(12f) }
    
    var titleAlign by remember { mutableStateOf(TextAlign.Start) }
    var categoryAlign by remember { mutableStateOf(TextAlign.Start) }
    var genresAlign by remember { mutableStateOf(TextAlign.Start) }
    
    var titleSpacing by remember { mutableFloatStateOf(0f) }
    var subtitleSpacing by remember { mutableFloatStateOf(0f) }
    var categorySpacing by remember { mutableFloatStateOf(3f) }
    var genresSpacing by remember { mutableFloatStateOf(1f) }
    
    var titleColor by remember { mutableStateOf(Color.White) }
    var textGradientStart by remember { mutableStateOf(Color(0xFFE11D48)) }
    var textGradientEnd by remember { mutableStateOf(Color(0xFF0EA5E9)) }
    
    var font by remember { mutableStateOf<FontFamily>(FontFamily.Default) }
    var useGradientText by remember { mutableStateOf(false) }
    var showDesc by remember { mutableStateOf(false) }
    var showCategoryLine by remember { mutableStateOf(true) }
    var applyFontToAll by remember { mutableStateOf(false) }

    var showExitDialog by remember { mutableStateOf(false) }
    val hasChanges by remember {
        derivedStateOf {
            title != (selectedItem?.title ?: "") ||
            subtitle != (selectedItem?.subtitle ?: "") ||
            category != (selectedItem?.typeLabel ?: "") ||
            genres != (selectedItem?.genres ?: "") ||
            imageUrl != selectedItem?.image ||
            overview != (selectedItem?.overview ?: "") ||
            customFont != null ||
            aspectRatio != 9f / 16f ||
            frameHeight != 350f ||
            posterScale != 1.3f ||
            posterX != 0f ||
            posterY != 0f ||
            textPos != "bottom" ||
            cardCorner != 40f ||
            posterCorner != 24f ||
            windowCorner != 30f ||
            bgType != "blur" ||
            bgBlur != 60f ||
            bgZoom != 1.5f ||
            bgOpacity != 0.4f ||
            solidBgColor != Color(0xFF121212) ||
            bgGradientStart != Color.Black ||
            bgGradientEnd != Color(0xFF2C2C2C) ||
            titleSize != 30f ||
            subtitleSize != 14f ||
            categorySize != 10f ||
            genresSize != 10f ||
            descSize != 12f ||
            titleAlign != TextAlign.Start ||
            categoryAlign != TextAlign.Start ||
            genresAlign != TextAlign.Start ||
            titleSpacing != 0f ||
            subtitleSpacing != 0f ||
            categorySpacing != 3f ||
            genresSpacing != 1f ||
            titleColor != Color.White ||
            textGradientStart != Color(0xFFE11D48) ||
            textGradientEnd != Color(0xFF0EA5E9) ||
            font != FontFamily.Default ||
            useGradientText != false ||
            showDesc != false ||
            showCategoryLine != true ||
            applyFontToAll != false
        }
    }

    BackHandler(enabled = true) {
        if (hasChanges) showExitDialog = true else onBack()
    }

    var selectedTab by remember { mutableStateOf(0) }
    val editorTabs = listOf(
        "CONTENT" to Icons.AutoMirrored.Filled.Notes,
        "RATIO" to Icons.Default.AspectRatio,
        "APPEARANCE" to Icons.Default.Palette,
        "TYPOGRAPHY" to Icons.Default.TextFields,
        "LAYOUT" to Icons.Default.Layers,
        "ROUNDNESS" to Icons.Default.RoundedCorner
    )

    var showColorPickerFor by remember { mutableStateOf<String?>(null) } 
    var containerSize by remember { mutableStateOf(IntSize.Zero) }

    val backgroundColor = MaterialTheme.colorScheme.background
    var dominantColor by remember { mutableStateOf<Color?>(null) }

    LaunchedEffect(imageUrl) {
        if (imageUrl != null) {
            val loader = context.imageLoader
            val request = ImageRequest.Builder(context).data(imageUrl).allowHardware(false).build()
            val result = loader.execute(request)
            if (result is SuccessResult) {
                val bitmap = result.drawable.toBitmap()
                val palette = withContext(Dispatchers.Default) { Palette.from(bitmap).generate() }
                val swatch = palette.vibrantSwatch ?: palette.dominantSwatch
                swatch?.let { dominantColor = lerp(backgroundColor, Color(it.rgb), 0.25f) }
            }
        } else { dominantColor = null }
    }

    val animatedBackdropColor by animateColorAsState(
        targetValue = dominantColor ?: backgroundColor,
        animationSpec = spring(stiffness = Spring.StiffnessMedium),
        label = "backdropColor"
    )

    LaunchedEffect(imageUrl, bgBlur, bgType) {
        if (bgType == "blur") vm.generateBlur(context, imageUrl, bgBlur)
    }

    Column(modifier = Modifier.fillMaxSize().background(animatedBackdropColor).statusBarsPadding()) {
        Box(modifier = Modifier.fillMaxWidth().height(420.dp).background(animatedBackdropColor).onSizeChanged { containerSize = it }, contentAlignment = Alignment.Center) {
            if (containerSize.width > 0) {
                val availableW = containerSize.width.toFloat()
                val availableH = containerSize.height.toFloat()
                val targetWPx = with(density) { canvasW.dp.toPx() }
                val targetHPx = with(density) { canvasH.dp.toPx() }
                val paddingPx = with(density) { 32.dp.toPx() }
                val scale = min((availableW - paddingPx) / targetWPx, (availableH - paddingPx) / targetHPx)
                
                Box(modifier = Modifier.graphicsLayer { scaleX = scale; scaleY = scale }) {
                    CardPreview(
                        title = title, category = category, genres = genres, subtitle = subtitle, imageModel = imageUrl,
                        blurredBitmap = blurredBitmap, modifier = Modifier.size(canvasW.dp, canvasH.dp),
                        aspectRatio = aspectRatio, cardCorner = cardCorner, posterCorner = posterCorner, 
                        windowCorner = windowCorner, posterScale = posterScale, posterX = posterX, posterY = posterY, 
                        frameHeight = frameHeight, bgType = bgType, bgBlur = bgBlur, bgZoom = bgZoom, bgOpacity = bgOpacity,
                        solidBgColor = solidBgColor, bgGradientStart = bgGradientStart, bgGradientEnd = bgGradientEnd,
                        titleSize = titleSize, subtitleSize = subtitleSize, categorySize = categorySize, genresSize = genresSize,
                        titleColor = titleColor, fontFamily = customFont ?: font, textAlign = titleAlign, categoryAlign = categoryAlign, genresAlign = genresAlign,
                        titleLetterSpacing = titleSpacing, subtitleLetterSpacing = subtitleSpacing, categoryLetterSpacing = categorySpacing, genresLetterSpacing = genresSpacing,
                        textPos = textPos, useGradientText = useGradientText, gradientStart = textGradientStart, gradientEnd = textGradientEnd,
                        showText = true, showDesc = showDesc, overview = overview, descSize = descSize,
                        showCategoryLine = showCategoryLine, applyFontToAll = applyFontToAll
                    )
                }
            }
            IconButton(onClick = { if (hasChanges) showExitDialog = true else onBack() }, modifier = Modifier.align(Alignment.TopStart).padding(16.dp).background(MaterialTheme.colorScheme.surfaceContainer, MaterialTheme.shapes.medium)) { 
                Icon(Icons.Default.ChevronLeft, null, tint = MaterialTheme.colorScheme.onSurface) 
            }
        }

        Column(modifier = Modifier.weight(1f).fillMaxWidth().background(MaterialTheme.colorScheme.surface)) {
            ScrollableTabRow(
                selectedTabIndex = selectedTab,
                edgePadding = 20.dp,
                containerColor = MaterialTheme.colorScheme.surface,
                contentColor = MaterialTheme.colorScheme.onSurface,
                divider = {},
                indicator = { tabPositions ->
                    TabRowDefaults.SecondaryIndicator(Modifier.tabIndicatorOffset(tabPositions[selectedTab]), color = MaterialTheme.colorScheme.onSurface)
                }
            ) {
                editorTabs.forEachIndexed { index, (label, icon) ->
                    Tab(
                        selected = selectedTab == index,
                        onClick = { selectedTab = index },
                        text = { Text(label, fontSize = 10.sp, fontWeight = FontWeight.Black) },
                        icon = { Icon(icon, null, modifier = Modifier.size(18.dp)) },
                        selectedContentColor = MaterialTheme.colorScheme.onSurface,
                        unselectedContentColor = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.5f)
                    )
                }
            }

            Column(modifier = Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()).padding(20.dp)) {
                when (selectedTab) {
                    0 -> ContentTab(title, { title = it }, subtitle, { subtitle = it }, genres, { genres = it }, category, { category = it }, showDesc, { showDesc = it }, overview, { overview = it }, onPickImage = { onPickImage { imageUrl = it } })
                    1 -> RatioTab(canvasH) { w, h, r -> canvasW = w; canvasH = h; aspectRatio = r }
                    2 -> AppearanceTab(useGradientText, { useGradientText = it }, titleColor, { showColorPickerFor = "title" }, textGradientStart, { showColorPickerFor = "textStart" }, textGradientEnd, { showColorPickerFor = "textEnd" }, titleAlign, { titleAlign = it }, categoryAlign, { categoryAlign = it }, genresAlign, { genresAlign = it }, showCategoryLine, { showCategoryLine = it }, bgType, { bgType = it }, bgBlur, { bgBlur = it }, bgOpacity, { bgOpacity = it }, bgZoom, { bgZoom = it }, solidBgColor, { showColorPickerFor = "bgSolid" }, bgGradientStart, { showColorPickerFor = "bgStart" }, bgGradientEnd, { showColorPickerFor = "bgEnd" })
                    3 -> TypographyTab(applyFontToAll, { applyFontToAll = it }, customFont, onPickFont, font, { font = it; vm.setCustomFont(null) }, titleSize, { titleSize = it }, titleSpacing, { titleSpacing = it }, subtitleSize, { subtitleSize = it }, subtitleSpacing, { subtitleSpacing = it }, categorySize, { categorySize = it }, categorySpacing, { categorySpacing = it }, genresSize, { genresSize = it }, genresSpacing, { genresSpacing = it }, showDesc, descSize, { descSize = it })
                    4 -> LayoutTab(textPos, { textPos = it }, posterScale, { posterScale = it }, posterX, { posterX = it }, posterY, { posterY = it }, frameHeight, { frameHeight = it })
                    5 -> RoundnessTab(cardCorner, { cardCorner = it }, windowCorner, { windowCorner = it }, posterCorner, { posterCorner = it })
                }
            }
        }

        Column(
            modifier = Modifier
                .fillMaxWidth()
                .background(MaterialTheme.colorScheme.surface)
                .navigationBarsPadding()
                .padding(horizontal = 20.dp, vertical = 12.dp)
        ) {
            Button(
                onClick = {
                    val targetW = 2160
                    val targetH = (targetW / aspectRatio).toInt()
                    (context as MainActivity).renderOffscreenCardAndSave(
                        title, category, genres, subtitle, imageUrl, aspectRatio, targetW, targetH, canvasW,
                        cardCorner, posterCorner, windowCorner, posterScale, posterX, posterY, frameHeight,
                        bgType, bgBlur, bgZoom, bgOpacity, titleSize, subtitleSize, categorySize, genresSize,
                        titleColor, customFont ?: font, titleAlign, categoryAlign, genresAlign,
                        titleSpacing, subtitleSpacing, categorySpacing, genresSpacing, textPos, useGradientText,
                        solidBgColor, true, showDesc, overview, descSize, bgGradientStart, bgGradientEnd,
                        textGradientStart, textGradientEnd, showCategoryLine, applyFontToAll, blurredBitmap
                    )
                },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(64.dp),
                shape = MaterialTheme.shapes.extraLarge,
                colors = ButtonDefaults.buttonColors(
                    containerColor = MaterialTheme.colorScheme.onSurface,
                    contentColor = MaterialTheme.colorScheme.surface
                )
            ) {
                Icon(Icons.Default.Save, null)
                Spacer(modifier = Modifier.width(12.dp))
                Text("SAVE TO DEVICE", fontWeight = FontWeight.Black, fontSize = 16.sp)
            }
        }

        showColorPickerFor?.let { type ->
            val (titleLabel, initial, onSelected) = when (type) {
                "title" -> Triple("TITLE COLOR", titleColor, { c: Color -> titleColor = c })
                "textStart" -> Triple("GRADIENT START", textGradientStart, { c: Color -> textGradientStart = c })
                "textEnd" -> Triple("GRADIENT END", textGradientEnd, { c: Color -> textGradientEnd = c })
                "bgSolid" -> Triple("BACKGROUND COLOR", solidBgColor, { c: Color -> solidBgColor = c })
                "bgStart" -> Triple("GRADIENT START", bgGradientStart, { c: Color -> bgGradientStart = c })
                "bgEnd" -> Triple("GRADIENT END", bgGradientEnd, { c: Color -> bgGradientEnd = c })
                else -> return@let
            }
            ColorPickerDialog(titleLabel, initial, { onSelected(it); showColorPickerFor = null }, { showColorPickerFor = null })
        }

        if (showExitDialog) {
            AlertDialog(
                onDismissRequest = { showExitDialog = false },
                confirmButton = {
                    TextButton(onClick = { showExitDialog = false; onBack() }) {
                        Text("Discard", color = MaterialTheme.colorScheme.error)
                    }
                },
                dismissButton = {
                    TextButton(onClick = { showExitDialog = false }) {
                        Text("Keep Editing")
                    }
                },
                title = { Text("Unsaved Changes") },
                text = { Text("You have modified your card. Are you sure you want to discard these changes and go back?") },
                containerColor = MaterialTheme.colorScheme.surfaceContainerHigh,
                textContentColor = MaterialTheme.colorScheme.onSurfaceVariant,
                titleContentColor = MaterialTheme.colorScheme.onSurface
            )
        }
    }
}

@Composable
fun ContentTab(title: String, onTitle: (String) -> Unit, subtitle: String, onSubtitle: (String) -> Unit, genres: String, onGenres: (String) -> Unit, category: String, onCategory: (String) -> Unit, showDesc: Boolean, onShowDesc: (Boolean) -> Unit, overview: String, onOverview: (String) -> Unit, onPickImage: () -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        OutlinedTextField(value = title, onValueChange = onTitle, modifier = Modifier.weight(1f), colors = textFieldColors(), shape = MaterialTheme.shapes.medium, label = { Text("Title") })
        Button(onClick = onPickImage, colors = ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.surfaceContainer), shape = MaterialTheme.shapes.medium, modifier = Modifier.height(56.dp)) {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Icon(Icons.Default.AddPhotoAlternate, null, tint = MaterialTheme.colorScheme.onSurface, modifier = Modifier.size(18.dp))
                Text("IMAGE", color = MaterialTheme.colorScheme.onSurface, fontSize = 8.sp, fontWeight = FontWeight.Black)
            }
        }
    }
    Spacer(modifier = Modifier.height(12.dp))
    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        OutlinedTextField(value = subtitle, onValueChange = onSubtitle, modifier = Modifier.weight(1f), colors = textFieldColors(), shape = MaterialTheme.shapes.medium, label = { Text("Subtitle") })
        OutlinedTextField(value = genres, onValueChange = onGenres, modifier = Modifier.weight(1f), colors = textFieldColors(), shape = MaterialTheme.shapes.medium, label = { Text("Genres") })
    }
    Spacer(modifier = Modifier.height(24.dp))
    Text("QUICK CATEGORY", color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f), fontSize = 9.sp, fontWeight = FontWeight.Black)
    Row(modifier = Modifier.fillMaxWidth().padding(top = 8.dp).horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        listOf("TV SERIES", "MOVIE", "SONG", "ALBUM", "GAME").forEach { cat ->
            val isSelected = category.uppercase() == cat
            Surface(modifier = Modifier.clickable { onCategory(cat) }, shape = MaterialTheme.shapes.small, color = if (isSelected) MaterialTheme.colorScheme.surfaceContainerHigh else MaterialTheme.colorScheme.surfaceContainer, border = BorderStroke(1.dp, if (isSelected) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.outlineVariant)) {
                Text(cat, modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp), color = if (isSelected) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurfaceVariant, fontSize = 10.sp, fontWeight = FontWeight.Black)
            }
        }
    }
    Spacer(modifier = Modifier.height(16.dp))
    Column(modifier = Modifier.fillMaxWidth().background(MaterialTheme.colorScheme.surfaceContainer, MaterialTheme.shapes.medium)) {
        Row(modifier = Modifier.fillMaxWidth().clickable { onShowDesc(!showDesc) }.padding(16.dp), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Text("SHOW DESCRIPTION", color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f), fontSize = 10.sp, fontWeight = FontWeight.Black)
            Icon(if (showDesc) Icons.Default.Visibility else Icons.Default.VisibilityOff, null, tint = if (showDesc) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurface.copy(alpha = 0.3f))
        }
        if (showDesc) OutlinedTextField(value = overview, onValueChange = onOverview, modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp).padding(bottom = 16.dp), colors = textFieldColors(), shape = MaterialTheme.shapes.medium, label = { Text("Description") }, minLines = 3)
    }
}

@Composable
fun RatioTab(canvasH: Float, onSelect: (Float, Float, Float) -> Unit) {
    val aspectRatios = listOf(
        Triple("9:16", 380f, 675f),
        Triple("1:1", 380f, 380f),
        Triple("4:5", 380f, 475f),
        Triple("3:4", 380f, 507f),
        Triple("2:3", 380f, 570f)
    )
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        aspectRatios.chunked(2).forEach { row ->
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                row.forEach { (label, w, h) ->
                    val isActive = canvasH == h
                    Box(modifier = Modifier.weight(1f).height(50.dp).border(1.dp, if (isActive) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurface.copy(alpha = 0.1f), MaterialTheme.shapes.medium).background(if (isActive) MaterialTheme.colorScheme.surfaceContainerHigh else Color.Transparent, MaterialTheme.shapes.medium).clickable { onSelect(w, h, w / h) }.padding(12.dp), contentAlignment = Alignment.CenterStart) {
                        Text(label, color = if (isActive) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurface.copy(alpha = 0.6f), fontWeight = FontWeight.Black, fontSize = 14.sp)
                    }
                }
                if (row.size == 1) Spacer(modifier = Modifier.weight(1f))
            }
        }
    }
}

@Composable
fun AppearanceTab(useGradient: Boolean, onUseGradient: (Boolean) -> Unit, titleColor: Color, onTitleColor: () -> Unit, startColor: Color, onStartColor: () -> Unit, endColor: Color, onEndColor: () -> Unit, titleAlign: TextAlign, onTitleAlign: (TextAlign) -> Unit, categoryAlign: TextAlign, onCategoryAlign: (TextAlign) -> Unit, genresAlign: TextAlign, onGenresAlign: (TextAlign) -> Unit, showLine: Boolean, onShowLine: (Boolean) -> Unit, bgType: String, onBgType: (String) -> Unit, bgBlur: Float, onBgBlur: (Float) -> Unit, bgOpacity: Float, onBgOpacity: (Float) -> Unit, bgZoom: Float, onBgZoom: (Float) -> Unit, solidColor: Color, onSolidColor: () -> Unit, gradStart: Color, onGradStart: () -> Unit, gradEnd: Color, onGradEnd: () -> Unit) {
    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
        Text("TEXT STYLE", color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f), fontSize = 9.sp, fontWeight = FontWeight.Black)
        SingleChoiceSegmentedButtonRow {
            SegmentedButton(selected = !useGradient, onClick = { onUseGradient(false) }, shape = SegmentedButtonDefaults.itemShape(index = 0, count = 2)) { Text("SOLID", fontSize = 8.sp, fontWeight = FontWeight.Black) }
            SegmentedButton(selected = useGradient, onClick = { onUseGradient(true) }, shape = SegmentedButtonDefaults.itemShape(index = 1, count = 2)) { Text("GRADIENT", fontSize = 8.sp, fontWeight = FontWeight.Black) }
        }
    }
    Spacer(modifier = Modifier.height(12.dp))
    if (!useGradient) ColorPickerTrigger("TITLE COLOR", titleColor, onTitleColor)
    else Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        Box(modifier = Modifier.weight(1f)) { ColorPickerTrigger("START", startColor, onStartColor) }
        Box(modifier = Modifier.weight(1f)) { ColorPickerTrigger("END", endColor, onEndColor) }
    }
    Spacer(modifier = Modifier.height(24.dp))
    AlignmentSection("TITLE ALIGN", titleAlign, onTitleAlign)
    AlignmentSection("CATEGORY ALIGN", categoryAlign, onCategoryAlign)
    AlignmentSection("GENRES ALIGN", genresAlign, onGenresAlign)
    Spacer(modifier = Modifier.height(16.dp))
    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
        Text("CATEGORY LINE", color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f), fontSize = 10.sp, fontWeight = FontWeight.Black)
        Switch(checked = showLine, onCheckedChange = onShowLine)
    }
    Spacer(modifier = Modifier.height(24.dp))
    Text("BACKGROUND STYLE", color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f), fontSize = 9.sp, fontWeight = FontWeight.Black)
    SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth()) {
        listOf("blur", "solid", "gradient").forEachIndexed { i, type ->
            SegmentedButton(selected = bgType == type, onClick = { onBgType(type) }, shape = SegmentedButtonDefaults.itemShape(index = i, count = 3)) { Text(type.uppercase(), fontSize = 8.sp, fontWeight = FontWeight.Black) }
        }
    }
    Spacer(modifier = Modifier.height(12.dp))
    when (bgType) {
        "blur" -> { SliderControl("Intensity", bgBlur, 0f..200f, onBgBlur); SliderControl("BG Opacity", bgOpacity, 0f..1f, onBgOpacity); SliderControl("BG Zoom", bgZoom, 1f..3f, onBgZoom) }
        "solid" -> { ColorPickerTrigger("BG COLOR", solidColor, onSolidColor); SliderControl("BG Opacity", bgOpacity, 0f..1f, onBgOpacity) }
        "gradient" -> {
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Box(modifier = Modifier.weight(1f)) { ColorPickerTrigger("START", gradStart, onGradStart) }
                Box(modifier = Modifier.weight(1f)) { ColorPickerTrigger("END", gradEnd, onGradEnd) }
            }
            SliderControl("BG Opacity", bgOpacity, 0f..1f, onBgOpacity)
        }
    }
}

@Composable
fun TypographyTab(applyAll: Boolean, onApplyAll: (Boolean) -> Unit, custom: FontFamily?, onPick: () -> Unit, font: FontFamily, onFont: (FontFamily) -> Unit, tSize: Float, onTSize: (Float) -> Unit, tSpacing: Float, onTSpacing: (Float) -> Unit, sSize: Float, onSSize: (Float) -> Unit, sSpacing: Float, onSSpacing: (Float) -> Unit, cSize: Float, onCSize: (Float) -> Unit, cSpacing: Float, onCSpacing: (Float) -> Unit, gSize: Float, onGSize: (Float) -> Unit, gSpacing: Float, onGSpacing: (Float) -> Unit, showDesc: Boolean, dSize: Float, onDSize: (Float) -> Unit) {
    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
        Text("APPLY TO ALL", color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f), fontSize = 10.sp, fontWeight = FontWeight.Black)
        Switch(checked = applyAll, onCheckedChange = onApplyAll)
    }
    Spacer(modifier = Modifier.height(16.dp))
    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
        Text("FONT FAMILY", color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f), fontSize = 9.sp, fontWeight = FontWeight.Black)
        Button(onClick = onPick, colors = ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.surfaceContainer), shape = MaterialTheme.shapes.small) {
            Text(if (custom != null) "CUSTOM LOADED" else "UPLOAD FONT", color = MaterialTheme.colorScheme.onSurface, fontSize = 8.sp, fontWeight = FontWeight.Black)
        }
    }
    Row(modifier = Modifier.fillMaxWidth().padding(vertical = 8.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        listOf("Default" to FontFamily.Default, "Sans" to FontFamily.SansSerif, "Serif" to FontFamily.Serif, "Mono" to FontFamily.Monospace).forEach { (label, f) ->
            val isSelected = font == f && custom == null
            Button(onClick = { onFont(f) }, modifier = Modifier.weight(1f), colors = ButtonDefaults.buttonColors(containerColor = if (isSelected) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.surfaceContainer, contentColor = if (isSelected) MaterialTheme.colorScheme.surface else MaterialTheme.colorScheme.onSurface), shape = MaterialTheme.shapes.small, contentPadding = PaddingValues(4.dp)) { Text(label, fontSize = 9.sp) }
        }
    }
    SliderControl("Title Size", tSize, 10f..80f, onTSize)
    SliderControl("Letter Spacing", tSpacing, -5f..20f, onTSpacing)
    Spacer(modifier = Modifier.height(16.dp))
    SliderControl("Subtitle Size", sSize, 8f..40f, onSSize)
    SliderControl("Subtitle Spacing", sSpacing, -5f..20f, onSSpacing)
    Spacer(modifier = Modifier.height(16.dp))
    SliderControl("Category Size", cSize, 6f..30f, onCSize)
    SliderControl("Category Spacing", cSpacing, -5f..20f, onCSpacing)
    Spacer(modifier = Modifier.height(16.dp))
    SliderControl("Genre Size", gSize, 6f..30f, onGSize)
    SliderControl("Genre Spacing", gSpacing, -5f..20f, onGSpacing)
    if (showDesc) { Spacer(modifier = Modifier.height(16.dp)); SliderControl("Description Size", dSize, 6f..30f, onDSize) }
}

@Composable
fun LayoutTab(pos: String, onPos: (String) -> Unit, scale: Float, onScale: (Float) -> Unit, x: Float, onX: (Float) -> Unit, y: Float, onY: (Float) -> Unit, frameHeight: Float, onFrameHeight: (Float) -> Unit) {
    Text("VERTICAL POSITION", color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f), fontSize = 9.sp, fontWeight = FontWeight.Black)
    SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth()) {
        listOf("top", "middle", "bottom").forEachIndexed { i, p ->
            SegmentedButton(selected = pos == p, onClick = { onPos(p) }, shape = SegmentedButtonDefaults.itemShape(index = i, count = 3)) { Text(p.uppercase(), fontSize = 8.sp, fontWeight = FontWeight.Black) }
        }
    }
    Spacer(modifier = Modifier.height(16.dp))
    SliderControl("Frame Height", frameHeight, 100f..800f, onFrameHeight)
    SliderControl("Internal Zoom", scale, 1f..4f, onScale)
    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        Column(modifier = Modifier.weight(1f)) { SliderControl("X Offset", x, -100f..100f, onX) }
        Column(modifier = Modifier.weight(1f)) { SliderControl("Y Offset", y, -100f..100f, onY) }
    }
}

@Composable
fun RoundnessTab(card: Float, onCard: (Float) -> Unit, win: Float, onWin: (Float) -> Unit, post: Float, onPost: (Float) -> Unit) {
    SliderControl("Card Round", card, 0f..150f, onCard)
    SliderControl("Window Round", win, 0f..100f, onWin)
    SliderControl("Poster Round", post, 0f..100f, onPost)
}

@Composable
fun ColorPickerTrigger(label: String, color: Color, onClick: () -> Unit) {
    Column(modifier = Modifier.padding(vertical = 4.dp)) {
        Text(label, color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f), fontSize = 8.sp, fontWeight = FontWeight.Black)
        Row(modifier = Modifier.fillMaxWidth().padding(top = 4.dp).background(MaterialTheme.colorScheme.surfaceContainer, MaterialTheme.shapes.medium).clickable { onClick() }.padding(12.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
            Text(String.format("#%02X%02X%02X", (color.red * 255).toInt(), (color.green * 255).toInt(), (color.blue * 255).toInt()).uppercase(), color = MaterialTheme.colorScheme.onSurface, fontSize = 12.sp, fontStyle = androidx.compose.ui.text.font.FontStyle.Italic)
            Box(modifier = Modifier.size(24.dp).background(color, CircleShape).border(1.dp, MaterialTheme.colorScheme.onSurface.copy(alpha = 0.2f), CircleShape))
        }
    }
}

@Composable
fun SliderControl(label: String, value: Float, range: ClosedFloatingPointRange<Float>, onValueChange: (Float) -> Unit) {
    Column(modifier = Modifier.padding(vertical = 4.dp)) {
        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            Text(label, color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f), fontSize = 10.sp)
            Text(String.format("%.1f", value), color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f), fontSize = 10.sp)
        }
        Slider(value = value, onValueChange = onValueChange, valueRange = range, colors = SliderDefaults.colors(thumbColor = MaterialTheme.colorScheme.onSurface, activeTrackColor = MaterialTheme.colorScheme.onSurface))
    }
}

@Composable
fun AlignmentSection(label: String, current: TextAlign, onSelect: (TextAlign) -> Unit) {
    Column(modifier = Modifier.padding(vertical = 4.dp)) {
        Text(label, color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f), fontSize = 9.sp, fontWeight = FontWeight.Black)
        SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth().padding(top = 4.dp)) {
            listOf(TextAlign.Start to Icons.AutoMirrored.Filled.FormatAlignLeft, TextAlign.Center to Icons.Default.FormatAlignCenter, TextAlign.End to Icons.AutoMirrored.Filled.FormatAlignRight).forEachIndexed { index, (align, icon) ->
                SegmentedButton(selected = current == align, onClick = { onSelect(align) }, shape = SegmentedButtonDefaults.itemShape(index = index, count = 3)) { Icon(icon, null, modifier = Modifier.size(16.dp)) }
            }
        }
    }
}

@Composable
fun textFieldColors() = OutlinedTextFieldDefaults.colors(focusedTextColor = MaterialTheme.colorScheme.onSurface, unfocusedTextColor = MaterialTheme.colorScheme.onSurface, focusedContainerColor = MaterialTheme.colorScheme.surfaceContainer, unfocusedContainerColor = MaterialTheme.colorScheme.surfaceContainer, focusedBorderColor = Color.Transparent, unfocusedBorderColor = Color.Transparent, cursorColor = MaterialTheme.colorScheme.primary)

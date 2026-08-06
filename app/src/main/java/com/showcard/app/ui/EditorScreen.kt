package com.showcard.app.ui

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
import androidx.compose.material.icons.Icons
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
import dev.chrisbanes.haze.materials.ExperimentalHazeMaterialsApi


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
    
    // Content State
    var title by remember { mutableStateOf(selectedItem?.title ?: "") }
    var subtitle by remember { mutableStateOf(selectedItem?.subtitle ?: "") }
    var category by remember { mutableStateOf(selectedItem?.typeLabel ?: "") }
    var genres by remember { mutableStateOf(selectedItem?.genres ?: "") }
    var imageUrl by remember { mutableStateOf(selectedItem?.image) }
    var overview by remember { mutableStateOf(selectedItem?.overview ?: "") }
    
    // Layout State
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

    // Appearance State
    var bgType by remember { mutableStateOf("blur") }
    var bgBlur by remember { mutableFloatStateOf(60f) }
    var bgZoom by remember { mutableFloatStateOf(1.5f) }
    var bgOpacity by remember { mutableFloatStateOf(0.4f) }
    
    var solidBgColor by remember { mutableStateOf(Color(0xFF121212)) }
    var bgGradientStart by remember { mutableStateOf(Color.Black) }
    var bgGradientEnd by remember { mutableStateOf(Color(0xFF2C2C2C)) }
    
    // Typography State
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
    
    var font by remember { mutableStateOf(FontFamily.Default) }
    var useGradientText by remember { mutableStateOf(false) }
    var showDesc by remember { mutableStateOf(false) }
    var showCategoryLine by remember { mutableStateOf(true) }
    var applyFontToAll by remember { mutableStateOf(false) }

    // Color Picker Dialog State
    var showColorPickerFor by remember { mutableStateOf<String?>(null) } 

    var containerSize by remember { mutableStateOf(IntSize.Zero) }

    val backgroundColor = MaterialTheme.colorScheme.background
    var dominantColor by remember { mutableStateOf<Color?>(null) }

    LaunchedEffect(imageUrl) {
        if (imageUrl != null) {
            val loader = context.imageLoader
            val request = ImageRequest.Builder(context)
                .data(imageUrl)
                .allowHardware(false) // Hardware bitmaps don't work with Palette
                .build()
            
            val result = loader.execute(request)
            if (result is SuccessResult) {
                val bitmap = result.drawable.toBitmap()
                val palette = withContext(Dispatchers.Default) {
                    Palette.from(bitmap).generate()
                }
                val swatch = palette.vibrantSwatch ?: palette.dominantSwatch
                swatch?.let {
                    val color = Color(it.rgb)
                    // Darken/Blend: Lerp 25% of the extracted color into the background
                    dominantColor = lerp(backgroundColor, color, 0.25f)
                }
            }
        } else {
            dominantColor = null
        }
    }

    val animatedBackdropColor by animateColorAsState(
        targetValue = dominantColor ?: backgroundColor,
        animationSpec = spring(stiffness = Spring.StiffnessMedium),
        label = "backdropColor"
    )

    LaunchedEffect(imageUrl, bgBlur, bgType) {
        if (bgType == "blur") {
            vm.generateBlur(context, imageUrl, bgBlur)
        }
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(animatedBackdropColor)
            .statusBarsPadding()
    ) {
        // PREVIEW AREA
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(420.dp)
                .background(animatedBackdropColor)
                .onSizeChanged { containerSize = it },
            contentAlignment = Alignment.Center
        ) {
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
                        blurredBitmap = blurredBitmap,
                        modifier = Modifier.size(canvasW.dp, canvasH.dp),
                        aspectRatio = aspectRatio, cardCorner = cardCorner, posterCorner = posterCorner, 
                        windowCorner = windowCorner, posterScale = posterScale,
                        posterX = posterX, posterY = posterY, frameHeight = frameHeight,
                        bgType = bgType, bgBlur = bgBlur, bgZoom = bgZoom, bgOpacity = bgOpacity,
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

            IconButton(
                onClick = onBack,
                modifier = Modifier
                    .align(Alignment.TopStart)
                    .padding(16.dp)
                    .background(
                        MaterialTheme.colorScheme.surfaceContainer, 
                        MaterialTheme.shapes.medium
                    )
            ) { 
                Icon(
                    Icons.Default.ChevronLeft, 
                    contentDescription = null, 
                    tint = MaterialTheme.colorScheme.onSurface
                ) 
            }
        }

        // CONTROLS AREA
        Column(
            modifier = Modifier
                .weight(1f)
                .fillMaxWidth()
                .background(MaterialTheme.colorScheme.surface)
                .verticalScroll(rememberScrollState())
                .padding(20.dp)
        ) {
            // --- CONTENT ---
            SectionHeader(Icons.Default.Notes, "CONTENT")
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                OutlinedTextField(
                    value = title,
                    onValueChange = { title = it },
                    modifier = Modifier.weight(1f),
                    colors = textFieldColors(),
                    shape = MaterialTheme.shapes.medium,
                    label = { Text("Title") }
                )
                Button(
                    onClick = { onPickImage { imageUrl = it } },
                    colors = ButtonDefaults.buttonColors(
                        containerColor = MaterialTheme.colorScheme.surfaceContainer
                    ),
                    shape = MaterialTheme.shapes.medium,
                    modifier = Modifier.height(56.dp)
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Icon(
                            Icons.Default.AddPhotoAlternate,
                            null,
                            tint = MaterialTheme.colorScheme.onSurface,
                            modifier = Modifier.size(18.dp)
                        )
                        Text(
                            "IMAGE",
                            color = MaterialTheme.colorScheme.onSurface,
                            fontSize = 8.sp,
                            fontWeight = FontWeight.Black
                        )
                    }
                }
            }
            Spacer(modifier = Modifier.height(12.dp))
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                OutlinedTextField(
                    value = subtitle,
                    onValueChange = { subtitle = it },
                    modifier = Modifier.weight(1f),
                    colors = textFieldColors(),
                    shape = MaterialTheme.shapes.medium,
                    label = { Text("Subtitle") }
                )
                OutlinedTextField(
                    value = genres,
                    onValueChange = { genres = it },
                    modifier = Modifier.weight(1f),
                    colors = textFieldColors(),
                    shape = MaterialTheme.shapes.medium,
                    label = { Text("Genres") }
                )
            }

            Spacer(modifier = Modifier.height(24.dp))
            Text(
                "QUICK CATEGORY",
                color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f),
                fontSize = 9.sp,
                fontWeight = FontWeight.Black
            )
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 8.dp)
                    .horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                listOf("TV SHOW", "MOVIE", "SONG", "ALBUM", "GAME").forEach { cat ->
                    val isSelected = category.uppercase() == cat
                        Surface(
                        modifier = Modifier.clickable { category = cat },
                        shape = MaterialTheme.shapes.small,
                        color = if (isSelected) MaterialTheme.colorScheme.surfaceContainerHigh else MaterialTheme.colorScheme.surfaceContainer,
                        border = BorderStroke(
                            1.dp,
                            if (isSelected) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.outlineVariant
                        )
                    ) {
                        Text(
                            cat,
                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                            color = if (isSelected) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurfaceVariant,
                            fontSize = 10.sp,
                            fontWeight = FontWeight.Black
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.height(16.dp))
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(
                        MaterialTheme.colorScheme.surfaceContainer,
                        MaterialTheme.shapes.medium
                    )
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clickable { showDesc = !showDesc }
                        .padding(16.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        "SHOW DESCRIPTION",
                        color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f),
                        fontSize = 10.sp,
                        fontWeight = FontWeight.Black
                    )
                    Icon(
                        if (showDesc) Icons.Default.Visibility else Icons.Default.VisibilityOff,
                        null,
                        tint = if (showDesc) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurface.copy(
                            alpha = 0.3f
                        )
                    )
                }

                if (showDesc) {
                    OutlinedTextField(
                        value = overview,
                        onValueChange = { overview = it },
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp)
                            .padding(bottom = 16.dp),
                        colors = textFieldColors(),
                        shape = MaterialTheme.shapes.medium,
                        label = { Text("Description") },
                        minLines = 3
                    )
                }
            }

            Spacer(modifier = Modifier.height(32.dp))

            // --- ASPECT RATIO ---
            SectionHeader(Icons.Default.AspectRatio, "ASPECT RATIO")
            val aspectRatios = listOf(
                Triple("9:16", 380f, 675f),
                Triple("1:1", 600f, 600f),
                Triple("4:5", 480f, 600f),
                Triple("3:4", 450f, 600f),
                Triple("2:3", 400f, 600f)
            )
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                aspectRatios.chunked(2).forEach { row ->
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        row.forEach { (label, w, h) ->
                            val isActive = canvasW == w && canvasH == h
                            Box(
                                modifier = Modifier
                                    .weight(1f)
                                    .height(50.dp)
                                    .border(
                                        1.dp,
                                        if (isActive) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurface.copy(
                                            alpha = 0.1f
                                        ),
                                        MaterialTheme.shapes.medium
                                    )
                                    .background(
                                        if (isActive) MaterialTheme.colorScheme.surfaceContainerHigh else Color.Transparent,
                                        MaterialTheme.shapes.medium
                                    )
                                    .clickable {
                                        canvasW = w; canvasH = h; aspectRatio = w / h
                                    }
                                    .padding(12.dp),
                                contentAlignment = Alignment.CenterStart
                            ) {
                                Text(
                                    label,
                                    color = if (isActive) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurface.copy(
                                        alpha = 0.6f
                                    ),
                                    fontWeight = FontWeight.Black,
                                    fontSize = 14.sp
                                )
                            }
                        }
                        if (row.size == 1) Spacer(modifier = Modifier.weight(1f))
                    }
                }
            }

            Spacer(modifier = Modifier.height(32.dp))

            // --- APPEARANCE ---
            SectionHeader(Icons.Default.Palette, "APPEARANCE")
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    "TEXT STYLE",
                    color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f),
                    fontSize = 9.sp,
                    fontWeight = FontWeight.Black
                )
                SingleChoiceSegmentedButtonRow {
                SegmentedButton(
                    selected = !useGradientText,
                    onClick = { useGradientText = false },
                    shape = SegmentedButtonDefaults.itemShape(index = 0, count = 2),
                    colors = SegmentedButtonDefaults.colors(
                        activeContainerColor = MaterialTheme.colorScheme.surfaceContainerHigh,
                        inactiveContainerColor = MaterialTheme.colorScheme.surfaceContainer,
                        activeContentColor = MaterialTheme.colorScheme.onSurface,
                        inactiveContentColor = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                ) {
                    Text("SOLID", fontSize = 8.sp, fontWeight = FontWeight.Black)
                }
                SegmentedButton(
                    selected = useGradientText,
                    onClick = { useGradientText = true },
                    shape = SegmentedButtonDefaults.itemShape(index = 1, count = 2),
                    colors = SegmentedButtonDefaults.colors(
                        activeContainerColor = MaterialTheme.colorScheme.surfaceContainerHigh,
                        inactiveContainerColor = MaterialTheme.colorScheme.surfaceContainer,
                        activeContentColor = MaterialTheme.colorScheme.onSurface,
                        inactiveContentColor = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                ) {
                    Text("GRADIENT", fontSize = 8.sp, fontWeight = FontWeight.Black)
                }
            }
            }

            Spacer(modifier = Modifier.height(12.dp))
            if (!useGradientText) {
                ColorPickerTrigger("TITLE COLOR", titleColor) { showColorPickerFor = "title" }
            } else {
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    Box(modifier = Modifier.weight(1f)) {
                        ColorPickerTrigger("START", textGradientStart) { showColorPickerFor = "textStart" }
                    }
                    Box(modifier = Modifier.weight(1f)) {
                        ColorPickerTrigger("END", textGradientEnd) { showColorPickerFor = "textEnd" }
                    }
                }
            }

            Spacer(modifier = Modifier.height(24.dp))
            AlignmentSection("TITLE ALIGN", titleAlign) { titleAlign = it }
            AlignmentSection("CATEGORY ALIGN", categoryAlign) { categoryAlign = it }
            AlignmentSection("GENRES ALIGN", genresAlign) { genresAlign = it }

            Spacer(modifier = Modifier.height(16.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    "CATEGORY LINE",
                    color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f),
                    fontSize = 10.sp,
                    fontWeight = FontWeight.Black
                )
                Switch(
                    checked = showCategoryLine,
                    onCheckedChange = { showCategoryLine = it }
                )
            }

            Spacer(modifier = Modifier.height(24.dp))
            Text(
                "BACKGROUND STYLE",
                color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f),
                fontSize = 9.sp,
                fontWeight = FontWeight.Black
            )
            SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth()) {
            val bgTypes = listOf("blur", "solid", "gradient")
            bgTypes.forEachIndexed { index, type ->
                SegmentedButton(
                    selected = bgType == type,
                    onClick = { bgType = type },
                    shape = SegmentedButtonDefaults.itemShape(index = index, count = bgTypes.size),
                    colors = SegmentedButtonDefaults.colors(
                        activeContainerColor = MaterialTheme.colorScheme.surfaceContainerHigh,
                        inactiveContainerColor = MaterialTheme.colorScheme.surfaceContainer,
                        activeContentColor = MaterialTheme.colorScheme.onSurface,
                        inactiveContentColor = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                ) {
                    Text(type.uppercase(), fontSize = 8.sp, fontWeight = FontWeight.Black)
                }
            }
        }

            Spacer(modifier = Modifier.height(12.dp))
            when (bgType) {
                "blur" -> {
                    SliderControl("Intensity", bgBlur, 0f..200f) { bgBlur = it }
                    SliderControl("BG Opacity", bgOpacity, 0f..1f) { bgOpacity = it }
                    SliderControl("BG Zoom", bgZoom, 1f..3f) { bgZoom = it }
                }
                "solid" -> {
                    ColorPickerTrigger("BG COLOR", solidBgColor) { showColorPickerFor = "bgSolid" }
                    SliderControl("BG Opacity", bgOpacity, 0f..1f) { bgOpacity = it }
                }
                "gradient" -> {
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        Box(modifier = Modifier.weight(1f)) {
                            ColorPickerTrigger("START", bgGradientStart) { showColorPickerFor = "bgStart" }
                        }
                        Box(modifier = Modifier.weight(1f)) {
                            ColorPickerTrigger("END", bgGradientEnd) { showColorPickerFor = "bgEnd" }
                        }
                    }
                    SliderControl("BG Opacity", bgOpacity, 0f..1f) { bgOpacity = it }
                }
            }

            Spacer(modifier = Modifier.height(32.dp))

            // --- TYPOGRAPHY ---
            SectionHeader(Icons.Default.TextFields, "TYPOGRAPHY")
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    "APPLY TO ALL",
                    color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f),
                    fontSize = 10.sp,
                    fontWeight = FontWeight.Black
                )
                Switch(
                    checked = applyFontToAll,
                    onCheckedChange = { applyFontToAll = it }
                )
            }
            Spacer(modifier = Modifier.height(16.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    "FONT FAMILY",
                    color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f),
                    fontSize = 9.sp,
                    fontWeight = FontWeight.Black
                )
                Button(
                    onClick = onPickFont,
                    colors = ButtonDefaults.buttonColors(
                        containerColor = MaterialTheme.colorScheme.surfaceContainer
                    ),
                    shape = MaterialTheme.shapes.small
                ) {
                    Text(
                        if (customFont != null) "CUSTOM LOADED" else "UPLOAD FONT",
                        color = MaterialTheme.colorScheme.onSurface,
                        fontSize = 8.sp,
                        fontWeight = FontWeight.Black
                    )
                }
            }
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 8.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                listOf(
                    "Default" to FontFamily.Default,
                    "Sans" to FontFamily.SansSerif,
                    "Serif" to FontFamily.Serif,
                    "Mono" to FontFamily.Monospace
                ).forEach { (label, f) ->
                    val isSelected = font == f && customFont == null
                    Button(
                        onClick = { font = f; vm.setCustomFont(null) },
                        modifier = Modifier.weight(1f),
                        colors = ButtonDefaults.buttonColors(
                            containerColor = if (isSelected) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.surfaceContainer,
                            contentColor = if (isSelected) MaterialTheme.colorScheme.surface else MaterialTheme.colorScheme.onSurface
                        ),
                        shape = MaterialTheme.shapes.small,
                        contentPadding = PaddingValues(4.dp)
                    ) {
                        Text(label, fontSize = 9.sp)
                    }
                }
            }
            SliderControl("Title Size", titleSize, 10f..80f) { titleSize = it }
            SliderControl("Letter Spacing", titleSpacing, -5f..20f) { titleSpacing = it }
            
            Spacer(modifier = Modifier.height(16.dp))
            SliderControl("Subtitle Size", subtitleSize, 8f..40f) { subtitleSize = it }
            SliderControl("Subtitle Spacing", subtitleSpacing, -5f..20f) { subtitleSpacing = it }

            Spacer(modifier = Modifier.height(16.dp))
            SliderControl("Category Size", categorySize, 6f..30f) { categorySize = it }
            SliderControl("Category Spacing", categorySpacing, -5f..20f) { categorySpacing = it }

            Spacer(modifier = Modifier.height(16.dp))
            SliderControl("Genre Size", genresSize, 6f..30f) { genresSize = it }
            SliderControl("Genre Spacing", genresSpacing, -5f..20f) { genresSpacing = it }

            if (showDesc) {
                Spacer(modifier = Modifier.height(16.dp))
                SliderControl("Description Size", descSize, 6f..30f) { descSize = it }
            }

            Spacer(modifier = Modifier.height(32.dp))

            // --- LAYOUT ---
            SectionHeader(Icons.Default.Layers, "LAYOUT")
            Text(
                "VERTICAL POSITION",
                color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f),
                fontSize = 9.sp,
                fontWeight = FontWeight.Black
            )
            SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth()) {
            val positions = listOf("top", "middle", "bottom")
            positions.forEachIndexed { index, pos ->
                SegmentedButton(
                    selected = textPos == pos,
                    onClick = { textPos = pos },
                    shape = SegmentedButtonDefaults.itemShape(index = index, count = positions.size),
                    colors = SegmentedButtonDefaults.colors(
                        activeContainerColor = MaterialTheme.colorScheme.surfaceContainerHigh,
                        inactiveContainerColor = MaterialTheme.colorScheme.surfaceContainer,
                        activeContentColor = MaterialTheme.colorScheme.onSurface,
                        inactiveContentColor = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                ) {
                    Text(pos.uppercase(), fontSize = 8.sp, fontWeight = FontWeight.Black)
                }
            }
        }
            Spacer(modifier = Modifier.height(16.dp))
            SliderControl("Internal Zoom", posterScale, 1f..4f) { posterScale = it }
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Column(modifier = Modifier.weight(1f)) { SliderControl("X Offset", posterX, -100f..100f) { posterX = it } }
                Column(modifier = Modifier.weight(1f)) { SliderControl("Y Offset", posterY, -100f..100f) { posterY = it } }
            }

            Spacer(modifier = Modifier.height(32.dp))

            // --- ROUNDNESS ---
            SectionHeader(Icons.Default.RoundedCorner, "ROUNDNESS")
            SliderControl("Card Round", cardCorner, 0f..150f) { cardCorner = it }
            SliderControl("Window Round", windowCorner, 0f..100f) { windowCorner = it }
            SliderControl("Poster Round", posterCorner, 0f..100f) { posterCorner = it }

            Spacer(modifier = Modifier.height(48.dp))
            Button(
                onClick = {
                    val targetW = 2160
                    val targetH = (targetW / aspectRatio).toInt()
                    (context as MainActivity).renderOffscreenCardAndSave(
                        title = title,
                        category = category,
                        genres = genres,
                        subtitle = subtitle,
                        imageUrl = imageUrl,
                        aspectRatio = aspectRatio,
                        widthPx = targetW,
                        heightPx = targetH,
                        referenceWidthDp = canvasW,
                        cardCorner = cardCorner,
                        posterCorner = posterCorner,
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
                        fontFamily = customFont ?: font,
                        textAlign = titleAlign,
                        categoryAlign = categoryAlign,
                        genresAlign = genresAlign,
                        titleLetterSpacing = titleSpacing,
                        subtitleLetterSpacing = subtitleSpacing,
                        categoryLetterSpacing = categorySpacing,
                        genresLetterSpacing = genresSpacing,
                        textPos = textPos,
                        useGradientText = useGradientText,
                        solidBgColor = solidBgColor,
                        showText = true,
                        showDesc = showDesc,
                        overview = overview,
                        descSize = descSize,
                        bgGradientStart = bgGradientStart,
                        bgGradientEnd = bgGradientEnd,
                        textGradientStart = textGradientStart,
                        textGradientEnd = textGradientEnd,
                        showCategoryLine = showCategoryLine,
                        applyFontToAll = applyFontToAll,
                        windowCorner = windowCorner,
                        blurredBitmap = blurredBitmap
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
                Text(
                    "SAVE TO DEVICE",
                    fontWeight = FontWeight.Black,
                    fontSize = 16.sp
                )
            }
            Spacer(modifier = Modifier.height(100.dp))
        }

        // COLOR PICKER DIALOGS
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
            ColorPickerDialog(
                title = titleLabel, 
                initialColor = initial, 
                onColorSelected = { 
                    onSelected(it)
                    showColorPickerFor = null 
                }, 
                onDismiss = { showColorPickerFor = null }
            )
        }
    }
}

@Composable
fun ColorPickerTrigger(label: String, color: Color, onClick: () -> Unit) {
    Column(modifier = Modifier.padding(vertical = 4.dp)) {
        Text(
            label, 
            color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f), 
            fontSize = 8.sp, 
            fontWeight = FontWeight.Black
        )
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = 4.dp)
                .background(
                    MaterialTheme.colorScheme.surfaceContainer, 
                    MaterialTheme.shapes.medium
                )
                .clickable { onClick() }
                .padding(12.dp), 
            verticalAlignment = Alignment.CenterVertically, 
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(
                String.format("#%02X%02X%02X", (color.red * 255).toInt(), (color.green * 255).toInt(), (color.blue * 255).toInt()).uppercase(), 
                color = MaterialTheme.colorScheme.onSurface, 
                fontSize = 12.sp, 
                fontStyle = androidx.compose.ui.text.font.FontStyle.Italic
            )
            Box(
                modifier = Modifier
                    .size(24.dp)
                    .background(color, CircleShape)
                    .border(1.dp, MaterialTheme.colorScheme.onSurface.copy(alpha = 0.2f), CircleShape)
            )
        }
    }
}

@Composable
fun SectionHeader(icon: androidx.compose.ui.graphics.vector.ImageVector, title: String) {
    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(bottom = 16.dp)) {
        Icon(
            icon, 
            contentDescription = null, 
            tint = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f), 
            modifier = Modifier.size(16.dp)
        )
        Spacer(modifier = Modifier.width(8.dp))
        Text(
            title, 
            color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f), 
            fontSize = 12.sp, 
            fontWeight = FontWeight.Bold
        )
    }
}

@Composable
fun SliderControl(label: String, value: Float, range: ClosedFloatingPointRange<Float>, onValueChange: (Float) -> Unit) {
    Column(modifier = Modifier.padding(vertical = 4.dp)) {
        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            Text(label, color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f), fontSize = 10.sp)
            Text(String.format("%.1f", value), color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f), fontSize = 10.sp)
        }
        Slider(
            value = value, 
            onValueChange = onValueChange, 
            valueRange = range, 
            colors = SliderDefaults.colors(
                thumbColor = MaterialTheme.colorScheme.onSurface, 
                activeTrackColor = MaterialTheme.colorScheme.onSurface
            )
        )
    }
}


@Composable
fun AlignmentSection(label: String, current: TextAlign, onSelect: (TextAlign) -> Unit) {
    Column(modifier = Modifier.padding(vertical = 4.dp)) {
        Text(
            label, 
            color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f), 
            fontSize = 9.sp, 
            fontWeight = FontWeight.Black
        )
        SingleChoiceSegmentedButtonRow(
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = 4.dp)
        ) {
            val alignments = listOf(
                TextAlign.Start to Icons.Default.FormatAlignLeft,
                TextAlign.Center to Icons.Default.FormatAlignCenter,
                TextAlign.End to Icons.Default.FormatAlignRight
            )
            alignments.forEachIndexed { index, (align, icon) ->
                SegmentedButton(
                    selected = current == align,
                    onClick = { onSelect(align) },
                    shape = SegmentedButtonDefaults.itemShape(index = index, count = alignments.size),
                    colors = SegmentedButtonDefaults.colors(
                        activeContainerColor = MaterialTheme.colorScheme.surfaceContainerHigh,
                        inactiveContainerColor = MaterialTheme.colorScheme.surfaceContainer,
                        activeContentColor = MaterialTheme.colorScheme.onSurface,
                        inactiveContentColor = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                ) {
                    Icon(icon, null, modifier = Modifier.size(16.dp))
                }
            }
        }
    }
}

@Composable
fun textFieldColors() = OutlinedTextFieldDefaults.colors(
    focusedTextColor = MaterialTheme.colorScheme.onSurface,
    unfocusedTextColor = MaterialTheme.colorScheme.onSurface,
    focusedContainerColor = MaterialTheme.colorScheme.surfaceContainer,
    unfocusedContainerColor = MaterialTheme.colorScheme.surfaceContainer,
    focusedBorderColor = Color.Transparent,
    unfocusedBorderColor = Color.Transparent,
    cursorColor = MaterialTheme.colorScheme.primary
)

package com.showcard.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.Divider
import androidx.compose.material.Text
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.draw.clip
import coil.compose.AsyncImage
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.draw.blur
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.draw.clipToBounds
import coil.request.ImageRequest
import androidx.compose.ui.platform.LocalContext
import android.graphics.Bitmap
import androidx.compose.foundation.Image
import androidx.compose.ui.graphics.asImageBitmap
import android.graphics.drawable.BitmapDrawable
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.CornerRadius

@Composable
fun CardPreview(
    title: String,
    category: String,
    genres: String,
    subtitle: String,
    imageModel: Any?,
    blurredBitmap: Bitmap? = null,
    modifier: Modifier = Modifier,
    aspectRatio: Float = 9f / 16f,
    cardCorner: Float = 30f,
    posterCorner: Float = 24f,
    windowCorner: Float = 30f,
    posterScale: Float = 1f,
    posterX: Float = 0f,
    posterY: Float = 0f,
    frameHeight: Float = 350f,
    bgType: String = "blur", // "blur", "solid", "gradient"
    bgBlur: Float = 30f,
    bgOpacity: Float = 0.7f,
    bgZoom: Float = 1.5f,
    solidBgColor: Color = Color(0xFF121212),
    bgGradientStart: Color = Color.Black,
    bgGradientEnd: Color = Color.DarkGray,
    titleSize: Float = 32f,
    subtitleSize: Float = 14f,
    categorySize: Float = 10f,
    genresSize: Float = 10f,
    titleColor: Color = Color.White,
    fontFamily: FontFamily = FontFamily.Default,
    textAlign: TextAlign = TextAlign.Start,
    categoryAlign: TextAlign = TextAlign.Start,
    genresAlign: TextAlign = TextAlign.Start,
    titleLetterSpacing: Float = 0f,
    subtitleLetterSpacing: Float = 0f,
    categoryLetterSpacing: Float = 3f,
    genresLetterSpacing: Float = 1f,
    textPos: String = "bottom", // "top", "middle", "bottom"
    useGradientText: Boolean = false,
    gradientStart: Color = Color(0xFFE11D48),
    gradientEnd: Color = Color(0xFF0EA5E9),
    showText: Boolean = true,
    showDesc: Boolean = false,
    overview: String = "",
    descSize: Float = 12f,
    showCategoryLine: Boolean = true,
    applyFontToAll: Boolean = false,
    allowHardware: Boolean = true
) {
    val density = LocalDensity.current

    // Helper for synchronous rendering during export
    @Composable
    fun SmartImage(
        model: Any?,
        contentDescription: String?,
        modifier: Modifier = Modifier,
        contentScale: ContentScale = ContentScale.Crop,
        allowHardware: Boolean = true
    ) {
        when (model) {
            is Bitmap -> {
                Image(
                    bitmap = model.asImageBitmap(),
                    contentDescription = contentDescription,
                    modifier = modifier,
                    contentScale = contentScale
                )
            }
            is BitmapDrawable -> {
                Image(
                    bitmap = model.bitmap.asImageBitmap(),
                    contentDescription = contentDescription,
                    modifier = modifier,
                    contentScale = contentScale
                )
            }
            else -> {
                AsyncImage(
                    model = ImageRequest.Builder(LocalContext.current)
                        .data(model)
                        .allowHardware(allowHardware)
                        .build(),
                    contentDescription = contentDescription,
                    modifier = modifier,
                    contentScale = contentScale
                )
            }
        }
    }

    BoxWithConstraints(
        modifier = modifier
            .aspectRatio(aspectRatio)
            .background(Color.Black, RoundedCornerShape(cardCorner.dp))
            .clip(RoundedCornerShape(cardCorner.dp)),
        contentAlignment = Alignment.Center
    ) {
        val cardWidth = maxWidth
        val cardHeight = maxHeight
        val isPortrait = aspectRatio < 1f
        
        val outerPadding = cardWidth * 0.06f
        val innerPadding = cardWidth * 0.05f

    // --- LAYER 1: BACKGROUND ---
        Box(modifier = Modifier.fillMaxSize().clipToBounds()) {
            when (bgType) {
                "blur" -> {
                    blurredBitmap?.let {
                        Image(
                            bitmap = it.asImageBitmap(),
                            contentDescription = null,
                            modifier = Modifier
                                .fillMaxSize()
                                .graphicsLayer(scaleX = bgZoom, scaleY = bgZoom)
                                .graphicsLayer(alpha = bgOpacity),
                            contentScale = ContentScale.Crop
                        )
                    }
                }
                "solid" -> {
                    Box(modifier = Modifier
                        .fillMaxSize()
                        .graphicsLayer(alpha = bgOpacity)
                        .background(solidBgColor))
                }
                "gradient" -> {
                    Box(modifier = Modifier
                        .fillMaxSize()
                        .graphicsLayer(alpha = bgOpacity)
                        .background(Brush.verticalGradient(listOf(bgGradientStart, bgGradientEnd))))
                }
            }
        }

        // --- LAYER 2: GLASS CONTAINER (85%) ---
        Box(
            modifier = Modifier
                .fillMaxWidth(0.85f)
                .fillMaxHeight(0.85f)
                .background(Color.White.copy(alpha = 0.12f), RoundedCornerShape(windowCorner.dp))
                .border(1.dp, Color.White.copy(alpha = 0.2f), RoundedCornerShape(windowCorner.dp))
                .padding(outerPadding),
            contentAlignment = Alignment.TopCenter
        ) {
            Column(modifier = Modifier.fillMaxSize()) {
                // Poster Area
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .weight(if (isPortrait) 0.55f else 0.45f)
                        .background(Color.Black.copy(alpha = 0.4f), RoundedCornerShape(posterCorner.dp))
                        .clip(RoundedCornerShape(posterCorner.dp))
                        .border(1.dp, Color.White.copy(alpha = 0.1f), RoundedCornerShape(posterCorner.dp)),
                    contentAlignment = Alignment.Center
                ) {
                    imageModel?.let {
                        SmartImage(
                            model = it,
                            contentDescription = null,
                            modifier = Modifier
                                .fillMaxSize()
                                .graphicsLayer(
                                    scaleX = posterScale,
                                    scaleY = posterScale,
                                    translationX = with(density) { posterX.dp.toPx() },
                                    translationY = with(density) { posterY.dp.toPx() }
                                ),
                            contentScale = ContentScale.Crop,
                            allowHardware = allowHardware
                        )
                    }
                }

                // Text Section
                if (showText) {
                    Column(
                        modifier = Modifier
                            .weight(if (isPortrait) 0.45f else 0.55f)
                            .fillMaxWidth()
                            .padding(top = innerPadding),
                        verticalArrangement = when (textPos) {
                            "top" -> Arrangement.Top
                            "middle" -> Arrangement.Center
                            else -> Arrangement.Bottom
                        },
                        horizontalAlignment = when (textAlign) {
                            TextAlign.Center -> Alignment.CenterHorizontally
                            TextAlign.Right -> Alignment.End
                            else -> Alignment.Start
                        }
                    ) {
                        // Title
                        val titleStyle = if (useGradientText) {
                            TextStyle(
                                brush = Brush.linearGradient(listOf(gradientStart, gradientEnd)),
                                fontSize = titleSize.sp,
                                fontFamily = fontFamily,
                                fontWeight = FontWeight.Black,
                                textAlign = textAlign,
                                letterSpacing = titleLetterSpacing.sp
                            )
                        } else {
                            TextStyle(
                                color = titleColor,
                                fontSize = titleSize.sp,
                                fontFamily = fontFamily,
                                fontWeight = FontWeight.Black,
                                textAlign = textAlign,
                                letterSpacing = titleLetterSpacing.sp
                            )
                        }

                        Text(
                            text = title, // REMOVED forced lowercase
                            style = titleStyle,
                            modifier = Modifier.fillMaxWidth(),
                            lineHeight = (titleSize * 1.05).sp,
                            maxLines = 2,
                            overflow = TextOverflow.Ellipsis
                        )

                        // Subtitle
                        if (subtitle.isNotEmpty()) {
                            Text(
                                text = subtitle,
                                color = Color.White.copy(alpha = 0.4f),
                                fontSize = subtitleSize.sp,
                                fontWeight = FontWeight.Bold,
                                fontFamily = if (applyFontToAll) fontFamily else FontFamily.Default,
                                textAlign = textAlign,
                                modifier = Modifier.fillMaxWidth().padding(top = 2.dp),
                                letterSpacing = subtitleLetterSpacing.sp,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        }

                        Spacer(modifier = Modifier.height(cardHeight * 0.02f))

                        // Category Line
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = when (categoryAlign) {
                                TextAlign.Center -> Arrangement.Center
                                TextAlign.Right -> Arrangement.End
                                TextAlign.End -> Arrangement.End
                                else -> Arrangement.Start
                            }
                        ) {
                            // Show line on the LEFT if centered or aligned RIGHT/END
                            if (showCategoryLine && (categoryAlign == TextAlign.Center || categoryAlign == TextAlign.Right || categoryAlign == TextAlign.End)) {
                                Divider(modifier = Modifier.weight(1f), color = Color.White.copy(alpha = 0.2f), thickness = 1.dp)
                                Spacer(modifier = Modifier.width(12.dp))
                            }

                            Text(
                                text = category.uppercase(),
                                color = Color.White.copy(alpha = 0.6f),
                                fontSize = categorySize.sp,
                                fontWeight = FontWeight.Black,
                                fontFamily = if (applyFontToAll) fontFamily else FontFamily.Default,
                                letterSpacing = categoryLetterSpacing.sp,
                                textAlign = categoryAlign
                            )

                            // Show line on the RIGHT if centered or aligned LEFT/START
                            if (showCategoryLine && (categoryAlign == TextAlign.Center || categoryAlign == TextAlign.Left || categoryAlign == TextAlign.Start)) {
                                Spacer(modifier = Modifier.width(12.dp))
                                Divider(modifier = Modifier.weight(1f), color = Color.White.copy(alpha = 0.2f), thickness = 1.dp)
                            }
                        }

                        // Genres
                        if (genres.isNotEmpty()) {
                            Text(
                                text = genres, // REMOVED forced lowercase
                                color = Color.White.copy(alpha = 0.3f),
                                fontSize = genresSize.sp,
                                fontWeight = FontWeight.Bold,
                                fontFamily = if (applyFontToAll) fontFamily else FontFamily.Default,
                                textAlign = genresAlign,
                                letterSpacing = genresLetterSpacing.sp,
                                modifier = Modifier.fillMaxWidth().padding(top = 4.dp),
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        }
                        
                        // Overview
                        if (showDesc && overview.isNotEmpty()) {
                            Text(
                                text = overview,
                                color = Color.White.copy(alpha = 0.6f),
                                fontSize = descSize.sp,
                                fontWeight = FontWeight.Medium,
                                fontFamily = if (applyFontToAll) fontFamily else FontFamily.Default,
                                lineHeight = (descSize * 1.4).sp,
                                maxLines = if (isPortrait) 4 else 2,
                                overflow = TextOverflow.Ellipsis,
                                modifier = Modifier.padding(top = 8.dp)
                            )
                        }
                    }
                }
            }
        }
    }
}

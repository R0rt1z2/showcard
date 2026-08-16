package com.showcard.app.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.material3.Text

@Composable
fun ColorPickerDialog(
    title: String,
    initialColor: Color,
    onColorSelected: (Color) -> Unit,
    onDismiss: () -> Unit
) {
    var hsv by remember {
        val floatArray = FloatArray(3)
        android.graphics.Color.colorToHSV(
            android.graphics.Color.argb(
                (initialColor.alpha * 255).toInt(),
                (initialColor.red * 255).toInt(),
                (initialColor.green * 255).toInt(),
                (initialColor.blue * 255).toInt()
            ),
            floatArray
        )
        mutableStateOf(Triple(floatArray[0], floatArray[1], floatArray[2]))
    }

    val selectedColor = remember(hsv) {
        Color(android.graphics.Color.HSVToColor(floatArrayOf(hsv.first, hsv.second, hsv.third)))
    }

    var hexText by remember(selectedColor) {
        mutableStateOf(String.format("#%02X%02X%02X", (selectedColor.red * 255).toInt(), (selectedColor.green * 255).toInt(), (selectedColor.blue * 255).toInt()))
    }

    androidx.compose.ui.window.Dialog(onDismissRequest = onDismiss) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .background(Color(0xFF1A1A1A), RoundedCornerShape(28.dp))
                .border(1.dp, Color.White.copy(alpha = 0.1f), RoundedCornerShape(28.dp))
                .padding(24.dp)
        ) {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    title,
                    color = Color.White,
                    fontSize = 14.sp,
                    fontWeight = FontWeight.Black,
                    modifier = Modifier.padding(bottom = 20.dp)
                )

                // Saturation/Value Square
                Box(
                    modifier = Modifier
                        .size(200.dp)
                        .clip(RoundedCornerShape(12.dp))
                        .pointerInput(Unit) {
                            detectDragGestures { change, _ ->
                                val x = change.position.x.coerceIn(0f, size.width.toFloat())
                                val y = change.position.y.coerceIn(0f, size.height.toFloat())
                                hsv = hsv.copy(second = x / size.width, third = 1f - (y / size.height))
                            }
                        }
                        .pointerInput(Unit) {
                            detectTapGestures { offset ->
                                hsv = hsv.copy(second = offset.x / size.width, third = 1f - (offset.y / size.height))
                            }
                        }
                ) {
                    Canvas(modifier = Modifier.fillMaxSize()) {
                        drawRect(
                            brush = Brush.horizontalGradient(
                                colors = listOf(Color.White, Color.hsv(hsv.first, 1f, 1f))
                            )
                        )
                        drawRect(
                            brush = Brush.verticalGradient(
                                colors = listOf(Color.Transparent, Color.Black)
                            )
                        )
                        
                        val x = hsv.second * size.width
                        val y = (1f - hsv.third) * size.height
                        drawCircle(
                            color = if (hsv.third > 0.5f) Color.Black else Color.White,
                            radius = 6.dp.toPx(),
                            center = Offset(x, y),
                            style = Stroke(width = 2.dp.toPx())
                        )
                    }
                }

                Spacer(modifier = Modifier.height(20.dp))

                // Hue Slider
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(20.dp)
                        .clip(CircleShape)
                        .pointerInput(Unit) {
                            detectDragGestures { change, _ ->
                                val x = change.position.x.coerceIn(0f, size.width.toFloat())
                                hsv = hsv.copy(first = (x / size.width) * 360f)
                            }
                        }
                        .pointerInput(Unit) {
                            detectTapGestures { offset ->
                                hsv = hsv.copy(first = (offset.x / size.width) * 360f)
                            }
                        }
                ) {
                    Canvas(modifier = Modifier.fillMaxSize()) {
                        val colors = (0..360).map { Color.hsv(it.toFloat(), 1f, 1f) }
                        drawRect(brush = Brush.horizontalGradient(colors))
                        
                        val x = (hsv.first / 360f) * size.width
                        drawCircle(
                            color = Color.White,
                            radius = 8.dp.toPx(),
                            center = Offset(x, size.height / 2),
                            style = Stroke(width = 2.dp.toPx())
                        )
                    }
                }

                Spacer(modifier = Modifier.height(20.dp))

                // HEX Input
                BasicTextField(
                    value = hexText,
                    onValueChange = { newHex ->
                        if (newHex.length <= 7) {
                            hexText = newHex.uppercase()
                            try {
                                val parsed = Color(android.graphics.Color.parseColor(if (newHex.startsWith("#")) newHex else "#$newHex"))
                                val floatArray = FloatArray(3)
                                android.graphics.Color.colorToHSV(
                                    android.graphics.Color.argb(
                                        255,
                                        (parsed.red * 255).toInt(),
                                        (parsed.green * 255).toInt(),
                                        (parsed.blue * 255).toInt()
                                    ),
                                    floatArray
                                )
                                hsv = Triple(floatArray[0], floatArray[1], floatArray[2])
                            } catch (_: Exception) {}
                        }
                    },
                    textStyle = TextStyle(color = Color.White, fontSize = 16.sp, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center),
                    modifier = Modifier
                        .width(120.dp)
                        .background(Color.Black.copy(alpha = 0.3f), RoundedCornerShape(8.dp))
                        .border(1.dp, Color.White.copy(alpha = 0.1f), RoundedCornerShape(8.dp))
                        .padding(8.dp),
                    cursorBrush = SolidColor(Color.White),
                    keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Characters)
                )

                Spacer(modifier = Modifier.height(24.dp))

                // Color Preview and Confirm
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(
                        modifier = Modifier
                            .size(40.dp)
                            .clip(CircleShape)
                            .background(selectedColor)
                            .border(1.dp, Color.White.copy(alpha = 0.2f), CircleShape)
                    )

                    Row {
                        Text(
                            "CANCEL",
                            color = Color.White.copy(alpha = 0.5f),
                            modifier = Modifier
                                .clickable { onDismiss() }
                                .padding(12.dp),
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold
                        )
                        Text(
                            "SELECT",
                            color = Color.White,
                            modifier = Modifier
                                .clickable { onColorSelected(selectedColor) }
                                .padding(12.dp),
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Black
                        )
                    }
                }
            }
        }
    }
}

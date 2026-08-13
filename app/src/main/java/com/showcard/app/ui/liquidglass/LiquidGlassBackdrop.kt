package com.showcard.app.ui.liquidglass

import androidx.compose.runtime.Composable
import androidx.compose.runtime.ProvidableCompositionLocal
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import com.kyant.backdrop.Backdrop
import com.kyant.backdrop.backdrops.LayerBackdrop
import com.kyant.backdrop.backdrops.layerBackdrop
import com.kyant.backdrop.backdrops.rememberLayerBackdrop

val LocalLiquidGlassEnabled: ProvidableCompositionLocal<Boolean> = staticCompositionLocalOf { false }

@Composable
fun rememberAppBackdrop(): LayerBackdrop {
    return rememberLayerBackdrop {
        drawContent()
    }
}

fun Modifier.appBackdropHost(backdrop: LayerBackdrop): Modifier = this.then(
    Modifier.layerBackdrop(backdrop)
)

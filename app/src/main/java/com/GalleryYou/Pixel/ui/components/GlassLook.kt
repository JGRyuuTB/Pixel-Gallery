package com.GalleryYou.Pixel.ui.components

import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.waitForUpOrCancellation
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.drawOutline
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.PointerEventPass
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.unit.dp

/** Si la interfaz usa el aspecto Liquid Glass (botones, buscador, filtros, tarjetas) */
val LocalUiGlass = staticCompositionLocalOf { false }

/** Reflejo especular arriba y un aro brillante en el borde, como el borde de un cristal */
fun DrawScope.drawGlassHighlights(outline: Outline, width: Float, height: Float) {
    drawOutline(
        outline = outline,
        brush = Brush.verticalGradient(
            listOf(Color.White.copy(alpha = 0.12f), Color.Transparent),
            startY = 0f,
            endY = height * 0.55f,
        ),
    )
    drawOutline(
        outline = outline,
        brush = Brush.linearGradient(
            listOf(Color.White.copy(alpha = 0.50f), Color.White.copy(alpha = 0.05f), Color.White.copy(alpha = 0.28f)),
            start = Offset.Zero,
            end = Offset(width, height),
        ),
        style = Stroke(width = 0.9.dp.toPx()),
    )
}

/**
 * Aspecto Liquid Glass para botones y tarjetas: relleno translúcido, reflejo superior y aro de luz.
 * Si el cristal está desactivado dibuja un relleno sólido normal.
 */
@Composable
fun Modifier.glassLook(
    shape: Shape,
    tint: Color = MaterialTheme.colorScheme.surfaceContainerHigh,
    tintAlpha: Float = 0.58f,
    fallback: Color = tint,
    enabled: Boolean = LocalUiGlass.current,
): Modifier {
    if (!enabled) return this.background(fallback, shape)
    val strength = LocalGlassStrength.current
    val fillAlpha = if (tintAlpha >= 0.9f) tintAlpha else (tintAlpha * strength).coerceIn(0f, 0.9f)
    return this.drawWithContent {
        val outline = shape.createOutline(size, layoutDirection, this)
        drawOutline(outline, tint.copy(alpha = fillAlpha))
        drawContent()
        drawGlassHighlights(outline, size.width, size.height)
    }
}

/** Se hunde y rebota al pulsar, sin quitarle el toque al botón */
@Composable
fun Modifier.glassPress(): Modifier {
    var pressed by remember { mutableStateOf(false) }
    val scale by animateFloatAsState(
        targetValue = if (pressed) 0.92f else 1f,
        animationSpec = spring(dampingRatio = Spring.DampingRatioMediumBouncy, stiffness = Spring.StiffnessMedium),
        label = "glassPress",
    )
    return this
        .graphicsLayer {
            scaleX = scale
            scaleY = scale
        }
        .pointerInput(Unit) {
            awaitEachGesture {
                awaitFirstDown(requireUnconsumed = false, pass = PointerEventPass.Initial)
                pressed = true
                waitForUpOrCancellation(PointerEventPass.Initial)
                pressed = false
            }
        }
}

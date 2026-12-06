@file:OptIn(ExperimentalMaterial3ExpressiveApi::class)

package com.GalleryYou.Pixel.ui.components

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.material3.ExperimentalMaterial3ExpressiveApi
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialShapes
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.unit.Dp
import androidx.graphics.shapes.Morph
import androidx.graphics.shapes.RoundedPolygon

/** Formas de Material 3 Expressive que usan los botones (las mismas del indicador de carga) */
enum class BtnShape {
    Circle,
    Square,
    Cookie6,
    Cookie9,
    Sunny,
    Clover4,
    SoftBurst,
    ;

    fun polygon(): RoundedPolygon = when (this) {
        Circle -> MaterialShapes.Circle
        Square -> MaterialShapes.Square
        Cookie6 -> MaterialShapes.Cookie6Sided
        Cookie9 -> MaterialShapes.Cookie9Sided
        Sunny -> MaterialShapes.Sunny
        Clover4 -> MaterialShapes.Clover4Leaf
        SoftBurst -> MaterialShapes.SoftBurst
    }
}

/** Devuelve una forma que se transforma con un morph cada vez que cambia [target] */
@Composable
fun rememberMorphedShape(target: BtnShape, animate: Boolean = true): Shape {
    var from by remember { mutableStateOf(target) }
    var to by remember { mutableStateOf(target) }
    val progress = remember { Animatable(1f) }
    LaunchedEffect(target) {
        if (target != to) {
            from = to
            to = target
            if (animate) {
                progress.snapTo(0f)
                progress.animateTo(1f, spring(dampingRatio = 0.75f, stiffness = 450f))
            } else {
                progress.snapTo(1f)
            }
        }
    }
    val morph = remember(from, to) { Morph(from.polygon(), to.polygon()) }
    val p = progress.value
    return remember(morph, p) { MorphPolygonShape(morph, p) }
}

/**
 * Botón con forma de Material 3 Expressive: cambia de forma (morph) al activarse
 * o al pulsarlo y rebota con un resorte.
 */
@Composable
fun ShapeButton(
    onClick: () -> Unit,
    size: Dp,
    shape: BtnShape,
    pressedShape: BtnShape,
    containerColor: Color,
    contentColor: Color,
    animations: Boolean,
    content: @Composable () -> Unit,
) {
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val sc by animateFloatAsState(
        targetValue = if (pressed && animations) 0.9f else 1f,
        animationSpec = spring(dampingRatio = 0.45f, stiffness = 600f),
        label = "shapePress",
    )
    val morphed = rememberMorphedShape(if (pressed) pressedShape else shape, animations)
    Box(
        modifier = Modifier
            .size(size)
            .graphicsLayer {
                scaleX = sc
                scaleY = sc
            }
            .clip(morphed)
            .background(containerColor)
            .clickable(interactionSource = interaction, indication = null, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        CompositionLocalProvider(LocalContentColor provides contentColor) { content() }
    }
}

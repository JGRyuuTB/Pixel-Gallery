package com.GalleryYou.Pixel.ui.components

import androidx.compose.runtime.staticCompositionLocalOf

/** Mostrar la duración escrita en las insignias de las miniaturas de vídeo */
val LocalShowDuration = staticCompositionLocalOf { true }

/** Intensidad del cristal (1 = normal); multiplica la opacidad del tinte del Liquid Glass */
val LocalGlassStrength = staticCompositionLocalOf { 1f }

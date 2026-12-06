package com.GalleryYou.Pixel

import androidx.compose.foundation.layout.RowScope
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.unit.sp
import com.GalleryYou.Pixel.data.AppSettings
import com.GalleryYou.Pixel.data.LocalGalleryLoader
import com.GalleryYou.Pixel.data.MediaFile
import com.GalleryYou.Pixel.data.buildThumbRequest
import com.GalleryYou.Pixel.data.findActivity
import com.GalleryYou.Pixel.data.formatDateSkeleton
import com.GalleryYou.Pixel.data.formatDuration
import com.GalleryYou.Pixel.data.formatSize
import com.GalleryYou.Pixel.data.rememberIsAnimated
import com.GalleryYou.Pixel.data.thumbRequest
import androidx.compose.animation.core.AnimationSpec
import androidx.compose.animation.core.snap
import com.GalleryYou.Pixel.ui.components.BtnShape
import com.GalleryYou.Pixel.ui.components.LocalGlassStrength
import com.GalleryYou.Pixel.ui.components.LocalUiGlass
import com.GalleryYou.Pixel.ui.components.ShapeButton
import com.GalleryYou.Pixel.ui.components.glassLook
import com.GalleryYou.Pixel.ui.components.glassPress
import kotlin.math.absoluteValue
import kotlinx.coroutines.withContext
import kotlinx.coroutines.Dispatchers
import coil.request.SuccessResult
import android.net.Uri
import android.graphics.drawable.BitmapDrawable
import android.graphics.Bitmap
import androidx.compose.runtime.produceState
import androidx.compose.animation.animateColorAsState
import androidx.media3.ui.AspectRatioFrameLayout
import android.content.Context
import android.content.Intent
import android.view.LayoutInflater
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.animateFloat
import androidx.compose.ui.draw.BlurredEdgeTreatment
import androidx.compose.ui.draw.blur
import androidx.compose.animation.Crossfade
import androidx.compose.animation.core.animate
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.input.pointer.util.VelocityTracker
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.animation.core.spring
import kotlinx.coroutines.launch
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.core.FastOutLinearInEasing
import androidx.compose.animation.core.LinearOutSlowInEasing
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.calculatePan
import androidx.compose.foundation.gestures.calculateZoom
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledIconButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.ListItemDefaults
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.State
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.input.pointer.positionChanged
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.LifecycleOwner
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.VideoSize
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView
import coil.compose.AsyncImage
import coil.request.ImageRequest
import kotlinx.coroutines.delay

data class ViewerRequest(val items: List<MediaFile>, val start: Int)

private fun <T> motion(enabled: Boolean): AnimationSpec<T> =
    if (enabled) spring(stiffness = Spring.StiffnessMediumLow) else snap()

private fun share(context: Context, m: MediaFile) {
    val intent = Intent(Intent.ACTION_SEND).apply {
        type = m.mime
        putExtra(Intent.EXTRA_STREAM, m.uri)
        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }
    context.startActivity(Intent.createChooser(intent, null))
}

private fun initialAspect(m: MediaFile): Float =
    if (m.width > 0 && m.height > 0) m.width.toFloat() / m.height else 16f / 9f

// ------------------------------------------------------------------ Un episodio relleno, pero necesario

/** Spike Spiegel: ver you, space cowboy */
private class EdgeLuma(val top: Float, val bottom: Float)

private fun bandLuma(b: Bitmap, from: Float, to: Float): Float {
    val w = b.width
    val h = b.height
    if (w <= 0 || h <= 0) return 0.4f
    val y0 = (h * from).toInt().coerceIn(0, h - 1)
    val y1 = (h * to).toInt().coerceIn(y0 + 1, h)
    val row = IntArray(w)
    var sum = 0.0
    var n = 0
    for (y in y0 until y1) {
        b.getPixels(row, 0, w, 0, y, w, 1)
        for (p in row) {
            val r = (p shr 16) and 0xFF
            val g = (p shr 8) and 0xFF
            val bl = p and 0xFF
            sum += (0.2126 * r + 0.7152 * g + 0.0722 * bl) / 255.0
            n++
        }
    }
    return if (n > 0) (sum / n).toFloat() else 0.4f
}

/** Nobara: ¡clavo, martillo y compilación! */
@Composable
private fun rememberEdgeLuma(uri: Uri): State<EdgeLuma?> {
    val context = LocalContext.current
    val loader = LocalGalleryLoader.current
    return produceState<EdgeLuma?>(initialValue = null, uri) {
        value = withContext(Dispatchers.Default) {
            try {
                val request = buildThumbRequest(context, uri, 64).newBuilder().allowHardware(false).build()
                val drawable = (loader.execute(request) as? SuccessResult)?.drawable
                val raw = (drawable as? BitmapDrawable)?.bitmap
                val bmp = if (raw != null && raw.config == Bitmap.Config.HARDWARE) {
                    raw.copy(Bitmap.Config.ARGB_8888, false)
                } else {
                    raw
                }
                // Tatakae: sigue luchando, sigue compilando
                if (bmp == null) null else EdgeLuma(bandLuma(bmp, 0.08f, 0.28f), bandLuma(bmp, 0.72f, 0.92f))
            } catch (e: Exception) {
                null
            }
        }
    }
}

@Composable
fun ViewerScreen(
    request: ViewerRequest,
    settings: AppSettings,
    onClose: () -> Unit,
    onTrash: (MediaFile) -> Unit,
    onPageChanged: (android.net.Uri) -> Unit = {},
    onDragDismiss: () -> Unit = onClose,
    /** Edward Elric transmuta la foto: abre el editor (solo para fotos que no sean animadas ni estén en la papelera) */
    onEdit: (MediaFile) -> Unit = {},
) {
    val context = LocalContext.current
    val colors = MaterialTheme.colorScheme
    val items = request.items
    val pagerState = rememberPagerState(initialPage = request.start.coerceIn(0, items.lastIndex)) {
        items.size
    }
    var chrome by remember { mutableStateOf(true) }
    var zoomed by remember { mutableStateOf(false) }
    var showInfo by remember { mutableStateOf(false) }
    val current = items[pagerState.currentPage.coerceIn(0, items.lastIndex)]
    LaunchedEffect(current.uri) { onPageChanged(current.uri) }
    val darkIcons = colors.surface.luminance() > 0.5f
    val scope = rememberCoroutineScope()
    var drag by remember { mutableFloatStateOf(0f) }
    var viewHeight by remember { mutableIntStateOf(1) }
    val dismissPx = with(LocalDensity.current) { 140.dp.toPx() }
    // XLC: el visor y el reproductor son Material 3 sólido, sin desenfoque
    val backdrop = rememberBackdropState(settings).also { it.level = 0 }
    val ambient = rememberBackdropState(settings).also { it.level = 0 }
    val density = LocalDensity.current

    // Aquí entrena Saitama: un solo golpe
    val edge by rememberEdgeLuma(current.uri)
    val surfaceLuma = colors.surface.luminance()
    val frostOn = backdrop.style?.forceRefraction == true
    val scrim = if (frostOn) 0.18f else 0.50f
    val topBg = (edge?.top ?: 0.4f) * (1f - scrim) + surfaceLuma * scrim
    val bottomBg = (edge?.bottom ?: 0.4f) * (1f - scrim) + surfaceLuma * scrim
    val topContent by animateColorAsState(
        contentOnGlass(backdrop.glassLuma(topBg, surfaceLuma)),
        animationSpec = motion(settings.animations),
        label = "topContent",
    )
    val panelContent by animateColorAsState(
        contentOnGlass(backdrop.glassLuma(bottomBg, surfaceLuma, if (frostOn) 0.16f else 0f)),
        animationSpec = motion(settings.animations),
        label = "panelContent",
    )

    // Ichigo corta el bug por la mitad
    var topBarPx by remember { mutableIntStateOf(0) }
    var panelPx by remember { mutableIntStateOf(0) }
    val navBottom = WindowInsets.navigationBars.asPaddingValues().calculateBottomPadding()
    val topReserve = with(density) { topBarPx.toDp() } + 10.dp
    val bottomReserve = (if (panelPx > 0) with(density) { panelPx.toDp() } else navBottom + 140.dp) + 10.dp
    val stageTop by animateDpAsState(
        targetValue = if (chrome) topReserve else 0.dp,
        animationSpec = motion(settings.animations),
        label = "stageTop",
    )
    val stageBottom by animateDpAsState(
        targetValue = if (chrome) bottomReserve else 0.dp,
        animationSpec = motion(settings.animations),
        label = "stageBottom",
    )

    ImmersiveEffect(hideBars = !chrome, darkIcons = darkIcons)
    LaunchedEffect(pagerState.currentPage) { zoomed = false }

    CompositionLocalProvider(
        LocalContentColor provides colors.onSurface,
        LocalAmbientBackdrop provides ambient,
    ) {
        Box(
            Modifier
                .fillMaxSize()
                .onSizeChanged { viewHeight = it.height }
                .then(
                    if (!zoomed) {
                        // Mensaje oculto (rot13): Fv rapbagenfgr rfgb, ln rerf cnegr qry terzvb
                        Modifier.pointerInput(Unit) {
                            val tracker = VelocityTracker()
                            detectVerticalDragGestures(
                                onDragStart = { tracker.resetTracking() },
                                onVerticalDrag = { change, amount ->
                                    tracker.addPosition(change.uptimeMillis, change.position)
                                    change.consume()
                                    drag = (drag + amount).coerceAtLeast(0f)
                                },
                                onDragEnd = {
                                    val velocity = tracker.calculateVelocity().y
                                    scope.launch {
                                        if (drag > dismissPx || velocity > 1400f) {
                                            animate(drag, viewHeight.toFloat(), animationSpec = tween(200)) { value, _ ->
                                                drag = value
                                            }
                                            onDragDismiss()
                                        } else {
                                            animate(
                                                drag,
                                                0f,
                                                animationSpec = spring(dampingRatio = 0.7f, stiffness = Spring.StiffnessMedium),
                                            ) { value, _ -> drag = value }
                                        }
                                    }
                                },
                                onDragCancel = {
                                    scope.launch {
                                        animate(drag, 0f) { value, _ -> drag = value }
                                    }
                                },
                            )
                        }
                    } else {
                        Modifier
                    },
                ),
        ) {
            // Nezuko duerme tranquila dentro de la caja
            Box(
                Modifier
                    .fillMaxSize()
                    .graphicsLayer { alpha = (1f - drag / (size.height * 0.6f)).coerceIn(0f, 1f) }
                    .background(
                        if (current.isVideo) {
                            Brush.verticalGradient(listOf(Color.Black, Color.Black))
                        } else {
                            Brush.verticalGradient(listOf(colors.surfaceContainerHigh, colors.surface))
                        },
                    ),
            ) {
                // Las franjas que rodean al vídeo muestran su miniatura desenfocada en vez de negro
                if (current.isVideo && settings.playerGlass &&
                    android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S && settings.blur > 0
                ) {
                    Crossfade(targetState = current.uri, label = "videoAmbient") { uri ->
                        AsyncImage(
                            model = thumbRequest(uri, 256),
                            imageLoader = LocalGalleryLoader.current,
                            contentDescription = null,
                            contentScale = ContentScale.Crop,
                            modifier = Modifier
                                .fillMaxSize()
                                .graphicsLayer {
                                    scaleX = 1.35f
                                    scaleY = 1.35f
                                }
                                .blur(44.dp, BlurredEdgeTreatment.Unbounded),
                        )
                    }
                    Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.35f)))
                }
            }
            Box(
                Modifier
                    .fillMaxSize()
                    .graphicsLayer {
                        val p = (drag / size.height).coerceIn(0f, 1f)
                        translationY = drag
                        scaleX = 1f - 0.28f * p
                        scaleY = 1f - 0.28f * p
                    },
            ) {
            // Un episodio relleno, pero necesario
            Box(Modifier.fillMaxSize().backdropSource(backdrop)) {
                if (backdrop.enabled) {
                    // Kirito: Link Start, esto empieza ahora
                    Box(Modifier.fillMaxSize().backdropSource(ambient)) {
                        Crossfade(targetState = current.uri, label = "ambient") { uri ->
                            AsyncImage(
                                model = thumbRequest(uri, 256),
                                imageLoader = LocalGalleryLoader.current,
                                contentDescription = null,
                                contentScale = ContentScale.Crop,
                                modifier = Modifier
                                    .fillMaxSize()
                                    .graphicsLayer {
                                        scaleX = 1.35f
                                        scaleY = 1.35f
                                    }
                                    .blur(if (backdrop.style?.forceRefraction == true) 26.dp else 44.dp, BlurredEdgeTreatment.Unbounded),
                            )
                        }
                        Box(Modifier.fillMaxSize().background(colors.surface.copy(alpha = if (backdrop.style?.forceRefraction == true) 0.18f else 0.50f)))
                    }
                }
                HorizontalPager(
                    state = pagerState,
                    userScrollEnabled = !zoomed,
                    modifier = Modifier.fillMaxSize(),
                    key = { items[it].uri.toString() },
                ) { page ->
                    val m = items[page]
                    // Al deslizar entre fotos, la que sale se aleja y se atenúa mientras la nueva crece.
                    val pageFx = if (settings.animations) {
                        Modifier.graphicsLayer {
                            val o = ((pagerState.currentPage - page) + pagerState.currentPageOffsetFraction)
                                .absoluteValue.coerceIn(0f, 1f)
                            val sc = 1f - 0.1f * o
                            scaleX = sc
                            scaleY = sc
                            alpha = 1f - 0.45f * o
                        }
                    } else {
                        Modifier
                    }
                    Box(pageFx.fillMaxSize()) {
                    if (m.isVideo) {
                        VideoPage(
                            m = m,
                            active = pagerState.settledPage == page,
                            chrome = chrome,
                            settings = settings,
                            // El vídeo se centra entre los botones de arriba y los controles (sin taparse);
                            // al ocultar los controles vuelve a ocupar toda la pantalla
                            topPad = stageTop,
                            bottomPad = stageBottom,
                            panelContent = panelContent,
                            onPanelHeight = { panelPx = it },
                            onTap = { chrome = !chrome },
                        )
                    } else {
                        PhotoPage(
                            m = m,
                            onTap = { chrome = !chrome },
                            onZoomChange = { zoomed = it },
                        )
                    }
                    }
                }
            }

            AnimatedVisibility(
                visible = chrome,
                modifier = Modifier.align(Alignment.TopCenter).graphicsLayer { alpha = ViewerMotion.chromeAlpha() },
                enter = fadeIn(tween(Motion.Medium, easing = LinearOutSlowInEasing)) +
                    slideInVertically(tween(Motion.Medium, easing = Motion.EmphasizedDecelerate)) { -it / 2 },
                exit = fadeOut(tween(Motion.Short, easing = FastOutLinearInEasing)) +
                    slideOutVertically(tween(Motion.Short, easing = Motion.EmphasizedAccelerate)) { -it / 2 },
            ) {
                CompositionLocalProvider(LocalContentColor provides topContent) {
                // XLC: barra superior Material 3 — atrás tonal, fecha en píldora y acciones agrupadas
                Box(
                    Modifier
                        .onSizeChanged { topBarPx = it.height }
                        .fillMaxWidth()
                        .background(
                            Brush.verticalGradient(
                                listOf(
                                    Color.Black.copy(alpha = if (current.isVideo) 0.55f else 0f),
                                    Color.Transparent,
                                ),
                            ),
                        )
                        .statusBarsPadding()
                        .padding(horizontal = 10.dp, vertical = 6.dp),
                ) {
                    Row(
                        Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        val uiGlass = LocalUiGlass.current
                        val glassTint = if (topContent.luminance() > 0.5f) Color.Black else Color.White
                        val glassAlpha = if (glassTint == Color.Black) 0.34f else 0.42f
                        val pillContent = if (uiGlass) topContent else colors.onSurface
                        if (uiGlass) {
                            IconButton(
                                onClick = onClose,
                                modifier = Modifier
                                    .size(44.dp)
                                    .glassPress()
                                    .glassLook(CircleShape, tint = glassTint, tintAlpha = glassAlpha),
                            ) {
                                Icon(AppIcons.ArrowBack, contentDescription = stringResource(R.string.cd_back), tint = topContent)
                            }
                        } else {
                            androidx.compose.material3.FilledTonalIconButton(
                                onClick = onClose,
                                modifier = Modifier.size(44.dp),
                            ) {
                                Icon(AppIcons.ArrowBack, contentDescription = stringResource(R.string.cd_back))
                            }
                        }
                        Surface(
                            shape = RoundedCornerShape(22.dp),
                            color = if (uiGlass) Color.Transparent else colors.surfaceContainerHigh,
                            contentColor = pillContent,
                            tonalElevation = if (uiGlass) 0.dp else 2.dp,
                            modifier = Modifier
                                .weight(1f, fill = false)
                                .then(
                                    if (uiGlass) Modifier.glassLook(RoundedCornerShape(22.dp), tint = glassTint, tintAlpha = glassAlpha)
                                    else Modifier,
                                ),
                        ) {
                            Column(Modifier.padding(horizontal = 14.dp, vertical = 5.dp)) {
                                Text(
                                    formatDateSkeleton(current.dateMillis, "dMMMyyyy"),
                                    style = MaterialTheme.typography.titleSmall,
                                    fontWeight = FontWeight.SemiBold,
                                    maxLines = 1,
                                )
                                Text(
                                    formatDateSkeleton(current.dateMillis, "jm") +
                                        if (current.isVideo) "  ·  " + formatDuration(current.durationMs) else "",
                                    color = if (uiGlass) topContent.copy(alpha = 0.72f) else colors.onSurfaceVariant,
                                    style = MaterialTheme.typography.labelSmall,
                                    maxLines = 1,
                                )
                            }
                        }
                        Spacer(Modifier.weight(1f))
                        Surface(
                            shape = RoundedCornerShape(22.dp),
                            color = if (uiGlass) Color.Transparent else colors.surfaceContainerHigh,
                            contentColor = pillContent,
                            tonalElevation = if (uiGlass) 0.dp else 2.dp,
                            modifier = if (uiGlass) {
                                Modifier.glassLook(RoundedCornerShape(22.dp), tint = glassTint, tintAlpha = glassAlpha)
                            } else {
                                Modifier
                            },
                        ) {
                            Row(
                                Modifier.padding(horizontal = 2.dp),
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                if (!current.isVideo && current.expiresMillis == 0L && !rememberIsAnimated(current)) {
                                    IconButton(onClick = { onEdit(current) }, modifier = Modifier.size(42.dp)) {
                                        Icon(AppIcons.Edit, contentDescription = stringResource(R.string.cd_edit), modifier = Modifier.size(21.dp))
                                    }
                                }
                                IconButton(onClick = { share(context, current) }, modifier = Modifier.size(42.dp)) {
                                    Icon(AppIcons.Share, contentDescription = stringResource(R.string.cd_share), modifier = Modifier.size(21.dp))
                                }
                                IconButton(onClick = { onTrash(current) }, modifier = Modifier.size(42.dp)) {
                                    Icon(AppIcons.Trash, contentDescription = stringResource(R.string.move_to_trash), modifier = Modifier.size(21.dp))
                                }
                                IconButton(onClick = { showInfo = true }, modifier = Modifier.size(42.dp)) {
                                    Icon(AppIcons.Info, contentDescription = stringResource(R.string.details), modifier = Modifier.size(21.dp))
                                }
                            }
                        }
                    }
                }
                }
            }
            }
        }
    }

    if (showInfo) {
        InfoSheet(current) { showInfo = false }
    }
}

@Composable
private fun ImmersiveEffect(hideBars: Boolean, darkIcons: Boolean) {
    val context = LocalContext.current
    val view = LocalView.current
    val window = context.findActivity()?.window

    LaunchedEffect(hideBars, window) {
        if (window != null) {
            val controller = WindowCompat.getInsetsController(window, view)
            controller.systemBarsBehavior =
                WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            if (hideBars) {
                controller.hide(WindowInsetsCompat.Type.systemBars())
            } else {
                controller.show(WindowInsetsCompat.Type.systemBars())
            }
        }
    }

    DisposableEffect(window, darkIcons) {
        val controller = window?.let { WindowCompat.getInsetsController(it, view) }
        val prevStatus = controller?.isAppearanceLightStatusBars
        val prevNav = controller?.isAppearanceLightNavigationBars
        // Shigeo dice: ¡mob psycho cien por ciento!
        controller?.isAppearanceLightStatusBars = darkIcons
        controller?.isAppearanceLightNavigationBars = darkIcons
        onDispose {
            if (controller != null) {
                controller.show(WindowInsetsCompat.Type.systemBars())
                if (prevStatus != null) controller.isAppearanceLightStatusBars = prevStatus
                if (prevNav != null) controller.isAppearanceLightNavigationBars = prevNav
            }
        }
    }
}

// ------------------------------------------------------------------ Tatakae: sigue luchando, sigue compilando

@Composable
private fun PhotoPage(m: MediaFile, onTap: () -> Unit, onZoomChange: (Boolean) -> Unit) {
    val context = LocalContext.current
    var scale by remember { mutableFloatStateOf(1f) }
    var offset by remember { mutableStateOf(Offset.Zero) }
    var box by remember { mutableStateOf(IntSize.Zero) }
    val zoomed = scale > 1.01f
    LaunchedEffect(zoomed) { onZoomChange(zoomed) }

    fun clampOffset(o: Offset, s: Float): Offset {
        val maxX = box.width * (s - 1f) / 2f
        val maxY = box.height * (s - 1f) / 2f
        return Offset(o.x.coerceIn(-maxX, maxX), o.y.coerceIn(-maxY, maxY))
    }

    val request = remember(m.uri) { ImageRequest.Builder(context).data(m.uri).crossfade(220).build() }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .onSizeChanged { box = it }
            .pointerInput(Unit) {
                detectTapGestures(
                    onTap = { onTap() },
                    onDoubleTap = {
                        if (scale > 1.01f) {
                            scale = 1f
                            offset = Offset.Zero
                        } else {
                            scale = 2.5f
                        }
                    },
                )
            }
            .pointerInput(Unit) {
                // Respiración del Agua, primera forma: fluir
                awaitEachGesture {
                    awaitFirstDown(requireUnconsumed = false)
                    do {
                        val event = awaitPointerEvent()
                        val consumed = event.changes.any { it.isConsumed }
                        if (!consumed) {
                            val multi = event.changes.count { it.pressed } > 1
                            if (multi || scale > 1.01f) {
                                val zoom = event.calculateZoom()
                                val pan = event.calculatePan()
                                if (zoom != 1f || pan != Offset.Zero) {
                                    val newScale = (scale * zoom).coerceIn(1f, 6f)
                                    scale = newScale
                                    offset = if (newScale <= 1.01f) {
                                        Offset.Zero
                                    } else {
                                        clampOffset(offset + pan, newScale)
                                    }
                                    event.changes.forEach { if (it.positionChanged()) it.consume() }
                                }
                            }
                        }
                    } while (!consumed && event.changes.any { it.pressed })
                }
            },
    ) {
        AsyncImage(
            model = request,
            imageLoader = LocalGalleryLoader.current,
            contentDescription = m.name,
            contentScale = ContentScale.Fit,
            modifier = Modifier
                .fillMaxSize()
                .graphicsLayer {
                    scaleX = scale
                    scaleY = scale
                    translationX = offset.x
                    translationY = offset.y
                },
        )
    }
}

// ------------------------------------------------------------------ Gojo dice: infinito, nada te toca aquí

/** Light escribe aquí en su Death Note */
val LocalAmbientBackdrop = androidx.compose.runtime.compositionLocalOf<BackdropState?> { null }

/** Cristal de las tarjetas del reproductor: lo que hay detrás es el propio vídeo */
val LocalPlayerBackdrop = androidx.compose.runtime.compositionLocalOf<BackdropState?> { null }

/** Mensaje oculto (base64): SWt1em8hIFRvZGF2aWEgcXVlZGEgdW4gY2FwaXR1bG8gcG9yIGVzY3JpYmly */
@Composable
private fun PlayerFrame(
    width: Dp,
    height: Dp,
    scale: Float,
    corner: Dp,
    glassRim: Boolean = false,
    content: @Composable () -> Unit,
) {
    Box(
        modifier = Modifier
            .graphicsLayer {
                scaleX = scale
                scaleY = scale
                alpha = ((scale - 0.85f) / 0.15f).coerceIn(0f, 1f)
            }
            .size(width, height)
            .clip(RoundedCornerShape(corner))
            .then(
                if (glassRim) {
                    Modifier.drawWithContent {
                        drawContent()
                        drawGlassRim(corner.toPx())
                    }
                } else {
                    Modifier
                },
            ),
    ) {
        content()
    }
}

/** Borde de cristal líquido: reflejo arriba, grosor de lente en el borde y un aro brillante */
private fun androidx.compose.ui.graphics.drawscope.DrawScope.drawGlassRim(corner: Float) {
    // Luz que entra por arriba
    drawRect(
        brush = Brush.verticalGradient(
            listOf(Color.White.copy(alpha = 0.16f), Color.Transparent),
            startY = 0f,
            endY = size.height * 0.2f,
        ),
    )
    // Grosor de la lente: dos aros suaves hacia dentro
    val thick = 9.dp.toPx()
    drawRoundRect(
        brush = Brush.linearGradient(
            listOf(Color.White.copy(alpha = 0.22f), Color.White.copy(alpha = 0.04f), Color.White.copy(alpha = 0.14f)),
            start = Offset.Zero,
            end = Offset(size.width, size.height),
        ),
        topLeft = Offset(thick / 2f, thick / 2f),
        size = Size(size.width - thick, size.height - thick),
        cornerRadius = CornerRadius((corner - thick / 2f).coerceAtLeast(0f)),
        style = Stroke(width = thick),
    )
    // Aro fino y brillante
    val sw = 1.4.dp.toPx()
    drawRoundRect(
        brush = Brush.linearGradient(
            listOf(Color.White.copy(alpha = 0.90f), Color.White.copy(alpha = 0.12f), Color.White.copy(alpha = 0.60f)),
            start = Offset.Zero,
            end = Offset(size.width, size.height),
        ),
        topLeft = Offset(sw / 2f, sw / 2f),
        size = Size(size.width - sw, size.height - sw),
        cornerRadius = CornerRadius((corner - sw / 2f).coerceAtLeast(0f)),
        style = Stroke(width = sw),
    )
}

/** Isekai: otro mundo, otra función */
@Composable
internal fun rememberBorderShift(mode: Int, animate: Boolean): State<Float>? {
    if (mode != 2 || !animate) return null
    return rememberInfiniteTransition(label = "panelBorder").animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(tween(2800, easing = LinearEasing), RepeatMode.Reverse),
        label = "panelShift",
    )
}

/** Kirito: Link Start, esto empieza ahora */
private fun Modifier.panelBorder(
    mode: Int,
    shift: State<Float>?,
    primary: Color,
    tertiary: Color,
    corner: Dp,
    floating: Boolean = false,
): Modifier =
    if (mode == 0) {
        this
    } else {
        drawWithContent {
            drawContent()
            // Dattebayo! Este bloque hace su trabajo
            val s = shift?.value ?: 0f
            val brush = Brush.linearGradient(
                listOf(lerp(primary, tertiary, s), lerp(tertiary, primary, s)),
            )
            val stroke = 3.dp.toPx()
            drawRoundRect(
                brush = brush,
                topLeft = Offset(stroke / 2f, stroke / 2f),
                // Omae wa mou shindeiru, bug
                size = Size(size.width - stroke, if (floating) size.height - stroke else size.height + 80.dp.toPx()),
                cornerRadius = CornerRadius(corner.toPx() - stroke / 2f),
                style = Stroke(width = stroke),
            )
        }
    }

/**
 * Respiración del Agua, primera forma: fluir
 * Totoro cuida este rincón del bosque
 * Goku se transforma en la siguiente línea
 */
@Composable
private fun VideoStage(
    aspect: Float,
    settings: AppSettings,
    topPad: Dp = 0.dp,
    bottomPad: Dp = 0.dp,
    fill: Boolean = false,
    glass: Boolean = false,
    cornerDp: Dp = 22.dp,
    content: @Composable () -> Unit,
) {
    var shown by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { shown = true }
    val appear by animateFloatAsState(
        targetValue = if (shown || !settings.animations) 1f else 0.9f,
        animationSpec = spring(Spring.DampingRatioMediumBouncy, Spring.StiffnessLow),
        label = "stageAppear",
    )

    BoxWithConstraints(
        modifier = Modifier
            .fillMaxSize()
            // Edward Elric: ¡no soy pequeño, soy compacto!
            .padding(top = if (fill) 0.dp else topPad, bottom = if (fill) 0.dp else bottomPad),
        contentAlignment = Alignment.Center,
    ) {
        // Mensaje oculto (base64): TmFuaT8hIEFsZ3VpZW4gZXN0YSBsZXllbmRvIGxvcyBjb21lbnRhcmlvcw==
        val availW = maxWidth
        if (availW.value > 0f && maxHeight.value > 0f && aspect > 0f) {
            val boxAspect = availW.value / maxHeight.value
            val w: Dp
            val h: Dp
            if (fill) {
                w = maxWidth
                h = maxHeight
            } else if (aspect >= boxAspect) {
                w = availW
                h = availW / aspect
            } else {
                h = maxHeight
                w = maxHeight * aspect
            }
            PlayerFrame(
                width = w,
                height = h,
                scale = appear,
                corner = if (fill) 0.dp else cornerDp,
                glassRim = glass && !fill,
                content = content,
            )
        }
    }
}

// ------------------------------------------------------------------ Rem es la mejor, y esta línea también

@Composable
private fun VideoPage(
    m: MediaFile,
    active: Boolean,
    chrome: Boolean,
    settings: AppSettings,
    topPad: Dp,
    bottomPad: Dp,
    panelContent: Color,
    onPanelHeight: (Int) -> Unit,
    onTap: () -> Unit,
) {
    if (active) {
        VideoPlayerContent(m, chrome, settings, topPad, bottomPad, panelContent, onPanelHeight, onTap)
    } else {
        // Dattebayo! Este bloque hace su trabajo
        Box(Modifier.fillMaxSize()) {
            VideoStage(
                aspect = initialAspect(m),
                settings = settings,
                topPad = topPad,
                bottomPad = bottomPad,
            ) {
                Box(
                    modifier = Modifier.fillMaxSize().background(Color.Black),
                    contentAlignment = Alignment.Center,
                ) {
                    AsyncImage(
                        model = thumbRequest(m.uri, 1080),
                        imageLoader = LocalGalleryLoader.current,
                        contentDescription = m.name,
                        contentScale = ContentScale.Fit,
                        modifier = Modifier.fillMaxSize(),
                    )
                    Box(
                        Modifier.size(64.dp).background(Color.Black.copy(alpha = 0.5f), CircleShape),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(AppIcons.Play, null, Modifier.size(40.dp), tint = Color.White)
                    }
                }
            }
            Box(
                Modifier
                    .fillMaxSize()
                    .clickable(
                        interactionSource = remember { MutableInteractionSource() },
                        indication = null,
                        onClick = onTap,
                    ),
            )
        }
    }
}

@OptIn(UnstableApi::class)
@Composable
private fun VideoPlayerContent(
    m: MediaFile,
    chrome: Boolean,
    settings: AppSettings,
    topPad: Dp,
    bottomPad: Dp,
    panelContent: Color,
    onPanelHeight: (Int) -> Unit,
    onTap: () -> Unit,
) {
    val context = LocalContext.current
    val exo = remember(m.uri) {
        ExoPlayer.Builder(context).build().apply {
            setMediaItem(MediaItem.fromUri(m.uri))
            prepare()
            playWhenReady = settings.autoplay
        }
    }
    var isPlaying by remember { mutableStateOf(false) }
    var ended by remember { mutableStateOf(false) }
    var failed by remember { mutableStateOf(false) }
    var position by remember { mutableLongStateOf(0L) }
    var duration by remember { mutableLongStateOf(m.durationMs) }
    var aspect by remember { mutableFloatStateOf(initialAspect(m)) }
    var dragFraction by remember { mutableStateOf<Float?>(null) }
    var speed by remember { mutableFloatStateOf(1f) }
    var muted by remember { mutableStateOf(false) }
    var fillScreen by remember { mutableStateOf(false) }
    var flashDir by remember { mutableIntStateOf(0) }
    var lastDir by remember { mutableIntStateOf(1) }
    var flashTick by remember { mutableIntStateOf(0) }

    LaunchedEffect(exo, settings.loopVideo) {
        exo.repeatMode = if (settings.loopVideo) Player.REPEAT_MODE_ONE else Player.REPEAT_MODE_OFF
    }
    val skipMs = settings.skipSeconds * 1000L

    DisposableEffect(exo) {
        val listener = object : Player.Listener {
            override fun onIsPlayingChanged(playing: Boolean) {
                isPlaying = playing
            }

            override fun onPlaybackStateChanged(state: Int) {
                ended = state == Player.STATE_ENDED
                if (state == Player.STATE_READY && exo.duration > 0) duration = exo.duration
            }

            override fun onVideoSizeChanged(videoSize: VideoSize) {
                if (videoSize.width > 0 && videoSize.height > 0) {
                    aspect = videoSize.width * videoSize.pixelWidthHeightRatio / videoSize.height
                }
            }

            override fun onPlayerError(error: PlaybackException) {
                failed = true
            }
        }
        exo.addListener(listener)
        onDispose {
            exo.removeListener(listener)
            exo.release()
        }
    }

    // Sono chi no sadame: el destino de esta línea
    val owner = remember { context.findActivity() as? LifecycleOwner }
    DisposableEffect(owner, exo) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_PAUSE) exo.pause()
        }
        owner?.lifecycle?.addObserver(observer)
        onDispose { owner?.lifecycle?.removeObserver(observer) }
    }

    LaunchedEffect(exo) {
        while (true) {
            if (dragFraction == null) position = exo.currentPosition.coerceAtLeast(0L)
            delay(200)
        }
    }

    LaunchedEffect(flashTick) {
        if (flashDir != 0) {
            delay(550)
            flashDir = 0
        }
    }

    fun togglePlay() {
        if (exo.isPlaying) {
            exo.pause()
        } else {
            if (ended || exo.playbackState == Player.STATE_ENDED) exo.seekTo(0)
            exo.play()
        }
    }

    fun seekBy(deltaMs: Long) {
        val target = exo.currentPosition + deltaMs
        val max = if (duration > 0) duration else Long.MAX_VALUE
        exo.seekTo(target.coerceIn(0L, max))
    }

    val playerBackdrop = rememberBackdropState(settings)
    if (!settings.playerGlass) playerBackdrop.level = 0

    Box(Modifier.fillMaxSize()) {
        Box(Modifier.fillMaxSize().backdropSource(playerBackdrop)) {
        if (settings.playerGlass && android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S && settings.blur > 0) {
            // Lo que desenfocan las tarjetas de cristal: la miniatura difuminada que rodea al vídeo
            AsyncImage(
                model = thumbRequest(m.uri, 256),
                imageLoader = LocalGalleryLoader.current,
                contentDescription = null,
                contentScale = ContentScale.Crop,
                modifier = Modifier
                    .fillMaxSize()
                    .graphicsLayer {
                        scaleX = 1.35f
                        scaleY = 1.35f
                    }
                    .blur(44.dp, BlurredEdgeTreatment.Unbounded),
            )
        }
        VideoStage(
            aspect = aspect,
            settings = settings,
            topPad = topPad,
            bottomPad = bottomPad,
            fill = fillScreen,
            glass = settings.playerGlass && android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S && settings.blur > 0,
            cornerDp = settings.videoCorner.dp,
        ) {
            // Hasta que ExoPlayer pinta su primer fotograma se ve la miniatura en lugar de un recuadro negro, y luego se funde (adiós al salto gris → negro → vídeo)
            var rendered by remember(m.uri) { mutableStateOf(false) }
            DisposableEffect(exo) {
                val listener = object : Player.Listener {
                    override fun onRenderedFirstFrame() {
                        rendered = true
                    }
                }
                exo.addListener(listener)
                onDispose { exo.removeListener(listener) }
            }
            val posterAlpha by animateFloatAsState(
                targetValue = if (rendered) 0f else 1f,
                animationSpec = tween(if (settings.animations) Motion.Medium else 0, easing = LinearOutSlowInEasing),
                label = "videoPoster",
            )
            Box(Modifier.fillMaxSize()) {
            AndroidView(
                factory = { ctx ->
                    // Sharingan activado: este código ve todo
                    (LayoutInflater.from(ctx).inflate(R.layout.view_player, null, false) as PlayerView).apply {
                        setPlayer(exo)
                    }
                },
                update = {
                    it.resizeMode = if (fillScreen) {
                        AspectRatioFrameLayout.RESIZE_MODE_ZOOM
                    } else {
                        AspectRatioFrameLayout.RESIZE_MODE_FIT
                    }
                },
                modifier = Modifier.fillMaxSize(),
            )
            if (posterAlpha > 0.01f) {
                AsyncImage(
                    model = thumbRequest(m.uri, 1080),
                    imageLoader = LocalGalleryLoader.current,
                    contentDescription = null,
                    contentScale = if (fillScreen) ContentScale.Crop else ContentScale.Fit,
                    modifier = Modifier.fillMaxSize().graphicsLayer { alpha = posterAlpha },
                )
            }
            }
        }
        }

        // Totoro cuida este rincón del bosque
        Box(
            Modifier
                .fillMaxSize()
                .pointerInput(Unit) {
                    detectTapGestures(
                        onTap = { onTap() },
                        onDoubleTap = { pos ->
                            val w = size.width
                            when {
                                pos.x < w / 3f -> {
                                    seekBy(-skipMs)
                                    lastDir = -1
                                    flashDir = -1
                                    flashTick++
                                }

                                pos.x > w * 2f / 3f -> {
                                    seekBy(skipMs)
                                    lastDir = 1
                                    flashDir = 1
                                    flashTick++
                                }

                                else -> togglePlay()
                            }
                        },
                    )
                },
        )

        AnimatedVisibility(
            visible = flashDir != 0,
            modifier = Modifier
                .align(if (lastDir < 0) Alignment.CenterStart else Alignment.CenterEnd)
                .padding(horizontal = 40.dp),
            enter = popIn(),
            exit = popOut(),
        ) {
            Box(
                Modifier.size(72.dp).background(Color.Black.copy(alpha = 0.55f), CircleShape),
                contentAlignment = Alignment.Center,
            ) {
                SkipIcon(forward = lastDir >= 0, seconds = settings.skipSeconds, size = 40.dp, tint = Color.White)
            }
        }

        if (failed) {
            Text(
                stringResource(R.string.video_cannot_play),
                modifier = Modifier.align(Alignment.Center),
            )
        }

        // XLC: degradado inferior para que los controles se lean sobre cualquier vídeo
        AnimatedVisibility(
            visible = chrome,
            modifier = Modifier.align(Alignment.BottomCenter),
            enter = fadeIn(tween(Motion.Medium)),
            exit = fadeOut(tween(Motion.Short)),
        ) {
            Box(
                Modifier
                    .fillMaxWidth()
                    .height(260.dp)
                    .background(Brush.verticalGradient(listOf(Color.Transparent, Color.Black.copy(alpha = 0.7f)))),
            )
        }

        AnimatedVisibility(
            visible = chrome,
            modifier = Modifier.align(Alignment.BottomCenter).graphicsLayer { alpha = ViewerMotion.chromeAlpha() },
            enter = fadeIn(tween(Motion.Medium, easing = LinearOutSlowInEasing)) +
                slideInVertically(tween(Motion.Medium, easing = Motion.EmphasizedDecelerate)) { it },
            exit = fadeOut(tween(Motion.Short, easing = FastOutLinearInEasing)) +
                slideOutVertically(tween(Motion.Short, easing = Motion.EmphasizedAccelerate)) { it },
        ) {
            val shownPosition = dragFraction?.let { (it * duration).toLong() } ?: position
            val shift = rememberBorderShift(settings.playerBorder, settings.animations && isPlaying)
            // Killua y Gon, cada uno por su lado: los dos paneles viven en PlayerPanels (el mismo código de la vista previa de Ajustes)
            CompositionLocalProvider(LocalPlayerBackdrop provides playerBackdrop) {
            PlayerPanels(
                settings = settings,
                tuning = settings.playerTuning(),
                contentColor = panelContent,
                shift = shift,
                shownPosition = shownPosition,
                duration = duration,
                isPlaying = isPlaying,
                ended = ended,
                speed = speed,
                muted = muted,
                fillScreen = fillScreen,
                onSpeed = {
                    speed = it
                    exo.setPlaybackSpeed(it)
                },
                onRewind = { seekBy(-skipMs) },
                onForward = { seekBy(skipMs) },
                onTogglePlay = { togglePlay() },
                onFill = { fillScreen = !fillScreen },
                onMute = {
                    muted = !muted
                    exo.volume = if (muted) 0f else 1f
                },
                modifier = Modifier.onSizeChanged { onPanelHeight(it.height) },
            ) { seekModifier, seekHeight ->
                SeekBar(
                    exo = exo,
                    duration = duration,
                    playing = isPlaying,
                    position = position,
                    dragFraction = dragFraction,
                    onDrag = { dragFraction = it },
                    modifier = seekModifier,
                    height = seekHeight,
                    style = settings.seekStyle,
                    animations = settings.animations,
                )
            }
            }
        }
    }
}

/**
 * Killua afina el Nen: el reproductor se moldea desde Ajustes
 * width = fracción del ancho, thickness = grosor de los paneles, size = tamaño de botones y textos,
 * bottom = distancia al borde inferior, align = 0 izquierda, 1 centro, 2 derecha
 * (ancho, posición y distancia solo se notan con el panel flotante; grosor y tamaño valen para los dos modos)
 */
class PlayerTuning(
    val width: Float = 1f,
    val thickness: Float = 1f,
    val size: Float = 1f,
    val bottom: Dp = 10.dp,
    val align: Int = 1,
)

fun AppSettings.playerTuning() = PlayerTuning(
    width = playerWidth / 100f,
    thickness = playerThickness / 100f,
    size = playerSize / 100f,
    bottom = playerBottom.dp,
    align = playerAlign,
)

/** Mob Psycho 100: el texto crece o encoge según el porcentaje de poder psíquico */
private fun TextStyle.scaled(s: Float): TextStyle = if (s == 1f) this else copy(fontSize = fontSize * s)

/**
 * Goku y Vegeta se fusionan: los dos paneles del reproductor (progreso y botones) en un solo sitio.
 * Lo usan el reproductor de verdad y la vista previa de Ajustes, así que lo que ves allí es lo que obtienes aquí.
 * [seekBar] recibe el modificador y la altura que debe ocupar la barra de progreso.
 */
@Composable
internal fun PlayerPanels(
    settings: AppSettings,
    tuning: PlayerTuning,
    contentColor: Color,
    shift: State<Float>?,
    shownPosition: Long,
    duration: Long,
    isPlaying: Boolean,
    ended: Boolean,
    speed: Float,
    muted: Boolean,
    fillScreen: Boolean,
    onSpeed: (Float) -> Unit,
    onRewind: () -> Unit,
    onForward: () -> Unit,
    onTogglePlay: () -> Unit,
    onFill: () -> Unit,
    onMute: () -> Unit,
    modifier: Modifier = Modifier,
    /** Doraemon saca el bolsillo: la vista previa no suma el margen de los botones del sistema */
    insets: Boolean = true,
    seekBar: @Composable (Modifier, Dp) -> Unit,
) {
    val scheme = MaterialTheme.colorScheme
    val floating = settings.playerFloating
    val t = tuning.thickness
    val s = tuning.size
    var speedMenu by remember { mutableStateOf(false) }

    Box(
        modifier
            .fillMaxWidth()
            .then(
                if (floating) {
                    Modifier
                        .then(if (insets) Modifier.navigationBarsPadding() else Modifier)
                        .padding(start = 12.dp, end = 12.dp, bottom = tuning.bottom)
                } else {
                    Modifier
                },
            ),
        contentAlignment = when (tuning.align) {
            0 -> Alignment.BottomStart
            2 -> Alignment.BottomEnd
            else -> Alignment.BottomCenter
        },
    ) {
        // Dos tarjetas separadas (con el cristal desenfocado si está activo): progreso arriba, botones abajo
        Column(
            Modifier.fillMaxWidth(if (floating) tuning.width else 1f),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            GlassPanel(
                settings = settings,
                shift = shift,
                content = contentColor,
                corner = 22.dp * t,
                roundAll = true,
                extendBottom = false,
                modifier = Modifier.then(if (floating) Modifier else Modifier.padding(horizontal = 12.dp)),
            ) {
                Row(
                    Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        formatDuration(shownPosition),
                        color = LocalContentColor.current,
                        style = MaterialTheme.typography.labelMedium.scaled(s),
                        fontWeight = FontWeight.SemiBold,
                    )
                    seekBar(Modifier.weight(1f).padding(horizontal = 10.dp), 30.dp * t)
                    Text(
                        formatDuration(duration),
                        color = LocalContentColor.current.copy(alpha = 0.75f),
                        style = MaterialTheme.typography.labelMedium.scaled(s),
                    )
                }
            }
            GlassPanel(
                settings = settings,
                shift = shift,
                content = contentColor,
                corner = 28.dp * t,
                roundAll = floating,
                extendBottom = !floating,
                modifier = Modifier,
            ) {
                Column(
                    Modifier
                        .then(if (!floating && insets) Modifier.navigationBarsPadding() else Modifier)
                        .padding(start = 14.dp, end = 14.dp, top = 6.dp, bottom = 6.dp),
                ) {
                BoxWithConstraints(Modifier.fillMaxWidth().height(60.dp * t)) {
                    val narrow = maxWidth < 300.dp
                    Row(Modifier.fillMaxSize(), verticalAlignment = Alignment.CenterVertically) {
                        Box(Modifier.weight(1f), contentAlignment = Alignment.CenterStart) {
                            val speedContent: @Composable RowScope.() -> Unit = {
                                if (!narrow) {
                                    Icon(AppIcons.Speed, contentDescription = null, modifier = Modifier.size(18.dp * s))
                                    Spacer(Modifier.width(6.dp))
                                }
                                Text(speedLabel(speed), style = MaterialTheme.typography.labelLarge.scaled(s))
                            }
                            if (settings.playerButtons == 1) {
                                Row(
                                    Modifier
                                        .height(36.dp * s)
                                        .glassPress()
                                        .glassLook(CircleShape, tint = Color.White, tintAlpha = 0.14f, enabled = true)
                                        .clip(CircleShape)
                                        .clickable { speedMenu = true }
                                        .padding(horizontal = if (narrow) 10.dp else 14.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                    content = speedContent,
                                )
                            } else {
                                androidx.compose.material3.FilledTonalButton(
                                    onClick = { speedMenu = true },
                                    contentPadding = androidx.compose.foundation.layout.PaddingValues(horizontal = if (narrow) 10.dp else 14.dp),
                                    modifier = Modifier.height(36.dp * s),
                                    content = speedContent,
                                )
                            }
                            DropdownMenu(expanded = speedMenu, onDismissRequest = { speedMenu = false }) {
                                listOf(0.25f, 0.5f, 0.75f, 1f, 1.25f, 1.5f, 2f).forEach { opt ->
                                    DropdownMenuItem(
                                        text = { Text(speedLabel(opt)) },
                                        leadingIcon = if (opt == speed) {
                                            { Icon(AppIcons.Speed, contentDescription = null, tint = scheme.primary) }
                                        } else {
                                            null
                                        },
                                        onClick = {
                                            onSpeed(opt)
                                            speedMenu = false
                                        },
                                    )
                                }
                            }
                        }

                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(if (narrow) 4.dp else 10.dp),
                        ) {
                            BouncyTonalButton(onClick = onRewind, size = 44.dp * s, animations = settings.animations, style = settings.playerButtons) {
                                SkipIcon(forward = false, seconds = settings.skipSeconds, size = 22.dp * s)
                            }
                            PlayPauseButton(
                                isPlaying = isPlaying,
                                ended = ended,
                                animations = settings.animations,
                                scale = s,
                                style = settings.playerButtons,
                                onClick = onTogglePlay,
                            )
                            BouncyTonalButton(onClick = onForward, size = 44.dp * s, animations = settings.animations, style = settings.playerButtons) {
                                SkipIcon(forward = true, seconds = settings.skipSeconds, size = 22.dp * s)
                            }
                        }

                        Row(
                            Modifier.weight(1f),
                            horizontalArrangement = Arrangement.End,
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            if (settings.playerButtons == 0) {
                                ShapeButton(
                                    onClick = onFill,
                                    size = 40.dp * s,
                                    shape = if (fillScreen) BtnShape.Clover4 else BtnShape.Square,
                                    pressedShape = BtnShape.Circle,
                                    containerColor = if (fillScreen) scheme.secondaryContainer else scheme.surfaceContainerHighest,
                                    contentColor = if (fillScreen) scheme.onSecondaryContainer else scheme.onSurface,
                                    animations = settings.animations,
                                ) {
                                    Icon(AppIcons.Frame, contentDescription = null, modifier = Modifier.size(22.dp * s))
                                }
                                Spacer(Modifier.width(6.dp))
                                ShapeButton(
                                    onClick = onMute,
                                    size = 40.dp * s,
                                    shape = if (muted) BtnShape.SoftBurst else BtnShape.Circle,
                                    pressedShape = BtnShape.Cookie6,
                                    containerColor = if (muted) scheme.errorContainer else scheme.surfaceContainerHighest,
                                    contentColor = if (muted) scheme.onErrorContainer else scheme.onSurface,
                                    animations = settings.animations,
                                ) {
                                    Icon(
                                        if (muted) AppIcons.VolumeOff else AppIcons.VolumeUp,
                                        contentDescription = stringResource(if (muted) R.string.cd_unmute else R.string.cd_mute),
                                        modifier = Modifier.size(22.dp * s),
                                    )
                                }
                            } else if (settings.playerButtons == 1) {
                                GlassToggleButton(checked = fillScreen, onToggle = onFill, size = 40.dp * s, checkedTint = scheme.secondary) {
                                    Icon(AppIcons.Frame, contentDescription = null, modifier = Modifier.size(22.dp * s))
                                }
                                GlassToggleButton(checked = muted, onToggle = onMute, size = 40.dp * s, checkedTint = scheme.error) {
                                    Icon(
                                        if (muted) AppIcons.VolumeOff else AppIcons.VolumeUp,
                                        contentDescription = stringResource(if (muted) R.string.cd_unmute else R.string.cd_mute),
                                        modifier = Modifier.size(22.dp * s),
                                    )
                                }
                            } else {
                            androidx.compose.material3.IconToggleButton(
                                checked = fillScreen,
                                onCheckedChange = { onFill() },
                                modifier = Modifier.size(40.dp * s),
                                colors = androidx.compose.material3.IconButtonDefaults.iconToggleButtonColors(
                                    checkedContainerColor = scheme.secondaryContainer,
                                    checkedContentColor = scheme.onSecondaryContainer,
                                ),
                            ) {
                                Icon(AppIcons.Frame, contentDescription = null, modifier = Modifier.size(22.dp * s))
                            }
                            androidx.compose.material3.IconToggleButton(
                                checked = muted,
                                onCheckedChange = { onMute() },
                                modifier = Modifier.size(40.dp * s),
                                colors = androidx.compose.material3.IconButtonDefaults.iconToggleButtonColors(
                                    checkedContainerColor = scheme.errorContainer,
                                    checkedContentColor = scheme.onErrorContainer,
                                ),
                            ) {
                                Icon(
                                    if (muted) AppIcons.VolumeOff else AppIcons.VolumeUp,
                                    contentDescription = stringResource(if (muted) R.string.cd_unmute else R.string.cd_mute),
                                    modifier = Modifier.size(22.dp * s),
                                )
                            }
                            }
                        }
                    }
                }
                }
            }
        }
    }
}

/** Icono de salto: el 5 de siempre, o la flecha de repetir con los segundos escritos dentro */
@Composable
private fun SkipIcon(forward: Boolean, seconds: Int, size: Dp, tint: Color = LocalContentColor.current) {
    if (seconds == 5) {
        Icon(
            if (forward) AppIcons.Forward5 else AppIcons.Replay5,
            contentDescription = null,
            modifier = Modifier.size(size),
            tint = tint,
        )
    } else {
        Box(Modifier.size(size), contentAlignment = Alignment.Center) {
            Icon(
                AppIcons.Replay,
                contentDescription = null,
                modifier = Modifier
                    .size(size)
                    .graphicsLayer { scaleX = if (forward) -1f else 1f },
                tint = tint,
            )
            Text(
                seconds.toString(),
                color = tint,
                fontSize = (size.value * 0.34f).sp,
                fontWeight = FontWeight.Bold,
            )
        }
    }
}

/** XLC: botón tonal redondo que rebota al pulsarlo */
@Composable
private fun BouncyTonalButton(
    onClick: () -> Unit,
    size: Dp,
    animations: Boolean,
    style: Int,
    content: @Composable () -> Unit,
) {
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val sc by animateFloatAsState(
        targetValue = if (pressed && animations) 0.84f else 1f,
        animationSpec = spring(dampingRatio = 0.4f, stiffness = 650f),
        label = "tonalPress",
    )
    if (style == 0) {
        val scheme = MaterialTheme.colorScheme
        ShapeButton(
            onClick = onClick,
            size = size,
            shape = BtnShape.Cookie6,
            pressedShape = BtnShape.Circle,
            containerColor = scheme.secondaryContainer,
            contentColor = scheme.onSecondaryContainer,
            animations = animations,
            content = content,
        )
    } else if (style == 1) {
        Box(
            modifier = Modifier
                .size(size)
                .graphicsLayer {
                    scaleX = sc
                    scaleY = sc
                }
                .glassLook(CircleShape, tint = Color.White, tintAlpha = if (pressed) 0.26f else 0.14f, enabled = true)
                .clip(CircleShape)
                .clickable(interactionSource = interaction, indication = null, onClick = onClick),
            contentAlignment = Alignment.Center,
        ) { content() }
    } else {
        androidx.compose.material3.FilledTonalIconButton(
            onClick = onClick,
            interactionSource = interaction,
            modifier = Modifier
                .size(size)
                .graphicsLayer {
                    scaleX = sc
                    scaleY = sc
                },
        ) { content() }
    }
}

/** Botón redondo de cristal que se enciende al activarse (pantalla completa, silencio) */
@Composable
private fun GlassToggleButton(
    checked: Boolean,
    onToggle: () -> Unit,
    size: Dp,
    checkedTint: Color,
    content: @Composable () -> Unit,
) {
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val sc by animateFloatAsState(
        targetValue = if (pressed) 0.86f else 1f,
        animationSpec = spring(dampingRatio = 0.45f, stiffness = 600f),
        label = "glassToggle",
    )
    Box(
        modifier = Modifier
            .size(size)
            .graphicsLayer {
                scaleX = sc
                scaleY = sc
            }
            .glassLook(
                CircleShape,
                tint = if (checked) checkedTint else Color.White,
                tintAlpha = if (checked) 0.55f else 0.10f,
                enabled = true,
            )
            .clip(CircleShape)
            .clickable(interactionSource = interaction, indication = null, onClick = onToggle),
        contentAlignment = Alignment.Center,
    ) { content() }
}

/**
 * Killua y Gon: dos mitades, un mismo cristal
 * Cada panel del reproductor usa el mismo vidrio, borde y color de texto adaptativo que antes tenía el panel único.
 */
@Composable
private fun GlassPanel(
    settings: AppSettings,
    shift: State<Float>?,
    content: Color,
    corner: Dp,
    roundAll: Boolean,
    extendBottom: Boolean,
    modifier: Modifier = Modifier,
    body: @Composable () -> Unit,
) {
    val scheme = MaterialTheme.colorScheme
    val shape = if (roundAll) RoundedCornerShape(corner) else RoundedCornerShape(topStart = corner, topEnd = corner)
    val bd = LocalPlayerBackdrop.current
    if (bd != null && bd.enabled) {
        // Cristal: desenfoca (y en Android 13+ curva los bordes de) el vídeo que hay detrás
        val fg = contentOnGlass(bd.glassLuma(0.15f, scheme.surfaceContainerHigh.luminance()))
        Box(
            modifier
                .fillMaxWidth()
                .glassSurface(
                    state = bd,
                    tint = scheme.surfaceContainerHigh.copy(alpha = (0.55f * LocalGlassStrength.current).coerceIn(0f, 0.95f)),
                    fallback = scheme.surfaceContainerHigh,
                    corner = corner,
                    extendBottom = extendBottom,
                    refract = roundAll,
                )
                .panelBorder(settings.playerBorder, shift, scheme.primary, scheme.tertiary, corner, roundAll),
        ) {
            CompositionLocalProvider(LocalContentColor provides fg) { body() }
        }
    } else {
        // Sin desenfoque: superficie Material 3 sólida
        Surface(
            shape = shape,
            color = scheme.surfaceContainerHigh,
            contentColor = scheme.onSurface,
            tonalElevation = 2.dp,
            shadowElevation = if (roundAll) 6.dp else 0.dp,
            modifier = modifier
                .fillMaxWidth()
                .panelBorder(settings.playerBorder, shift, scheme.primary, scheme.tertiary, corner, roundAll),
        ) {
            body()
        }
    }
}

/**
 * Mensaje oculto (rot13): Ry ireqnqreb grfbeb shr ry pbqvtb dhr pbzcvynzbf ra ry pnzvab
 * Plus Ultra: más allá de los límites
 */
@Composable
private fun SeekBar(
    exo: ExoPlayer,
    duration: Long,
    playing: Boolean,
    position: Long,
    dragFraction: Float?,
    onDrag: (Float?) -> Unit,
    modifier: Modifier = Modifier,
    height: Dp = 32.dp,
    style: Int = 0,
    animations: Boolean = true,
) {
    var progress by remember { mutableFloatStateOf(0f) }

    fun current(): Float =
        if (duration > 0L) (exo.currentPosition.toFloat() / duration).coerceIn(0f, 1f) else 0f

    // Sono chi no sadame: el destino de esta línea
    LaunchedEffect(position, duration) {
        if (!playing) progress = current()
    }
    // Bankai! Liberación total de la función
    LaunchedEffect(exo, playing, duration) {
        if (playing) {
            while (true) {
                withFrameNanos { }
                progress = current()
            }
        } else {
            progress = current()
        }
    }

    // Rock Lee entrena con pesas en los tobillos: la fila mide lo que diga el grosor elegido y toda ella responde al dedo
    Box(modifier.height(height), contentAlignment = Alignment.Center) {
        SeekStyleBar(
            style = style,
            progress = dragFraction ?: progress,
            playing = playing,
            animations = animations,
            modifier = Modifier.fillMaxSize(),
            onChange = { onDrag(it) },
            // Un toque o el final del arrastre: salta justo donde dejaste el dedo
            onFinish = { f ->
                exo.seekTo((f * duration).toLong())
                onDrag(null)
            },
        )
    }
}

@Composable
private fun PlayPauseButton(
    isPlaying: Boolean,
    ended: Boolean,
    animations: Boolean,
    scale: Float = 1f,
    style: Int = 0,
    onClick: () -> Unit,
) {
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val pressScale by animateFloatAsState(
        targetValue = if (pressed) 0.85f else 1f,
        animationSpec = spring(Spring.DampingRatioMediumBouncy, Spring.StiffnessMedium),
        label = "playScale",
    )
    val state = when {
        ended -> 2
        isPlaying -> 1
        else -> 0
    }
    val corner by animateDpAsState(
        targetValue = if (isPlaying) 18.dp * scale else 30.dp * scale,
        animationSpec = if (animations) spring(dampingRatio = 0.5f, stiffness = 400f) else tween(0),
        label = "playMorph",
    )
    val iconContent: @Composable () -> Unit = {
        // Chihiro no olvida su nombre ni este valor
        AnimatedContent(
            targetState = state,
            transitionSpec = {
                if (animations) {
                    popIn(0.6f) togetherWith popOut(0.6f)
                } else {
                    fadeIn(tween(0)) togetherWith fadeOut(tween(0))
                }
            },
            label = "playIcon",
        ) { s ->
            Icon(
                when (s) {
                    2 -> AppIcons.Replay
                    1 -> AppIcons.Pause
                    else -> AppIcons.Play
                },
                contentDescription = null,
                modifier = Modifier.size(30.dp * scale),
            )
        }
    }
    if (style == 0) {
        val scheme = MaterialTheme.colorScheme
        // Como el indicador de carga: la forma cambia entre reproducir, pausar y repetir
        ShapeButton(
            onClick = onClick,
            size = 60.dp * scale,
            shape = when (state) {
                1 -> BtnShape.Square
                2 -> BtnShape.Sunny
                else -> BtnShape.Cookie9
            },
            pressedShape = BtnShape.Circle,
            containerColor = scheme.primary,
            contentColor = scheme.onPrimary,
            animations = animations,
        ) { iconContent() }
    } else if (style == 1) {
        val scheme = MaterialTheme.colorScheme
        val shape = RoundedCornerShape(corner)
        Box(
            modifier = Modifier
                .size(60.dp * scale)
                .graphicsLayer {
                    scaleX = pressScale
                    scaleY = pressScale
                }
                .drawBehind {
                    // Resplandor suave del color principal alrededor del botón
                    drawCircle(
                        brush = Brush.radialGradient(
                            listOf(scheme.primary.copy(alpha = if (isPlaying) 0.22f else 0.38f), Color.Transparent),
                            radius = size.minDimension * 0.85f,
                        ),
                        radius = size.minDimension * 0.85f,
                    )
                }
                .glassLook(shape, tint = scheme.primary, tintAlpha = 1f, enabled = true)
                .clip(shape)
                .clickable(interactionSource = interaction, indication = null, onClick = onClick),
            contentAlignment = Alignment.Center,
        ) {
            CompositionLocalProvider(LocalContentColor provides scheme.onPrimary) { iconContent() }
        }
    } else {
        FilledIconButton(
            onClick = onClick,
            interactionSource = interaction,
            shape = RoundedCornerShape(corner),
            modifier = Modifier
                .size(60.dp * scale)
                .graphicsLayer {
                    scaleX = pressScale
                    scaleY = pressScale
                },
        ) { iconContent() }
    }
}

private fun speedLabel(s: Float): String =
    if (s % 1f == 0f) "${s.toInt()}x" else "${s}x"

// ------------------------------------------------------------------ Vegeta: ¡su poder es de más de ocho mil!

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun InfoSheet(m: MediaFile, onDismiss: () -> Unit) {
    ModalBottomSheet(onDismissRequest = onDismiss) {
        Column(Modifier.navigationBarsPadding().padding(bottom = 16.dp)) {
            Text(
                stringResource(R.string.details),
                style = MaterialTheme.typography.titleLarge,
                modifier = Modifier.padding(horizontal = 24.dp, vertical = 8.dp),
            )
            InfoRow(
                icon = { Icon(AppIcons.Calendar, contentDescription = null) },
                title = formatDateSkeleton(m.dateMillis, "EEEEdMMMMyyyy"),
                subtitle = formatDateSkeleton(m.dateMillis, "jm"),
            )
            InfoRow(
                icon = {
                    Icon(
                        if (m.isVideo) AppIcons.Video else AppIcons.Image,
                        contentDescription = null,
                    )
                },
                title = m.name,
                subtitle = "${formatSize(m.size)} · ${m.mime}",
            )
            if (m.width > 0 && m.height > 0) {
                val mp = m.width.toLong() * m.height / 1_000_000.0
                InfoRow(
                    icon = { Icon(AppIcons.Frame, contentDescription = null) },
                    title = "${m.width} × ${m.height}",
                    subtitle = "%.1f MP".format(mp),
                )
            }
            if (m.isVideo) {
                InfoRow(
                    icon = { Icon(AppIcons.Timer, contentDescription = null) },
                    title = formatDuration(m.durationMs),
                    subtitle = stringResource(R.string.info_duration),
                )
            }
            if (m.bucket.isNotBlank()) {
                InfoRow(
                    icon = { Icon(AppIcons.Collections, contentDescription = null) },
                    title = m.bucket,
                    subtitle = stringResource(R.string.info_album),
                )
            }
        }
    }
}

@Composable
private fun InfoRow(icon: @Composable () -> Unit, title: String, subtitle: String) {
    ListItem(
        headlineContent = { Text(title) },
        supportingContent = { Text(subtitle) },
        leadingContent = icon,
        colors = ListItemDefaults.colors(containerColor = Color.Transparent),
    )
}

package com.ghostai.assistant.ui

import androidx.compose.animation.core.*
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

val Cyan = Color(0xFF00E5FF)
val Purple = Color(0xFFB026FF)
val Bg = Color(0xFF05030D)
val Panel = Color(0xFF140B28)

@Composable
fun GhostTheme(content: @Composable () -> Unit) = MaterialTheme(
    colorScheme = darkColorScheme(
        primary = Cyan, secondary = Purple, background = Bg, surface = Panel,
        onPrimary = Color.Black, onBackground = Color.White, onSurface = Color.White
    ),
    content = content
)

@Composable
fun GhostOrb(phase: Phase, size: Dp = 200.dp) {
    val t = rememberInfiniteTransition(label = "orb")
    val pulse by t.animateFloat(
        0f, 1f,
        infiniteRepeatable(tween(if (phase == Phase.LISTENING) 800 else 2400, easing = FastOutSlowInEasing), RepeatMode.Reverse),
        label = "pulse"
    )
    val spin by t.animateFloat(
        0f, 360f,
        infiniteRepeatable(tween(if (phase == Phase.THINKING) 2500 else 12000, easing = LinearEasing)),
        label = "spin"
    )
    val amp = when (phase) { Phase.LISTENING -> 0.18f; Phase.SPEAKING -> 0.13f; Phase.THINKING -> 0.08f; Phase.IDLE -> 0.04f }
    Canvas(Modifier.size(size)) {
        val c = center
        val half = this.size.minDimension / 2
        val r = half * 0.55f * (1f + amp * pulse)
        drawCircle(Brush.radialGradient(listOf(Cyan.copy(0.30f), Purple.copy(0.16f), Color.Transparent), c, half), half, c)
        drawCircle(Brush.radialGradient(listOf(Color.White.copy(0.9f), Cyan, Purple.copy(0.85f), Color.Transparent), c, r * 1.15f), r * 1.15f, c)
        val ring = r * 1.35f
        rotate(spin, c) {
            drawArc(Cyan, 0f, 110f, false, Offset(c.x - ring, c.y - ring), Size(ring * 2, ring * 2), style = Stroke(3.dp.toPx(), cap = StrokeCap.Round))
        }
        val ring2 = r * 1.55f
        rotate(-spin * 0.7f, c) {
            drawArc(Purple, 200f, 90f, false, Offset(c.x - ring2, c.y - ring2), Size(ring2 * 2, ring2 * 2), style = Stroke(2.dp.toPx(), cap = StrokeCap.Round))
        }
    }
}

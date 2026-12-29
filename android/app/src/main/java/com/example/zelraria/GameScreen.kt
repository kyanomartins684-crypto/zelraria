package com.example.zelraria

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.FilterQuality
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random

private val CapsuleShape = RoundedCornerShape(50)

@Composable
fun GameScreen(newGame: Boolean, onExitToTitle: () -> Unit) {
    val ctx = LocalContext.current
    val engine = remember { GameEngine(ctx) }

    LaunchedEffect(Unit) {
        if (newGame) engine.startNewGame() else engine.beginFromTitle()
    }
    LaunchedEffect(engine) {
        engine.runLoop()
    }
    DisposableEffect(engine) {
        onDispose { engine.releaseAudio() }
    }
    var showAvatarEditor by remember { mutableStateOf(false) }

    Box(modifier = Modifier.fillMaxSize().background(Color.Black)) {
        GameCanvas(engine)
        GameHud(
            engine = engine,
            onPause = { engine.togglePause() },
            onSatchel = { engine.setMenu(true) }
        )

        if (!engine.paused) {
            ControlsOverlay(engine)
        }

        if (engine.manualPause) {
            PauseOverlay(
                onResume = { engine.manualPause = false },
                onSatchel = { engine.setMenu(true) },
                onExit = { engine.returnToTitle(); onExitToTitle() }
            )
        }

        if (engine.menuOpen) {
            SatchelMenu(
                engine = engine,
                onClose = { engine.setMenu(false) },
                onShowHelp = { engine.menuOpen = false; engine.helpOpen = true },
                onSettings = { engine.openSettings() },
                onAvatar = { showAvatarEditor = true },
                onExitToTitle = { engine.setMenu(false); engine.returnToTitle(); onExitToTitle() }
            )
        }

        if (engine.isDead) {
            DeathOverlay(
                engine = engine,
                onRetry = { engine.respawn() },
                onAbandon = { engine.returnToTitle(); onExitToTitle() }
            )
        }

        if (engine.levelComplete) {
            LevelCompleteOverlay(
                engine = engine,
                onContinue = { engine.nextLevel() },
                onAbandon = { engine.returnToTitle(); onExitToTitle() }
            )
        }

        if (engine.settingsOpen) {
            SettingsOverlay(
                sound = engine.save.sound,
                music = engine.save.music,
                onChanged = { s, m -> engine.updateSettings(s, m) },
                onClose = { engine.closeSettings() }
            )
        }

        if (engine.helpOpen) {
            HelpOverlay(onClose = { engine.helpOpen = false })
        }

        if (engine.activeVillager != null) {
            VillagerCardOverlay(engine)
        }

        if (showAvatarEditor) {
            AvatarEditor(
                save = engine.save,
                onSave = { s, h, c, f -> engine.setAvatar(s, h, c, f) },
                onClose = { showAvatarEditor = false }
            )
        }
    }
}

// ===========================================================================
// Game canvas
// ===========================================================================

@Composable
private fun GameCanvas(engine: GameEngine) {
    Canvas(modifier = Modifier.fillMaxSize()) {
        // Reading the frame counter inside the draw scope invalidates only the
        // draw pass, not the whole composable, so no per-frame recomposition.
        @Suppress("UNUSED_VARIABLE") val t = engine.frame
        val scale = size.height / 375f
        val viewW = size.width / scale
        val viewH = 375f
        val world = engine.world
        val p = engine.player
        val camX = (p.x - viewW / 2f).coerceIn(0f, max(0f, world.width - viewW))
        val camY = (p.y - 40f - viewH / 2f).coerceIn(0f, max(0f, world.height - viewH))
        val shakeX = if (engine.shake > 0f) (Random.nextFloat() * 2f - 1f) * engine.shake else 0f
        val shakeY = if (engine.shake > 0f) (Random.nextFloat() * 2f - 1f) * engine.shake else 0f

        // Sky / deep background gradient
        val depthFrac = ((p.y / world.height).coerceIn(0f, 1f))
        if (engine.inTown) {
            drawRect(brush = Brush.verticalGradient(listOf(Color(0xFF2C3F49), Color(0xFF17232A), Color(0xFF0D1418))))
            // Distant hills
            for (i in 0..3) {
                drawCircle(Color(0xFF20313A).copy(alpha = 0.55f), radius = 180f - i * 26f, center = Offset(size.width * (0.2f + i * 0.22f), size.height * 0.86f))
            }
        } else {
            val skyTop = lerpColor(Color(0xFF1C2C2A), Color(0xFF0A0A12), depthFrac)
            val skyBottom = lerpColor(Color(0xFF101820), Color(0xFF16101E), depthFrac)
            drawRect(brush = Brush.verticalGradient(listOf(skyTop, skyBottom)))
        }

        withTransform({
            translate(-camX * scale + shakeX, -camY * scale + shakeY)
            scale(scale, scale, pivot = Offset.Zero)
        }) {
            // Visible tiles
            val c0 = floor(camX / 32f).toInt().coerceAtLeast(0)
            val c1 = floor((camX + viewW) / 32f).toInt().coerceAtMost(world.cols - 1)
            val r0 = floor(camY / 32f).toInt().coerceAtLeast(0)
            val r1 = floor((camY + viewH) / 32f).toInt().coerceAtMost(world.rows - 1)
            for (r in r0..r1) {
                for (c in c0..c1) {
                    val kind = world.tile(c, r)
                    if (kind == TileKind.air) continue
                    drawImage(
                        image = TileArt.bitmap(kind),
                        dstOffset = IntOffset(c * 32, r * 32),
                        dstSize = IntSize(32, 32),
                        filterQuality = FilterQuality.None
                    )
                }
            }

            if (engine.inTown) drawTown(engine) else drawWaygate(engine)

            // Orbs
            for (o in engine.orbs) {
                drawCircle(o.color.copy(alpha = 0.25f), radius = 9f, center = Offset(o.x, o.y))
                drawCircle(o.color, radius = 4f, center = Offset(o.x, o.y))
                drawCircle(Color.White.copy(alpha = 0.7f), radius = 1.5f, center = Offset(o.x - 1.2f, o.y - 1.2f))
            }

            // Enemies
            for (e in engine.enemies) {
                if (!e.dead) drawEnemy(e)
            }

            // Player
            drawKnight(p, engine)

            // Particles
            for (pt in engine.particles) {
                val a = (pt.life / 0.7f).coerceIn(0f, 1f)
                drawCircle(pt.color.copy(alpha = a), radius = pt.size * 0.5f, center = Offset(pt.x, pt.y))
            }

            // Floating damage / pickup text
            for (f in engine.floatTexts) {
                val a = (f.life / 0.9f).coerceIn(0f, 1f)
                drawCircle(Color.Transparent, radius = 0f, center = Offset(f.x, f.y))
                drawText8(f.text, f.x, f.y, f.color.copy(alpha = a))
            }
        }
    }
}

/** Tiny 5x7 bitmap font, drawn with rectangles (no per-frame font or text objects). */
private val GLYPHS: Map<Char, IntArray> = mapOf(
    '0' to intArrayOf(14, 17, 19, 21, 25, 17, 14),
    '1' to intArrayOf(4, 12, 4, 4, 4, 4, 14),
    '2' to intArrayOf(14, 17, 1, 2, 4, 8, 31),
    '3' to intArrayOf(31, 2, 4, 2, 1, 17, 14),
    '4' to intArrayOf(2, 6, 10, 18, 31, 2, 2),
    '5' to intArrayOf(31, 16, 30, 1, 1, 17, 14),
    '6' to intArrayOf(6, 8, 16, 30, 17, 17, 14),
    '7' to intArrayOf(31, 1, 2, 4, 8, 8, 8),
    '8' to intArrayOf(14, 17, 17, 14, 17, 17, 14),
    '9' to intArrayOf(14, 17, 17, 15, 1, 2, 12),
    '+' to intArrayOf(0, 4, 4, 31, 4, 4, 0),
    '-' to intArrayOf(0, 0, 0, 31, 0, 0, 0),
    'm' to intArrayOf(0, 0, 26, 21, 21, 21, 21),
    's' to intArrayOf(0, 0, 14, 16, 14, 1, 30),
    'H' to intArrayOf(17, 17, 17, 31, 17, 17, 17),
    'P' to intArrayOf(30, 17, 17, 30, 16, 16, 16)
)

private fun DrawScope.drawText8(text: String, cx: Float, y: Float, color: Color) {
    val cell = 2f
    val w = text.length * 6 * cell
    var x = cx - w / 2f
    for (ch in text) {
        val rows = GLYPHS[ch] ?: intArrayOf(0, 0, 0, 0, 0, 0, 0)
        for (r in 0 until 7) {
            val bits = rows[r]
            for (c in 0 until 5) {
                if ((bits shr (4 - c)) and 1 == 1) {
                    drawRect(color, Offset(x + c * cell, y + r * cell), Size(cell, cell))
                }
            }
        }
        x += 6 * cell
    }
}

private fun DrawScope.drawTown(engine: GameEngine) {
    val ground = engine.world.surface[6] * 32f
    // Houses behind the villagers.
    val houses = listOf(11, 21, 31, 41, 51)
    for ((i, col) in houses.withIndex()) {
        val hx = (col + 1.5f) * 32f
        val baseY = ground
        val w = 132f
        val h = 92f
        val wall = if (i % 2 == 0) Color(0xFF6A4B36) else Color(0xFF5B4436)
        val roof = if (i % 2 == 0) Color(0xFF8C3F35) else Color(0xFF3F5B70)
        drawRoundRect(Color.Black.copy(alpha = 0.28f), Offset(hx - w / 2f, baseY - 8f), Size(w, 14f), CornerRadius(4f, 4f))
        drawRoundRect(wall, Offset(hx - w / 2f, baseY - h), Size(w, h), CornerRadius(3f, 3f))
        drawRoundRect(Color(0xFF3A2A20), Offset(hx - w / 2f, baseY - h), Size(w, h), CornerRadius(3f, 3f), style = Stroke(2f))
        // Roof
        val roofPath = Path().apply {
            moveTo(hx - w / 2f - 10f, baseY - h + 4f)
            lineTo(hx, baseY - h - 46f)
            lineTo(hx + w / 2f + 10f, baseY - h + 4f)
            close()
        }
        drawPath(roofPath, roof)
        drawPath(roofPath, Color(0xFF241A16), style = Stroke(2f))
        // Door, window, chimney
        drawRoundRect(Color(0xFF2E2119), Offset(hx - 14f, baseY - 46f), Size(28f, 46f), CornerRadius(3f, 3f))
        drawCircle(ZColors.gold.copy(alpha = 0.9f), radius = 2.2f, center = Offset(hx + 8f, baseY - 24f))
        drawRoundRect(Color(0xFFF2C453).copy(alpha = 0.75f), Offset(hx - 44f, baseY - h + 26f), Size(20f, 20f), CornerRadius(2f, 2f))
        drawRoundRect(Color(0xFF2E2119), Offset(hx - 44f, baseY - h + 26f), Size(20f, 20f), CornerRadius(2f, 2f), style = Stroke(2f))
        drawRect(Color(0xFF4A3A30), Offset(hx + w / 2f - 30f, baseY - h - 38f), Size(14f, 34f))
        // Lantern glow
        drawCircle(ZColors.gold.copy(alpha = 0.10f), radius = 26f, center = Offset(hx - 34f, baseY - h + 36f))
    }
    // Village sign
    val sx = (6 + 0.5f) * 32f
    drawRect(Color(0xFF51341D), Offset(sx - 3f, ground - 54f), Size(6f, 54f))
    drawRoundRect(Color(0xFF7A5433), Offset(sx - 44f, ground - 66f), Size(88f, 24f), CornerRadius(4f, 4f))
    drawRoundRect(Color(0xFF3A2A20), Offset(sx - 44f, ground - 66f), Size(88f, 24f), CornerRadius(4f, 4f), style = Stroke(2f))
    drawText8("H", sx - 30f, ground - 60f, ZColors.parchment)

    // Villagers
    for (v in engine.villagers) {
        val near = engine.nearVillager?.id == v.id
        val bob = sin(v.animTime * 2.4f) * 1.4f
        val cloth = when (v.id) {
            "mira" -> Color(0xFF3F6B8C)
            "tomas" -> Color(0xFF8C4B3F)
            "elowen" -> Color(0xFF4B7A6B)
            "brann" -> Color(0xFF6B4B8C)
            else -> Color(0xFF8C7A3F)
        }
        drawOval(Color.Black.copy(alpha = 0.30f), Offset(v.x - 12f, v.y - 4f), Size(24f, 8f))
        // Legs
        drawRoundRect(Color(0xFF4E3826), Offset(v.x - 7f, v.y - 14f + bob), Size(6f, 14f), CornerRadius(2f, 2f))
        drawRoundRect(Color(0xFF4E3826), Offset(v.x + 1f, v.y - 14f + bob), Size(6f, 14f), CornerRadius(2f, 2f))
        // Robe
        val robe = Path().apply {
            moveTo(v.x - 13f, v.y - 6f + bob)
            lineTo(v.x - 8f, v.y - 34f + bob)
            lineTo(v.x + 8f, v.y - 34f + bob)
            lineTo(v.x + 13f, v.y - 6f + bob)
            close()
        }
        drawPath(robe, cloth)
        drawPath(robe, Color(0xFF0B0E16), style = Stroke(1.6f))
        drawLine(Color.White.copy(alpha = 0.22f), Offset(v.x - 4f, v.y - 32f + bob), Offset(v.x - 6f, v.y - 10f + bob), strokeWidth = 3f, cap = StrokeCap.Round)
        // Belt
        drawRect(Color(0xFF2E2119), Offset(v.x - 11f, v.y - 22f + bob), Size(22f, 4f))
        // Head and hair
        drawRoundRect(Avatar.skin(if (v.id == "sable") 3 else 0), Offset(v.x - 8f, v.y - 50f + bob), Size(16f, 16f), CornerRadius(6f, 6f))
        drawRoundRect(Avatar.hair(if (v.id == "elowen") 3 else if (v.id == "brann") 5 else 1), Offset(v.x - 9f, v.y - 52f + bob), Size(18f, 8f), CornerRadius(5f, 5f))
        drawRoundRect(Avatar.hair(if (v.id == "elowen") 3 else if (v.id == "brann") 5 else 1), Offset(v.x - 9f, v.y - 52f + bob), Size(18f, 8f), CornerRadius(5f, 5f), style = Stroke(1.2f))
        drawCircle(ZColors.eyeWhite, radius = 2.2f, center = Offset(v.x - 3f, v.y - 42f + bob))
        drawCircle(ZColors.eyeWhite, radius = 2.2f, center = Offset(v.x + 3f, v.y - 42f + bob))
        drawCircle(Color(0xFF1D2A22), radius = 1.1f, center = Offset(v.x - 3f, v.y - 42f + bob))
        drawCircle(Color(0xFF1D2A22), radius = 1.1f, center = Offset(v.x + 3f, v.y - 42f + bob))
        // Talking prompt
        if (near) {
            val py = v.y - 76f + sin(v.animTime * 5f) * 2f
            drawCircle(ZColors.gold.copy(alpha = 0.18f), radius = 14f, center = Offset(v.x, py))
            drawRoundRect(ZColors.ink.copy(alpha = 0.85f), Offset(v.x - 22f, py - 10f), Size(44f, 20f), CornerRadius(6f, 6f))
            drawRoundRect(ZColors.gold.copy(alpha = 0.8f), Offset(v.x - 22f, py - 10f), Size(44f, 20f), CornerRadius(6f, 6f), style = Stroke(1.4f))
            drawText8("P", v.x - 2f, py - 7f, ZColors.gold)
        }
    }
}

private fun lerpColor(a: Color, b: Color, t: Float): Color = Color(
    red = a.red + (b.red - a.red) * t,
    green = a.green + (b.green - a.green) * t,
    blue = a.blue + (b.blue - a.blue) * t,
    alpha = 1f
)

private fun DrawScope.drawWaygate(engine: GameEngine) {
    val world = engine.world
    val wx = (world.arenaCol + 0.5f) * 32f
    val wy = world.arenaRow * 32f
    val open = engine.guardianDefeated
    val glow = if (open) ZColors.crystal else ZColors.violet
    drawCircle(glow.copy(alpha = 0.18f), radius = 52f, center = Offset(wx, wy - 38f))
    drawCircle(glow.copy(alpha = 0.12f), radius = 34f, center = Offset(wx, wy - 38f))
    // Stone arch
    drawRoundRect(Color(0xFF231C2E), Offset(wx - 28f, wy - 78f), Size(56f, 78f), CornerRadius(24f, 24f))
    drawRoundRect(Color(0xFF3D334B), Offset(wx - 24f, wy - 74f), Size(48f, 72f), CornerRadius(21f, 21f))
    drawRoundRect(Color(0xFF231C2E), Offset(wx - 24f, wy - 24f), Size(48f, 22f), CornerRadius(4f, 4f))
    // Portal
    val portalColor = if (open) ZColors.crystal.copy(alpha = 0.62f) else Color(0xFF140F20)
    drawRoundRect(portalColor, Offset(wx - 16f, wy - 64f), Size(32f, 58f), CornerRadius(16f, 16f))
    if (open) {
        drawRoundRect(Color.White.copy(alpha = 0.35f), Offset(wx - 10f, wy - 58f), Size(8f, 46f), CornerRadius(4f, 4f))
        drawCircle(ZColors.gold, radius = 4.5f, center = Offset(wx, wy - 42f))
        drawLine(ZColors.gold, Offset(wx - 10f, wy - 20f), Offset(wx + 10f, wy - 20f), strokeWidth = 2.5f, cap = StrokeCap.Round)
    } else {
        // Sealed rune / lock
        drawRoundRect(ZColors.violet.copy(alpha = 0.55f), Offset(wx - 8f, wy - 44f), Size(16f, 12f), CornerRadius(3f, 3f))
        drawArc(
            color = ZColors.violet.copy(alpha = 0.75f),
            startAngle = 180f, sweepAngle = 180f, useCenter = false,
            topLeft = Offset(wx - 6f, wy - 52f), size = Size(12f, 12f),
            style = Stroke(width = 2.5f, cap = StrokeCap.Round)
        )
        drawCircle(ZColors.violet, radius = 2f, center = Offset(wx, wy - 38f))
    }
}

private fun DrawScope.drawKnight(p: Player, engine: GameEngine) {
    val x = p.x
    val y = p.y
    val f = p.facing.toFloat()
    val run = if (abs(p.vx) > 25f && p.grounded) sin(p.animTime * 14f) else 0f
    val ink = Color(0xFF0B0E16)
    val outline = Stroke(width = 1.6f)
    val skin = Avatar.skin(engine.save.skin)
    val hair = Avatar.hair(engine.save.hair)
    val hairDark = Avatar.hairDark(hair)
    val cloth = Avatar.cloth(engine.save.clothes)
    val clothLight = Avatar.clothLight(cloth)
    val clothDark = Avatar.clothDark(cloth)
    val face = engine.save.face

    // Shadow
    drawOval(Color.Black.copy(alpha = 0.35f), Offset(x - 15f, y - 4f), Size(30f, 8f))

    // Cape behind body
    val cape = Path().apply {
        moveTo(x - f * 4f, y - 33f)
        lineTo(x - f * 16f, y - 10f)
        lineTo(x - f * 4f, y - 14f)
        close()
    }
    drawPath(cape, clothDark)
    drawPath(cape, ink, style = outline)

    // Legs (run cycle)
    val leftLift = if (run > 0f) run * 4f else 0f
    val rightLift = if (run < 0f) -run * 4f else 0f
    // left leg
    drawRoundRect(ZColors.leatherMid, Offset(x - 8f, y - 15f + leftLift * 0.25f), Size(7f, 15f - leftLift * 0.25f), CornerRadius(2.5f, 2.5f))
    drawRoundRect(ZColors.leatherMid, Offset(x - 8f, y - 15f + leftLift * 0.25f), Size(7f, 15f - leftLift * 0.25f), CornerRadius(2.5f, 2.5f), style = outline)
    // right leg
    drawRoundRect(ZColors.leatherMid, Offset(x + 1f, y - 15f + rightLift * 0.25f), Size(7f, 15f - rightLift * 0.25f), CornerRadius(2.5f, 2.5f))
    drawRoundRect(ZColors.leatherMid, Offset(x + 1f, y - 15f + rightLift * 0.25f), Size(7f, 15f - rightLift * 0.25f), CornerRadius(2.5f, 2.5f), style = outline)
    // boots
    drawRoundRect(ZColors.leatherDark, Offset(x - 9f + leftLift * 0.25f, y - 5f), Size(9f, 5f), CornerRadius(2f, 2f))
    drawRoundRect(ZColors.leatherDark, Offset(x + 0f + rightLift * 0.25f, y - 5f), Size(9f, 5f), CornerRadius(2f, 2f))

    // Torso (tunic in the chosen cloth colour)
    drawRoundRect(cloth, Offset(x - 10f, y - 33f), Size(20f, 20f), CornerRadius(5f, 5f))
    drawRoundRect(clothLight.copy(alpha = 0.55f), Offset(x - 8f, y - 32f), Size(7f, 17f), CornerRadius(3f, 3f))
    drawRoundRect(cloth, Offset(x - 10f, y - 33f), Size(20f, 20f), CornerRadius(5f, 5f), style = outline)
    // Belt and gold buckle
    drawRect(ZColors.leatherMid, Offset(x - 10f, y - 20f), Size(20f, 4.5f))
    drawRect(ink, Offset(x - 10f, y - 20f), Size(20f, 1f))
    drawRoundRect(ZColors.gold, Offset(x - 2.5f, y - 21f), Size(5f, 6f), CornerRadius(1.5f, 1.5f))
    drawRoundRect(ZColors.gold, Offset(x - 2.5f, y - 21f), Size(5f, 6f), CornerRadius(1.5f, 1.5f), style = Stroke(1f))

    // Back arm
    drawRoundRect(clothDark, Offset(x - f * 8f - (if (f > 0) 6f else -2f), y - 31f), Size(6f, 13f), CornerRadius(3f, 3f))
    drawRoundRect(clothDark, Offset(x - f * 8f - (if (f > 0) 6f else -2f), y - 31f), Size(6f, 13f), CornerRadius(3f, 3f), style = outline)

    // Head
    drawRoundRect(skin, Offset(x - 8f, y - 47f), Size(16f, 15f), CornerRadius(6f, 6f))
    drawRoundRect(skin, Offset(x - 8f, y - 47f), Size(16f, 15f), CornerRadius(6f, 6f), style = outline)
    // Hair top and back
    drawRoundRect(hair, Offset(x - 9f, y - 49f), Size(18f, 8f), CornerRadius(5f, 5f))
    drawRoundRect(hair, Offset(x - 9f, y - 49f), Size(18f, 8f), CornerRadius(5f, 5f), style = Stroke(1.3f))
    val backHairX = if (f > 0) x - 11f else x + 6f
    drawRoundRect(hairDark, Offset(backHairX, y - 45f), Size(5f, 9f), CornerRadius(2f, 2f))
    // Face details chosen in the avatar editor
    when (face) {
        1 -> {
            // Determined: angled brow and a firm mouth
            drawLine(ink, Offset(x + f * 1.5f, y - 43.5f), Offset(x + f * 6.5f, y - 45f), strokeWidth = 1.6f, cap = StrokeCap.Round)
            drawLine(ink, Offset(x + f * 1.5f, y - 34.5f), Offset(x + f * 5.5f, y - 34.5f), strokeWidth = 1.4f, cap = StrokeCap.Round)
        }
        2 -> {
            // Smiling: curved mouth
            drawArc(ink, 0f, 180f, false, Offset(x + f * 1.0f, y - 37f), Size(6f, 4f), style = Stroke(1.3f, cap = StrokeCap.Round))
        }
        3 -> {
            // Scarred: scar across the brow plus a flat mouth
            drawLine(Color(0xFFF0B49A), Offset(x + f * 5.5f, y - 46f), Offset(x + f * 3.5f, y - 36.5f), strokeWidth = 1.3f, cap = StrokeCap.Round)
            drawLine(ink, Offset(x + f * 1.5f, y - 34.5f), Offset(x + f * 5.5f, y - 34.5f), strokeWidth = 1.2f, cap = StrokeCap.Round)
        }
        else -> drawLine(ink, Offset(x + f * 1.5f, y - 34.5f), Offset(x + f * 5.5f, y - 34.5f), strokeWidth = 1.2f, cap = StrokeCap.Round)
    }
    // Eye
    drawCircle(ZColors.eyeWhite, radius = 2.4f, center = Offset(x + f * 3.5f, y - 39.5f))
    drawCircle(Color(0xFF1D3B24), radius = 1.2f, center = Offset(x + f * 4.2f, y - 39.5f))

    // Front arm and Pick-Blade
    val shoulderX = x + f * 6f
    val shoulderY = y - 29f
    val handX = x + f * 10f
    val handY = y - 23f
    drawLine(cloth, Offset(shoulderX, shoulderY), Offset(handX, handY), strokeWidth = 6f, cap = StrokeCap.Round)
    drawLine(ink, Offset(shoulderX, shoulderY), Offset(handX, handY), strokeWidth = 1.2f, cap = StrokeCap.Round)
    drawCircle(skin, radius = 3.2f, center = Offset(handX, handY))

    val swing = when {
        p.attackTimer > 0f -> {
            val t = 1f - p.attackTimer / 0.28f
            -105f + t * 175f
        }
        p.mineCooldown > 0f || engine.mineHeld -> sin(p.animTime * 22f) * 34f - 12f
        !p.grounded -> -18f
        else -> -28f + run * 6f
    }
    rotate(degrees = swing * f, pivot = Offset(handX, handY)) {
        val tipX = handX + f * 15f
        val tipY = handY - 28f
        // Handle outline + wood
        drawLine(ink, Offset(handX, handY + 4f), Offset(tipX, tipY + 3f), strokeWidth = 4.6f, cap = StrokeCap.Round)
        drawLine(ZColors.woodMid, Offset(handX, handY + 4f), Offset(tipX, tipY + 3f), strokeWidth = 3.0f, cap = StrokeCap.Round)
        // Copper pick head
        val head = Path().apply {
            moveTo(tipX - f * 11f, tipY + 4f)
            quadraticBezierTo(tipX - f * 4f, tipY - 10f, tipX + f * 11f, tipY + 2f)
            lineTo(tipX + f * 9f, tipY + 6f)
            quadraticBezierTo(tipX - f * 1f, tipY - 2f, tipX - f * 9f, tipY + 8f)
            close()
        }
        drawPath(head, ZColors.copperMid)
        drawPath(head, ink, style = Stroke(1.4f))
        drawLine(ZColors.copperLight, Offset(tipX - f * 5f, tipY - 1f), Offset(tipX + f * 4f, tipY - 2f), strokeWidth = 1.2f, cap = StrokeCap.Round)
    }

    // Hurt flash
    if (p.hurtFlash > 0f) {
        drawRoundRect(ZColors.blood.copy(alpha = 0.35f), Offset(x - 12f, y - 48f), Size(24f, 48f), CornerRadius(7f, 7f))
    }
    // Dash sparkle
    if (p.dashTimer > 0f) {
        for (i in 0..3) {
            val ox = x - f * (10f + i * 7f)
            drawLine(ZColors.crystal.copy(alpha = 0.5f - i * 0.1f), Offset(ox, y - 30f + i * 5f), Offset(ox - f * 12f, y - 30f + i * 5f), strokeWidth = 2f, cap = StrokeCap.Round)
        }
    }
}

private fun DrawScope.drawEnemy(e: Enemy) {
    val x = e.x
    val y = e.y
    val s = e.size
    val f = e.facing.toFloat()
    val body = if (e.hitFlash > 0f) Color.White else e.type.color
    val ink = Color(0xFF0B0E16)
    val outline = Stroke(width = 1.6f)

    drawOval(Color.Black.copy(alpha = 0.30f), Offset(x - s * 0.45f, y - 5f), Size(s * 0.9f, s * 0.24f))

    // Attack telegraph: a clear ring fills before the blow lands.
    if (e.attackWindup > 0f) {
        val t = (e.attackWindup / 0.45f).coerceIn(0f, 1f)
        drawCircle(ZColors.blood.copy(alpha = 0.08f + 0.16f * t), radius = s * 0.85f, center = Offset(x, y - s * 0.45f))
        drawArc(
            color = ZColors.blood.copy(alpha = 0.85f),
            startAngle = -90f, sweepAngle = 360f * t, useCenter = false,
            topLeft = Offset(x - s * 0.70f, y - s * 1.15f),
            size = Size(s * 1.4f, s * 1.4f),
            style = Stroke(width = 3f, cap = StrokeCap.Round)
        )
    }

    when (e.type) {
        EnemyType.slime -> {
            drawRoundRect(body, Offset(x - s * 0.45f, y - s * 0.75f), Size(s * 0.9f, s * 0.75f), CornerRadius(s * 0.45f, s * 0.45f))
            drawRoundRect(body, Offset(x - s * 0.45f, y - s * 0.75f), Size(s * 0.9f, s * 0.75f), CornerRadius(s * 0.45f, s * 0.45f), style = outline)
            drawOval(Color.White.copy(alpha = 0.30f), Offset(x - s * 0.28f, y - s * 0.65f), Size(s * 0.22f, s * 0.14f))
            drawCircle(Color.White, radius = s * 0.09f, center = Offset(x + f * 0.12f * s, y - s * 0.40f))
            drawCircle(Color.White, radius = s * 0.09f, center = Offset(x + f * 0.30f * s, y - s * 0.40f))
            drawCircle(ink, radius = s * 0.045f, center = Offset(x + f * 0.14f * s, y - s * 0.40f))
            drawCircle(ink, radius = s * 0.045f, center = Offset(x + f * 0.32f * s, y - s * 0.40f))
        }
        EnemyType.bat -> {
            val wingY = y - s * 0.55f
            val flap = sin(e.animTime * 18f) * s * 0.12f
            val wingL = Path().apply {
                moveTo(x - s * 0.15f, y - s * 0.45f)
                lineTo(x - s * 0.85f, wingY - flap)
                lineTo(x - s * 0.55f, y - s * 0.35f)
                close()
            }
            val wingR = Path().apply {
                moveTo(x + s * 0.15f, y - s * 0.45f)
                lineTo(x + s * 0.85f, wingY - flap)
                lineTo(x + s * 0.55f, y - s * 0.35f)
                close()
            }
            drawPath(wingL, body.copy(alpha = 0.85f)); drawPath(wingL, ink, style = outline)
            drawPath(wingR, body.copy(alpha = 0.85f)); drawPath(wingR, ink, style = outline)
            drawCircle(body, radius = s * 0.32f, center = Offset(x, y - s * 0.45f))
            drawCircle(body, radius = s * 0.32f, center = Offset(x, y - s * 0.45f), style = outline)
            drawCircle(ZColors.blood, radius = s * 0.08f, center = Offset(x - s * 0.10f, y - s * 0.48f))
            drawCircle(ZColors.blood, radius = s * 0.08f, center = Offset(x + s * 0.10f, y - s * 0.48f))
        }
        EnemyType.skeleton -> {
            // Ribcage
            drawRoundRect(body, Offset(x - s * 0.20f, y - s * 0.62f), Size(s * 0.40f, s * 0.52f), CornerRadius(3f, 3f))
            drawRoundRect(body, Offset(x - s * 0.20f, y - s * 0.62f), Size(s * 0.40f, s * 0.52f), CornerRadius(3f, 3f), style = outline)
            for (i in 0..2) {
                drawLine(ink.copy(alpha = 0.6f), Offset(x - s * 0.16f, y - s * (0.50f - i * 0.12f)), Offset(x + s * 0.16f, y - s * (0.50f - i * 0.12f)), strokeWidth = 1.2f)
            }
            drawCircle(body, radius = s * 0.26f, center = Offset(x, y - s * 0.80f))
            drawCircle(body, radius = s * 0.26f, center = Offset(x, y - s * 0.80f), style = outline)
            drawCircle(ink, radius = s * 0.07f, center = Offset(x - s * 0.10f, y - s * 0.82f))
            drawCircle(ink, radius = s * 0.07f, center = Offset(x + s * 0.10f, y - s * 0.82f))
            drawLine(ink, Offset(x - s * 0.10f, y - s * 0.70f), Offset(x + s * 0.10f, y - s * 0.70f), strokeWidth = 1.4f)
        }
        else -> {
            val w = s * 0.82f
            val h = s * 0.84f
            // Horns / spikes for some
            if (e.type == EnemyType.thornTreant || e.type == EnemyType.moltenColossus || e.type == EnemyType.voidSentinel) {
                val spike = Path().apply {
                    moveTo(x - w * 0.35f, y - h * 0.92f)
                    lineTo(x - w * 0.50f, y - h * 1.22f)
                    lineTo(x - w * 0.08f, y - h * 0.95f)
                    close()
                }
                val spike2 = Path().apply {
                    moveTo(x + w * 0.35f, y - h * 0.92f)
                    lineTo(x + w * 0.50f, y - h * 1.22f)
                    lineTo(x + w * 0.08f, y - h * 0.95f)
                    close()
                }
                drawPath(spike, body.copy(alpha = 0.9f)); drawPath(spike, ink, style = outline)
                drawPath(spike2, body.copy(alpha = 0.9f)); drawPath(spike2, ink, style = outline)
            }
            if (e.flying) {
                // wings
                drawLine(body.copy(alpha = 0.8f), Offset(x - w * 0.2f, y - h * 0.6f), Offset(x - w * 0.9f, y - h * 0.9f), strokeWidth = s * 0.12f, cap = StrokeCap.Round)
                drawLine(body.copy(alpha = 0.8f), Offset(x + w * 0.2f, y - h * 0.6f), Offset(x + w * 0.9f, y - h * 0.9f), strokeWidth = s * 0.12f, cap = StrokeCap.Round)
            }
            // body
            drawRoundRect(body, Offset(x - w * 0.5f, y - h), Size(w, h), CornerRadius(s * 0.18f, s * 0.18f))
            drawRoundRect(body, Offset(x - w * 0.5f, y - h), Size(w, h), CornerRadius(s * 0.18f, s * 0.18f), style = outline)
            // belly highlight
            drawRoundRect(Color.White.copy(alpha = 0.12f), Offset(x - w * 0.26f, y - h * 0.78f), Size(w * 0.52f, h * 0.30f), CornerRadius(s * 0.12f, s * 0.12f))
            // eyes
            drawCircle(Color.White, radius = s * 0.09f, center = Offset(x + f * 0.12f * w, y - h * 0.68f))
            drawCircle(Color.White, radius = s * 0.09f, center = Offset(x + f * 0.32f * w, y - h * 0.68f))
            drawCircle(ink, radius = s * 0.045f, center = Offset(x + f * 0.14f * w, y - h * 0.68f))
            drawCircle(ink, radius = s * 0.045f, center = Offset(x + f * 0.34f * w, y - h * 0.68f))
            // mouth
            drawLine(ink, Offset(x - w * 0.10f, y - h * 0.45f), Offset(x + w * 0.24f, y - h * 0.45f), strokeWidth = 1.4f, cap = StrokeCap.Round)
        }
    }

    if (e.isGuardian) {
        // Gold crown
        val cw = s * 0.36f
        val cy = y - s * 1.02f
        val crown = Path().apply {
            moveTo(x - cw, cy + 6f)
            lineTo(x - cw, cy - 4f)
            lineTo(x - cw * 0.4f, cy + 2f)
            lineTo(x, cy - 8f)
            lineTo(x + cw * 0.4f, cy + 2f)
            lineTo(x + cw, cy - 4f)
            lineTo(x + cw, cy + 6f)
            close()
        }
        drawPath(crown, ZColors.gold)
        drawPath(crown, Color(0xFF0B0E16), style = Stroke(1.2f))
    }

    // Health bar over a wounded foe (guardians also get a name plate).
    if (e.hp < e.maxHp) {
        val bw = if (e.isGuardian) s * 1.5f else s * 0.95f
        val bx = x - bw / 2f
        val by = y - s * (if (e.isGuardian) 1.34f else 1.12f)
        val frac = (e.hp.toFloat() / e.maxHp.toFloat()).coerceIn(0f, 1f)
        drawRoundRect(Color.Black.copy(alpha = 0.65f), Offset(bx - 1.5f, by - 1.5f), Size(bw + 3f, 7.5f), CornerRadius(3f, 3f))
        drawRoundRect(if (frac > 0.5f) ZColors.moss else ZColors.blood, Offset(bx, by), Size(bw * frac, 4.5f), CornerRadius(2.5f, 2.5f))
        if (e.stun > 0f) {
            drawCircle(ZColors.parchment.copy(alpha = 0.9f), radius = 1.8f, center = Offset(bx + bw + 6f, by + 2f))
        }
    }
}

// ===========================================================================
// HUD
// ===========================================================================

@Composable
private fun GameHud(engine: GameEngine, onPause: () -> Unit, onSatchel: () -> Unit) {
    val v = engine.uiVersion
    @Suppress("UNUSED_VARIABLE") val tick = v
    BoxWithConstraints(modifier = Modifier.fillMaxSize()) {
        val s = (maxHeight.value / 375f).coerceIn(0.8f, 1.5f)
        val dp = { v: Float -> (v * s).dp }

        // Top-left vitals
        Column(
            modifier = Modifier
                .align(Alignment.TopStart)
                .padding(8.dp)
                .clip(RoundedCornerShape(9.dp))
                .background(Color.Black.copy(alpha = 0.62f))
                .border(0.8.dp, ZColors.gold.copy(alpha = 0.25f), RoundedCornerShape(9.dp))
                .padding(horizontal = dp(7f), vertical = dp(6f)),
            verticalArrangement = Arrangement.spacedBy(dp(3f))
        ) {
            // Hearts
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(dp(1f))) {
                for (i in 0 until engine.maxHealth) {
                    Text(
                        text = "♥",
                        color = if (i < engine.health) ZColors.blood else ZColors.parchment.copy(alpha = 0.16f),
                        fontSize = dp(12f).value.sp,
                        lineHeight = dp(12f).value.sp
                    )
                }
            }
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(dp(4f))) {
                Text("STA", color = ZColors.gold.copy(alpha = 0.8f), fontSize = dp(6.5f).value.sp, fontWeight = FontWeight.ExtraBold)
                HudBar(fraction = engine.stamina / 100f, color = ZColors.gold, width = dp(70f), height = dp(5f))
            }
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(dp(4f))) {
                Text("AET", color = ZColors.crystal.copy(alpha = 0.9f), fontSize = dp(6.5f).value.sp, fontWeight = FontWeight.ExtraBold)
                HudBar(fraction = engine.aether / 100f, color = ZColors.crystal, width = dp(70f), height = dp(5f))
            }
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(dp(5f))) {
                Text("⌄", color = ZColors.crystal, fontSize = dp(9f).value.sp, fontWeight = FontWeight.Bold)
                Text(
                    text = if (engine.depth <= 0) "SURFACE" else "${engine.depth} m BELOW",
                    color = ZColors.parchment.copy(alpha = 0.85f), fontSize = dp(7.5f).value.sp, fontWeight = FontWeight.Bold, letterSpacing = 0.5.sp
                )
                Text(
                    text = if (engine.inTown) "WHISPERING MEADOW" else "ACT ${engine.save.actNumeral} · LV ${engine.level}",
                    color = engine.save.actColor, fontSize = dp(7f).value.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 0.5.sp
                )
            }
        }

        // Quest tracker under the vitals
        Column(
            modifier = Modifier
                .align(Alignment.TopStart)
                .padding(top = dp(92f), start = dp(8f))
                .width(dp(196f))
                .clip(RoundedCornerShape(8.dp))
                .background(Color.Black.copy(alpha = 0.50f))
                .border(0.8.dp, ZColors.gold.copy(alpha = 0.20f), RoundedCornerShape(8.dp))
                .padding(horizontal = dp(7f), vertical = dp(5f)),
            verticalArrangement = Arrangement.spacedBy(dp(2f))
        ) {
            Text("NEXT", color = ZColors.gold.copy(alpha = 0.85f), fontSize = dp(6.5f).value.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.2.sp)
            engine.questLines().take(2).forEachIndexed { i, line ->
                Row(verticalAlignment = Alignment.Top) {
                    Box(Modifier.padding(top = dp(3.5f), end = dp(4f)).size(dp(2.5f)).clip(CircleShape).background(if (i == 0) ZColors.gold else ZColors.parchment.copy(alpha = 0.4f)))
                    Text(line, color = ZColors.parchment.copy(alpha = if (i == 0) 0.9f else 0.55f), fontSize = dp(7f).value.sp, lineHeight = dp(9f).value.sp, fontFamily = FontFamily.Serif)
                }
            }
        }

        // Boss banner top center
        val guardian = engine.enemies.firstOrNull { it.isGuardian && !it.dead }
        if (guardian != null) {
            Column(
                modifier = Modifier
                    .align(Alignment.TopCenter)
                    .padding(top = dp(8f))
                    .width(dp(210f))
                    .clip(RoundedCornerShape(7.dp))
                    .background(Color.Black.copy(alpha = 0.55f))
                    .padding(horizontal = dp(8f), vertical = dp(5f)),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text(
                    text = guardian.bossName ?: "WAYGATE GUARDIAN",
                    color = ZColors.gold,
                    fontSize = dp(8f).value.sp,
                    fontWeight = FontWeight.ExtraBold,
                    letterSpacing = 1.2.sp
                )
                HudBar(fraction = guardian.hp.toFloat() / guardian.maxHp.toFloat(), color = ZColors.blood, width = dp(190f), height = dp(4.5f))
            }
        }

        // Top-right chips, pause, satchel, minimap
        Column(
            modifier = Modifier.align(Alignment.TopEnd).padding(8.dp),
            horizontalAlignment = Alignment.End,
            verticalArrangement = Arrangement.spacedBy(dp(4f))
        ) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(dp(4f))) {
                HudChip(icon = "◆", text = "${engine.gold}", iconColor = ZColors.parchment, textColor = ZColors.parchment, s = s)
                HudChip(icon = "★", text = "${engine.score}", iconColor = ZColors.gold, textColor = ZColors.gold, s = s)
                // Pause button
                Box(
                    modifier = Modifier
                        .size(dp(27f))
                        .clip(RoundedCornerShape(7.dp))
                        .background(Color.Black.copy(alpha = 0.5f))
                        .border(0.9.dp, ZColors.gold.copy(alpha = 0.55f), RoundedCornerShape(7.dp))
                        .clickable { onPause() },
                    contentAlignment = Alignment.Center
                ) {
                    Text(if (engine.manualPause) "▶" else "❚❚", color = ZColors.parchment, fontSize = dp(10f).value.sp, fontWeight = FontWeight.Bold)
                }
                // Satchel button
                Box(
                    modifier = Modifier
                        .size(dp(27f))
                        .clip(RoundedCornerShape(7.dp))
                        .background(Color.Black.copy(alpha = 0.5f))
                        .border(0.9.dp, ZColors.gold.copy(alpha = 0.55f), RoundedCornerShape(7.dp))
                        .clickable { onSatchel() },
                    contentAlignment = Alignment.Center
                ) {
                    Text("▣", color = ZColors.parchment, fontSize = dp(12f).value.sp, fontWeight = FontWeight.Bold)
                }
            }
            // Minimap
            Box(
                modifier = Modifier
                    .size(dp(78f))
                    .clip(RoundedCornerShape(10.dp))
                    .background(Color.Black.copy(alpha = 0.62f))
                    .border(1.dp, ZColors.gold.copy(alpha = 0.45f), RoundedCornerShape(10.dp))
            ) {
                val minimap = remember(engine.level) { MinimapArt.render(engine.world) }
                Canvas(modifier = Modifier.fillMaxSize()) {
                    // draw the world minimap cropped around the player
                    val world = engine.world
                    val srcW = (world.cols * 0.42f).toInt().coerceAtLeast(20)
                    val srcH = (world.rows * 0.42f).toInt().coerceAtLeast(20)
                    val pc = (engine.player.x / 32f).toInt()
                    val pr = (engine.player.y / 32f).toInt()
                    val sx = (pc - srcW / 2).coerceIn(0, world.cols - srcW)
                    val sy = (pr - srcH / 2).coerceIn(0, world.rows - srcH)
                    drawImage(
                        image = minimap,
                        srcOffset = IntOffset(sx, sy),
                        srcSize = IntSize(srcW, srcH),
                        dstOffset = IntOffset.Zero,
                        dstSize = IntSize(size.width.toInt(), size.height.toInt()),
                        filterQuality = FilterQuality.None
                    )
                    // player dot
                    val px = size.width * ((pc - sx).toFloat() / srcW)
                    val py = size.height * ((pr - sy).toFloat() / srcH)
                    drawCircle(ZColors.parchment, radius = 2.5f, center = Offset(px, py))
                }
                Text(if (engine.inTown) "TOWN" else "MAP", color = ZColors.gold.copy(alpha = 0.85f), fontSize = dp(6f).value.sp, fontWeight = FontWeight.ExtraBold, modifier = Modifier.padding(start = dp(5f), top = dp(3f)))
            }
        }

        // Hotbar bottom center
        Row(
            modifier = Modifier
                .align(Alignment.BottomCenter)
                .padding(bottom = 4.dp)
                .clip(RoundedCornerShape(8.dp))
                .background(Color.Black.copy(alpha = 0.55f))
                .border(0.8.dp, ZColors.gold.copy(alpha = 0.22f), RoundedCornerShape(8.dp))
                .padding(dp(3.5f)),
            horizontalArrangement = Arrangement.spacedBy(dp(2.5f))
        ) {
            engine.hotbarOrder.forEachIndexed { index, item ->
                val selected = engine.selectedSlot == index
                val count = engine.inventory[item] ?: 0
                Box(
                    modifier = Modifier
                        .size(dp(30f))
                        .clip(RoundedCornerShape(4.5.dp))
                        .background(if (selected) ZColors.gold.copy(alpha = 0.20f) else Color.Black.copy(alpha = 0.35f))
                        .border(if (selected) 1.4.dp else 0.7.dp, if (selected) ZColors.gold else Color.White.copy(alpha = 0.12f), RoundedCornerShape(4.5.dp))
                        .clickable { engine.selectSlot(index) },
                    contentAlignment = Alignment.Center
                ) {
                    HotbarGlyph(item = item, count = count, sizeDp = dp(22f).value.dp, s = s)
                    if (count > 0) {
                        Text(
                            text = "$count",
                            color = ZColors.parchment,
                            fontSize = dp(6.5f).value.sp,
                            fontWeight = FontWeight.ExtraBold,
                            modifier = Modifier.align(Alignment.BottomEnd).padding(end = dp(2f), bottom = dp(1f))
                        )
                    }
                }
            }
        }

        // Toast
        engine.toast?.let { msg ->
            Box(
                modifier = Modifier
                    .align(Alignment.TopCenter)
                    .padding(top = dp(60f))
                    .clip(CapsuleShape)
                    .background(Color.Black.copy(alpha = 0.72f))
                    .border(0.8.dp, ZColors.gold.copy(alpha = 0.35f), CapsuleShape)
                    .padding(horizontal = dp(12f), vertical = dp(5f))
            ) {
                Text(msg, color = ZColors.parchment, fontSize = dp(9f).value.sp, fontWeight = FontWeight.Bold, fontFamily = FontFamily.Serif)
            }
        }
    }
}

@Composable
private fun HudBar(fraction: Float, color: Color, width: androidx.compose.ui.unit.Dp, height: androidx.compose.ui.unit.Dp) {
    Canvas(modifier = Modifier.size(width = width, height = height)) {
        val r = CornerRadius(size.height / 2f, size.height / 2f)
        drawRoundRect(Color.White.copy(alpha = 0.10f), cornerRadius = r)
        val w = (size.width * fraction.coerceIn(0f, 1f)).coerceAtLeast(0f)
        if (w > 0.5f) drawRoundRect(color, size = Size(w, size.height), cornerRadius = r)
        drawRoundRect(Color.Black.copy(alpha = 0.35f), cornerRadius = r, style = Stroke(1f))
    }
}

@Composable
private fun HudChip(icon: String, text: String, iconColor: Color, textColor: Color, s: Float) {
    Row(
        modifier = Modifier
            .clip(RoundedCornerShape(7.dp))
            .background(Color.Black.copy(alpha = 0.55f))
            .border(0.8.dp, ZColors.gold.copy(alpha = 0.22f), RoundedCornerShape(7.dp))
            .padding(horizontal = (6 * s).dp, vertical = (4 * s).dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy((3 * s).dp)
    ) {
        Text(icon, color = iconColor, fontSize = (8 * s).sp, fontWeight = FontWeight.Bold)
        Text(text, color = textColor, fontSize = (9 * s).sp, fontWeight = FontWeight.ExtraBold)
    }
}

@Composable
private fun HotbarGlyph(item: ItemID, count: Int, sizeDp: androidx.compose.ui.unit.Dp, s: Float) {
    Canvas(modifier = Modifier.size(sizeDp)) {
        val c = when (item) {
            ItemID.healthPotion -> ZColors.blood
            ItemID.ironOre -> ZColors.iron
            ItemID.goldOre -> ZColors.gold
            ItemID.crystal -> ZColors.crystal
            ItemID.stone -> ZColors.stone
            ItemID.dirt -> Color(0xFF8A6644)
            ItemID.timber -> Color(0xFF9C7A4E)
            ItemID.ancientBrick -> ZColors.violet
            else -> ZColors.parchment
        }
        val a = if (count > 0) 1f else 0.22f
        when (item) {
            ItemID.healthPotion -> {
                drawRoundRect(c.copy(alpha = a), Offset(size.width * 0.30f, size.height * 0.30f), Size(size.width * 0.40f, size.height * 0.55f), CornerRadius(size.width * 0.16f, size.width * 0.16f))
                drawRect(ZColors.bone.copy(alpha = a), Offset(size.width * 0.40f, size.height * 0.12f), Size(size.width * 0.20f, size.height * 0.20f))
            }
            ItemID.ironOre, ItemID.goldOre, ItemID.stone, ItemID.crystal -> {
                drawCircle(c.copy(alpha = a), radius = size.width * 0.30f, center = Offset(size.width * 0.5f, size.height * 0.5f))
                drawCircle(Color.White.copy(alpha = 0.45f * a), radius = size.width * 0.10f, center = Offset(size.width * 0.40f, size.height * 0.40f))
            }
            else -> {
                drawRoundRect(c.copy(alpha = a), Offset(size.width * 0.20f, size.height * 0.25f), Size(size.width * 0.60f, size.height * 0.50f), CornerRadius(size.width * 0.1f, size.width * 0.1f))
            }
        }
    }
}

// ===========================================================================
// Touch controls
// ===========================================================================

@Composable
private fun ControlsOverlay(engine: GameEngine) {
    BoxWithConstraints(modifier = Modifier.fillMaxSize()) {
        val s = (maxHeight.value / 375f).coerceIn(0.8f, 1.4f)
        val base = (118 * s).dp
        Joystick(
            base = base,
            modifier = Modifier
                .align(Alignment.BottomStart)
                .padding(start = 10.dp, bottom = 10.dp),
            onMove = { engine.moveX = it }
        )

        // Right cluster
        Column(
            modifier = Modifier.align(Alignment.BottomEnd).padding(end = 10.dp, bottom = 10.dp),
            horizontalAlignment = Alignment.End
        ) {
            if (engine.nearVillager != null) {
                TouchActionButton(
                    label = "TALK",
                    diameter = (62 * s).dp,
                    tint = ZColors.moss,
                    glyph = Glyph.Talk,
                    onPress = { engine.interact() },
                    onRelease = { }
                )
            }
            Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                if (engine.dashUnlocked) {
                    TouchActionButton(
                        label = "DASH",
                        diameter = (54 * s).dp,
                        tint = ZColors.crystal,
                        glyph = Glyph.Dash,
                        onPress = { engine.dashRequested = true },
                        onRelease = { }
                    )
                }
                TouchActionButton(
                    label = "JUMP",
                    diameter = (60 * s).dp,
                    tint = ZColors.gold,
                    glyph = Glyph.Jump,
                    onPress = { engine.jumpRequested = true; engine.jumpHeld = true },
                    onRelease = { engine.jumpHeld = false }
                )
            }
            Row(
                modifier = Modifier.padding(bottom = (10 * s).dp),
                verticalAlignment = Alignment.Bottom,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                TouchActionButton(
                    label = "MINE",
                    diameter = (68 * s).dp,
                    tint = ZColors.crystal,
                    glyph = Glyph.Mine,
                    onPress = { engine.mineHeld = true },
                    onRelease = { engine.mineHeld = false }
                )
                TouchActionButton(
                    label = "STRIKE",
                    diameter = (80 * s).dp,
                    tint = ZColors.gold,
                    glyph = Glyph.Strike,
                    onPress = { engine.attackHeld = true },
                    onRelease = { engine.attackHeld = false }
                )
            }
        }
    }
}

@Composable
private fun Joystick(base: androidx.compose.ui.unit.Dp, modifier: Modifier, onMove: (Float) -> Unit) {
    var knob by remember { mutableStateOf(Offset.Zero) }
    Canvas(
        modifier = modifier
            .size(base)
            .pointerInput(Unit) {
                val maxRadius = size.width * 0.30f
                awaitEachGesture {
                    val down = awaitFirstDown(requireUnconsumed = false)
                    down.consume()
                    val center = Offset(size.width / 2f, size.height / 2f)
                    fun apply(pos: Offset) {
                        val d = pos - center
                        val len = sqrt(d.x * d.x + d.y * d.y)
                        val clamped = if (len > maxRadius) d * (maxRadius / max(len, 0.0001f)) else d
                        knob = clamped
                        val nx = clamped.x / maxRadius
                        onMove(if (abs(nx) < 0.16f) 0f else nx.coerceIn(-1f, 1f))
                    }
                    apply(down.position)
                    while (true) {
                        val event = awaitPointerEvent()
                        val change = event.changes.firstOrNull { it.id == down.id } ?: break
                        if (!change.pressed) break
                        apply(change.position)
                        change.consume()
                    }
                    knob = Offset.Zero
                    onMove(0f)
                }
            }
    ) {
        val r = size.minDimension / 2f
        val c = Offset(size.width / 2f, size.height / 2f)
        drawCircle(
            brush = Brush.radialGradient(
                colors = listOf(Color.Black.copy(alpha = 0.50f), Color.Black.copy(alpha = 0.28f)),
                center = c,
                radius = r
            ),
            radius = r,
            center = c
        )
        drawCircle(ZColors.parchment.copy(alpha = 0.22f), radius = r - 1.5f, center = c, style = Stroke(2.2f))
        drawCircle(ZColors.gold.copy(alpha = 0.16f), radius = r * 0.88f, center = c, style = Stroke(1.5f))
        drawCircle(Color.White.copy(alpha = 0.12f), radius = r * 0.80f, center = c, style = Stroke(1.2f))
        val knobCenter = c + knob
        val knobR = r * 0.40f
        drawCircle(
            brush = Brush.linearGradient(
                colors = listOf(ZColors.parchment.copy(alpha = 0.30f), Color.Black.copy(alpha = 0.55f)),
                start = knobCenter - Offset(knobR, knobR),
                end = knobCenter + Offset(knobR, knobR)
            ),
            radius = knobR,
            center = knobCenter
        )
        drawCircle(ZColors.gold.copy(alpha = 0.55f), radius = knobR, center = knobCenter, style = Stroke(2.2f))
        drawCircle(ZColors.gold.copy(alpha = 0.55f), radius = knobR * 0.22f, center = knobCenter)
    }
}

private enum class Glyph { Jump, Strike, Mine, Dash, Talk }

@Composable
private fun TouchActionButton(
    label: String,
    diameter: androidx.compose.ui.unit.Dp,
    tint: Color,
    glyph: Glyph,
    onPress: () -> Unit,
    onRelease: () -> Unit
) {
    var pressed by remember { mutableStateOf(false) }
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = Modifier
            .pointerInput(Unit) {
                detectTapGestures(
                    onPress = {
                        pressed = true
                        onPress()
                        tryAwaitRelease()
                        pressed = false
                        onRelease()
                    }
                )
            }
    ) {
        Canvas(modifier = Modifier.size(diameter)) {
            val r = size.minDimension / 2f
            val c = Offset(size.width / 2f, size.height / 2f)
            val scale = if (pressed) 0.92f else 1f
            withTransform({ scale(scale, scale, pivot = c) }) {
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(tint.copy(alpha = if (pressed) 0.46f else 0.32f), Color.Black.copy(alpha = 0.72f)),
                        center = c,
                        radius = r * 0.82f
                    ),
                    radius = r - 1.5f,
                    center = c
                )
                drawCircle(tint.copy(alpha = if (pressed) 0.95f else 0.55f), radius = r - 1.5f, center = c, style = Stroke(3f))
                drawCircle(Color.White.copy(alpha = 0.10f), radius = r - 9f, center = c, style = Stroke(1.5f))
                drawActionGlyph(glyph, c, r * 0.52f)
            }
        }
        Text(
            text = label,
            color = ZColors.parchment.copy(alpha = 0.75f),
            fontSize = 9.sp,
            fontWeight = FontWeight.ExtraBold,
            letterSpacing = 1.5.sp,
            modifier = Modifier.padding(top = 4.dp)
        )
    }
}

private fun DrawScope.drawActionGlyph(glyph: Glyph, c: Offset, r: Float) {
    val ink = Color(0xFF0B0E16)
    when (glyph) {
        Glyph.Jump -> {
            val path = Path().apply {
                moveTo(c.x, c.y - r)
                lineTo(c.x + r * 0.75f, c.y + r * 0.15f)
                lineTo(c.x + r * 0.28f, c.y + r * 0.15f)
                lineTo(c.x + r * 0.28f, c.y + r)
                lineTo(c.x - r * 0.28f, c.y + r)
                lineTo(c.x - r * 0.28f, c.y + r * 0.15f)
                lineTo(c.x - r * 0.75f, c.y + r * 0.15f)
                close()
            }
            drawPath(path, ZColors.gold)
            drawPath(path, ink, style = Stroke(1.8f))
        }
        Glyph.Strike, Glyph.Mine -> {
            val headColor = if (glyph == Glyph.Strike) ZColors.parchment else ZColors.iron
            val handleColor = if (glyph == Glyph.Strike) ZColors.gold else ZColors.dirt
            // handle from bottom-left to top-right
            drawLine(ink, Offset(c.x - r * 0.55f, c.y + r * 0.70f), Offset(c.x + r * 0.45f, c.y - r * 0.45f), strokeWidth = r * 0.36f, cap = StrokeCap.Round)
            drawLine(handleColor, Offset(c.x - r * 0.55f, c.y + r * 0.70f), Offset(c.x + r * 0.45f, c.y - r * 0.45f), strokeWidth = r * 0.22f, cap = StrokeCap.Round)
            // pick head arc across the top
            val path = Path().apply {
                moveTo(c.x - r * 0.85f, c.y - r * 0.15f)
                quadraticBezierTo(c.x - r * 0.10f, c.y - r * 1.05f, c.x + r * 0.95f, c.y - r * 0.30f)
                lineTo(c.x + r * 0.80f, c.y - r * 0.05f)
                quadraticBezierTo(c.x - r * 0.05f, c.y - r * 0.65f, c.x - r * 0.70f, c.y + r * 0.10f)
                close()
            }
            drawPath(path, headColor)
            drawPath(path, ink, style = Stroke(1.8f))
        }
        Glyph.Talk -> {
            drawRoundRect(ZColors.ink.copy(alpha = 0.85f), Offset(c.x - r * 0.9f, c.y - r * 0.65f), Size(r * 1.8f, r * 1.15f), CornerRadius(r * 0.2f, r * 0.2f))
            drawRoundRect(ZColors.parchment.copy(alpha = 0.9f), Offset(c.x - r * 0.9f, c.y - r * 0.65f), Size(r * 1.8f, r * 1.15f), CornerRadius(r * 0.2f, r * 0.2f), style = Stroke(1.6f))
            for (i in 0..2) {
                drawCircle(ZColors.gold, radius = r * 0.10f, center = Offset(c.x - r * 0.35f + i * r * 0.35f, c.y - r * 0.08f))
            }
            val tail = Path().apply {
                moveTo(c.x - r * 0.25f, c.y + r * 0.50f)
                lineTo(c.x + r * 0.10f, c.y + r * 0.50f)
                lineTo(c.x - r * 0.20f, c.y + r * 0.82f)
                close()
            }
            drawPath(tail, ZColors.parchment.copy(alpha = 0.9f))
        }
        Glyph.Dash -> {
            drawCircle(ZColors.crystal, radius = r * 0.85f, center = c)
            drawCircle(ink, radius = r * 0.85f, center = c, style = Stroke(1.8f))
            val arrow = Path().apply {
                moveTo(c.x - r * 0.55f, c.y + r * 0.45f)
                lineTo(c.x + r * 0.45f, c.y - r * 0.45f)
                lineTo(c.x + r * 0.45f, c.y - r * 0.02f)
                lineTo(c.x + r * 0.02f, c.y - r * 0.45f)
            }
            drawPath(arrow, ink, style = Stroke(r * 0.22f, cap = StrokeCap.Round))
        }
    }
}

// ===========================================================================
// Overlays
// ===========================================================================

@Composable
private fun VillagerCardOverlay(engine: GameEngine) {
    val card = engine.activeVillager ?: return
    Box(
        modifier = Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.72f)),
        contentAlignment = Alignment.Center
    ) {
        Column(
            modifier = Modifier
                .width(430.dp)
                .clip(RoundedCornerShape(13.dp))
                .background(Color(0xFF0E1017))
                .border(1.dp, ZColors.gold.copy(alpha = 0.35f), RoundedCornerShape(13.dp))
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(
                    modifier = Modifier.size(34.dp).clip(CircleShape).background(ZColors.gold.copy(alpha = 0.16f)).border(1.dp, ZColors.gold.copy(alpha = 0.5f), CircleShape),
                    contentAlignment = Alignment.Center
                ) {
                    Text("☺", color = ZColors.gold, fontSize = 16.sp)
                }
                Spacer(Modifier.width(9.dp))
                Column {
                    Text(card.name, color = ZColors.gold, fontSize = 14.sp, fontWeight = FontWeight.Black, fontFamily = FontFamily.Serif, letterSpacing = 1.sp)
                    Text(card.role, color = ZColors.parchment.copy(alpha = 0.5f), fontSize = 8.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
                }
            }
            card.lines.forEach { line ->
                Text("“$line”", color = ZColors.parchment.copy(alpha = 0.9f), fontSize = 9.5.sp, lineHeight = 14.sp, fontFamily = FontFamily.Serif)
            }
            Box(Modifier.fillMaxWidth().height(0.7.dp).background(Color.White.copy(alpha = 0.10f)))
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("QUEST", color = ZColors.crystal, fontSize = 8.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.2.sp)
                Spacer(Modifier.width(7.dp))
                Text(card.quest, color = ZColors.parchment.copy(alpha = 0.8f), fontSize = 8.5.sp, fontFamily = FontFamily.Serif)
            }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                GoldButton("THANK YOU") { engine.closeVillagerCard() }
                OutlineButton("BACK TO THE VILLAGE") { engine.closeVillagerCard() }
            }
        }
    }
}

@Composable
private fun PauseOverlay(onResume: () -> Unit, onSatchel: () -> Unit, onExit: () -> Unit) {
    Box(modifier = Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.62f)), contentAlignment = Alignment.Center) {
        Column(
            modifier = Modifier
                .clip(RoundedCornerShape(13.dp))
                .background(Color(0xFF0E1017))
                .border(1.dp, ZColors.gold.copy(alpha = 0.30f), RoundedCornerShape(13.dp))
                .padding(horizontal = 26.dp, vertical = 18.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(9.dp)
        ) {
            Text("PAUSED", color = ZColors.parchment, fontSize = 21.sp, fontWeight = FontWeight.Black, fontFamily = FontFamily.Serif, letterSpacing = 2.4.sp)
            Text("The mine waits. Your satchel, forge and town are still open.", color = ZColors.parchment.copy(alpha = 0.55f), fontSize = 9.sp, fontFamily = FontFamily.Serif)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                GoldButton("RESUME") { onResume() }
                OutlineButton("SATCHEL") { onSatchel() }
                OutlineButton("RETURN TO TITLE", tint = ZColors.parchment.copy(alpha = 0.7f)) { onExit() }
            }
        }
    }
}

@Composable
private fun DeathOverlay(engine: GameEngine, onRetry: () -> Unit, onAbandon: () -> Unit) {
    val summary = engine.runSummary
    Box(modifier = Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.72f)), contentAlignment = Alignment.Center) {
        Column(
            modifier = Modifier
                .clip(RoundedCornerShape(13.dp))
                .background(Color(0xFF0E1017))
                .border(1.dp, ZColors.blood.copy(alpha = 0.35f), RoundedCornerShape(13.dp))
                .padding(horizontal = 22.dp, vertical = 16.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(7.dp)
        ) {
            Text("♡", color = ZColors.blood, fontSize = 26.sp, fontWeight = FontWeight.Bold)
            Text("THE DEEP CLAIMS YOU", color = ZColors.parchment, fontSize = 21.sp, fontWeight = FontWeight.Black, fontFamily = FontFamily.Serif, letterSpacing = 2.4.sp)
            Text(
                "Your lantern gutters out beneath ${summary?.levelName ?: "Zelaria"}. The Corruption keeps what it takes, but the villagers keep your satchel.",
                color = ZColors.parchment.copy(alpha = 0.55f), fontSize = 8.sp, fontFamily = FontFamily.Serif, textAlign = TextAlign.Center
            )
            if (summary != null) {
                Row(horizontalArrangement = Arrangement.spacedBy(14.dp), modifier = Modifier.padding(top = 2.dp)) {
                    SummaryStat("RENOWN", "${summary.score}")
                    SummaryStat("DEPTH", "${summary.depth} m")
                    SummaryStat("SLAIN", "${summary.kills}")
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(top = 4.dp)) {
                GoldButton("RISE AGAIN") { onRetry() }
                OutlineButton("RETURN TO TITLE", tint = ZColors.parchment.copy(alpha = 0.7f)) { onAbandon() }
            }
        }
    }
}

@Composable
private fun LevelCompleteOverlay(engine: GameEngine, onContinue: () -> Unit, onAbandon: () -> Unit) {
    val summary = engine.runSummary
    Box(modifier = Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.68f)), contentAlignment = Alignment.Center) {
        Column(
            modifier = Modifier
                .clip(RoundedCornerShape(13.dp))
                .background(Color(0xFF0E1017))
                .border(1.dp, ZColors.gold.copy(alpha = 0.4f), RoundedCornerShape(13.dp))
                .padding(horizontal = 22.dp, vertical = 16.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(7.dp)
        ) {
            Text("✦", color = ZColors.gold, fontSize = 26.sp)
            Text("WAYGATE OPENED", color = ZColors.gold, fontSize = 21.sp, fontWeight = FontWeight.Black, fontFamily = FontFamily.Serif, letterSpacing = 2.4.sp)
            Text(
                "The road east opens past ${summary?.levelName ?: "the mine"}.",
                color = ZColors.parchment.copy(alpha = 0.65f), fontSize = 9.sp, fontFamily = FontFamily.Serif
            )
            if (summary != null) {
                Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                    SummaryStat("RENOWN", "${summary.score}")
                    SummaryStat("DEPTH", "${summary.depth} m")
                    SummaryStat("SLAIN", "${summary.kills}")
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(top = 4.dp)) {
                GoldButton("DESCEND DEEPER") { onContinue() }
                OutlineButton("RETURN TO TITLE", tint = ZColors.parchment.copy(alpha = 0.7f)) { onAbandon() }
            }
        }
    }
}

@Composable
private fun SummaryStat(label: String, value: String) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Text(value, color = ZColors.gold, fontSize = 13.sp, fontWeight = FontWeight.Black)
        Text(label, color = ZColors.parchment.copy(alpha = 0.45f), fontSize = 6.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.2.sp)
    }
}

@Composable
private fun GoldButton(label: String, onClick: () -> Unit) {
    Box(
        modifier = Modifier
            .clip(CapsuleShape)
            .background(Brush.verticalGradient(listOf(ZColors.parchment, ZColors.gold)))
            .clickable { onClick() }
            .padding(horizontal = 16.dp, vertical = 7.dp)
    ) {
        Text(label, color = Color(0xFF0E1116), fontSize = 9.sp, fontWeight = FontWeight.Black, fontFamily = FontFamily.Serif, letterSpacing = 1.2.sp)
    }
}

@Composable
private fun OutlineButton(label: String, tint: Color = ZColors.parchment.copy(alpha = 0.7f), onClick: () -> Unit) {
    Box(
        modifier = Modifier
            .clip(CapsuleShape)
            .border(0.9.dp, Color.White.copy(alpha = 0.22f), CapsuleShape)
            .clickable { onClick() }
            .padding(horizontal = 14.dp, vertical = 7.dp)
    ) {
        Text(label, color = tint, fontSize = 8.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
    }
}

// ===========================================================================
// Satchel / camp menu (Forge, Town, Skills, Codex)
// ===========================================================================

@Composable
private fun SatchelMenu(engine: GameEngine, onClose: () -> Unit, onShowHelp: () -> Unit, onSettings: () -> Unit, onAvatar: () -> Unit, onExitToTitle: () -> Unit) {
    val tabs = listOf("FORGE", "TOWN", "SKILLS", "CODEX")
    Box(modifier = Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.72f)), contentAlignment = Alignment.Center) {
        Column(
            modifier = Modifier
                .fillMaxWidth(0.92f)
                .fillMaxHeight(0.92f)
                .clip(RoundedCornerShape(13.dp))
                .background(Color(0xFF0E1017))
                .border(1.dp, ZColors.gold.copy(alpha = 0.30f), RoundedCornerShape(13.dp))
                .padding(12.dp)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("SATCHEL & CAMP", color = ZColors.gold, fontSize = 15.sp, fontWeight = FontWeight.Black, fontFamily = FontFamily.Serif, letterSpacing = 2.sp)
                Spacer(Modifier.width(14.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                    tabs.forEachIndexed { i, name ->
                        Box(
                            modifier = Modifier
                                .clip(CapsuleShape)
                                .background(if (engine.menuTab == i) ZColors.gold.copy(alpha = 0.20f) else Color.Transparent)
                                .border(0.9.dp, if (engine.menuTab == i) ZColors.gold else Color.White.copy(alpha = 0.18f), CapsuleShape)
                                .clickable { engine.menuTab = i }
                                .padding(horizontal = 10.dp, vertical = 5.dp)
                        ) {
                            Text(name, color = if (engine.menuTab == i) ZColors.gold else ZColors.parchment.copy(alpha = 0.65f), fontSize = 8.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
                        }
                    }
                }
                Spacer(Modifier.weight(1f))
                Row(horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                    OutlineButton("HELP", tint = ZColors.gold) { onShowHelp() }
                    OutlineButton("AVATAR", tint = ZColors.crystal) { onAvatar() }
                    OutlineButton("SETTINGS") { onSettings() }
                    GoldButton("CLOSE") { onClose() }
                }
            }
            Box(Modifier.fillMaxWidth().padding(vertical = 6.dp).height(0.7.dp).background(Color.White.copy(alpha = 0.10f)))
            Column(
                modifier = Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(end = 4.dp),
                verticalArrangement = Arrangement.spacedBy(7.dp)
            ) {
                when (engine.menuTab) {
                    0 -> ForgeTab(engine)
                    1 -> TownTab(engine)
                    2 -> SkillsTab(engine)
                    else -> CodexTab(engine)
                }
                Spacer(Modifier.height(2.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlineButton("RETURN TO TITLE", tint = ZColors.blood) { onExitToTitle() }
                }
            }
        }
    }
}

@Composable
private fun ForgeTab(engine: GameEngine) {
    val tierName = when (engine.pickTier) {
        1 -> "Copper Pick-Blade"
        2 -> "Iron-Bound Pick-Blade"
        3 -> "Sunstone Pick-Blade"
        4 -> "Obsidian Pick-Blade"
        5 -> "Mythril Pick-Blade"
        6 -> "Astral Pick-Blade"
        7 -> "True Master Pick-Blade"
        else -> "Pick-Blade"
    }
    MenuCard("FORGE") {
        Text("$tierName  ·  Tier ${engine.pickTier}  ·  Damage ${2 + engine.pickTier * 2}", color = ZColors.parchment, fontSize = 10.sp, fontWeight = FontWeight.Bold, fontFamily = FontFamily.Serif)
        Text("Mine ore and timber in the depths, then re-forge your Pick-Blade on the waygate road.", color = ZColors.parchment.copy(alpha = 0.55f), fontSize = 8.sp, fontFamily = FontFamily.Serif)
        val cost = engine.nextForgeTierCost()
        if (cost == null) {
            Text("Your Pick-Blade is fully forged.", color = ZColors.gold, fontSize = 9.sp, fontWeight = FontWeight.Bold)
        } else {
            val (mats, nextItem) = cost
            Text("NEXT: ${nextItem.displayName}", color = ZColors.gold, fontSize = 9.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                mats.forEach { (item, need) ->
                    val have = engine.inventory[item] ?: 0
                    Text("${item.displayName}  $have/$need", color = if (have >= need) ZColors.moss else ZColors.parchment.copy(alpha = 0.65f), fontSize = 8.sp, fontWeight = FontWeight.Bold)
                }
            }
            GoldButton("FORGE PICK-BLADE") { engine.forgeNextPick() }
        }
    }
    MenuCard("GEAR & STATS") {
        Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
            Column { Text("DAMAGE", color = ZColors.parchment.copy(alpha = 0.45f), fontSize = 6.5.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp); Text("${engine.attackDamage}", color = ZColors.gold, fontSize = 12.sp, fontWeight = FontWeight.Black) }
            Column { Text("HEARTS", color = ZColors.parchment.copy(alpha = 0.45f), fontSize = 6.5.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp); Text("${engine.maxHealth}", color = ZColors.blood, fontSize = 12.sp, fontWeight = FontWeight.Black) }
            Column { Text("RELICS", color = ZColors.parchment.copy(alpha = 0.45f), fontSize = 6.5.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp); Text("${engine.relics}", color = ZColors.crystal, fontSize = 12.sp, fontWeight = FontWeight.Black) }
            Column { Text("DIFFICULTY", color = ZColors.parchment.copy(alpha = 0.45f), fontSize = 6.5.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp); Text(engine.save.difficultyKind.label, color = ZColors.moss, fontSize = 9.sp, fontWeight = FontWeight.Black) }
        }
        Text("Pick-Blade damage rises with each forged tier. Relics come from guardians and raise your power.", color = ZColors.parchment.copy(alpha = 0.55f), fontSize = 8.sp, fontFamily = FontFamily.Serif)
    }
    MenuCard("SATCHEL MATERIALS") {
        val items = engine.inventory.filter { it.value > 0 && it.key.category == "Material" }
        if (items.isEmpty()) {
            Text("Your satchel is empty. Mine some blocks.", color = ZColors.parchment.copy(alpha = 0.55f), fontSize = 8.sp, fontFamily = FontFamily.Serif)
        } else {
            items.entries.chunked(4).forEach { row ->
                Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                    row.forEach { (item, count) ->
                        Text("${item.displayName}: $count", color = ZColors.parchment.copy(alpha = 0.85f), fontSize = 8.sp, fontWeight = FontWeight.Bold)
                    }
                }
            }
        }
    }
}

@Composable
private fun TownTab(engine: GameEngine) {
    MenuCard("WHISPERING MEADOW") {
        Text("Five villagers live in the meadow. Walk up to them in the village and tap TALK to read their card.", color = ZColors.parchment.copy(alpha = 0.6f), fontSize = 8.sp, fontFamily = FontFamily.Serif)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            GoldButton(if (engine.inTown) "LEAVE THE VILLAGE" else "WALK INTO THE VILLAGE") {
                if (engine.inTown) engine.leaveTown() else engine.enterTown()
            }
        }
        Villager("Mira the Wayfinder", "“Every level seals its gate behind a guardian. Break it, then step through.”")
        Villager("Tomas the Smith", "“Bring me iron and timber and I will forge a keener Pick-Blade.”")
        Villager("Elowen the Herbalist", "“Elixirs of Vigor rest in your satchel. Tap the red slot to drink.”")
        Villager("Brann the Watcher", "“Barkolith roots himself before he slams. Watch the ring, then dash through.”")
        Villager("Sable the Archivist", "“Relics of the old Aether Core hum when a guardian falls.”")
    }
    MenuCard("TRAVEL THE WAYGATE ROAD") {
        Text("ACT ${engine.save.actNumeral} · LV ${engine.level} unlocked", color = ZColors.gold, fontSize = 9.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            (1..maxOf(1, engine.save.level)).chunked(7).forEach { row ->
                Row(horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                    row.forEach { lv ->
                        val current = lv == engine.level
                        Box(
                            modifier = Modifier
                                .clip(RoundedCornerShape(5.dp))
                                .background(if (current) ZColors.gold.copy(alpha = 0.25f) else Color.Black.copy(alpha = 0.35f))
                                .border(0.8.dp, if (current) ZColors.gold else Color.White.copy(alpha = 0.16f), RoundedCornerShape(5.dp))
                                .clickable { engine.travelToLevel(lv) }
                                .padding(horizontal = 8.dp, vertical = 5.dp)
                        ) {
                            Text("LV $lv", color = if (current) ZColors.gold else ZColors.parchment.copy(alpha = 0.75f), fontSize = 8.sp, fontWeight = FontWeight.ExtraBold)
                        }
                    }
                }
            }
        }
        GoldButton("DESCEND TO ACT ${engine.save.actNumeral} · LV ${engine.level}") { engine.travelToLevel(engine.level) }
    }
}

@Composable
private fun Villager(name: String, line: String) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(7.dp))
            .background(Color.White.copy(alpha = 0.035f))
            .padding(horizontal = 8.dp, vertical = 5.dp)
    ) {
        Text(name, color = ZColors.gold, fontSize = 8.5.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 0.8.sp)
        Text(line, color = ZColors.parchment.copy(alpha = 0.82f), fontSize = 8.5.sp, fontFamily = FontFamily.Serif, lineHeight = 11.sp)
    }
}

@Composable
private fun SkillsTab(engine: GameEngine) {
    val points = engine.save.completedLevels
    MenuCard("RESONANCE SKILLS") {
        Text("Resonance Points: $points", color = ZColors.crystal, fontSize = 10.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
        Text("Spend Resonance Points on the three skill branches.", color = ZColors.parchment.copy(alpha = 0.55f), fontSize = 8.sp, fontFamily = FontFamily.Serif)
        SkillRow("BLADE", "Keen Edge — each tier raises Pick-Blade damage (current ${2 + engine.pickTier * 2}).")
        SkillRow("DELVER", "Deep Lungs — Stamina refills faster while you wait.")
        SkillRow("GALE", "Gale Dash — DASH unlocks even before you own the Grapple Vine.")
    }
}

@Composable
private fun SkillRow(title: String, detail: String) {
    Row(verticalAlignment = Alignment.Top, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        Box(modifier = Modifier.width(64.dp).clip(RoundedCornerShape(5.dp)).background(Color.White.copy(alpha = 0.06f)).padding(vertical = 4.dp), contentAlignment = Alignment.Center) {
            Text(title, color = ZColors.gold, fontSize = 8.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
        }
        Text(detail, color = ZColors.parchment.copy(alpha = 0.82f), fontSize = 8.5.sp, fontFamily = FontFamily.Serif)
    }
}

@Composable
private fun CodexTab(engine: GameEngine) {
    MenuCard("CODEX") {
        Text("TROPHIES    ${engine.save.completedLevels}/21 expeditions", color = ZColors.parchment.copy(alpha = 0.85f), fontSize = 9.sp, fontWeight = FontWeight.Bold)
        Text("HEARTS    ${engine.save.maxHearts}/20", color = ZColors.parchment.copy(alpha = 0.85f), fontSize = 9.sp, fontWeight = FontWeight.Bold)
        Text("GRAPPLE VINE    ${if (engine.dashUnlocked) "Earned — DASH ready" else "Clear Level 2 to earn"}", color = ZColors.parchment.copy(alpha = 0.85f), fontSize = 9.sp, fontWeight = FontWeight.Bold)
        Text("PICK-BLADE DAMAGE TABLE", color = ZColors.gold, fontSize = 8.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp, modifier = Modifier.padding(top = 3.dp))
        Text("Copper 2  ·  Iron 4  ·  Sunstone 7  ·  Obsidian 11  ·  Mythril 16  ·  Astral 22  ·  True Master 30", color = ZColors.parchment.copy(alpha = 0.75f), fontSize = 8.sp, fontFamily = FontFamily.Serif)
    }
}

@Composable
private fun MenuCard(title: String, content: @Composable ColumnScope.() -> Unit) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(9.dp))
            .background(Color.White.copy(alpha = 0.035f))
            .border(0.8.dp, ZColors.gold.copy(alpha = 0.16f), RoundedCornerShape(9.dp))
            .padding(9.dp),
        verticalArrangement = Arrangement.spacedBy(5.dp)
    ) {
        Text(title, color = ZColors.gold.copy(alpha = 0.9f), fontSize = 9.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.4.sp)
        content()
    }
}

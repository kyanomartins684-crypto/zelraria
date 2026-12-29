package com.example.zelraria

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/**
 * Avatar editor: hair, skin, clothes colour and face detail. The choice is
 * written to the save file and used by the in-game knight art.
 */
@Composable
fun AvatarEditor(
    save: SaveState,
    onSave: (skin: Int, hair: Int, clothes: Int, face: Int) -> Unit,
    onClose: () -> Unit
) {
    var skin by remember { mutableIntStateOf(save.skin) }
    var hair by remember { mutableIntStateOf(save.hair) }
    var clothes by remember { mutableIntStateOf(save.clothes) }
    var face by remember { mutableIntStateOf(save.face) }

    Box(
        modifier = Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.82f)),
        contentAlignment = Alignment.Center
    ) {
        Column(
            modifier = Modifier
                .width(560.dp)
                .clip(RoundedCornerShape(14.dp))
                .background(Color(0xFF10141C))
                .border(1.dp, ZColors.gold.copy(alpha = 0.32f), RoundedCornerShape(14.dp))
                .padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(9.dp)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("AVATAR", color = ZColors.gold, fontSize = 16.sp, fontWeight = FontWeight.Black, fontFamily = FontFamily.Serif, letterSpacing = 2.sp)
                Spacer(Modifier.width(10.dp))
                Text("Dress your knight-miner", color = ZColors.parchment.copy(alpha = 0.5f), fontSize = 8.sp, fontFamily = FontFamily.Serif)
                Spacer(Modifier.weight(1f))
                Box(
                    Modifier.clip(RoundedCornerShape(50)).background(ZColors.gold).clickable {
                        onSave(skin, hair, clothes, face)
                        onClose()
                    }.padding(horizontal = 14.dp, vertical = 6.dp)
                ) {
                    Text("SAVE & CLOSE", color = Color(0xFF0E1116), fontSize = 8.sp, fontWeight = FontWeight.Black, letterSpacing = 1.sp)
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                // Live preview
                Box(
                    modifier = Modifier
                        .size(150.dp)
                        .clip(RoundedCornerShape(10.dp))
                        .background(Color(0xFF1A2230))
                        .border(0.9.dp, ZColors.gold.copy(alpha = 0.2f), RoundedCornerShape(10.dp))
                ) {
                    Canvas(Modifier.fillMaxSize()) {
                        drawAvatarPreview(size.width / 2f, size.height * 0.9f, size.height / 120f, skin, hair, clothes, face)
                    }
                }
                Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    SwatchRow("SKIN", Avatar.skins, skin) { skin = it }
                    SwatchRow("HAIR", Avatar.hairs, hair) { hair = it }
                    SwatchRow("CLOTHES", Avatar.clothes, clothes) { clothes = it }
                    Column {
                        Text("FACE", color = ZColors.gold.copy(alpha = 0.9f), fontSize = 8.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.2.sp)
                        Row(horizontalArrangement = Arrangement.spacedBy(5.dp), modifier = Modifier.padding(top = 4.dp)) {
                            Avatar.faces.forEachIndexed { i, name ->
                                val active = face == i
                                Box(
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(50))
                                        .background(if (active) ZColors.gold.copy(alpha = 0.22f) else Color.Black.copy(alpha = 0.3f))
                                        .border(0.9.dp, if (active) ZColors.gold else Color.White.copy(alpha = 0.16f), RoundedCornerShape(50))
                                        .clickable { face = i }
                                        .padding(horizontal = 9.dp, vertical = 5.dp)
                                ) {
                                    Text(name, color = if (active) ZColors.gold else ZColors.parchment.copy(alpha = 0.7f), fontSize = 7.5.sp, fontWeight = FontWeight.ExtraBold)
                                }
                            }
                        }
                    }
                }
            }
            Text(
                "Your look is saved with your progress and shown in the mine, the village and this card.",
                color = ZColors.parchment.copy(alpha = 0.5f), fontSize = 8.sp, fontFamily = FontFamily.Serif
            )
        }
    }
}

@Composable
private fun SwatchRow(label: String, colors: List<Color>, selected: Int, onPick: (Int) -> Unit) {
    Column {
        Text(label, color = ZColors.gold.copy(alpha = 0.9f), fontSize = 8.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.2.sp)
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.padding(top = 4.dp)) {
            colors.forEachIndexed { i, c ->
                Box(
                    modifier = Modifier
                        .size(24.dp)
                        .clip(CircleShape)
                        .background(c)
                        .border(if (selected == i) 2.5.dp else 1.dp, if (selected == i) ZColors.gold else Color.Black.copy(alpha = 0.5f), CircleShape)
                        .clickable { onPick(i) }
                )
            }
        }
    }
}

/** Draws the knight at any scale, using the chosen avatar colours. */
private fun DrawScope.drawAvatarPreview(cx: Float, feetY: Float, unit: Float, skinI: Int, hairI: Int, clothI: Int, face: Int) {
    val ink = Color(0xFF0B0E16)
    val skin = Avatar.skin(skinI)
    val hair = Avatar.hair(hairI)
    val hairDark = Avatar.hairDark(hair)
    val cloth = Avatar.cloth(clothI)
    val clothLight = Avatar.clothLight(cloth)
    val clothDark = Avatar.clothDark(cloth)
    val u = unit
    drawOval(Color.Black.copy(alpha = 0.35f), Offset(cx - 16f * u, feetY - 4f * u), Size(32f * u, 8f * u))
    // Cape
    val cape = Path().apply {
        moveTo(cx - 4f * u, feetY - 33f * u)
        lineTo(cx - 16f * u, feetY - 10f * u)
        lineTo(cx - 4f * u, feetY - 14f * u)
        close()
    }
    drawPath(cape, clothDark)
    drawPath(cape, ink, style = Stroke(1.6f))
    // Legs
    drawRoundRect(Color(0xFF946036), Offset(cx - 8f * u, feetY - 15f * u), Size(7f * u, 15f * u), CornerRadius(2.5f * u, 2.5f * u))
    drawRoundRect(Color(0xFF946036), Offset(cx + 1f * u, feetY - 15f * u), Size(7f * u, 15f * u), CornerRadius(2.5f * u, 2.5f * u))
    drawRoundRect(Color(0xFF58361D), Offset(cx - 9f * u, feetY - 5f * u), Size(9f * u, 5f * u), CornerRadius(2f * u, 2f * u))
    drawRoundRect(Color(0xFF58361D), Offset(cx, feetY - 5f * u), Size(9f * u, 5f * u), CornerRadius(2f * u, 2f * u))
    // Torso
    drawRoundRect(cloth, Offset(cx - 10f * u, feetY - 33f * u), Size(20f * u, 20f * u), CornerRadius(5f * u, 5f * u))
    drawRoundRect(clothLight.copy(alpha = 0.55f), Offset(cx - 8f * u, feetY - 32f * u), Size(7f * u, 17f * u), CornerRadius(3f * u, 3f * u))
    drawRoundRect(cloth, Offset(cx - 10f * u, feetY - 33f * u), Size(20f * u, 20f * u), CornerRadius(5f * u, 5f * u), style = Stroke(1.6f))
    drawRect(Color(0xFF946036), Offset(cx - 10f * u, feetY - 20f * u), Size(20f * u, 4.5f * u))
    drawRoundRect(ZColors.gold, Offset(cx - 2.5f * u, feetY - 21f * u), Size(5f * u, 6f * u), CornerRadius(1.5f * u, 1.5f * u))
    // Head
    drawRoundRect(skin, Offset(cx - 8f * u, feetY - 47f * u), Size(16f * u, 15f * u), CornerRadius(6f * u, 6f * u))
    drawRoundRect(skin, Offset(cx - 8f * u, feetY - 47f * u), Size(16f * u, 15f * u), CornerRadius(6f * u, 6f * u), style = Stroke(1.6f))
    // Hair
    drawRoundRect(hair, Offset(cx - 9f * u, feetY - 49f * u), Size(18f * u, 8f * u), CornerRadius(5f * u, 5f * u))
    drawRoundRect(hair, Offset(cx - 9f * u, feetY - 49f * u), Size(18f * u, 8f * u), CornerRadius(5f * u, 5f * u), style = Stroke(1.3f))
    drawRoundRect(hairDark, Offset(cx - 11f * u, feetY - 45f * u), Size(5f * u, 9f * u), CornerRadius(2f * u, 2f * u))
    // Face
    drawCircle(ZColors.eyeWhite, radius = 2.4f * u, center = Offset(cx + 3.5f * u, feetY - 39.5f * u))
    drawCircle(Color(0xFF1D3B24), radius = 1.2f * u, center = Offset(cx + 4.2f * u, feetY - 39.5f * u))
    when (face) {
        1 -> drawLine(ink, Offset(cx + 1.5f * u, feetY - 43.5f * u), Offset(cx + 6.5f * u, feetY - 45f * u), strokeWidth = 1.6f * u, cap = StrokeCap.Round)
        2 -> drawArc(ink, 0f, 180f, false, Offset(cx + 1f * u, feetY - 37f * u), Size(6f * u, 4f * u), style = Stroke(1.3f * u, cap = StrokeCap.Round))
        3 -> drawLine(Color(0xFFF0B49A), Offset(cx + 5.5f * u, feetY - 46f * u), Offset(cx + 3.5f * u, feetY - 36.5f * u), strokeWidth = 1.3f * u, cap = StrokeCap.Round)
    }
    if (face != 2) {
        drawLine(ink, Offset(cx + 1.5f * u, feetY - 34.5f * u), Offset(cx + 5.5f * u, feetY - 34.5f * u), strokeWidth = 1.2f * u, cap = StrokeCap.Round)
    }
    // Pick-Blade
    val hand = Offset(cx + 10f * u, feetY - 23f * u)
    drawLine(cloth, Offset(cx + 6f * u, feetY - 29f * u), hand, strokeWidth = 6f * u, cap = StrokeCap.Round)
    drawLine(ink, Offset(cx + 6f * u, feetY - 29f * u), hand, strokeWidth = 1.2f * u, cap = StrokeCap.Round)
    drawCircle(skin, radius = 3.2f * u, center = hand)
    drawLine(ink, Offset(hand.x, hand.y + 4f * u), Offset(hand.x + 15f * u, hand.y - 25f * u), strokeWidth = 4.6f * u, cap = StrokeCap.Round)
    drawLine(ZColors.woodMid, Offset(hand.x, hand.y + 4f * u), Offset(hand.x + 15f * u, hand.y - 25f * u), strokeWidth = 3f * u, cap = StrokeCap.Round)
    val head = Path().apply {
        moveTo(hand.x + 4f * u, hand.y - 24f * u)
        quadraticBezierTo(hand.x + 11f * u, hand.y - 38f * u, hand.x + 26f * u, hand.y - 26f * u)
        lineTo(hand.x + 24f * u, hand.y - 22f * u)
        quadraticBezierTo(hand.x + 14f * u, hand.y - 30f * u, hand.x + 6f * u, hand.y - 20f * u)
        close()
    }
    drawPath(head, ZColors.copperMid)
    drawPath(head, ink, style = Stroke(1.4f))
}

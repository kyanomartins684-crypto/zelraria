package com.example.zelraria

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.Slider
import androidx.compose.material.SliderDefaults
import androidx.compose.material.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
fun TitleScreen(
    save: SaveState,
    showFirstRunHint: Boolean,
    onDismissHint: () -> Unit,
    onBegin: (newGame: Boolean) -> Unit,
    onSettingsChanged: (Float, Float) -> Unit,
    onDifficulty: (Int) -> Unit = {},
    onAvatarSaved: (Int, Int, Int, Int) -> Unit = { _, _, _, _ -> }
) {
    var showHelp by remember { mutableStateOf(false) }
    var showSettings by remember { mutableStateOf(false) }
    var showAvatar by remember { mutableStateOf(false) }
    var newGameArmed by remember { mutableStateOf(false) }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(
                Brush.linearGradient(
                    colors = listOf(Color(0xFF0E1612), Color(0xFF080B10), Color(0xFF06060B)),
                    start = Offset.Zero,
                    end = Offset(Float.POSITIVE_INFINITY, Float.POSITIVE_INFINITY)
                )
            )
    ) {
        // Subtle masonry lines and gold halo, as in TitleBackdrop.
        Canvas(modifier = Modifier.fillMaxSize()) {
            val courses = 9f
            val rowH = size.height / courses
            var row = 0
            while (row <= courses) {
                val y = row * rowH
                drawLine(Color.White.copy(alpha = 0.032f), Offset(0f, y), Offset(size.width, y), strokeWidth = 1f)
                val shift = if (row % 2 == 0) 0f else size.width / 14f
                var x = shift
                while (x < size.width) {
                    drawLine(Color.White.copy(alpha = 0.032f), Offset(x, y), Offset(x, y + rowH), strokeWidth = 1f)
                    x += size.width / 7f
                }
                row++
            }
            drawRect(
                brush = Brush.radialGradient(
                    colors = listOf(ZColors.gold.copy(alpha = 0.15f), Color.Transparent),
                    center = Offset(size.width * 0.30f, size.height * 0.48f),
                    radius = size.width * 0.55f
                )
            )
            drawRect(
                brush = Brush.radialGradient(
                    colors = listOf(Color.Transparent, Color.Black.copy(alpha = 0.58f)),
                    center = Offset(size.width / 2f, size.height / 2f),
                    radius = size.width * 0.72f
                )
            )
        }

        Row(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 20.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(
                modifier = Modifier
                    .weight(1f)
                    .padding(end = 12.dp)
            ) {
                Text(
                    text = "A KNIGHT-MINER'S DESCENT",
                    color = ZColors.moss.copy(alpha = 0.9f),
                    fontSize = 9.sp,
                    fontWeight = FontWeight.ExtraBold,
                    letterSpacing = 3.sp
                )
                Text(
                    text = "ZELRARIA",
                    fontSize = 54.sp,
                    lineHeight = 56.sp,
                    fontWeight = FontWeight.Black,
                    fontFamily = FontFamily.Serif,
                    letterSpacing = 2.5.sp,
                    style = androidx.compose.ui.text.TextStyle(
                        brush = Brush.verticalGradient(listOf(ZColors.parchment, ZColors.gold))
                    )
                )
                Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(vertical = 5.dp)) {
                    Box(Modifier.width(46.dp).height(1.dp).background(ZColors.gold.copy(alpha = 0.45f)))
                    Box(Modifier.padding(horizontal = 5.dp).size(4.dp).clip(CircleShape).background(ZColors.gold))
                    Box(Modifier.width(46.dp).height(1.dp).background(ZColors.gold.copy(alpha = 0.45f)))
                }
                Text(
                    text = "The Aether Core is shattered. Malakor's Void spills across the land, and five villagers look to you. Descend through four Acts, re-forge your Pick-Blade on the waygate road, and break the guardians of the deep.",
                    color = ZColors.parchment.copy(alpha = 0.72f),
                    fontSize = 10.sp,
                    lineHeight = 14.sp,
                    fontFamily = FontFamily.Serif,
                    fontWeight = FontWeight.Medium,
                    maxLines = 3
                )

                Row(
                    modifier = Modifier.padding(top = 12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    TitlePrimaryButton(
                        label = if (save.hasProgress) "CONTINUE — ACT ${save.actNumeral} · LV ${save.level}" else "BEGIN THE DESCENT",
                        icon = if (save.hasProgress) "→" else "✦",
                        onClick = { onBegin(false) }
                    )
                    if (save.hasProgress) {
                        TitleOutlineButton(
                            label = if (newGameArmed) "CONFIRM NEW GAME?" else "NEW GAME",
                            tint = if (newGameArmed) ZColors.blood else ZColors.parchment.copy(alpha = 0.65f),
                            onClick = {
                                if (newGameArmed) {
                                    newGameArmed = false
                                    onBegin(true)
                                } else {
                                    newGameArmed = true
                                }
                            }
                        )
                    }
                }

                Row(modifier = Modifier.padding(top = 7.dp), horizontalArrangement = Arrangement.spacedBy(7.dp)) {
                    TitleOutlineButton(
                        label = "？  HOW TO PLAY",
                        tint = ZColors.gold,
                        border = ZColors.gold.copy(alpha = 0.45f),
                        onClick = { showHelp = true }
                    )
                    TitleOutlineButton(
                        label = "☺  AVATAR",
                        tint = ZColors.crystal,
                        border = ZColors.crystal.copy(alpha = 0.45f),
                        onClick = { showAvatar = true }
                    )
                }

                // Difficulty choice
                Row(modifier = Modifier.padding(top = 8.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                    Text("DIFFICULTY", color = ZColors.parchment.copy(alpha = 0.4f), fontSize = 7.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
                    Difficulty.entries.forEachIndexed { i, d ->
                        val active = save.difficulty == i
                        Box(
                            modifier = Modifier
                                .clip(CapsuleShape)
                                .background(if (active) ZColors.gold.copy(alpha = 0.18f) else Color.Transparent)
                                .border(0.9.dp, if (active) ZColors.gold else Color.White.copy(alpha = 0.16f), CapsuleShape)
                                .clickable { onDifficulty(i) }
                                .padding(horizontal = 8.dp, vertical = 4.dp)
                        ) {
                            Text(d.label, color = if (active) ZColors.gold else ZColors.parchment.copy(alpha = 0.55f), fontSize = 6.5.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 0.6.sp)
                        }
                    }
                }

                // Save file with playtime
                Row(
                    modifier = Modifier.padding(top = 8.dp).width(300.dp)
                        .clip(RoundedCornerShape(7.dp))
                        .background(Color.Black.copy(alpha = 0.32f))
                        .border(0.7.dp, ZColors.gold.copy(alpha = 0.18f), RoundedCornerShape(7.dp))
                        .padding(horizontal = 8.dp, vertical = 5.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(if (save.hasProgress) "SAVE 01" else "SAVE 01  ·  EMPTY", color = ZColors.gold.copy(alpha = 0.85f), fontSize = 7.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
                    Spacer(Modifier.width(10.dp))
                    Text(
                        if (save.hasProgress) "ACT ${save.actNumeral} · LV ${save.level} · ${save.playtimeLabel} played · ${save.difficultyKind.label}" else "Begin the descent to start a new save",
                        color = ZColors.parchment.copy(alpha = 0.6f), fontSize = 7.sp, fontFamily = FontFamily.Serif
                    )
                }

                Text(
                    text = if (save.hasProgress) {
                        "${save.completedLevels}/21 EXPEDITIONS   ·   ${minOf(20, save.completedLevels)}/20 TROPHIES   ·   ${save.maxHearts}/20 HEARTS"
                    } else {
                        "20 EXPEDITIONS   ·   4 ACTS   ·   5 BOSSES   ·   1 VOID SOVEREIGN"
                    },
                    color = ZColors.parchment.copy(alpha = 0.45f),
                    fontSize = 8.sp,
                    fontWeight = FontWeight.Bold,
                    letterSpacing = 1.sp,
                    modifier = Modifier.padding(top = 9.dp)
                )
            }

            LegendCard()
        }

        // Settings button top right
        Box(
            modifier = Modifier
                .align(Alignment.TopEnd)
                .padding(10.dp)
                .clip(CapsuleShape)
                .background(Color.Black.copy(alpha = 0.35f))
                .border(0.8.dp, Color.White.copy(alpha = 0.18f), CapsuleShape)
                .clickable { showSettings = true }
                .padding(horizontal = 10.dp, vertical = 5.dp)
        ) {
            Text("⚙  SETTINGS", color = ZColors.parchment.copy(alpha = 0.75f), fontSize = 8.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 0.8.sp)
        }

        if (showFirstRunHint) {
            FirstRunHint(
                modifier = Modifier
                    .align(Alignment.BottomCenter)
                    .padding(bottom = 10.dp),
                onClose = onDismissHint
            )
        }

        if (showHelp) {
            HelpOverlay(onClose = { showHelp = false })
        }
        if (showSettings) {
            SettingsOverlay(
                sound = save.sound,
                music = save.music,
                onChanged = onSettingsChanged,
                onClose = { showSettings = false }
            )
        }
        if (showAvatar) {
            AvatarEditor(
                save = save,
                onSave = { s, h, c, f -> onAvatarSaved(s, h, c, f) },
                onClose = { showAvatar = false }
            )
        }
    }
}

private val CapsuleShape = RoundedCornerShape(50)

@Composable
private fun TitlePrimaryButton(label: String, icon: String, onClick: () -> Unit) {
    Row(
        modifier = Modifier
            .clip(CapsuleShape)
            .background(Brush.verticalGradient(listOf(ZColors.parchment, ZColors.gold)))
            .clickable { onClick() }
            .padding(horizontal = 18.dp, vertical = 9.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(6.dp)
    ) {
        Text(icon, color = Color(0xFF0E1116), fontSize = 12.sp, fontWeight = FontWeight.Bold)
        Text(
            text = label,
            color = Color(0xFF0E1116),
            fontSize = 11.sp,
            fontWeight = FontWeight.Black,
            fontFamily = FontFamily.Serif,
            letterSpacing = 1.2.sp
        )
        Text("›", color = Color(0xFF0E1116), fontSize = 14.sp, fontWeight = FontWeight.Black)
    }
}

@Composable
private fun TitleOutlineButton(
    label: String,
    tint: Color,
    border: Color = Color.White.copy(alpha = 0.22f),
    modifier: Modifier = Modifier,
    onClick: () -> Unit
) {
    Box(
        modifier = modifier
            .clip(CapsuleShape)
            .border(0.9.dp, border, CapsuleShape)
            .clickable { onClick() }
            .padding(horizontal = 12.dp, vertical = 8.dp)
    ) {
        Text(label, color = tint, fontSize = 8.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
    }
}

@Composable
private fun LegendCard() {
    Column(
        modifier = Modifier
            .width(232.dp)
            .clip(RoundedCornerShape(11.dp))
            .background(Color.Black.copy(alpha = 0.38f))
            .border(0.8.dp, ZColors.gold.copy(alpha = 0.22f), RoundedCornerShape(11.dp))
            .padding(9.dp),
        verticalArrangement = Arrangement.spacedBy(5.dp)
    ) {
        Text("HOW TO DELVE", color = ZColors.gold.copy(alpha = 0.85f), fontSize = 8.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.8.sp)
        LegendRow("✥", "Joystick", "Move left and right")
        LegendRow("⚔", "Strike", "Swing your Pick-Blade")
        LegendRow("⛏", "Mine", "Break the tile you face")
        LegendRow("▣", "Satchel", "Forge, Town, Skills, Codex")
        Box(Modifier.fillMaxWidth().padding(vertical = 2.dp).height(0.7.dp).background(Color.White.copy(alpha = 0.10f)))
        Text(
            text = "Each level has a sealed waygate. Break its guardian, step through, and the road east opens. Villagers in the Whispering Meadow trade quests for Heart Containers and Resonance Points. Press HOW TO PLAY for the full field guide.",
            color = ZColors.parchment.copy(alpha = 0.5f),
            fontSize = 7.sp,
            lineHeight = 10.sp,
            fontFamily = FontFamily.Serif
        )
    }
}

@Composable
private fun LegendRow(icon: String, title: String, detail: String) {
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        Text(icon, color = ZColors.parchment.copy(alpha = 0.8f), fontSize = 10.sp, modifier = Modifier.width(16.dp))
        Column {
            Text(title, color = ZColors.parchment.copy(alpha = 0.85f), fontSize = 9.sp, fontWeight = FontWeight.Bold, fontFamily = FontFamily.Serif)
            Text(detail, color = ZColors.parchment.copy(alpha = 0.42f), fontSize = 7.sp)
        }
    }
}

@Composable
fun HelpOverlay(onClose: () -> Unit) {
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.84f))
            .clickable(enabled = false) { },
        contentAlignment = Alignment.Center
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth(0.76f)
                .fillMaxHeight(0.92f)
                .clip(RoundedCornerShape(12.dp))
                .background(Color(0xFF10141C))
                .border(1.dp, ZColors.gold.copy(alpha = 0.30f), RoundedCornerShape(12.dp))
                .padding(12.dp)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("BOOK  HOW TO PLAY", color = ZColors.gold, fontSize = 15.sp, fontWeight = FontWeight.Black, fontFamily = FontFamily.Serif, letterSpacing = 2.sp)
                Spacer(Modifier.weight(1f))
                Box(
                    Modifier
                        .clip(CapsuleShape)
                        .background(ZColors.gold)
                        .clickable { onClose() }
                        .padding(horizontal = 10.dp, vertical = 5.dp)
                ) {
                    Text("✕ CLOSE", color = Color.Black.copy(alpha = 0.85f), fontSize = 8.sp, fontWeight = FontWeight.ExtraBold)
                }
            }
            Text("A knight-miner's field guide to Zelaria", color = ZColors.parchment.copy(alpha = 0.55f), fontSize = 8.sp, fontFamily = FontFamily.Serif)
            Column(
                modifier = Modifier.padding(top = 8.dp).weight(1f),
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                HelpSection("THE GOAL",
                    "Descend through four Acts. Every level has a sealed waygate. Defeat its guardian, then step into the waygate to open the road east.",
                    "Beat the five guardians, then face Malakor, the Void Sovereign, and restore the Aether Core.",
                    "Talk to the five villagers in the Whispering Meadow. Their quests reward Heart Containers and Resonance Points.")
                HelpSection("CONTROLS",
                    "Joystick: move left and right.",
                    "JUMP: jump. Hold it for a higher jump.",
                    "STRIKE: strike. Hold it to charge the Spin-Mine.",
                    "MINE: mine the block you face. DASH: dash, once earned.",
                    "Hotbar: tap a slot to choose an item. Tap the elixir slot to drink.",
                    "SATCHEL: open or close the camp menu. It also pauses the game.")
                HelpSection("FIGHT AND MINE",
                    "Strike hits the enemies in front of you. Press again in rhythm to chain a combo.",
                    "Hold Strike to charge the Spin-Mine. It breaks a 3 × 3 patch of blocks in front of you and hits every enemy around you.",
                    "Strike, Mine and the Spin-Mine spend stamina (STA). It refills on its own while you wait.",
                    "Mining breaks blocks and drops ore, gems, timber and potions. Mining and hits also earn Aether (AET).")
                HelpSection("HUD AND SATCHEL",
                    "Hearts show your health. STA is stamina and AET is Aether. The line under the bars shows your depth and Act.",
                    "FORGE: craft and upgrade gear from what you mine.",
                    "TOWN: talk to villagers, hand in quests and travel to levels you have opened.",
                    "SKILLS: spend Resonance Points on the three skill branches.",
                    "CODEX: view trophies, relics and the bow damage table.")
            }
        }
    }
}

@Composable
private fun HelpSection(title: String, vararg points: String) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(8.dp))
            .background(Color.White.copy(alpha = 0.035f))
            .border(0.8.dp, ZColors.gold.copy(alpha = 0.16f), RoundedCornerShape(8.dp))
            .padding(7.dp)
    ) {
        Text(title, color = ZColors.gold.copy(alpha = 0.9f), fontSize = 8.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.4.sp)
        points.forEach { p ->
            Row(modifier = Modifier.padding(top = 2.dp), verticalAlignment = Alignment.Top) {
                Box(Modifier.padding(top = 4.dp, end = 5.dp).size(3.dp).clip(CircleShape).background(ZColors.gold.copy(alpha = 0.8f)))
                Text(p, color = ZColors.parchment.copy(alpha = 0.86f), fontSize = 8.sp, lineHeight = 11.sp, fontFamily = FontFamily.Serif)
            }
        }
    }
}

@Composable
fun SettingsOverlay(
    sound: Float,
    music: Float,
    onChanged: (Float, Float) -> Unit,
    onClose: () -> Unit
) {
    var s by remember { mutableStateOf(sound) }
    var m by remember { mutableStateOf(music) }
    Box(
        modifier = Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.84f)),
        contentAlignment = Alignment.Center
    ) {
        Column(
            modifier = Modifier
                .width(390.dp)
                .clip(RoundedCornerShape(12.dp))
                .background(Color(0xFF10141C))
                .border(1.dp, ZColors.gold.copy(alpha = 0.30f), RoundedCornerShape(12.dp))
                .padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("⚙ SETTINGS", color = ZColors.gold, fontSize = 15.sp, fontWeight = FontWeight.Black, fontFamily = FontFamily.Serif, letterSpacing = 2.sp)
                Spacer(Modifier.weight(1f))
                Box(
                    Modifier.clip(CapsuleShape).background(ZColors.gold).clickable { onClose() }.padding(horizontal = 10.dp, vertical = 5.dp)
                ) {
                    Text("✕ CLOSE", color = Color.Black.copy(alpha = 0.85f), fontSize = 8.sp, fontWeight = FontWeight.ExtraBold)
                }
            }
            Text("Sound and music volumes are saved with your progress.", color = ZColors.parchment.copy(alpha = 0.55f), fontSize = 8.sp, fontFamily = FontFamily.Serif)
            Text("SOUND  ${(s * 100).toInt()}%", color = ZColors.parchment.copy(alpha = 0.85f), fontSize = 9.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
            Slider(
                value = s,
                onValueChange = { s = it; onChanged(s, m) },
                colors = SliderDefaults.colors(
                    thumbColor = ZColors.gold,
                    activeTrackColor = ZColors.gold,
                    inactiveTrackColor = Color.White.copy(alpha = 0.15f)
                )
            )
            Text("MUSIC  ${(m * 100).toInt()}%", color = ZColors.parchment.copy(alpha = 0.85f), fontSize = 9.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.sp)
            Slider(
                value = m,
                onValueChange = { m = it; onChanged(s, m) },
                colors = SliderDefaults.colors(
                    thumbColor = ZColors.gold,
                    activeTrackColor = ZColors.gold,
                    inactiveTrackColor = Color.White.copy(alpha = 0.15f)
                )
            )
        }
    }
}

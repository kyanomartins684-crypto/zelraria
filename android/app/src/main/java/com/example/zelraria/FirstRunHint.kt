package com.example.zelraria

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
fun FirstRunHint(modifier: Modifier = Modifier, onClose: () -> Unit) {
    Row(
        modifier = modifier
            .clip(RoundedCornerShape(50))
            .background(Color.Black.copy(alpha = 0.7f))
            .border(0.8.dp, ZColors.gold.copy(alpha = 0.35f), RoundedCornerShape(50))
            .padding(horizontal = 16.dp, vertical = 7.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        Text(
            text = "Controls: joystick to move, STRIKE to attack, MINE to dig. Press SATCHEL for forge and town.",
            color = ZColors.parchment,
            fontSize = 10.sp,
            fontWeight = FontWeight.Medium
        )
        Box(
            modifier = Modifier
                .clip(RoundedCornerShape(50))
                .background(ZColors.gold)
                .clickable { onClose() }
                .padding(horizontal = 9.dp, vertical = 4.dp)
        ) {
            Text("Got it", color = Color(0xFF0E1116), fontSize = 9.sp, fontWeight = FontWeight.Bold)
        }
    }
}

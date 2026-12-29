package com.example.zelraria

import android.content.Context
import android.content.SharedPreferences
import androidx.compose.ui.graphics.Color

/** Palette copied from the iOS GameModels.swift GameColors. */
object ZColors {
    val ink = Color(0xFF0B0E16)
    val panel = Color(0xFF161B26)
    val panelLight = Color(0xFF232936)
    val gold = Color(0xFFEFC45A)
    val parchment = Color(0xFFEFE5CC)
    val moss = Color(0xFF68A366)
    val blood = Color(0xFFD6424C)
    val crystal = Color(0xFF69D9E9)
    val iron = Color(0xFFB4C3D2)
    val steel = Color(0xFF7395B4)
    val stone = Color(0xFF5F6673)
    val dirt = Color(0xFF735338)
    val bone = Color(0xFFE5DDC8)
    val violet = Color(0xFF8B68BD)
    val mossMid = Color(0xFF5B8C49)
    val mossLight = Color(0xFF90BD6C)
    val mossDark = Color(0xFF34582F)
    val leatherMid = Color(0xFF946036)
    val leatherLight = Color(0xFFC99058)
    val leatherDark = Color(0xFF58361D)
    val skinMid = Color(0xFFF2C498)
    val skinLight = Color(0xFFFFE0BC)
    val hairMid = Color(0xFF6B4021)
    val hairLight = Color(0xFFA06637)
    val hairDark = Color(0xFF442613)
    val copperMid = Color(0xFFDD9058)
    val copperLight = Color(0xFFFCC18C)
    val copperDark = Color(0xFF8C512D)
    val woodMid = Color(0xFF855A34)
    val woodDark = Color(0xFF51341D)
    val eyeWhite = Color(0xFFF8F4E6)
}

enum class TileKind(val solid: Boolean, val requiredTier: Int, val displayName: String) {
    air(false, 0, "Air"),
    grass(true, 1, "Lush Turf"),
    dirt(true, 1, "Dirt"),
    sand(true, 1, "Scorched Sand"),
    stone(true, 1, "Stone"),
    ironOre(true, 1, "Iron Vein"),
    goldOre(true, 2, "Gold Vein"),
    crystalOre(true, 2, "Aether Crystal"),
    ancientBrick(true, 3, "Ancient Brick"),
    mossyBrick(true, 2, "Mossy Cobble"),
    dungeonFloor(false, 0, "Temple Floor"),
    bedrock(true, 99, "Bedrock");

    val dropItem: ItemID?
        get() = when (this) {
            grass -> ItemID.timber
            dirt, sand -> ItemID.dirt
            stone -> ItemID.stone
            ironOre -> ItemID.ironOre
            goldOre -> ItemID.goldOre
            crystalOre -> ItemID.crystal
            ancientBrick -> ItemID.ancientBrick
            mossyBrick -> ItemID.stone
            else -> null
        }

    val minimapColor: Color
        get() = when (this) {
            air -> Color(0xFF0E1017)
            grass -> Color(0xFF4C8A4F)
            dirt -> Color(0xFF6B4B33)
            sand -> Color(0xFFC8B07A)
            stone -> Color(0xFF59606B)
            ironOre -> Color(0xFFA9B6C4)
            goldOre -> Color(0xFFD8B44A)
            crystalOre -> Color(0xFF5BD6E0)
            ancientBrick -> Color(0xFF7C5C9E)
            mossyBrick -> Color(0xFF57724F)
            dungeonFloor -> Color(0xFF2A2333)
            bedrock -> Color(0xFF232629)
        }
}

enum class ItemID(val displayName: String, val category: String) {
    dirt("Dirt", "Material"),
    stone("Stone", "Material"),
    timber("Timber", "Material"),
    ironOre("Iron Ore", "Material"),
    goldOre("Gold Ore", "Material"),
    crystal("Aether Crystal", "Material"),
    ancientBrick("Ancient Brick", "Material"),
    slimeGel("Slime Gel", "Material"),
    batWing("Bat Wing", "Material"),
    bone("Ancient Bone", "Material"),
    healthPotion("Elixir of Vigor", "Elixir"),
    copperPickBlade("Copper Pick-Blade", "Pick-Blade"),
    ironPickBlade("Iron-Bound Pick-Blade", "Pick-Blade"),
    sunstonePickBlade("Sunstone Pick-Blade", "Pick-Blade"),
    obsidianPickBlade("Obsidian Pick-Blade", "Pick-Blade"),
    mythrilPickBlade("Mythril Pick-Blade", "Pick-Blade"),
    astralPickBlade("Astral Pick-Blade", "Pick-Blade")
}

enum class EnemyType(val displayName: String, val hp: Int, val speed: Float, val size: Float, val score: Int, val color: Color) {
    slime("Slime", 6, 45f, 28f, 10, Color(0xFF5FAE6A)),
    brambleStalker("Bramble Stalker", 10, 70f, 30f, 18, Color(0xFF3E6B3B)),
    tunnelBeetle("Tunnel Beetle", 8, 60f, 26f, 14, Color(0xFF8A5A32)),
    bat("Bat", 5, 95f, 22f, 12, Color(0xFF8B68BD)),
    skeleton("Skeleton", 14, 55f, 30f, 22, Color(0xFFE5DDC8)),
    thornTreant("Thorn Treant", 22, 40f, 38f, 35, Color(0xFF6B4030)),
    antlion("Antlion", 16, 80f, 32f, 26, Color(0xFFC9A45C)),
    glassWraith("Glass Wraith", 18, 85f, 30f, 30, Color(0xFF8FE2EC)),
    ashWyvern("Ash Wyvern", 24, 75f, 36f, 40, Color(0xFF9C5B4B)),
    moltenColossus("Molten Colossus", 34, 38f, 44f, 60, Color(0xFFD9642B)),
    harpy("Harpy", 20, 95f, 32f, 36, Color(0xFFB9A3D6)),
    brassSentinel("Brass Sentinel", 30, 42f, 40f, 55, Color(0xFFC09A4E)),
    tempestElemental("Tempest Elemental", 28, 70f, 34f, 50, Color(0xFF6B8FE0)),
    skyKnight("Sky Knight", 36, 65f, 38f, 70, Color(0xFF9FB7C9)),
    voidLeech("Void Leech", 24, 85f, 30f, 55, Color(0xFF6D4C9E)),
    shadowMirror("Shadow Mirror", 30, 55f, 34f, 65, Color(0xFF3D3554)),
    voidSentinel("Void Sentinel", 42, 45f, 42f, 90, Color(0xFF4A3A78));

    companion object {
        fun forLevel(level: Int): List<EnemyType> = when {
            level <= 3 -> listOf(slime, brambleStalker, tunnelBeetle)
            level <= 6 -> listOf(slime, tunnelBeetle, bat, skeleton)
            level <= 9 -> listOf(tunnelBeetle, bat, skeleton, thornTreant)
            level <= 12 -> listOf(bat, skeleton, antlion, glassWraith, ashWyvern)
            level <= 15 -> listOf(skeleton, glassWraith, ashWyvern, moltenColossus, harpy)
            level <= 18 -> listOf(ashWyvern, harpy, brassSentinel, tempestElemental, skyKnight)
            else -> listOf(glassWraith, voidLeech, shadowMirror, voidSentinel, skyKnight)
        }
    }
}

object Avatar {
    val skins = listOf(
        Color(0xFFF2C498), Color(0xFFE2A97A), Color(0xFFC98A5B),
        Color(0xFF9A6238), Color(0xFF6B4327), Color(0xFFEBCDA8)
    )
    val hairs = listOf(
        Color(0xFF6B4021), Color(0xFFA06637), Color(0xFF2E221B),
        Color(0xFFD9C07A), Color(0xFF8B3C2A), Color(0xFFBFBFC4)
    )
    val clothes = listOf(
        Color(0xFF5B8C49), Color(0xFF3F6B8C), Color(0xFF8C4B3F),
        Color(0xFF6B4B8C), Color(0xFF8C7A3F), Color(0xFF4B7A6B)
    )
    val faces = listOf("Calm", "Determined", "Smiling", "Scarred")

    fun skin(i: Int): Color = skins[i.coerceIn(0, skins.size - 1)]
    fun hair(i: Int): Color = hairs[i.coerceIn(0, hairs.size - 1)]
    fun cloth(i: Int): Color = clothes[i.coerceIn(0, clothes.size - 1)]
    fun faceName(i: Int): String = faces[i.coerceIn(0, faces.size - 1)]

    fun hairDark(c: Color): Color = Color(c.red * 0.62f, c.green * 0.62f, c.blue * 0.62f)
    fun hairLight(c: Color): Color = Color(
        (c.red + (1f - c.red) * 0.22f).coerceIn(0f, 1f),
        (c.green + (1f - c.green) * 0.22f).coerceIn(0f, 1f),
        (c.blue + (1f - c.blue) * 0.22f).coerceIn(0f, 1f)
    )
    fun clothDark(c: Color): Color = Color(c.red * 0.55f, c.green * 0.55f, c.blue * 0.55f)
    fun clothLight(c: Color): Color = Color(
        (c.red + (1f - c.red) * 0.28f).coerceIn(0f, 1f),
        (c.green + (1f - c.green) * 0.28f).coerceIn(0f, 1f),
        (c.blue + (1f - c.blue) * 0.28f).coerceIn(0f, 1f)
    )
}

enum class Difficulty(val label: String, val detail: String, val hpMul: Float, val dmgMul: Int, val hearts: Int) {
    explorer("EXPLORER", "Lighter foes, 8 hearts", 0.75f, 1, 8),
    knight("KNIGHT", "The intended descent", 1.0f, 1, 6),
    voidtouched("VOID-TOUCHED", "Brutal foes, 4 hearts", 1.35f, 2, 4);

    companion object {
        fun from(i: Int): Difficulty = entries.getOrElse(i) { knight }
    }
}

object GameSave {
    private const val PREFS = "zelraria_save"
    private fun prefs(ctx: Context): SharedPreferences = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun load(ctx: Context): SaveState {
        val p = prefs(ctx)
        return SaveState(
            hasProgress = p.getBoolean("hasProgress", false),
            level = p.getInt("level", 1),
            completedLevels = p.getInt("completedLevels", 0),
            maxHearts = p.getInt("maxHearts", 6),
            gold = p.getInt("gold", 0),
            score = p.getInt("score", 0),
            sound = p.getFloat("sound", 0.8f),
            music = p.getFloat("music", 0.6f),
            dashUnlocked = p.getBoolean("dashUnlocked", false),
            hintDismissed = p.getBoolean("hintDismissed", false),
            skin = p.getInt("skin", 0),
            hair = p.getInt("hair", 0),
            clothes = p.getInt("clothes", 0),
            face = p.getInt("face", 0),
            difficulty = p.getInt("difficulty", 1),
            playtime = p.getLong("playtime", 0L)
        )
    }

    fun save(ctx: Context, s: SaveState) {
        prefs(ctx).edit()
            .putBoolean("hasProgress", s.hasProgress)
            .putInt("level", s.level)
            .putInt("completedLevels", s.completedLevels)
            .putInt("maxHearts", s.maxHearts)
            .putInt("gold", s.gold)
            .putInt("score", s.score)
            .putFloat("sound", s.sound)
            .putFloat("music", s.music)
            .putBoolean("dashUnlocked", s.dashUnlocked)
            .putBoolean("hintDismissed", s.hintDismissed)
            .putInt("skin", s.skin)
            .putInt("hair", s.hair)
            .putInt("clothes", s.clothes)
            .putInt("face", s.face)
            .putInt("difficulty", s.difficulty)
            .putLong("playtime", s.playtime)
            .apply()
    }
}

data class SaveState(
    var hasProgress: Boolean = false,
    var level: Int = 1,
    var completedLevels: Int = 0,
    var maxHearts: Int = 6,
    var gold: Int = 0,
    var score: Int = 0,
    var sound: Float = 0.8f,
    var music: Float = 0.6f,
    var dashUnlocked: Boolean = false,
    var hintDismissed: Boolean = false,
    var skin: Int = 0,
    var hair: Int = 0,
    var clothes: Int = 0,
    var face: Int = 0,
    var difficulty: Int = 1,
    var playtime: Long = 0L
) {
    val difficultyKind: Difficulty get() = Difficulty.from(difficulty)
    val playtimeLabel: String
        get() {
            val totalMinutes = playtime / 60
            val h = totalMinutes / 60
            val m = totalMinutes % 60
            return if (h > 0) "${h}h ${m}m" else "${m}m"
        }
    val act: Int get() = ((level - 1) / 5 + 1).coerceIn(1, 4)
    val actNumeral: String get() = listOf("I", "II", "III", "IV")[act - 1]
    val actColor: Color
        get() = when (act) {
            1 -> ZColors.moss
            2 -> ZColors.gold
            3 -> ZColors.crystal
            else -> ZColors.violet
        }
}

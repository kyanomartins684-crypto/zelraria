package com.example.zelraria

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.graphics.Color
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sign
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random

// ---------------------------------------------------------------------------
// World (procedural, modelled on Engine/WorldGenerator.swift)
// ---------------------------------------------------------------------------

class World(val cols: Int, val rows: Int, val seed: Long, val level: Int, val town: Boolean = false) {
    val tiles: Array<TileKind> = Array(cols * rows) { TileKind.air }
    val surface: IntArray = IntArray(cols)
    var spawnCol = 0
    var spawnRow = 0
    var arenaCol = 0
    var arenaRow = 0
    var templeCol = 0
    var templeRow = 0
    val tileSize = 32f
    val width: Float get() = cols * tileSize
    val height: Float get() = rows * tileSize

    init {
        generate()
    }

    fun tile(col: Int, row: Int): TileKind =
        if (col in 0 until cols && row in 0 until rows) tiles[row * cols + col] else TileKind.bedrock

    fun set(col: Int, row: Int, kind: TileKind) {
        if (col in 0 until cols && row in 0 until rows) tiles[row * cols + col] = kind
    }

    fun isSolid(col: Int, row: Int): Boolean = tile(col, row).solid

    fun isSolidAt(wx: Float, wy: Float): Boolean =
        isSolid(floor(wx / tileSize).toInt(), floor(wy / tileSize).toInt())

    private fun generate() {
        val rnd = Random(seed)
        val terrainSeed = seed * 31L + 7L
        val caveSeed = seed * 9973L + 17L
        val detailSeed = seed + 4099L

        spawnCol = max(6, (cols * 0.14).toInt())
        arenaCol = min(cols - 12, spawnCol + 13)

        if (town) {
            // Flat meadow village: grass surface, dirt and stone below, no caves.
            val ground = rows - 9
            for (col in 0 until cols) {
                surface[col] = ground
                for (row in 0..ground) {
                    val depth = ground - row
                    tiles[row * cols + col] = when {
                        row <= 1 -> TileKind.bedrock
                        depth == 0 -> TileKind.grass
                        depth <= 3 -> TileKind.dirt
                        else -> TileKind.stone
                    }
                }
            }
            spawnCol = 8
            spawnRow = ground
            arenaCol = cols - 10
            arenaRow = ground
            templeCol = cols / 2
            templeRow = ground - 8
            return
        }

        for (col in 0 until cols) {
            val rolling = fractal(terrainSeed, col * 0.028, 11.7, 3)
            val hills = value(terrainSeed, col * 0.13, 51.5)
            val height = rows - 38.0 + rolling * 10.0 + hills * 2.0
            surface[col] = height.toInt().coerceIn(rows - 56, rows - 16)
        }
        val gladeRow = surface[spawnCol]
        for (col in max(0, spawnCol - 3)..min(cols - 1, spawnCol + 3)) surface[col] = gladeRow
        val arenaRowBase = surface[arenaCol]
        for (col in max(0, arenaCol - 6)..min(cols - 1, arenaCol + 6)) surface[col] = arenaRowBase
        spawnRow = gladeRow
        arenaRow = arenaRowBase

        // 1. Terrain shell
        for (col in 0 until cols) {
            val s = surface[col]
            val sandy = value(detailSeed, col * 0.052, 3.7) > 0.76
            for (row in 0..s) {
                val depth = s - row
                val kind = when {
                    row <= 1 -> TileKind.bedrock
                    depth == 0 -> if (sandy) TileKind.sand else TileKind.grass
                    depth <= 4 -> if (sandy) TileKind.sand else TileKind.dirt
                    else -> TileKind.stone
                }
                tiles[row * cols + col] = kind
            }
        }

        // 2. Caves and worm tunnels
        for (col in 2 until cols - 2) {
            val s = surface[col]
            for (row in 2 until max(3, s - 5)) {
                val x = col * 0.088
                val y = row * 0.088
                val cave = fractal(caveSeed, x, y, 3)
                val worm = abs(value(caveSeed, x * 0.55, y * 2.0) - 0.5)
                if (cave > 0.615 || worm < 0.028) tiles[row * cols + col] = TileKind.air
            }
        }

        // 3. Ore veins by random walk
        fun scatter(kind: TileKind, veins: Int, minDepth: Int, maxDepth: Int, length: Int) {
            repeat(veins) {
                val startCol = 4 + rnd.nextInt(cols - 8)
                val s = surface[startCol]
                var c = startCol
                var r = s - (minDepth + rnd.nextInt(maxDepth - minDepth + 1))
                repeat(length) {
                    if (c in 3 until cols - 3 && r > 2 && r < s - 2) {
                        if (tiles[r * cols + c] == TileKind.stone) tiles[r * cols + c] = kind
                    }
                    c += rnd.nextInt(-1, 2)
                    r += rnd.nextInt(-1, 2)
                }
            }
        }
        scatter(TileKind.ironOre, 64, 5, 30, 5)
        scatter(TileKind.goldOre, 34, 14, 38, 4)
        scatter(TileKind.crystalOre, 20, 22, 40, 3)

        // 4. Buried temple
        templeCol = min(cols - 8, arenaCol + 10)
        templeRow = min(rows - 7, arenaRow + 14)
        for (dx in -5..5) {
            for (dy in -3..3) {
                val c = templeCol + dx
                val r = templeRow + dy
                if (c !in 1 until cols - 1 || r !in 1 until rows - 1) continue
                tiles[r * cols + c] = if (dx == -5 || dx == 5 || dy == -3 || dy == 3) {
                    TileKind.ancientBrick
                } else {
                    TileKind.dungeonFloor
                }
            }
        }
        // Make sure the spawn and arena surface are clear of temple bricks.
        for (col in max(0, spawnCol - 4)..min(cols - 1, arenaCol + 7)) {
            for (row in 0 until surface[col]) {
                if (tiles[row * cols + col].solid) tiles[row * cols + col] = TileKind.air
            }
        }
    }

    private fun value(seed: Long, x: Double, y: Double): Double {
        val xi = floor(x).toInt()
        val yi = floor(y).toInt()
        val tx = x - xi
        val ty = y - yi
        val sx = tx * tx * (3 - 2 * tx)
        val sy = ty * ty * (3 - 2 * ty)
        val v00 = hash(seed, xi, yi)
        val v10 = hash(seed, xi + 1, yi)
        val v01 = hash(seed, xi, yi + 1)
        val v11 = hash(seed, xi + 1, yi + 1)
        val a = v00 + (v10 - v00) * sx
        val b = v01 + (v11 - v01) * sx
        return a + (b - a) * sy
    }

    private fun fractal(seed: Long, x: Double, y: Double, octaves: Int): Double {
        var total = 0.0
        var amp = 1.0
        var freq = 1.0
        var norm = 0.0
        repeat(octaves) {
            total += value(seed, x * freq, y * freq) * amp
            norm += amp
            amp *= 0.5
            freq *= 2.0
        }
        return if (norm > 0) total / norm else 0.0
    }

    private fun hash(seed: Long, x: Int, y: Int): Double {
        var h = seed + x.toLong() * -7046029254386353131L
        h = h xor (y.toLong() * -4658895280553007687L)
        h = h xor (h ushr 33)
        h *= -7723592293110705685L
        h = h xor (h ushr 33)
        h *= -7723592293110705685L
        h = h xor (h ushr 33)
        return ((h ushr 11).toDouble()) / ((1L shl 53).toDouble())
    }
}

// ---------------------------------------------------------------------------
// Entities
// ---------------------------------------------------------------------------

class Player {
    var x = 0f
    var y = 0f // feet centre
    var vx = 0f
    var vy = 0f
    var grounded = false
    var facing = 1
    var attackTimer = 0f
    var attackCooldown = 0f
    var attackHold = 0f
    var spinUsed = false
    var mineCooldown = 0f
    var invuln = 0f
    var dashTimer = 0f
    var dashCooldown = 0f
    var animTime = 0f
    var hurtFlash = 0f
    val halfW = 11f
    val height = 40f
}

class Enemy(
    val type: EnemyType,
    var x: Float,
    var y: Float,
    var maxHp: Int,
    val isGuardian: Boolean = false,
    val bossName: String? = null
) {
    var hp = maxHp
    var vx = 0f
    var vy = 0f
    var grounded = false
    var facing = -1
    var hitFlash = 0f
    var animTime = 0f
    var dead = false
    var attackWindup = 0f
    var attackCooldown = 0f
    var stun = 0f
    var didHit = false
    val size: Float get() = if (isGuardian) type.size * 1.9f else type.size.toFloat()
    val halfW: Float get() = size * 0.5f
    val height: Float get() = size
    val flying: Boolean get() = type in FLYING

    companion object {
        val FLYING = setOf(
            EnemyType.bat, EnemyType.glassWraith, EnemyType.ashWyvern,
            EnemyType.harpy, EnemyType.tempestElemental, EnemyType.voidLeech,
            EnemyType.shadowMirror
        )
    }
}

class Orb(var x: Float, var y: Float, val value: Int, val item: ItemID? = null, val color: Color = ZColors.gold) {
    var age = 0f
    var collected = false
}

class Particle(var x: Float, var y: Float, var vx: Float, var vy: Float, var life: Float, val color: Color, val size: Float = 4f)

class Villager(
    val id: String,
    val name: String,
    val role: String,
    val col: Int,
    val lines: List<String>,
    val quest: String
) {
    var x = 0f
    var y = 0f
    var animTime = 0f
    var met = false
}

data class VillagerCard(val name: String, val role: String, val lines: List<String>, val quest: String, val met: Boolean)

class FloatText(var x: Float, var y: Float, val text: String, val color: Color, var life: Float = 0.9f)

data class RunSummary(val levelName: String, val score: Int, val depth: Int, val kills: Int)

// ---------------------------------------------------------------------------
// Game engine
// ---------------------------------------------------------------------------

class GameEngine(private val context: Context) {
    var save: SaveState = GameSave.load(context)
        private set

    val audio = AudioEngine(context, save.sound, save.music)

    lateinit var world: World
        private set

    var level: Int = save.level
        private set

    val player = Player()
    val enemies = mutableListOf<Enemy>()
    val orbs = mutableListOf<Orb>()
    val particles = mutableListOf<Particle>()
    val floatTexts = mutableListOf<FloatText>()

    // Vitals and progress
    var health = 6
    val maxHealth: Int get() = save.maxHearts
    var stamina = 100f
    var aether = 100f
    var gold = save.gold
    var score = save.score
    var depth = 0
    var kills = 0
    var pickTier = 1
    var guardianDefeated = false

    val inventory = LinkedHashMap<ItemID, Int>()
    var selectedSlot = 0
    val hotbarOrder = listOf(
        ItemID.healthPotion, ItemID.ironOre, ItemID.goldOre, ItemID.crystal,
        ItemID.stone, ItemID.dirt, ItemID.timber, ItemID.ancientBrick
    )

    // Input
    var moveX = 0f
    var jumpRequested = false
    var jumpHeld = false
    var attackHeld = false
    var mineHeld = false
    var dashRequested = false

    // Town
    var inTown by mutableStateOf(false)
        private set
    var nearVillager: Villager? by mutableStateOf(null)
        private set
    var activeVillager: VillagerCard? by mutableStateOf(null)
        private set
    val villagers = mutableListOf<Villager>()

    // Feel
    var shake = 0f
    var hitStop = 0f
    private var playtimeAccum = 0f

    // Frame timing
    private var perfFrames = 0
    private var perfTotalMs = 0.0
    private var perfWorstMs = 0.0
    private var perfLastHudNanos = 0L
    private var perfLastLogNanos = 0L

    // UI state
    var frame by mutableIntStateOf(0)
    var uiVersion by mutableIntStateOf(0)
    var toast by mutableStateOf<String?>(null)
    var toastTimer = 0f

    private fun showToast(msg: String) {
        toast = msg
        toastTimer = 2.2f
    }
    var manualPause by mutableStateOf(false)
    var menuOpen by mutableStateOf(false)
    var isDead by mutableStateOf(false)
    var levelComplete by mutableStateOf(false)
    var runSummary: RunSummary? by mutableStateOf(null)
    var menuTab by mutableIntStateOf(0)
    var settingsOpen by mutableStateOf(false)
    var helpOpen by mutableStateOf(false)

    var levelName: String = "Whispering Meadow"
        private set

    val paused: Boolean get() = manualPause || menuOpen || settingsOpen || helpOpen || isDead || levelComplete || activeVillager != null
    val dashUnlocked: Boolean get() = save.dashUnlocked || level >= 2
    val attackDamage: Int get() = 2 + pickTier * 2
    val relics: Int get() = save.completedLevels / 5

    init {
        resetInventoryForNewRun()
        loadLevel(if (save.hasProgress) save.level else 1, firstLoad = true)
    }

    private fun resetInventoryForNewRun() {
        inventory.clear()
        inventory[ItemID.healthPotion] = 2
        inventory[ItemID.copperPickBlade] = 1
    }

    fun beginFromTitle() {
        if (save.hasProgress) {
            level = save.level
            gold = save.gold
            score = save.score
            health = save.maxHearts
            pickTier = pickTierForProgress()
            resetInventoryForNewRun()
            loadLevel(level)
        } else {
            startNewGame()
        }
    }

    fun startNewGame() {
        save = save.copy(
            hasProgress = false,
            level = 1,
            completedLevels = 0,
            maxHearts = 6,
            gold = 0,
            score = 0,
            dashUnlocked = false,
            playtime = 0L
        )
        playtimeAccum = 0f
        GameSave.save(context, save)
        level = 1
        gold = 0
        score = 0
        pickTier = 1
        health = 6
        resetInventoryForNewRun()
        loadLevel(1)
    }

    private fun pickTierForProgress(): Int = min(7, 1 + save.completedLevels / 3)

    // World generation runs off the main thread so level changes do not hitch.
    @Volatile private var prefetchedLevel = -1
    @Volatile private var prefetchedWorld: World? = null
    private var prefetching = false

    private fun prefetchNext() {
        val next = min(21, level + 1)
        if (next == level || prefetching || prefetchedLevel == next) return
        prefetching = true
        Thread {
            try {
                val seed = 0x5EED5EEDL + next * 7919L
                val w = World(120, 96, seed, next)
                prefetchedWorld = w
                prefetchedLevel = next
            } catch (_: Throwable) {
                // Fall back to generating on demand.
            } finally {
                prefetching = false
            }
        }.start()
    }

    fun loadLevel(newLevel: Int, firstLoad: Boolean = false) {
        level = newLevel.coerceIn(1, 21)
        levelName = levelNameFor(level)
        val seed = 0x5EED5EEDL + level * 7919L
        val ready = if (prefetchedLevel == level) prefetchedWorld else null
        if (ready != null) {
            world = ready
            prefetchedWorld = null
            prefetchedLevel = -1
        } else {
            world = World(120, 96, seed, level)
        }
        prefetchNext()
        player.x = (world.spawnCol + 0.5f) * world.tileSize
        player.y = world.spawnRow * world.tileSize
        player.vx = 0f
        player.vy = 0f
        player.facing = 1
        player.hurtFlash = 0f
        player.invuln = 1f
        player.attackTimer = 0f
        player.attackCooldown = 0f
        player.mineCooldown = 0f
        player.dashTimer = 0f
        health = maxHealth
        stamina = 100f
        aether = 100f
        kills = 0
        guardianDefeated = false
        isDead = false
        levelComplete = false
        inTown = false
        activeVillager = null
        nearVillager = null
        villagers.clear()
        runSummary = null
        orbs.clear()
        particles.clear()
        floatTexts.clear()
        enemies.clear()
        spawnEnemies()
        if (!firstLoad) showToast("ACT ${save.actNumeral} · LV $level — $levelName")
    }

    private fun levelNameFor(lv: Int): String = when (lv) {
        1 -> "Whispering Meadow"
        2 -> "Mossy Hollow"
        3 -> "Rootbound Path"
        4 -> "Bramble Deep"
        5 -> "Barkolith's Grove"
        6 -> "Scorched Shelf"
        7 -> "Cinder Tunnels"
        8 -> "Magma Vault"
        9 -> "Emberfall"
        10 -> "Ignis Rex's Forge"
        11 -> "Frostbound Gallery"
        12 -> "Stormglass Hall"
        13 -> "Tempest Spire"
        14 -> "Skyward Steps"
        15 -> "Valkor's Aerie"
        16 -> "Void Threshold"
        17 -> "Mirror Depths"
        18 -> "Shadow Labyrinth"
        19 -> "The Hollow Crown"
        20 -> "Malakor's Court"
        else -> "The Aether Core"
    }

    private fun guardianNameFor(lv: Int): String = when (lv) {
        5 -> "Barkolith"
        10 -> "Ignis Rex"
        15 -> "Valkor"
        20 -> "Malakor"
        21 -> "The Architect"
        else -> "Waygate Guardian"
    }

    private fun spawnEnemies() {
        val rnd = Random(level * 991L + 13L)
        val types = EnemyType.forLevel(level)
        val count = min(9, 3 + level / 2)
        var tries = 0
        while (enemies.size < count && tries < 80) {
            tries++
            val col = 3 + rnd.nextInt(world.cols - 6)
            if (abs(col - world.spawnCol) <= 3) continue
            val type = types[rnd.nextInt(types.size)]
            val hp = (((type.hp + (level - 1) * 2) * save.difficultyKind.hpMul).toInt()).coerceAtLeast(1)
            enemies.add(Enemy(type, (col + 0.5f) * 32f, world.surface[col] * 32f, hp))
        }
        // Waygate guardian
        val guardianType = when (level) {
            in 1..5 -> EnemyType.thornTreant
            in 6..10 -> EnemyType.moltenColossus
            in 11..15 -> EnemyType.brassSentinel
            else -> EnemyType.voidSentinel
        }
        val hp = (((24 + level * 5 + if (level == 21) 80 else 0) * save.difficultyKind.hpMul).toInt()).coerceAtLeast(1)
        enemies.add(
            Enemy(
                guardianType,
                (world.arenaCol + 0.5f) * 32f,
                world.arenaRow * 32f,
                hp,
                isGuardian = true,
                bossName = guardianNameFor(level)
            )
        )
    }

    // -----------------------------------------------------------------------
    // Town
    // -----------------------------------------------------------------------

    private fun buildVillagers() {
        if (villagers.isNotEmpty()) return
        val ground = world.surface[6]
        val defs = listOf(
            Villager(
                "mira", "Mira the Wayfinder", "Waygate cartographer", 14,
                listOf(
                    "You made it down the old road. Good. The waygates still answer to a steady pick.",
                    "Every level seals its gate behind a guardian. Break the guardian, then step into the gate.",
                    "Rest here whenever the dark gets loud. The village keeps what you carry."
                ),
                "Open the waygate road: clear Act I"
            ),
            Villager(
                "tomas", "Tomas the Smith", "Pick-Blade forger", 24,
                listOf(
                    "Copper holds an edge, but iron holds a grudge. Bring me ore and timber.",
                    "Open the SATCHEL, then FORGE. Every tier cuts deeper and breaks harder stone.",
                    "Gold veins need an Iron-Bound blade. Crystal needs Sunstone."
                ),
                "Forge an Iron-Bound Pick-Blade at the satchel"
            ),
            Villager(
                "elowen", "Elowen the Herbalist", "Elixir brewer", 34,
                listOf(
                    "The slimes carry gel that soothes a burn. I keep your satchel full of Elixirs.",
                    "Tap the elixir slot when your hearts run low. Two hearts back, every time.",
                    "Fallen foes sometimes drop a spare vial. Do not leave it in the dirt."
                ),
                "Slay 5 foes on the descent"
            ),
            Villager(
                "brann", "Brann the Watcher", "Guardian lorekeeper", 44,
                listOf(
                    "Barkolith roots himself before he slams. Watch the ring, then dash through.",
                    "Ignis Rex breathes in long lines. Valkor dives from the sky. Malakor mirrors you.",
                    "Every guardian falls faster if you strike in rhythm and hold for the Spin-Mine."
                ),
                "Defeat a waygate guardian"
            ),
            Villager(
                "sable", "Sable the Archivist", "Relic keeper", 54,
                listOf(
                    "Relics of the old Aether Core hum when a guardian falls. Carry them with you.",
                    "The Codex remembers every trophy you earn. Open it in the satchel.",
                    "The Core is not gone, knight-miner. It is only scattered. Gather it back."
                ),
                "Claim a relic from a fallen boss"
            )
        )
        for (v in defs) {
            v.x = (v.col + 0.5f) * 32f
            v.y = ground * 32f
            v.met = (save.completedLevels > 0) && v.id == "mira"
            villagers.add(v)
        }
    }

    fun enterTown() {
        save = save.copy(playtime = save.playtime + playtimeAccum.toLong())
        playtimeAccum = 0f
        menuOpen = false
        manualPause = false
        settingsOpen = false
        helpOpen = false
        inTown = true
        levelComplete = false
        isDead = false
        runSummary = null
        world = World(64, 30, 0x70A1L, 1, town = true)
        player.x = (world.spawnCol + 0.5f) * world.tileSize
        player.y = world.spawnRow * world.tileSize
        player.vx = 0f
        player.vy = 0f
        player.facing = 1
        player.invuln = 0f
        player.dashTimer = 0f
        health = maxHealth
        stamina = 100f
        aether = 100f
        enemies.clear()
        orbs.clear()
        particles.clear()
        floatTexts.clear()
        activeVillager = null
        nearVillager = null
        buildVillagers()
        showToast("Whispering Meadow")
        audio.play(AudioEngine.Sfx.portal)
    }

    fun leaveTown() {
        if (!inTown) return
        inTown = false
        activeVillager = null
        nearVillager = null
        villagers.clear()
        GameSave.save(context, save)
        loadLevel(level)
    }

    fun interact() {
        val v = nearVillager ?: return
        v.met = true
        activeVillager = VillagerCard(v.name, v.role, v.lines, v.quest, true)
        player.vx = 0f
        audio.play(AudioEngine.Sfx.ui)
    }

    fun closeVillagerCard() {
        activeVillager = null
        audio.play(AudioEngine.Sfx.ui)
    }

    fun questLines(): List<String> {
        if (inTown) {
            val met = villagers.count { it.met }
            val near = nearVillager
            return listOf(
                "Talk to the villagers ($met/${villagers.size})",
                near?.let { "Near: ${it.name}" } ?: "Walk up to a villager and tap TALK",
                "Satchel → TOWN → LEAVE to return to the descent"
            )
        }
        val guardian = enemies.firstOrNull { it.isGuardian && !it.dead }
        val next = if (guardian != null) {
            "Break ${guardian.bossName ?: "the Waygate Guardian"} at the waygate"
        } else {
            "Step into the open waygate"
        }
        val depthGoal = when {
            kills < 3 && level == 1 -> "Mine ore and gather timber for Tomas"
            save.completedLevels < 3 -> "Clear levels to unlock DASH"
            pickTier < 2 -> "Forge an Iron-Bound Pick-Blade"
            else -> "Find relics and raise your hearts"
        }
        return listOf(next, depthGoal)
    }

    fun setAvatar(skin: Int, hair: Int, clothes: Int, face: Int) {
        save = save.copy(skin = skin, hair = hair, clothes = clothes, face = face)
        GameSave.save(context, save)
    }

    fun setDifficulty(index: Int) {
        val d = Difficulty.from(index)
        val hearts = if (save.hasProgress) max(save.maxHearts, d.hearts) else d.hearts
        save = save.copy(difficulty = index, maxHearts = hearts)
        GameSave.save(context, save)
    }

    // -----------------------------------------------------------------------
    // Loop
    // -----------------------------------------------------------------------

    suspend fun runLoop() {
        var last = withFrameNanos { it }
        perfLastLogNanos = last
        while (true) {
            withFrameNanos { now ->
                val dtNanos = now - last
                val dt = (dtNanos / 1_000_000_000f).coerceIn(0f, 0.05f)
                last = now
                if (!paused) update(dt)
                frame++

                // Frame-time logging: report stalls and a 5-second average.
                val ms = dtNanos / 1_000_000.0
                perfFrames++
                perfTotalMs += ms
                if (ms > perfWorstMs) perfWorstMs = ms
                if (ms > 34.0) {
                    android.util.Log.w("ZelrariaPerf", "slow frame ${String.format("%.1f", ms)} ms (world=${worldLabel()}, enemies=${enemies.size}, particles=${particles.size})")
                }
                if (now - perfLastLogNanos >= 5_000_000_000L) {
                    val avg = perfTotalMs / perfFrames.coerceAtLeast(1)
                    android.util.Log.i("ZelrariaPerf", "avg ${String.format("%.1f", avg)} ms, worst ${String.format("%.1f", perfWorstMs)} ms over $perfFrames frames")
                    perfFrames = 0
                    perfTotalMs = 0.0
                    perfWorstMs = 0.0
                    perfLastLogNanos = now
                }

                // HUD only updates 10 times a second, not every frame.
                if (now - perfLastHudNanos >= 100_000_000L) {
                    perfLastHudNanos = now
                    uiVersion++
                }
            }
        }
    }

    private fun worldLabel(): String = if (inTown) "town" else "level $level"

    private fun updateTown(dt: Float) {
        updatePlayer(dt)
        for (v in villagers) v.animTime += dt
        nearVillager = villagers
            .filter { abs(it.x - player.x) < 50f && abs(it.y - player.y) < 80f }
            .minByOrNull { abs(it.x - player.x) }
        updateOrbs(dt)
        updateParticles(dt)
        updateFloatTexts(dt)
        stamina = min(100f, stamina + 22f * dt)
        aether = min(100f, aether + 8f * dt)
    }

    private fun update(dt: Float) {
        if (hitStop > 0f) {
            hitStop = max(0f, hitStop - dt)
            return
        }
        shake = max(0f, shake - dt * 26f)
        playtimeAccum += dt
        if (playtimeAccum >= 10f) {
            val whole = playtimeAccum.toLong()
            playtimeAccum -= whole
            save = save.copy(playtime = save.playtime + whole)
        }
        if (inTown) {
            updateTown(dt)
            return
        }
        player.animTime += dt
        player.invuln = max(0f, player.invuln - dt)
        player.hurtFlash = max(0f, player.hurtFlash - dt)
        player.attackCooldown = max(0f, player.attackCooldown - dt)
        player.mineCooldown = max(0f, player.mineCooldown - dt)
        player.attackTimer = max(0f, player.attackTimer - dt)
        player.dashCooldown = max(0f, player.dashCooldown - dt)
        if (toastTimer > 0f) {
            toastTimer -= dt
            if (toastTimer <= 0f) toast = null
        }

        updatePlayer(dt)
        updateEnemies(dt)
        updateOrbs(dt)
        updateParticles(dt)
        updateFloatTexts(dt)

        depth = max(0, ((world.spawnRow * 32f - player.y) / 32f * 2f).toInt())
        stamina = min(100f, stamina + 22f * dt)
        aether = min(100f, aether + 8f * dt)

        if (player.y > world.height) damagePlayer(99)
    }

    private fun updatePlayer(dt: Float) {
        val p = player
        if (p.dashTimer > 0f) {
            p.dashTimer -= dt
            p.vx = p.facing * 520f
            p.vy = 0f
        } else {
            val accel = if (p.grounded) 2400f else 1500f
            val target = moveX.coerceIn(-1f, 1f) * 225f
            p.vx += (target - p.vx).coerceIn(-accel * dt, accel * dt)
            if (abs(moveX) < 0.12f) p.vx *= (1f - 12f * dt).coerceIn(0f, 1f)
            if (abs(moveX) > 0.25f) p.facing = if (moveX > 0f) 1 else -1

            p.vy += 1650f * dt
            if (p.vy > 900f) p.vy = 900f

            if (jumpRequested) {
                jumpRequested = false
                if (p.grounded) {
                    p.vy = if (jumpHeld) -610f else -520f
                    p.grounded = false
                    audio.play(AudioEngine.Sfx.jump)
                }
            }
            if (jumpHeld && p.vy < -280f) p.vy -= 900f * dt

            if (dashRequested) {
                dashRequested = false
                if (dashUnlocked && p.dashCooldown <= 0f && aether >= 20f) {
                    aether -= 20f
                    p.dashTimer = 0.18f
                    p.dashCooldown = 0.6f
                    p.facing = if (moveX != 0f) sign(moveX).toInt() else p.facing
                    spawnBurst(p.x, p.y - 20f, ZColors.crystal, 10)
                    audio.play(AudioEngine.Sfx.dash)
                } else if (dashUnlocked) {
                    showToast("Not enough Aether")
                } else {
                    showToast("Clear Level 2 to earn DASH")
                }
            }
        }

        // Attack
        if (attackHeld) {
            p.attackHold += dt
            if (p.attackCooldown <= 0f && stamina >= 8f) {
                startStrike()
            }
            if (p.attackHold > 0.55f && !p.spinUsed) {
                p.spinUsed = true
                spinMine()
            }
        } else {
            p.attackHold = 0f
            p.spinUsed = false
        }

        // Mine
        if (mineHeld && p.mineCooldown <= 0f) {
            p.mineCooldown = 0.24f
            mineFacingTile()
        }

        // Physics: horizontal then vertical
        val newX = p.x + p.vx * dt
        if (!collides(newX, p.y, p.halfW, p.height)) {
            p.x = newX
        } else {
            p.vx = 0f
        }
        val newY = p.y + p.vy * dt
        if (!collides(p.x, newY, p.halfW, p.height)) {
            p.y = newY
            p.grounded = false
        } else {
            if (p.vy > 0f) p.grounded = true
            p.vy = 0f
        }
        p.x = p.x.coerceIn(p.halfW, world.width - p.halfW)
        if (p.y < 0f) { p.y = 0f; p.vy = 0f }

        // Waygate
        if (!inTown && guardianDefeated) {
            val gx = (world.arenaCol + 0.5f) * 32f
            val gy = world.arenaRow * 32f
            if (abs(p.x - gx) < 30f && abs(p.y - gy) < 56f) {
                completeLevel()
            }
        }
    }

    private fun collides(cx: Float, cy: Float, halfW: Float, height: Float): Boolean {
        val left = cx - halfW
        val right = cx + halfW - 0.01f
        val top = cy - height
        val bottom = cy - 0.01f
        val c0 = floor(left / 32f).toInt()
        val c1 = floor(right / 32f).toInt()
        val r0 = floor(top / 32f).toInt()
        val r1 = floor(bottom / 32f).toInt()
        for (r in r0..r1) for (c in c0..c1) if (world.isSolid(c, r)) return true
        return false
    }

    private fun startStrike() {
        val p = player
        audio.play(AudioEngine.Sfx.strike)
        p.attackTimer = 0.28f
        p.attackCooldown = 0.40f
        stamina = max(0f, stamina - 8f)
        aether = min(100f, aether + 3f)
        val reach = if (p.spinUsed) 110f else 82f
        val dmg = 2 + pickTier * 2
        var hitAny = false
        for (e in enemies) {
            if (e.dead) continue
            val dx = e.x - p.x
            val dy = (e.y - e.size * 0.5f) - (p.y - 20f)
            if (abs(dy) < 58f && abs(dx) < reach + e.halfW && (dx * p.facing >= -24f || reach > 100f)) {
                damageEnemy(e, dmg, p.facing)
                hitAny = true
            }
        }
        if (hitAny) {
            spawnBurst(p.x + p.facing * 46f, p.y - 24f, ZColors.gold, 8)
        }
    }

    private fun spinMine() {
        if (inTown) {
            showToast("The village is not a mine")
            return
        }
        val p = player
        if (stamina < 20f) {
            showToast("Not enough stamina for Spin-Mine")
            return
        }
        stamina -= 20f
        val centreCol = floor((p.x + p.facing * 20f) / 32f).toInt()
        val centreRow = floor((p.y + 8f) / 32f).toInt()
        for (dx in -1..1) for (dy in -1..1) {
            breakTile(centreCol + dx, centreRow + dy, silent = true)
        }
        val dmg = 3 + pickTier
        for (e in enemies) {
            if (e.dead) continue
            val dist = sqrt((e.x - p.x) * (e.x - p.x) + (e.y - e.size * 0.5f - (p.y - 20f)) * (e.y - e.size * 0.5f - (p.y - 20f)))
            if (dist < 120f) damageEnemy(e, dmg, p.facing)
        }
        spawnBurst(p.x, p.y - 20f, ZColors.crystal, 18)
        audio.play(AudioEngine.Sfx.spin)
        shake = max(shake, 3f)
        showToast("SPIN-MINE!")
    }

    private fun mineFacingTile() {
        if (inTown) {
            showToast("The village is not a mine")
            return
        }
        val p = player
        val tx = p.x + p.facing * 20f
        var row = floor((p.y + 10f) / 32f).toInt()
        var col = floor(tx / 32f).toInt()
        // If the tile in front at foot level is air, try body level, then below the player.
        if (!world.isSolid(col, row)) {
            val bodyRow = floor((p.y - 14f) / 32f).toInt()
            if (world.isSolid(col, bodyRow)) {
                row = bodyRow
            } else {
                col = floor(p.x / 32f).toInt()
                row = floor((p.y + 12f) / 32f).toInt()
            }
        }
        breakTile(col, row, silent = false)
    }

    private fun breakTile(col: Int, row: Int, silent: Boolean) {
        if (col !in 0 until world.cols || row !in 0 until world.rows) return
        val kind = world.tile(col, row)
        if (!kind.solid) return
        if (kind == TileKind.bedrock) {
            if (!silent) showToast("Bedrock cannot be broken")
            return
        }
        if (kind.requiredTier > pickTier) {
            if (!silent) showToast("Needs a stronger Pick-Blade")
            return
        }
        world.set(col, row, TileKind.air)
        audio.play(AudioEngine.Sfx.mine)
        val cx = (col + 0.5f) * 32f
        val cy = (row + 0.5f) * 32f
        spawnBurst(cx, cy, tileBurstColor(kind), 9)
        val item = kind.dropItem
        if (item != null) {
            addItem(item, 1)
            orbs.add(Orb(cx, cy, 4, item, itemColor(item)))
        }
        aether = min(100f, aether + 6f)
        score += 2
        stamina = max(0f, stamina - 5f)
        if (!silent) {
            // Mining makes a soft full-tile crack sound in the iOS build. We keep
            // the same feedback through particles and a toast.
        }
    }

    private fun tileBurstColor(kind: TileKind): Color = when (kind) {
        TileKind.grass -> Color(0xFF61A85A)
        TileKind.dirt -> Color(0xFF7E5D40)
        TileKind.sand -> Color(0xFFD3BD8B)
        TileKind.ironOre -> Color(0xFFCAB69B)
        TileKind.goldOre -> Color(0xFFF2C453)
        TileKind.crystalOre -> Color(0xFF69D9E9)
        TileKind.ancientBrick -> Color(0xFF695183)
        TileKind.mossyBrick -> Color(0xFF606B51)
        TileKind.dungeonFloor -> Color(0xFF372F42)
        else -> Color(0xFF6E7683)
    }

    private fun itemColor(item: ItemID): Color = when (item) {
        ItemID.ironOre -> ZColors.iron
        ItemID.goldOre -> ZColors.gold
        ItemID.crystal -> ZColors.crystal
        ItemID.timber -> Color(0xFF9C7A4E)
        ItemID.dirt -> Color(0xFF8A6644)
        ItemID.stone -> ZColors.stone
        ItemID.ancientBrick -> ZColors.violet
        ItemID.healthPotion -> ZColors.blood
        else -> ZColors.parchment
    }

    fun addItem(item: ItemID, amount: Int = 1) {
        inventory[item] = (inventory[item] ?: 0) + amount
        if (inventory[item]!! > 99 && item.category == "Material") inventory[item] = 99
    }

    private fun updateEnemies(dt: Float) {
        val p = player
        for (e in enemies) {
            if (e.dead) continue
            e.animTime += dt
            e.hitFlash = max(0f, e.hitFlash - dt)
            e.stun = max(0f, e.stun - dt)
            e.attackCooldown = max(0f, e.attackCooldown - dt)
            if (e.stun > 0f) {
                // Knocked back: keep the push but no steering or attacks.
                e.x += e.vx * dt
                e.vx *= (1f - 6f * dt).coerceIn(0f, 1f)
                if (!e.flying) {
                    e.vy += 1500f * dt
                    val ny = e.y + e.vy * dt
                    if (!collides(e.x, ny, e.halfW, e.height)) e.y = ny else { if (e.vy > 0f) e.grounded = true; e.vy = 0f }
                }
                continue
            }

            val dx = p.x - e.x
            val eng = abs(dx) < 62f && abs(p.y - e.y) < 90f
            if (e.flying) {
                val dy = (p.y - 70f) - e.y
                val dist = sqrt(dx * dx + dy * dy)
                if (eng && e.attackCooldown <= 0f) {
                    e.attackWindup += dt
                    e.vx *= 0.82f
                    e.facing = if (dx >= 0) 1 else -1
                    if (e.attackWindup >= 0.5f) {
                        e.attackWindup = 0f
                        e.attackCooldown = 1.2f
                        if (abs(p.x - e.x) < 56f && abs((p.y - 20f) - e.y) < 60f) {
                            damagePlayer(if (e.isGuardian) 2 else 1)
                        }
                        spawnBurst(e.x, e.y, e.type.color, 8)
                    }
                } else {
                    if (!eng) e.attackWindup = 0f
                    if (dist > 1f && dist < 620f) {
                        val sp = e.type.speed * (if (e.isGuardian) 0.7f else 1f)
                        e.vx = dx / dist * sp
                        e.vy = dy / dist * sp
                        e.facing = if (dx >= 0) 1 else -1
                    } else {
                        e.vx *= 0.9f
                        e.vy = sin(e.animTime * 3f) * 18f
                    }
                }
                e.x += e.vx * dt
                e.y += e.vy * dt
                e.x = e.x.coerceIn(16f, world.width - 16f)
                e.y = e.y.coerceIn(16f, world.height - 16f)
            } else {
                val maxChase = if (e.isGuardian) 360f else 460f
                if (eng) {
                    e.vx *= 0.80f
                    e.facing = if (dx >= 0) 1 else -1
                    if (e.attackCooldown <= 0f) {
                        e.attackWindup += dt
                        if (e.attackWindup >= 0.42f) {
                            e.attackWindup = 0f
                            e.attackCooldown = 1.15f
                            if (abs(p.x - e.x) < 64f && abs(p.y - e.y) < 90f) {
                                damagePlayer(if (e.isGuardian) 2 else 1)
                            }
                            spawnBurst(e.x + sign(dx) * 18f, e.y - 16f, e.type.color, 7)
                        }
                    }
                } else {
                    e.attackWindup = 0f
                    if (abs(dx) < maxChase && abs(p.y - e.y) < 220f) {
                        e.vx = sign(dx) * e.type.speed * (if (e.isGuardian) 0.75f else 1f)
                        e.facing = if (dx >= 0) 1 else -1
                    } else {
                        e.vx *= 0.85f
                    }
                }
                e.vy += 1500f * dt
                if (e.vy > 800f) e.vy = 800f
                val nx = e.x + e.vx * dt
                if (!collides(nx, e.y, e.halfW, e.height)) e.x = nx else e.vx = 0f
                val ny = e.y + e.vy * dt
                if (!collides(e.x, ny, e.halfW, e.height)) {
                    e.y = ny
                    e.grounded = false
                } else {
                    if (e.vy > 0f) e.grounded = true
                    e.vy = 0f
                }
            }
        }
        // Keep dead enemies out
        enemies.removeAll { it.dead }
    }

    private fun damageEnemy(e: Enemy, dmg: Int, dir: Int) {
        e.hp -= dmg
        e.hitFlash = 0.16f
        e.stun = 0.14f
        e.attackWindup = 0f
        e.vx = dir * 240f
        shake = max(shake, if (e.isGuardian) 4.5f else 2.2f)
        audio.play(AudioEngine.Sfx.hit)
        spawnBurst(e.x, e.y - e.size * 0.5f, e.type.color, 7)
        floatTexts.add(FloatText(e.x, e.y - e.size - 4f, "-$dmg", ZColors.parchment))
        if (e.hp <= 0) {
            e.dead = true
            kills++
            score += e.type.score + level * 2
            gold += 1 + (e.type.score / 10)
            aether = min(100f, aether + 12f)
            spawnBurst(e.x, e.y - e.size * 0.5f, e.type.color, 16)
            orbs.add(Orb(e.x, e.y - e.size * 0.5f, e.type.score, null, ZColors.gold))
            if (Random.nextFloat() < 0.18f) {
                orbs.add(Orb(e.x + 8f, e.y - e.size * 0.5f, 0, ItemID.healthPotion, ZColors.blood))
            }
            if (e.isGuardian) {
                guardianDefeated = true
                showToast("${e.bossName ?: "Guardian"} defeated — the waygate opens!")
                spawnBurst(e.x, e.y - e.size * 0.5f, ZColors.gold, 40)
            }
        }
    }

    private fun damagePlayer(amount: Int) {
        val p = player
        if (p.invuln > 0f || p.dashTimer > 0f || isDead) return
        val real = amount * save.difficultyKind.dmgMul
        health -= real
        p.invuln = 1.0f
        p.hurtFlash = 0.25f
        p.vy = -240f
        p.vx = -p.facing * 180f
        shake = max(shake, 6.5f)
        audio.play(AudioEngine.Sfx.hurt)
        if (health <= 0) {
            health = 0
            die()
        }
    }

    private fun die() {
        isDead = true
        audio.play(AudioEngine.Sfx.death)
        shake = 8f
        runSummary = RunSummary(levelName, score, depth, kills)
        save = save.copy(gold = gold, score = score)
        GameSave.save(context, save)
        spawnBurst(player.x, player.y - 20f, ZColors.blood, 24)
    }

    fun respawn() {
        health = maxHealth
        stamina = 100f
        aether = 100f
        isDead = false
        runSummary = null
        loadLevel(level)
    }

    private fun completeLevel() {
        if (levelComplete) return
        levelComplete = true
        audio.play(AudioEngine.Sfx.portal)
        runSummary = RunSummary(levelName, score, depth, kills)
        val completed = max(save.completedLevels, level)
        val nextLevel = min(21, level + 1)
        val newMaxHearts = if (level % 5 == 0 && save.maxHearts < 20) save.maxHearts + 1 else save.maxHearts
        val dash = save.dashUnlocked || level >= 2
        save = save.copy(
            hasProgress = true,
            level = nextLevel,
            completedLevels = completed,
            maxHearts = newMaxHearts,
            gold = gold,
            score = score,
            dashUnlocked = dash
        )
        GameSave.save(context, save)
        pickTier = max(pickTier, pickTierForProgress())
    }

    fun nextLevel() {
        if (!levelComplete) return
        levelComplete = false
        runSummary = null
        level = save.level
        gold = save.gold
        score = save.score
        health = maxHealth
        pickTier = max(pickTier, pickTierForProgress())
        loadLevel(level)
    }

    fun travelToLevel(lv: Int) {
        val target = lv.coerceIn(1, max(1, save.level))
        menuOpen = false
        loadLevel(target)
    }

    fun returnToTitle() {
        save = save.copy(
            gold = gold,
            score = score,
            playtime = save.playtime + playtimeAccum.toLong()
        )
        playtimeAccum = 0f
        GameSave.save(context, save)
        audio.play(AudioEngine.Sfx.ui)
    }

    fun releaseAudio() {
        audio.release()
    }

    // -----------------------------------------------------------------------
    // Menu / settings actions
    // -----------------------------------------------------------------------

    fun selectSlot(i: Int) {
        selectedSlot = i.coerceIn(0, hotbarOrder.size - 1)
        if (hotbarOrder[selectedSlot] == ItemID.healthPotion) useHealthPotion()
    }

    fun useHealthPotion() {
        val count = inventory[ItemID.healthPotion] ?: 0
        if (count <= 0) {
            showToast("No Elixirs left")
            return
        }
        if (health >= maxHealth) {
            showToast("Already at full health")
            return
        }
        inventory[ItemID.healthPotion] = count - 1
        health = min(maxHealth, health + 2)
        audio.play(AudioEngine.Sfx.pickup)
        showToast("Drank Elixir of Vigor")
        spawnBurst(player.x, player.y - 24f, ZColors.blood, 10)
    }

    fun togglePause() { manualPause = !manualPause }
    fun setMenu(open: Boolean) {
        menuOpen = open
        if (open) {
            manualPause = false
            // pause while reading
        }
    }
    fun toggleMenu() { setMenu(!menuOpen) }
    fun openSettings() { settingsOpen = true }
    fun closeSettings() { settingsOpen = false }

    fun nextForgeTierCost(): Pair<Map<ItemID, Int>, ItemID>? = when (pickTier) {
        1 -> mapOf(ItemID.ironOre to 4, ItemID.timber to 4) to ItemID.ironPickBlade
        2 -> mapOf(ItemID.goldOre to 5, ItemID.stone to 8) to ItemID.sunstonePickBlade
        3 -> mapOf(ItemID.crystal to 5, ItemID.ironOre to 8) to ItemID.obsidianPickBlade
        4 -> mapOf(ItemID.crystal to 8, ItemID.goldOre to 8) to ItemID.mythrilPickBlade
        5 -> mapOf(ItemID.crystal to 12, ItemID.ancientBrick to 5) to ItemID.astralPickBlade
        else -> null
    }

    fun forgeNextPick() {
        val cost = nextForgeTierCost() ?: return
        for ((item, need) in cost.first) {
            if ((inventory[item] ?: 0) < need) {
                showToast("Need more ${item.displayName}")
                return
            }
        }
        for ((item, need) in cost.first) {
            inventory[item] = (inventory[item] ?: 0) - need
        }
        pickTier++
        showToast("Forged ${cost.second.displayName}")
    }

    fun updateSettings(sound: Float, music: Float) {
        save = save.copy(sound = sound, music = music)
        GameSave.save(context, save)
        audio.setSoundVolume(sound)
        audio.setMusicVolume(music)
    }

    fun dismissHint() {
        save = save.copy(hintDismissed = true)
        GameSave.save(context, save)
    }

    fun addOrb(x: Float, y: Float, value: Int, item: ItemID? = null) {
        orbs.add(Orb(x, y, value, item, if (item != null) itemColor(item) else ZColors.gold))
    }

    private fun updateOrbs(dt: Float) {
        val p = player
        val it = orbs.iterator()
        while (it.hasNext()) {
            val o = it.next()
            o.age += dt
            if (o.age < 0.22f) continue
            val dx = p.x - o.x
            val dy = (p.y - 22f) - o.y
            val dist = sqrt(dx * dx + dy * dy)
            if (dist < 4f) {
                score += o.value
                if (o.item != null) {
                    addItem(o.item, 1)
                    audio.play(AudioEngine.Sfx.pickup)
                    floatTexts.add(FloatText(p.x, p.y - 48f, "+1", itemColor(o.item)))
                } else {
                    aether = min(100f, aether + 4f)
                }
                spawnBurst(o.x, o.y, o.color, 5)
                it.remove()
            } else {
                val speed = if (dist < 180f) 300f else 110f
                o.x += dx / dist * speed * dt
                o.y += dy / dist * speed * dt
            }
        }
    }

    private fun spawnBurst(x: Float, y: Float, color: Color, count: Int) {
        val rnd = Random(System.nanoTime())
        repeat(count) {
            val a = rnd.nextFloat() * 6.2832f
            val sp = 40f + rnd.nextFloat() * 160f
            particles.add(Particle(x, y, cos(a) * sp, sin(a) * sp - 60f, 0.35f + rnd.nextFloat() * 0.35f, color, 2f + rnd.nextFloat() * 3f))
        }
    }

    private fun updateParticles(dt: Float) {
        val it = particles.iterator()
        while (it.hasNext()) {
            val pt = it.next()
            pt.life -= dt
            pt.x += pt.vx * dt
            pt.y += pt.vy * dt
            pt.vy += 500f * dt
            if (pt.life <= 0f) it.remove()
        }
    }

    private fun updateFloatTexts(dt: Float) {
        val it = floatTexts.iterator()
        while (it.hasNext()) {
            val f = it.next()
            f.life -= dt
            f.y -= 26f * dt
            if (f.life <= 0f) it.remove()
        }
    }
}

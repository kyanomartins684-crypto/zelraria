package com.example.zelraria

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color as AColor
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Shader
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import kotlin.math.sqrt
import kotlin.random.Random

/**
 * Tile textures mirror the procedural Core Graphics tiles in the iOS
 * Engine/TextureFactory.swift. All art in Zelraria is generated at runtime, so
 * the Android port paints the same gradients, speckles, cracks, ore veins and
 * bricks into 64x64 bitmaps once.
 */
object TileArt {
    private const val SIZE = 64
    private val cache = HashMap<TileKind, ImageBitmap>()

    fun bitmap(kind: TileKind): ImageBitmap =
        cache.getOrPut(kind) { render(kind).asImageBitmap() }

    private fun render(kind: TileKind): Bitmap {
        val bmp = Bitmap.createBitmap(SIZE, SIZE, Bitmap.Config.ARGB_8888)
        val c = Canvas(bmp)
        val rnd = Random(1000 + kind.ordinal * 7919)
        val full = android.graphics.RectF(0f, 0f, SIZE.toFloat(), SIZE.toFloat())
        when (kind) {
            TileKind.air -> c.drawColor(AColor.TRANSPARENT)
            TileKind.grass -> {
                gradient(c, full, rgb(97, 168, 90), rgb(62, 120, 66))
                speckles(c, rnd, 22, AColor.argb(26, 255, 255, 255), AColor.argb(30, 0, 0, 0))
                blades(c, rnd)
            }
            TileKind.dirt -> {
                gradient(c, full, rgb(126, 93, 64), rgb(94, 65, 43))
                speckles(c, rnd, 26, AColor.argb(20, 255, 255, 255), AColor.argb(40, 0, 0, 0))
                pebbles(c, rnd, rgb(150, 122, 90))
            }
            TileKind.sand -> {
                gradient(c, full, rgb(211, 189, 139), rgb(175, 152, 103))
                speckles(c, rnd, 28, AColor.argb(30, 255, 255, 255), AColor.argb(20, 0, 0, 0))
            }
            TileKind.stone -> {
                stoneBase(c, rnd)
                cracks(c, rnd)
            }
            TileKind.ironOre -> {
                stoneBase(c, rnd)
                ore(c, rnd, intArrayOf(rgb(202, 182, 155), rgb(229, 216, 191)))
            }
            TileKind.goldOre -> {
                stoneBase(c, rnd)
                ore(c, rnd, intArrayOf(rgb(242, 196, 83), rgb(255, 233, 163)))
            }
            TileKind.crystalOre -> {
                stoneBase(c, rnd)
                crystals(c, rnd)
            }
            TileKind.ancientBrick -> {
                bricks(c, rnd, rgb(105, 81, 131), rgb(74, 56, 96), rgb(50, 39, 68))
                speckles(c, rnd, 8, AColor.argb(56, 171, 135, 226), AColor.argb(56, 171, 135, 226))
            }
            TileKind.mossyBrick -> {
                bricks(c, rnd, rgb(96, 107, 81), rgb(64, 75, 55), rgb(42, 50, 37))
                moss(c, rnd)
            }
            TileKind.dungeonFloor -> {
                gradient(c, full, rgb(55, 47, 66), rgb(37, 31, 47))
                val p = Paint().apply {
                    style = Paint.Style.STROKE
                    strokeWidth = 2f
                    color = AColor.argb(140, 86, 74, 102)
                }
                c.drawRect(1f, 1f, SIZE - 1f, SIZE - 1f, p)
                cracks(c, rnd)
            }
            TileKind.bedrock -> {
                gradient(c, full, rgb(40, 43, 48), rgb(23, 25, 29))
                speckles(c, rnd, 24, AColor.argb(22, 255, 255, 255), AColor.argb(48, 0, 0, 0))
            }
        }
        return bmp
    }

    private fun rgb(r: Int, g: Int, b: Int): Int = AColor.rgb(r, g, b)

    private fun gradient(c: Canvas, rect: android.graphics.RectF, top: Int, bottom: Int) {
        val p = Paint().apply {
            shader = LinearGradient(0f, 0f, 0f, rect.height(), top, bottom, Shader.TileMode.CLAMP)
        }
        c.drawRect(rect, p)
    }

    private fun speckles(c: Canvas, rnd: Random, count: Int, light: Int, dark: Int) {
        val p = Paint()
        repeat(count) {
            p.color = if (rnd.nextBoolean()) light else dark
            val x = rnd.nextFloat() * SIZE
            val y = rnd.nextFloat() * SIZE
            val s = 1f + rnd.nextFloat() * 2.2f
            c.drawRect(x, y, x + s, y + s, p)
        }
    }

    private fun blades(c: Canvas, rnd: Random) {
        val p = Paint().apply {
            style = Paint.Style.STROKE
            strokeWidth = 1.6f
            strokeCap = Paint.Cap.ROUND
        }
        repeat(13) {
            val x = rnd.nextFloat() * SIZE
            val y = rnd.nextFloat() * SIZE
            p.color = if (rnd.nextBoolean()) rgb(126, 196, 102) else rgb(48, 101, 55)
            c.drawLine(x, y, x + rnd.nextFloat() * 5f - 2.5f, y - 4f - rnd.nextFloat() * 4f, p)
        }
    }

    private fun pebbles(c: Canvas, rnd: Random, color: Int) {
        val p = Paint().apply { this.color = color }
        repeat(4) {
            val x = rnd.nextFloat() * (SIZE - 8)
            val y = rnd.nextFloat() * (SIZE - 8)
            c.drawOval(x, y, x + 5f + rnd.nextFloat() * 4f, y + 3f + rnd.nextFloat() * 3f, p)
        }
    }

    private fun stoneBase(c: Canvas, rnd: Random) {
        val full = android.graphics.RectF(0f, 0f, SIZE.toFloat(), SIZE.toFloat())
        gradient(c, full, rgb(110, 118, 131), rgb(76, 83, 96))
        speckles(c, rnd, 22, AColor.argb(20, 255, 255, 255), AColor.argb(46, 0, 0, 0))
    }

    private fun cracks(c: Canvas, rnd: Random) {
        val p = Paint().apply {
            style = Paint.Style.STROKE
            strokeWidth = 1.5f
            color = AColor.argb(120, 24, 28, 34)
        }
        repeat(2) {
            val path = Path()
            var x = 8f + rnd.nextFloat() * 48f
            var y = 4f + rnd.nextFloat() * 18f
            path.moveTo(x, y)
            repeat(3) {
                x += rnd.nextFloat() * 16f - 8f
                y += 8f + rnd.nextFloat() * 12f
                path.lineTo(x, y)
            }
            c.drawPath(path, p)
        }
    }

    private fun ore(c: Canvas, rnd: Random, colors: IntArray) {
        val p = Paint().apply { style = Paint.Style.FILL }
        repeat(5) {
            p.color = colors[it % colors.size]
            val x = 10f + rnd.nextFloat() * 38f
            val y = 10f + rnd.nextFloat() * 38f
            val r = 3f + rnd.nextFloat() * 4f
            c.drawCircle(x, y, r, p)
            val hi = Paint().apply { color = AColor.argb(180, 255, 255, 255) }
            c.drawCircle(x - r * 0.3f, y - r * 0.3f, r * 0.28f, hi)
        }
    }

    private fun crystals(c: Canvas, rnd: Random) {
        val p = Paint().apply { style = Paint.Style.FILL }
        repeat(4) {
            val x = 12f + rnd.nextFloat() * 32f
            val y = 14f + rnd.nextFloat() * 30f
            val path = Path()
            path.moveTo(x, y - 10f)
            path.lineTo(x + 6f, y)
            path.lineTo(x + 2f, y + 10f)
            path.lineTo(x - 4f, y + 2f)
            path.close()
            p.color = if (rnd.nextBoolean()) rgb(105, 217, 233) else rgb(65, 160, 200)
            c.drawPath(path, p)
            val hi = Paint().apply { color = AColor.argb(170, 220, 255, 255) }
            c.drawLine(x, y - 9f, x + 3f, y, hi)
        }
    }

    private fun bricks(c: Canvas, rnd: Random, top: Int, bottom: Int, mortar: Int) {
        val full = android.graphics.RectF(0f, 0f, SIZE.toFloat(), SIZE.toFloat())
        gradient(c, full, top, bottom)
        val p = Paint().apply {
            color = mortar
            style = Paint.Style.STROKE
            strokeWidth = 2.4f
        }
        val rowH = SIZE / 4f
        for (row in 0..4) {
            val y = row * rowH
            c.drawLine(0f, y, SIZE.toFloat(), y, p)
            val offset = if (row % 2 == 0) 0f else SIZE / 4f
            var x = offset
            while (x <= SIZE) {
                c.drawLine(x, y, x, y + rowH, p)
                x += SIZE / 2f
            }
        }
        // subtle highlight on a few bricks
        val hi = Paint().apply { color = AColor.argb(36, 255, 255, 255) }
        repeat(6) { c.drawRect(rnd.nextFloat() * 50f, rnd.nextFloat() * 50f, 10f, 3f, hi) }
    }

    private fun moss(c: Canvas, rnd: Random) {
        val p = Paint().apply { style = Paint.Style.FILL }
        repeat(10) {
            p.color = AColor.argb(110, 52, 88, 47)
            val x = rnd.nextFloat() * SIZE
            val y = rnd.nextFloat() * SIZE
            c.drawOval(x, y, x + 5f + rnd.nextFloat() * 8f, y + 3f + rnd.nextFloat() * 4f, p)
        }
    }
}

/** Generates the minimap bitmap for the full world once. */
object MinimapArt {
    fun render(world: World): ImageBitmap {
        val bmp = Bitmap.createBitmap(world.cols, world.rows, Bitmap.Config.ARGB_8888)
        val pixels = IntArray(world.cols * world.rows)
        for (i in world.tiles.indices) {
            val c = world.tiles[i].minimapColor
            pixels[i] = AColor.argb(
                255,
                (c.red * 255).toInt(),
                (c.green * 255).toInt(),
                (c.blue * 255).toInt()
            )
        }
        bmp.setPixels(pixels, 0, world.cols, 0, 0, world.cols, world.rows)
        return bmp.asImageBitmap()
    }
}

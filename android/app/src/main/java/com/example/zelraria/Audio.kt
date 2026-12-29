package com.example.zelraria

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import java.io.File
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin
import kotlin.random.Random

/**
 * Zelraria audio: all sounds are synthesised at first launch into small WAV
 * files, then played through SoundPool. The music is a generated chiptune loop
 * played by MediaPlayer. Volumes follow the settings that are already saved.
 */
class AudioEngine(context: Context, sound: Float, music: Float) {
    enum class Sfx { jump, strike, hit, hurt, mine, pickup, portal, death, ui, dash, spin }

    private val soundPool: SoundPool = SoundPool.Builder()
        .setMaxStreams(12)
        .setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
        )
        .build()

    private val ids = HashMap<Sfx, Int>()
    private var soundVolume = sound.coerceIn(0f, 1f)
    private var musicVolume = music.coerceIn(0f, 1f)
    private var musicPlayer: MediaPlayer? = null
    private var released = false

    init {
        val dir = File(context.cacheDir, "zelraria_audio").apply { mkdirs() }
        for (sfx in Sfx.entries) {
            val f = File(dir, "${sfx.name}.wav")
            if (!f.exists()) writeWav(f, synthSfx(sfx), SR)
            val id = soundPool.load(f.path, 1)
            ids[sfx] = id
        }
        Thread {
            try {
                val f = File(dir, "music.wav")
                if (!f.exists()) writeWav(f, synthMusic(), SR)
                if (released) return@Thread
                val mp = MediaPlayer()
                mp.setDataSource(f.path)
                mp.isLooping = true
                mp.setVolume(musicVolume, musicVolume)
                mp.prepare()
                mp.start()
                if (released) mp.release() else musicPlayer = mp
            } catch (_: Throwable) {
                // Silence is better than a crash if audio cannot start.
            }
        }.start()
    }

    fun setSoundVolume(v: Float) {
        soundVolume = v.coerceIn(0f, 1f)
    }

    fun setMusicVolume(v: Float) {
        musicVolume = v.coerceIn(0f, 1f)
        musicPlayer?.setVolume(musicVolume, musicVolume)
    }

    fun play(sfx: Sfx) {
        if (released || soundVolume <= 0.001f) return
        ids[sfx]?.let { soundPool.play(it, soundVolume, soundVolume, 1, 0, 1f) }
    }

    fun release() {
        released = true
        musicPlayer?.let { try { it.stop() } catch (_: Throwable) { }; it.release() }
        musicPlayer = null
        soundPool.release()
    }

    // -----------------------------------------------------------------------
    // Synthesis
    // -----------------------------------------------------------------------

    private fun synthSfx(sfx: Sfx): FloatArray = when (sfx) {
        Sfx.jump -> sweep(0.16f, 240f, 620f, 0.34f, squareness = 0.45f)
        Sfx.strike -> sweep(0.14f, 720f, 220f, 0.40f, squareness = 0.7f)
        Sfx.hit -> noiseHit(0.12f, 0.45f)
        Sfx.hurt -> sweep(0.28f, 300f, 90f, 0.5f, squareness = 0.6f)
        Sfx.mine -> noiseHit(0.18f, 0.38f)
        Sfx.pickup -> arpPanel()
        Sfx.portal -> sweep(0.55f, 180f, 900f, 0.35f, squareness = 0.25f)
        Sfx.death -> sweep(0.9f, 320f, 60f, 0.5f, squareness = 0.5f)
        Sfx.ui -> sweep(0.06f, 880f, 1180f, 0.24f, squareness = 0.3f)
        Sfx.dash -> sweep(0.2f, 900f, 300f, 0.3f, squareness = 0.2f)
        Sfx.spin -> sweep(0.4f, 420f, 1200f, 0.38f, squareness = 0.55f)
    }

    private fun sweep(dur: Float, f0: Float, f1: Float, gain: Float, squareness: Float): FloatArray {
        val n = (SR * dur).toInt()
        val out = FloatArray(n)
        var phase = 0.0
        for (i in 0 until n) {
            val t = i.toFloat() / n
            val f = f0 + (f1 - f0) * t
            phase += 2.0 * PI * f / SR
            val sine = sin(phase)
            val sq = if (sine >= 0) 1f else -1f
            val s = sine * (1f - squareness) + sq * squareness * 0.5f
            val env = exp(-4.5 * t) * (1f - t * 0.5f)
            out[i] = (s * env * gain).toFloat()
        }
        return out
    }

    private fun noiseHit(dur: Float, gain: Float): FloatArray {
        val n = (SR * dur).toInt()
        val rnd = Random(7)
        val out = FloatArray(n)
        var lp = 0f
        for (i in 0 until n) {
            val t = i.toFloat() / n
            lp = lp * 0.6f + (rnd.nextFloat() * 2f - 1f) * 0.4f
            out[i] = (lp * exp(-5.5 * t) * gain).toFloat()
        }
        return out
    }

    private fun arpPanel(): FloatArray {
        val notes = listOf(660f, 880f, 1100f, 1320f)
        val per = 0.06f
        val out = FloatArray((SR * per * notes.size).toInt())
        notes.forEachIndexed { k, f ->
            val start = (SR * per * k).toInt()
            val n = (SR * per).toInt()
            for (i in 0 until n) {
                val t = i.toFloat() / n
                val s = sin(2.0 * PI * f * i / SR)
                out[start + i] = (s * exp(-4f * t) * 0.3f).toFloat()
            }
        }
        return out
    }

    private fun synthMusic(): FloatArray {
        // 16 bars of a slow, modal chiptune loop in A minor.
        val bpm = 76f
        val beat = 60f / bpm
        val bars = 8
        val beatsPerBar = 4
        val total = (SR * beat * beatsPerBar * bars).toInt()
        val out = FloatArray(total)
        val root = 220f
        val scale = intArrayOf(0, 3, 5, 7, 10, 12, 15, 7)
        val bassPat = intArrayOf(0, 0, 5, 5, 3, 3, 7, 5)
        val rnd = Random(42)
        for (b in 0 until bars * beatsPerBar) {
            val t0 = (SR * beat * b).toInt()
            val chord = bassPat[b % bassPat.size]
            // Bass
            addTone(out, t0, beat * 0.95f, root / 2f * semi(chord), 0.14f, 0.12f)
            // Lead arpeggio, two notes per beat
            for (k in 0 until 2) {
                val note = scale[(b * 2 + k) % scale.size]
                val tt = (SR * beat * 0.5f * k).toInt()
                addTone(out, t0 + tt, beat * 0.46f, root * semi(note), 0.07f, 0.35f)
            }
            // Soft pad every two beats
            if (b % 2 == 0) addTone(out, t0, beat * 1.8f, root * semi(chord) * 2f, 0.035f, 0.06f)
            // Rare sparkle
            if (rnd.nextFloat() < 0.18f) {
                addTone(out, t0 + (SR * beat * 0.25f).toInt(), 0.18f, root * semi(scale[rnd.nextInt(scale.size)]) * 4f, 0.03f, 0.6f)
            }
        }
        // Fade the loop edges so it repeats without a click.
        val fade = (SR * 0.05f).toInt()
        for (i in 0 until fade) {
            val a = i.toFloat() / fade
            out[i] *= a
            out[out.size - 1 - i] *= a
        }
        return out
    }

    private fun semi(n: Int): Float = Math.pow(2.0, n / 12.0).toFloat()

    private fun addTone(out: FloatArray, start: Int, dur: Float, freq: Float, gain: Float, square: Float) {
        val n = (SR * dur).toInt().coerceAtMost(out.size - start)
        if (n <= 0 || start < 0) return
        for (i in 0 until n) {
            val t = i.toFloat() / n
            val s = sin(2.0 * PI * freq * i / SR)
            val sq = if (s >= 0) 1f else -1f
            val v = (s * (1f - square) + sq * square * 0.5f) * (1f - t) * gain
            out[start + i] += v.toFloat()
        }
    }

    private fun writeWav(file: File, samples: FloatArray, sampleRate: Int) {
        val bytes = ByteArray(44 + samples.size * 2)
        fun putInt(off: Int, v: Int) {
            bytes[off] = (v and 0xFF).toByte()
            bytes[off + 1] = ((v shr 8) and 0xFF).toByte()
            bytes[off + 2] = ((v shr 16) and 0xFF).toByte()
            bytes[off + 3] = ((v shr 24) and 0xFF).toByte()
        }
        fun putShort(off: Int, v: Int) {
            bytes[off] = (v and 0xFF).toByte()
            bytes[off + 1] = ((v shr 8) and 0xFF).toByte()
        }
        "RIFF".toByteArray().copyInto(bytes, 0)
        putInt(4, 36 + samples.size * 2)
        "WAVE".toByteArray().copyInto(bytes, 8)
        "fmt ".toByteArray().copyInto(bytes, 12)
        putInt(16, 16)
        putShort(20, 1)
        putShort(22, 1)
        putInt(24, sampleRate)
        putInt(28, sampleRate * 2)
        putShort(32, 2)
        putShort(34, 16)
        "data".toByteArray().copyInto(bytes, 36)
        putInt(40, samples.size * 2)
        var o = 44
        for (s in samples) {
            val v = (s.coerceIn(-1f, 1f) * 32767f).toInt()
            bytes[o++] = (v and 0xFF).toByte()
            bytes[o++] = ((v shr 8) and 0xFF).toByte()
        }
        file.writeBytes(bytes)
    }

    private companion object {
        const val SR = 22050
    }
}

package com.example.zelraria

import androidx.compose.runtime.*
import androidx.compose.ui.platform.LocalContext

enum class Screen { Title, Game }

@Composable
fun ZelrariaApp() {
    val ctx = LocalContext.current
    var save by remember { mutableStateOf(GameSave.load(ctx)) }
    var screen by remember { mutableStateOf(Screen.Title) }
    var newGame by remember { mutableStateOf(false) }
    var showFirstRunHint by remember { mutableStateOf(!save.hintDismissed) }

    when (screen) {
        Screen.Title -> TitleScreen(
            save = save,
            showFirstRunHint = showFirstRunHint && !save.hintDismissed,
            onDismissHint = {
                save = save.copy(hintDismissed = true)
                GameSave.save(ctx, save)
                showFirstRunHint = false
            },
            onBegin = { ng ->
                newGame = ng
                screen = Screen.Game
            },
            onSettingsChanged = { s, m ->
                save = save.copy(sound = s, music = m)
                GameSave.save(ctx, save)
            },
            onDifficulty = { i ->
                val d = Difficulty.from(i)
                save = save.copy(difficulty = i, maxHearts = if (save.hasProgress) maxOf(save.maxHearts, d.hearts) else d.hearts)
                GameSave.save(ctx, save)
            },
            onAvatarSaved = { s, h, c, f ->
                save = save.copy(skin = s, hair = h, clothes = c, face = f)
                GameSave.save(ctx, save)
            }
        )
        Screen.Game -> GameScreen(
            newGame = newGame,
            onExitToTitle = {
                save = GameSave.load(ctx)
                showFirstRunHint = !save.hintDismissed
                screen = Screen.Title
            }
        )
    }
}

package com.alienssyndicate.soma

import android.app.Activity
import android.content.Intent
import android.graphics.drawable.Animatable
import android.os.Bundle
import android.view.Gravity
import android.widget.FrameLayout
import android.widget.ImageView
import androidx.core.view.WindowCompat

/**
 * No Android 12, abrir pelo adb (flutter run) mostra só a cor.
 * Esta tela exibe o logo enquanto o Flutter carrega.
 */
class DebugLaunchActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        val logo = ImageView(this).apply { setImageResource(R.drawable.launch_wordmark_fade) }
        val cover = FrameLayout(this).apply { setBackgroundResource(R.color.launch_background) }
        // Metade do vetor, o mesmo tamanho que o splash do Android desenha.
        val size = (144 * resources.displayMetrics.density).toInt()
        cover.addView(logo, FrameLayout.LayoutParams(size, size, Gravity.CENTER))
        setContentView(cover)
        cover.postOnAnimation {
            (logo.drawable as? Animatable)?.start()
            // Um quadro a mais para a animação começar antes de o Flutter ocupar a thread.
            cover.postOnAnimation {
                if (isFinishing || isDestroyed) return@postOnAnimation
                // Preserva os parâmetros do flutter run.
                startActivity(Intent(this, MainActivity::class.java).apply {
                    putExtras(intent)
                    action = intent.action
                    data = intent.data
                    addFlags(Intent.FLAG_ACTIVITY_NO_ANIMATION or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                })
            }
        }
    }
}

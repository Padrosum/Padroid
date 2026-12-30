package com.orailnoor.droiddesk.x11

import android.view.MotionEvent
import android.view.View
import com.termux.x11.LorieView
import com.termux.x11.MainActivity
import com.termux.x11.input.InputEventSender
import com.termux.x11.input.TouchInputHandler

/** Connects LorieView to the gesture/input implementation imported from Termux:X11. */
class X11InputController(
    private val lorieView: LorieView,
    phoneShell: Boolean = false,
    onThreeFingerTap: () -> Unit = {},
) {
    private val inputHandler = TouchInputHandler(
        MainActivity.getInstance(),
        InputEventSender(lorieView),
    )

    // Lomiri is a phone shell driven by edge swipes, so it starts with direct touch
    // and remembers its mode separately from the desktop.
    private val modeKey = if (phoneShell) "${KEY_MODE}_phone" else KEY_MODE
    private val defaultMode =
        if (phoneShell) TouchInputHandler.InputMode.TOUCH else TouchInputHandler.InputMode.TRACKPAD

    /** Input mode the user picked last time; survives app restarts. */
    private val savedModes = lorieView.context.getSharedPreferences("desktop_input", android.content.Context.MODE_PRIVATE)

    var mode: Int = savedModes.getInt(modeKey, defaultMode)
        private set

    init {
        setMode(mode)
        MainActivity.getInstance().setKeyHandler(inputHandler::sendKeyEvent)
        TouchInputHandler.setThreeFingerTapListener { onThreeFingerTap() }
        lorieView.setCallback { width, height, transform ->
            inputHandler.handleInputTransformChanged(width, height, transform)
        }
        lorieView.setOnTouchListener(::handleMotionEvent)
        lorieView.setOnGenericMotionListener(::handleMotionEvent)
    }

    fun nextMode(): Int {
        val next = when (mode) {
            TouchInputHandler.InputMode.TRACKPAD -> TouchInputHandler.InputMode.SIMULATED_TOUCH
            TouchInputHandler.InputMode.SIMULATED_TOUCH -> TouchInputHandler.InputMode.TOUCH
            else -> TouchInputHandler.InputMode.TRACKPAD
        }
        setMode(next)
        return next
    }

    fun modeLabel(): String = when (mode) {
        TouchInputHandler.InputMode.SIMULATED_TOUCH -> "Dokunmatik"
        TouchInputHandler.InputMode.TOUCH -> "Doğrudan dokunma"
        else -> "Dokunmatik yüzey"
    }

    fun dispose() {
        MainActivity.getInstance().setKeyHandler(null)
        TouchInputHandler.setThreeFingerTapListener(null)
        lorieView.setOnTouchListener(null)
        lorieView.setOnGenericMotionListener(null)
        lorieView.setCallback(null)
    }

    private fun setMode(newMode: Int) {
        mode = newMode
        savedModes.edit().putInt(modeKey, newMode).apply()
        val prefs = MainActivity.getPrefs()
        prefs.touchMode.put(newMode.toString())
        inputHandler.reloadPreferences(prefs)
    }

    private fun handleMotionEvent(view: View, event: MotionEvent): Boolean =
        inputHandler.handleTouchEvent(lorieView, view, event)

    companion object {
        private const val KEY_MODE = "mode"
        const val DISPLAY_SCALE_PERCENT = 150

        /** Must run before LorieView is measured so Xwayland starts at the scaled resolution. */
        fun configureDisplayScale() {
            MainActivity.getPrefs().apply {
                displayResolutionMode.put("scaled")
                displayScale.put(DISPLAY_SCALE_PERCENT)
                displayStretch.put(true)
                scaleTouchpad.put(true)
            }
        }
    }
}

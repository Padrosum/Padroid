package com.orailnoor.droiddesk.x11

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.ParcelFileDescriptor
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/** Binds a UI-side LorieView to the X server process without running Binder calls on the UI. */
class X11ServiceClient(
    context: Context,
    private val onConnected: (Int, ParcelFileDescriptor, ParcelFileDescriptor?) -> Unit,
    private val onError: (String, Throwable?) -> Unit,
) {
    companion object {
        /** X11 service process currently attached to the UI process's native client. */
        @Volatile var connectedServerPid: Int = -1
        private const val RECONNECT_MS = 10_000L

        /** Stops the X server and waits until its process is gone, so a new start gets a clean one. */
        fun stopServer(context: Context) {
            val pid = connectedServerPid
            context.stopService(Intent(context, X11ServerService::class.java))
            if (pid <= 0) return
            val process = java.io.File("/proc/$pid")
            val deadline = System.currentTimeMillis() + 2_000
            while (process.exists() && System.currentTimeMillis() < deadline) Thread.sleep(50)
            if (process.exists()) android.os.Process.killProcess(pid)
            connectedServerPid = -1
        }
    }

    private val appContext = context.applicationContext
    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "X11BinderClient")
    }
    private val active = AtomicBoolean(false)
    private var bound = false

    // A start right after a stop can meet the old server process while it exits. Android then
    // starts a new one and connects again, so only a lasting loss is an error.
    private val lostConnection = Runnable { postError("X11 hizmetinin bağlantısı koptu", null) }
    private var losses = 0
    private fun waitForReconnect() {
        mainHandler.removeCallbacks(lostConnection)
        if (++losses > 2) lostConnection.run() else mainHandler.postDelayed(lostConnection, RECONNECT_MS)
    }

    private val connection = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName, binder: IBinder) {
            mainHandler.removeCallbacks(lostConnection)
            val service = IX11Service.Stub.asInterface(binder)
            executor.execute {
                try {
                    if (!active.get()) return@execute
                    if (!service.startServer()) {
                        postError("X11 hizmeti sunucuyu başlatamadı", null)
                        return@execute
                    }

                    val serverPid = service.serverPid
                    val connectionFd = service.xConnection
                    if (connectionFd == null) {
                        postError("X11 hizmeti bağlantı vermedi", null)
                        return@execute
                    }
                    val logcatFd = service.logcatOutput

                    mainHandler.post {
                        if (active.get()) {
                            onConnected(serverPid, connectionFd, logcatFd)
                        } else {
                            connectionFd.close()
                            logcatFd?.close()
                        }
                    }
                } catch (error: android.os.DeadObjectException) {
                    // onServiceDisconnected follows and handles it.
                } catch (error: Throwable) {
                    postError("X11 hizmetiyle konuşulamadı", error)
                }
            }
        }

        override fun onServiceDisconnected(name: ComponentName) {
            if (active.get()) waitForReconnect()
        }

        override fun onBindingDied(name: ComponentName) {
            if (active.get()) postError("X11 hizmeti kapandı", null)
        }

        override fun onNullBinding(name: ComponentName) {
            if (active.get()) postError("X11 hizmeti yanıt vermedi", null)
        }
    }

    fun connect() {
        if (!active.compareAndSet(false, true)) return
        val intent = Intent(appContext, X11ServerService::class.java)
        // A bound-only service is destroyed as soon as DesktopActivity goes
        // away. Keep the isolated X server started while the Linux session is
        // running so returning to the desktop can reuse the live connection.
        appContext.startService(intent)
        bound = appContext.bindService(intent, connection, Context.BIND_AUTO_CREATE)
        if (!bound) postError("Android X11 hizmetini açmadı", null)
    }

    fun disconnect() {
        if (!active.getAndSet(false)) return
        mainHandler.removeCallbacks(lostConnection)
        if (bound) {
            appContext.unbindService(connection)
            bound = false
        }
        executor.shutdownNow()
    }

    private fun postError(message: String, error: Throwable?) {
        mainHandler.post {
            if (active.get()) onError(message, error)
        }
    }
}

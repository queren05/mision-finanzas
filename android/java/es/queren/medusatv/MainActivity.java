package es.queren.medusatv;

import android.content.pm.PackageInfo;
import android.content.res.AssetManager;
import android.graphics.PixelFormat;
import android.os.Build;
import android.os.Bundle;
import android.system.Os;
import android.util.Log;
import android.view.KeyEvent;
import android.view.WindowManager;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import org.libsdl.app.SDLActivity;

/** Arranca la interfaz nativa: prepara sus archivos, le dice dónde están y le traduce el mando. */
public class MainActivity extends SDLActivity {
    @Override
    protected String[] getLibraries() {
        return new String[] {"SDL2", "SDL2_ttf", "curl", "medusavideo", "nativejelly_modules"};
    }

    @Override
    protected void onCreate(Bundle b) {
        try {
            File app = new File(getFilesDir(), "app"), run = new File(getFilesDir(), "datos");
            run.mkdirs();
            PackageInfo p = getPackageManager().getPackageInfo(getPackageName(), 0);
            File hecho = new File(app, ".hecho-" + p.lastUpdateTime);
            if (!hecho.exists()) {
                borra(app);
                copia(getAssets(), "app", app);
                hecho.createNewFile();
            }
            Os.setenv("NJ_APP_DIR", app.getPath(), true);
            Os.setenv("NJ_RUNTIME_DIR", run.getPath(), true);
            Os.setenv("HOME", run.getPath(), true);
            Os.setenv("TMPDIR", getCacheDir().getPath(), true);
            try (FileOutputStream o = new FileOutputStream(new File(run, "codecs.json"))) {
                o.write(Reproductor.Capacidades.tabla(this).getBytes("UTF-8"));
            }
            Os.setenv("NJ_DV", Reproductor.Capacidades.dolbyVision ? "1" : "0", true);
            Os.setenv("NJ_HDR", Reproductor.Capacidades.hdr ? "1" : "0", true);
            Os.setenv("LANG", java.util.Locale.getDefault().toString() + ".UTF-8", true);
        } catch (Exception e) {
            Log.e("MedusaTV", "preparar", e);
        }
        super.onCreate(b);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        if (mSurface != null) {
            // la interfaz va encima del vídeo y deja ver a través de lo que no pinta
            mSurface.setZOrderMediaOverlay(true);
            mSurface.getHolder().setFormat(PixelFormat.TRANSLUCENT);
            Reproductor.prepara(this, mLayout);
        }
        // sin el marco que pinta Android alrededor de lo que tiene el foco
        if (Build.VERSION.SDK_INT >= 26 && mSurface != null) mSurface.setDefaultFocusHighlightEnabled(false);
    }

    /** OK y Atrás del mando son Intro y Escape para la interfaz. */
    @Override
    public boolean dispatchKeyEvent(KeyEvent e) {
        int k = e.getKeyCode();
        int n = k == KeyEvent.KEYCODE_DPAD_CENTER || k == KeyEvent.KEYCODE_BUTTON_A ? KeyEvent.KEYCODE_ENTER
            : k == KeyEvent.KEYCODE_BACK || k == KeyEvent.KEYCODE_BUTTON_B ? KeyEvent.KEYCODE_ESCAPE
            : k == KeyEvent.KEYCODE_MEDIA_PLAY || k == KeyEvent.KEYCODE_MEDIA_PAUSE ? KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE : 0;
        if (n == 0) return super.dispatchKeyEvent(e);
        if (e.getAction() == KeyEvent.ACTION_DOWN) onNativeKeyDown(n);
        else if (e.getAction() == KeyEvent.ACTION_UP) onNativeKeyUp(n);
        return true;
    }

    private static void copia(AssetManager a, String de, File a2) throws Exception {
        String[] l = a.list(de);
        if (l != null && l.length > 0) {
            a2.mkdirs();
            for (String x : l) copia(a, de + "/" + x, new File(a2, x));
            return;
        }
        try (InputStream i = a.open(de); FileOutputStream o = new FileOutputStream(a2)) {
            byte[] t = new byte[1 << 16];
            int n;
            while ((n = i.read(t)) > 0) o.write(t, 0, n);
        }
    }

    private static void borra(File f) {
        File[] l = f.listFiles();
        if (l != null) for (File x : l) borra(x);
        f.delete();
    }
}

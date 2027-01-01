package es.queren.medusatv;

import android.app.Activity;
import android.media.AudioAttributes;
import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioTimestamp;
import android.media.AudioTrack;
import android.media.MediaCodec;
import android.media.MediaCodecInfo;
import android.media.MediaCodecList;
import android.media.MediaFormat;
import android.net.wifi.WifiManager;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.view.Choreographer;
import android.view.Surface;
import android.view.SurfaceHolder;
import android.view.SurfaceView;
import android.view.View;
import android.view.ViewGroup;
import android.widget.RelativeLayout;
import java.nio.ByteBuffer;
import java.util.ArrayDeque;
import org.json.JSONArray;
import org.json.JSONObject;

/**
 * El reproductor. La interfaz nativa le entrega los fotogramas y el sonido ya separados, con su
 * instante; aquí se descodifican por hardware, se enseñan a la vez y se avisa de por dónde va.
 * El sonido lleva el reloj. Los métodos estáticos los llama video.c.
 */
final class Reproductor {
    static final String T = "MedusaVideo";
    private static final int VIDEO = 1, OK = 'O', LLENO = 'B', FALLO = 'e';
    private static final int EV_POSICION = 0, EV_AVISO = 2, EV_ERROR = 18, EV_FIN = 28;
    private static final long NADA = Long.MIN_VALUE, MS = 1000000L;

    private static native void evento(int epoca, int tipo, long num, String texto);

    // ---- el hueco del vídeo: una superficie debajo de la interfaz ----
    private static Activity actividad;
    private static SurfaceView vista;
    private static boolean lista; // la vista ya ha pasado por pantalla desde que se pidió
    private static final Object haySup = new Object();
    private static volatile Reproductor actual;
    private static int dx, dy, dw = 1920, dh = 1080, vw = 16, vh = 9;

    static void prepara(Activity a, ViewGroup raiz) {
        actividad = a;
        vista = new SurfaceView(a);
        vista.setVisibility(View.GONE);
        vista.setFocusable(false);
        vista.getHolder().addCallback(new SurfaceHolder.Callback() {
            public void surfaceCreated(SurfaceHolder h) {
                synchronized (haySup) { haySup.notifyAll(); }
            }
            public void surfaceChanged(SurfaceHolder h, int f, int w, int x) {}
            public void surfaceDestroyed(SurfaceHolder h) {
                Reproductor r = actual;
                if (r != null) r.sinSuperficie();
            }
        });
        raiz.addView(vista, 0, new RelativeLayout.LayoutParams(-1, -1));
    }

    private static void enPantalla(Runnable r) { new Handler(Looper.getMainLooper()).post(r); }

    // ---- el latido de la pantalla y el wifi, mientras hay vídeo ----
    private static volatile long latido, periodo = 16666667L;
    private static boolean late;
    private static WifiManager.WifiLock wifi;
    private static final Choreographer.FrameCallback LATE = new Choreographer.FrameCallback() {
        public void doFrame(long ns) { latido = ns; if (late) Choreographer.getInstance().postFrameCallbackDelayed(this, 400); }
    };

    private static void acompana(boolean si) {
        if (si != late) {
            late = si;
            float hz = vista.getDisplay() == null ? 60 : vista.getDisplay().getRefreshRate();
            if (hz > 20) periodo = (long) (1e9 / hz);
            latido = 0;
            Choreographer.getInstance().removeFrameCallback(LATE);
            if (si) Choreographer.getInstance().postFrameCallback(LATE);
        }
        try {
            if (wifi == null) {
                wifi = ((WifiManager) actividad.getApplicationContext().getSystemService(Activity.WIFI_SERVICE))
                    .createWifiLock(Build.VERSION.SDK_INT >= 29 ? WifiManager.WIFI_MODE_FULL_LOW_LATENCY : WifiManager.WIFI_MODE_FULL_HIGH_PERF, "medusa");
                wifi.setReferenceCounted(false);
            }
            if (si) wifi.acquire(); else wifi.release();
        } catch (Throwable e) { Log.w(T, "wifi", e); }
    }

    private static void muestra(final boolean si) {
        enPantalla(new Runnable() { public void run() {
            vista.setVisibility(si ? View.VISIBLE : View.GONE);
            acompana(si);
            if (!si) return;
            encaja();
            vista.postOnAnimation(new Runnable() { public void run() { vista.postOnAnimation(new Runnable() { public void run() {
                synchronized (haySup) { lista = true; haySup.notifyAll(); }
            }}); }});
        }});
    }

    /** Encaja la imagen en su rectángulo (en un lienzo de 1920x1080) sin deformarla. */
    private static void encaja() {
        View p = (View) vista.getParent();
        double k = p.getWidth() / 1920.0, w = dw, h = w * vh / vw;
        if (h > dh) { h = dh; w = h * vw / vh; }
        RelativeLayout.LayoutParams l = (RelativeLayout.LayoutParams) vista.getLayoutParams();
        int nw = (int) Math.round(w * k), nh = (int) Math.round(h * k);
        int nx = (int) Math.round((dx + (dw - w) / 2) * k), ny = (int) Math.round((dy + (dh - h) / 2) * k);
        if (l.width == nw && l.height == nh && l.leftMargin == nx && l.topMargin == ny) return;
        l.width = nw; l.height = nh; l.leftMargin = nx; l.topMargin = ny;
        vista.setLayoutParams(l);
    }

    private static void proporcion(final int w, final int h) {
        if (w > 0 && h > 0) enPantalla(new Runnable() { public void run() { vw = w; vh = h; encaja(); }});
    }

    // ---- lo que llama video.c ----
    static void ventana(boolean si) { synchronized (haySup) { lista = false; } muestra(si); }

    static void coloca(final int sw, final int sh, final int x, final int y, final int w, final int h) {
        Reproductor r = actual;
        if (r != null && sw > 0 && sh > 0) { r.ancho = sw; r.alto = sh; }
        final boolean real = r != null && r.medida;
        enPantalla(new Runnable() { public void run() {
            if (!real && sw > 0 && sh > 0) { vw = sw; vh = sh; }
            dx = x; dy = y; dw = w; dh = h; encaja();
        }});
    }

    static int carga(String datos, int epoca) {
        try {
            Surface s = vista.getHolder().getSurface();
            synchronized (haySup) {
                long fin = System.currentTimeMillis() + 3000;
                while (!(lista && s != null && s.isValid()) && System.currentTimeMillis() < fin) { haySup.wait(50); s = vista.getHolder().getSurface(); }
            }
            if (s == null || !s.isValid()) { Log.e(T, "no hay superficie"); return 0; }
            JSONObject o = new JSONObject(datos).getJSONArray("args").getJSONObject(0).getJSONObject("option");
            Reproductor r = new Reproductor(epoca, s, o);
            actual = r;
            r.hv.start();
            if (r.ha != null) r.ha.start();
            evento(epoca, EV_AVISO, 0, "{\"loadCompleted\":true}");
            return 1;
        } catch (Throwable e) {
            Log.e(T, "carga", e);
            return 0;
        }
    }

    static int da(ByteBuffer b, int n, long pts, int es) {
        Reproductor r = actual;
        return r == null ? FALLO : r.mete(b, n, pts, es);
    }

    static int marcha(boolean si) {
        Reproductor r = actual;
        if (r == null) return 0;
        r.anda(si);
        return 1;
    }

    static int salta(long ns) {
        Reproductor r = actual;
        if (r == null) return 0;
        return r.vacia(ns) ? 1 : 0;
    }

    static void fin() {
        Reproductor r = actual;
        if (r != null) synchronized (r.cola) { r.finV = r.finA = true; }
    }

    static void suelta() {
        Reproductor r = actual;
        actual = null;
        if (r != null) r.cierra();
    }

    // ---- una sesión ----
    private static final class Trozo {
        final byte[] d; final int n; final long pts;
        Trozo(byte[] d, int n, long pts) { this.d = d; this.n = n; this.pts = pts; }
    }

    // Los mismos bloques de memoria van y vienen: en 4K son decenas de MB por segundo que si no
    // habría que recoger, y cada recogida puede costar un fotograma. Se usa con `cola` cogida.
    private final ArrayDeque<byte[]> libres = new ArrayDeque<>();
    private int bl;

    private byte[] bloque(int n) {
        synchronized (cola) {
            for (java.util.Iterator<byte[]> i = libres.iterator(); i.hasNext();) {
                byte[] d = i.next();
                if (d.length >= n && d.length <= Math.max(n * 4, 65536)) { i.remove(); bl -= d.length; return d; }
            }
        }
        return new byte[Math.max(4096, n + n / 4)];
    }
    private void devuelve(byte[] d) {
        if (bl + d.length > (8 << 20) || libres.size() >= 64) return;
        libres.add(d); bl += d.length;
    }

    private final int epoca;
    private volatile Surface sup;
    private final String cv, ca;
    private final int dv;
    private final int maxFps;
    private final boolean atmos;
    private volatile int ancho = 1920, alto = 1080;
    private volatile boolean medida;
    private final Thread hv, ha;
    private volatile boolean vivo = true, fallo;

    private final Object cola = new Object();
    private final ArrayDeque<Trozo> qv = new ArrayDeque<>(), qa = new ArrayDeque<>();
    private int bv, ba;
    private boolean finV, finA;
    private boolean vaciaV, vaciaA; // pendientes de que cada hilo vacíe lo suyo

    // reloj: posición = sistema + desfase, corregido con el sonido
    private final Object reloj = new Object();
    private boolean anda;
    private long quieto, desfase = NADA, desdeAnda;
    private AudioTrack pista;
    private int hz;
    private long base;       // instante que corresponde a la muestra 0 de la pista
    private long escritas;   // muestras entregadas a la pista
    private boolean sonidoFin;
    private volatile boolean tarda; // el sonido empieza más adelante que la imagen
    private boolean movido;  // la pista ha dado señales de sonar desde la última vez que arrancó
    private final AudioTimestamp marca = new AudioTimestamp();
    private long ultMarca;

    private volatile boolean pintado;
    private volatile long ultPts;
    private int tirados, vistos;

    private Reproductor(int epoca, Surface s, JSONObject o) throws Exception {
        this.epoca = epoca;
        sup = s;
        JSONObject c = o.getJSONObject("externalStreamingInfo").getJSONObject("contents");
        cv = c.getJSONObject("codec").getString("video");
        ca = o.optBoolean("needAudio") ? c.getJSONObject("codec").optString("audio", "") : "";
        atmos = c.has("immersive");
        JSONObject d = c.optJSONObject("DolbyHdrInfo");
        dv = d == null ? -1 : d.optInt("profileId", -1);
        maxFps = o.has("adaptiveStreaming") ? o.getJSONObject("adaptiveStreaming").optInt("maxFrameRate", 0) : 0;
        Log.i(T, "carga video=" + cv + " dv=" + dv + " audio=" + ca);
        hv = new Thread("medusa-video") { public void run() { hiloVideo(); } };
        ha = ca.isEmpty() ? null : new Thread("medusa-audio") { public void run() { hiloAudio(); } };
        hv.setPriority(Thread.MAX_PRIORITY);
    }

    private int mete(ByteBuffer b, int n, long pts, int es) {
        if (fallo) return FALLO;
        if (es != VIDEO && ha == null) return OK;
        boolean v = es == VIDEO;
        synchronized (cola) {
            if (v ? (bv > 0 && bv + n > (12 << 20)) : (ba > 0 && ba + n > (1 << 20))) return LLENO;
        }
        byte[] d = bloque(n);
        b.get(d, 0, n);
        synchronized (cola) {
            if (v) { qv.add(new Trozo(d, n, pts)); bv += n; } else { qa.add(new Trozo(d, n, pts)); ba += n; }
            cola.notifyAll();
        }
        return OK;
    }

    private void anda(boolean si) {
        synchronized (reloj) {
            if (si == anda) return;
            if (si) {
                desdeAnda = System.nanoTime();
                desfase = NADA;
                ultMarca = 0;
                movido = false;
                anda = true;
                if (pista != null) pista.play();
            } else {
                quieto = posicion();
                anda = false;
                if (pista != null) pista.pause();
            }
        }
        if (si) enPantalla(new Runnable() { public void run() {
            AudioManager m = (AudioManager) actividad.getSystemService(Activity.AUDIO_SERVICE);
            m.requestAudioFocus(null, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN);
        }});
    }

    /** Tira todo lo pendiente y deja el reloj parado en {@code ns}. */
    private boolean vacia(long ns) {
        synchronized (reloj) {
            if (anda && pista != null) pista.pause();
            anda = false;
            quieto = ns;
            desfase = NADA;
        }
        synchronized (cola) {
            qv.clear(); qa.clear(); bv = ba = 0;
            finV = finA = false;
            vaciaV = hv.isAlive();
            vaciaA = ha != null && ha.isAlive();
            cola.notifyAll();
            long tope = System.currentTimeMillis() + 1500;
            try {
                while ((vaciaV || vaciaA) && System.currentTimeMillis() < tope) cola.wait(20);
            } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
            return !vaciaV && !vaciaA && !fallo;
        }
    }

    private void cierra() {
        vivo = false;
        synchronized (cola) { cola.notifyAll(); }
        try {
            hv.join(3000);
            if (ha != null) ha.join(3000);
        } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
        Log.i(T, "cierra: " + vistos + " fotogramas, " + tirados + " tirados");
    }

    /** La superficie desaparece (se ha salido de la app): el descodificador tiene que soltarla ya. */
    private void sinSuperficie() {
        sup = null;
        try { hv.join(1500); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
        anda(false);
    }

    private void rompe(String que, Throwable e) {
        Log.e(T, que, e);
        if (fallo || !vivo) return;
        fallo = true;
        evento(epoca, EV_ERROR, 601, que + ": " + e);
    }

    // ---- reloj ----
    private long posicion() {
        synchronized (reloj) {
            if (!anda) return quieto;
            long ya = System.nanoTime();
            boolean conSonido = pista != null && !sonidoFin && escritas > 0;
            if (conSonido && ya - ultMarca > (desfase == NADA ? 0 : 200 * MS)) {
                long m = NADA;
                if (pista.getTimestamp(marca) && marca.framePosition > 0 && marca.nanoTime > desdeAnda
                        && marca.framePosition <= escritas && Math.abs(ya - marca.nanoTime) < 5000 * MS)
                    m = base + marca.framePosition * 1000000000L / hz - marca.nanoTime;
                else if (ya - desdeAnda > 700 * MS && desfase == NADA) {
                    long p = pista.getPlaybackHeadPosition() & 0xffffffffL;
                    if (p > 0) m = base + p * 1000000000L / hz - ya;
                }
                if (m != NADA) {
                    ultMarca = ya; movido = true;
                    long dif = desfase == NADA ? 0 : m - desfase;
                    desfase = desfase == NADA || Math.abs(dif) > 80 * MS ? m : desfase + dif / 8;
                    quieto = Math.max(quieto, ya + desfase);
                }
            }
            if (desfase == NADA) {
                // hasta que el sonido arranque de verdad, el reloj espera (sin sonido no hay a quién esperar)
                if (ha != null && !sonidoFin && !tarda && ya - desdeAnda < 1500 * MS) return quieto;
                desfase = quieto - ya;
            }
            return ya + desfase;
        }
    }

    // ---- vídeo ----
    private void hiloVideo() {
        MediaCodec c = null;
        MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
        int salida = -1;
        boolean finDentro = false, finFuera = false;
        long ultAviso = 0, ultPintado = 0;
        try {
            while (vivo && sup != null) {
                boolean v;
                synchronized (cola) { v = vaciaV; }
                if (v) {
                    if (c != null) { c.flush(); }
                    salida = -1; finDentro = finFuera = false; pintado = false; ideal = 0;
                    synchronized (cola) { vaciaV = false; cola.notifyAll(); }
                }
                Trozo t;
                boolean fin;
                synchronized (cola) { t = qv.peek(); fin = finV && t == null; }
                if (c == null) {
                    if (t == null) { espera(10); continue; }
                    c = abreVideo(java.util.Arrays.copyOf(t.d, t.n));
                }
                // entrada
                for (int i = 0; i < 4 && t != null; i++) {
                    int e = c.dequeueInputBuffer(0);
                    if (e < 0) break;
                    ByteBuffer b = c.getInputBuffer(e);
                    b.clear();
                    if (b.capacity() < t.n) throw new IllegalStateException("fotograma de " + t.n);
                    b.put(t.d, 0, t.n);
                    c.queueInputBuffer(e, 0, t.n, t.pts / 1000, 0);
                    synchronized (cola) {
                        if (qv.peek() == t) { qv.poll(); bv -= t.n; devuelve(t.d); }
                        t = qv.peek();
                    }
                }
                if (fin && !finDentro) {
                    int e = c.dequeueInputBuffer(0);
                    if (e >= 0) { c.queueInputBuffer(e, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM); finDentro = true; }
                }
                // salida
                if (salida < 0 && !finFuera) {
                    int s = c.dequeueOutputBuffer(info, 5000);
                    if (s >= 0) {
                        if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) finFuera = true;
                        if (info.size == 0 && finFuera) c.releaseOutputBuffer(s, false);
                        else salida = s;
                    } else if (s == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) tamano(c.getOutputFormat());
                }
                long pos = posicion(), ya = System.nanoTime();
                boolean andando;
                synchronized (reloj) { andando = anda; }
                if (salida >= 0) {
                    long pts = info.presentationTimeUs * 1000L, falta = pts - pos;
                    if (!pintado) {
                        c.releaseOutputBuffer(salida, true);
                        salida = -1; pintado = true; ultPts = pts; ultPintado = ya; vistos++;
                        Log.i(T, "primer fotograma en " + pts / MS + " ms");
                    } else if (!andando) { ideal = 0; espera(8); }
                    else if (falta > 45 * MS) espera((int) Math.min(10, falta / MS - 40));
                    else if (falta < -45 * MS && ya - ultPintado < 400 * MS) {
                        c.releaseOutputBuffer(salida, false);
                        salida = -1; tirados++;
                    } else {
                        c.releaseOutputBuffer(salida, ritmo(pts, ya + falta, ya));
                        salida = -1; ultPts = pts; ultPintado = ya; vistos++;
                    }
                } else if (finFuera) {
                    if (andando && pos >= ultPts) {
                        evento(epoca, EV_POSICION, ultPts, null);
                        evento(epoca, EV_FIN, 0, null);
                        while (vivo && sup != null) {
                            synchronized (cola) { if (vaciaV) break; }
                            espera(20);
                        }
                    } else espera(8);
                }
                if (andando && pintado && ya - ultAviso >= 200 * MS) {
                    ultAviso = ya;
                    evento(epoca, EV_POSICION, Math.max(0, pos), null);
                }
            }
        } catch (Throwable e) {
            rompe("video " + cv, e);
        } finally {
            if (c != null) try { c.release(); } catch (Throwable e) { Log.w(T, "soltar video", e); }
            synchronized (cola) { vaciaV = false; cola.notifyAll(); }
        }
    }

    // El reloj del sonido tiembla un poco. El instante de cada fotograma sigue al anterior mientras no
    // se aparten, y se lleva al refresco más cercano: así cada uno dura siempre lo que le toca.
    private long ideal, idealPts;
    private long ritmo(long pts, long quiere, long ya) {
        long x = ideal + (pts - idealPts);
        if (ideal != 0 && pts > idealPts && pts - idealPts < 200 * MS && Math.abs(x - quiere) < 20 * MS) x += (quiere - x) / 16;
        else x = quiere;
        ideal = x; idealPts = pts;
        long l = latido, p = periodo;
        if (l == 0) return Math.max(ya, x);
        long n = Math.round((double) (x - l) / p);
        // se entrega un poco antes del refresco en el que tiene que verse
        return Math.max(ya, l + n * p - p * 8 / 10);
    }

    private void espera(int ms) {
        try { Thread.sleep(Math.max(1, ms)); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
    }

    private MediaCodec abreVideo(byte[] d) throws Exception {
        String[] mimes;
        if (cv.equals("H265")) mimes = dv >= 0 && Capacidades.dolbyVision ? new String[] {"video/dolby-vision", "video/hevc"} : new String[] {"video/hevc"};
        else if (cv.equals("AV1")) mimes = dv >= 0 && Capacidades.dolbyVision ? new String[] {"video/dolby-vision", "video/av01"} : new String[] {"video/av01"};
        else if (cv.equals("VP9")) mimes = new String[] {"video/x-vnd.on2.vp9"};
        else mimes = new String[] {"video/avc"};
        Throwable ult = null;
        for (String m : mimes) {
            MediaFormat f = MediaFormat.createVideoFormat(m, ancho, alto);
            f.setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, Math.max(4 << 20, d.length + 65536));
            if (maxFps > 0) f.setInteger(MediaFormat.KEY_FRAME_RATE, maxFps);
            f.setInteger(MediaFormat.KEY_PRIORITY, 0);
            int perfil = 0;
            if (m.equals("video/dolby-vision")) {
                perfil = dv == 5 ? 0x20 : dv == 10 ? 0x400 : dv == 9 ? 0x200 : 0x100;
                f.setInteger(MediaFormat.KEY_PROFILE, perfil);
            }
            if (cv.equals("H264") || cv.equals("H265")) cabeceras(f, d, cv.equals("H265"));
            MediaCodec c = null;
            try {
                String n = Capacidades.elige(m, perfil);
                c = n == null ? MediaCodec.createDecoderByType(m) : MediaCodec.createByCodecName(n);
                c.configure(f, sup, null, 0);
                c.setVideoScalingMode(MediaCodec.VIDEO_SCALING_MODE_SCALE_TO_FIT);
                c.start();
                Log.i(T, "descodificador " + c.getName() + " " + ancho + "x" + alto);
                return c;
            } catch (Throwable e) {
                Log.w(T, "no abre " + m, e);
                ult = e;
                if (c != null) c.release();
            }
        }
        throw new Exception("ningún descodificador para " + cv, ult);
    }

    /** Copia VPS/SPS/PPS del primer fotograma a la configuración: hay descodificadores que lo exigen. */
    private static void cabeceras(MediaFormat f, byte[] d, boolean hevc) {
        java.io.ByteArrayOutputStream a = new java.io.ByteArrayOutputStream(), b = new java.io.ByteArrayOutputStream();
        int i = busca(d, 0);
        while (i >= 0 && i < d.length) {
            int sig = busca(d, i), fin = sig < 0 ? d.length : sig - 3;
            while (sig >= 0 && fin > i && d[fin - 1] == 0) fin--;
            int t = hevc ? (d[i] >> 1) & 63 : d[i] & 31;
            if (hevc ? t < 32 : (t == 1 || t == 5)) break;
            boolean uno = hevc ? t >= 32 && t <= 34 : t == 7, dos = !hevc && t == 8;
            if (uno || dos) {
                java.io.ByteArrayOutputStream o = uno ? a : b;
                o.write(0); o.write(0); o.write(0); o.write(1);
                o.write(d, i, fin - i);
            }
            i = sig;
        }
        if (a.size() > 0) f.setByteBuffer("csd-0", ByteBuffer.wrap(a.toByteArray()));
        if (b.size() > 0) f.setByteBuffer("csd-1", ByteBuffer.wrap(b.toByteArray()));
    }

    /** Primer octeto tras el siguiente 00 00 01, o -1. */
    private static int busca(byte[] d, int i) {
        for (; i + 3 < d.length; i++) if (d[i] == 0 && d[i + 1] == 0 && d[i + 2] == 1) return i + 3;
        return -1;
    }

    private void tamano(MediaFormat f) {
        int w = f.getInteger(MediaFormat.KEY_WIDTH), h = f.getInteger(MediaFormat.KEY_HEIGHT);
        if (f.containsKey("crop-right") && f.containsKey("crop-left")) w = f.getInteger("crop-right") - f.getInteger("crop-left") + 1;
        if (f.containsKey("crop-bottom") && f.containsKey("crop-top")) h = f.getInteger("crop-bottom") - f.getInteger("crop-top") + 1;
        int sw = f.containsKey("sar-width") ? f.getInteger("sar-width") : 1, sh = f.containsKey("sar-height") ? f.getInteger("sar-height") : 1;
        if (sw <= 0 || sh <= 0) sw = sh = 1;
        Log.i(T, "imagen " + w + "x" + h + " sar " + sw + ":" + sh + " " + f);
        medida = true;
        proporcion(w * sw, h * sh);
        evento(epoca, EV_AVISO, 0, "{\"video\":{\"width\":" + w + ",\"height\":" + h
            + ",\"pixelAspectRatio\":{\"width\":" + sw + ",\"height\":" + sh + "}}}");
    }

    // ---- sonido ----
    private void hiloAudio() {
        MediaCodec c = null;
        MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
        int salida = -1;
        ByteBuffer pcm = null;
        long silencio = 0;
        int canales = 2;
        boolean finDentro = false;
        ByteBuffer ceros = ByteBuffer.allocateDirect(16384);
        try {
            android.os.Process.setThreadPriority(android.os.Process.THREAD_PRIORITY_AUDIO);
            if (!sinDirecto && (ca.equals("AC3") || ca.equals("AC3 PLUS"))) hiloDirecto();
            while (vivo) {
                boolean v;
                synchronized (cola) { v = vaciaA; }
                if (v) {
                    if (c != null) c.flush();
                    salida = -1; pcm = null; silencio = 0; finDentro = false;
                    synchronized (reloj) {
                        if (pista != null) { pista.pause(); pista.flush(); }
                        escritas = 0; sonidoFin = false; base = quieto;
                    }
                    synchronized (cola) { vaciaA = false; cola.notifyAll(); }
                }
                Trozo t;
                boolean fin;
                synchronized (cola) { t = qa.peek(); fin = finA && t == null; }
                if (c == null) {
                    if (t == null) { espera(10); continue; }
                    c = abreAudio(t.d);
                }
                for (int i = 0; i < 4 && t != null; i++) {
                    int e = c.dequeueInputBuffer(0);
                    if (e < 0) break;
                    ByteBuffer b = c.getInputBuffer(e);
                    b.clear();
                    int quita = ca.equals("AAC") ? adts(t.d, t.n) : 0;
                    b.put(t.d, quita, t.n - quita);
                    c.queueInputBuffer(e, 0, t.n - quita, t.pts / 1000, 0);
                    synchronized (cola) {
                        if (qa.peek() == t) { qa.poll(); ba -= t.n; devuelve(t.d); }
                        t = qa.peek();
                    }
                }
                if (fin && !finDentro) {
                    int e = c.dequeueInputBuffer(0);
                    if (e >= 0) { c.queueInputBuffer(e, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM); finDentro = true; }
                }
                if (salida < 0) {
                    int s = c.dequeueOutputBuffer(info, 5000);
                    if (s == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        MediaFormat f = c.getOutputFormat();
                        int n = f.getInteger(MediaFormat.KEY_CHANNEL_COUNT), h = f.getInteger(MediaFormat.KEY_SAMPLE_RATE);
                        if (pista == null || n != canales || h != hz) abrePista(h, n, f.containsKey(MediaFormat.KEY_CHANNEL_MASK) ? f.getInteger(MediaFormat.KEY_CHANNEL_MASK) : 0);
                        canales = n;
                    } else if (s >= 0) {
                        if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0 && info.size == 0) {
                            c.releaseOutputBuffer(s, false);
                            finSonido();
                        } else if (info.size == 0 || pista == null) c.releaseOutputBuffer(s, false);
                        else {
                            salida = s;
                            pcm = c.getOutputBuffer(s);
                            pcm.position(info.offset); pcm.limit(info.offset + info.size);
                            // la pista es una línea seguida desde `base`: los huecos se rellenan y lo que sobra se quita
                            long toca = base + escritas * 1000000000L / hz, dif = info.presentationTimeUs * 1000L - toca;
                            if (dif > 60 * MS || (escritas == 0 && dif > 0)) silencio = dif * hz / 1000000000L;
                            else if (dif < -60 * MS || (escritas == 0 && dif < 0)) {
                                long q = Math.min(pcm.remaining(), -dif * hz / 1000000000L * canales * 2);
                                pcm.position(pcm.position() + (int) q);
                            }
                        }
                    }
                }
                if (salida >= 0) {
                    int hecho;
                    if (silencio > 0) {
                        ceros.clear();
                        ceros.limit((int) Math.min(ceros.capacity() / (canales * 2), silencio) * canales * 2);
                        hecho = escribe(ceros, canales);
                        silencio -= hecho;
                    } else {
                        hecho = escribe(pcm, canales);
                        if (!pcm.hasRemaining()) { c.releaseOutputBuffer(salida, false); salida = -1; pcm = null;
                            if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) finSonido(); }
                    }
                    if (hecho == 0) espera(6);
                }
            }
        } catch (Throwable e) {
            rompe("audio " + ca, e);
        } finally {
            if (c != null) try { c.release(); } catch (Throwable e) { Log.w(T, "soltar audio", e); }
            synchronized (reloj) { if (pista != null) { pista.release(); pista = null; } sonidoFin = true; }
            synchronized (cola) { vaciaA = false; cola.notifyAll(); }
        }
    }

    // ---- Dolby tal cual: lo descodifica la tele (o la barra de sonido), con todos sus canales y Atmos ----
    private static volatile boolean sinDirecto; // esta tele dijo que podía y luego no sonó

    private static int mejorDirecto(boolean eac3, boolean atmos, int h, int mascara) {
        if (Build.VERSION.SDK_INT < 29) return 0;
        int[] cs = !eac3 ? new int[] {AudioFormat.ENCODING_AC3}
            : atmos ? new int[] {AudioFormat.ENCODING_E_AC3_JOC, AudioFormat.ENCODING_E_AC3} : new int[] {AudioFormat.ENCODING_E_AC3};
        AudioAttributes a = new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_MOVIE).build();
        for (int c : cs)
            if (AudioTrack.isDirectPlaybackSupported(new AudioFormat.Builder().setSampleRate(h).setChannelMask(mascara).setEncoding(c).build(), a)) return c;
        return 0;
    }

    /** Muestras, frecuencia y canales de un paquete AC-3 o E-AC-3; null si no lo es. */
    static int[] dolby(byte[] d, int n) {
        int i = 0, muestras = 0, h = 0, canales = 0;
        int[] hs = {48000, 44100, 32000}, cs = {2, 1, 2, 3, 3, 4, 4, 5}, bloques = {1, 2, 3, 6};
        int[] kbps = {32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 384, 448, 512, 576, 640};
        while (i + 8 <= n) {
            if ((d[i] & 0xff) != 0x0b || (d[i + 1] & 0xff) != 0x77) return null;
            int bsid = (d[i + 5] & 0xff) >> 3, largo;
            if (bsid > 10) {
                int tipo = (d[i + 2] & 0xff) >> 6, sub = ((d[i + 2] & 0xff) >> 3) & 7, x = d[i + 4] & 0xff, f = x >> 6;
                largo = ((((d[i + 2] & 7) << 8) | (d[i + 3] & 0xff)) + 1) * 2;
                int b = f == 3 ? 6 : bloques[(x >> 4) & 3], r = f == 3 ? hs[Math.min(2, (x >> 4) & 3)] / 2 : hs[f];
                if (tipo != 1 && sub == 0) { muestras += 256 * b; h = r; canales = Math.max(canales, cs[(x >> 1) & 7] + (x & 1)); }
                else canales = 8;
            } else {
                int f = (d[i + 4] & 0xff) >> 6, t = d[i + 4] & 63, modo = (d[i + 6] & 0xff) >> 5;
                if (f == 3 || t / 2 >= kbps.length) return null;
                h = hs[f];
                largo = f == 0 ? kbps[t / 2] * 4 : f == 2 ? kbps[t / 2] * 6 : (kbps[t / 2] * 320 / 147 + (t & 1)) * 2;
                int salta = (modo & 1) != 0 && modo != 1 ? 2 : 0;
                if ((modo & 4) != 0) salta += 2;
                if (modo == 2) salta += 2;
                muestras += 1536; canales = cs[modo] + ((d[i + 6] >> (4 - salta)) & 1);
            }
            i += largo;
        }
        return muestras == 0 ? null : new int[] {muestras, h, canales};
    }

    /** Vuelve cuando la sesión acaba o cuando hay que descodificar aquí. */
    private void hiloDirecto() {
        Trozo t = null;
        ByteBuffer b = null;
        int[] q = null;
        int cod = 0;
        boolean abierta = false;
        long callada = 0;
        while (vivo) {
            boolean v, fin;
            synchronized (cola) { v = vaciaA; }
            if (v) {
                t = null; b = null; tarda = false; callada = 0;
                // una pista nueva tras cada salto: hay televisores que dejan muda la que se vacía
                synchronized (reloj) {
                    if (pista != null) { pista.pause(); pista.flush(); pista.release(); pista = null; }
                    escritas = 0; sonidoFin = false; base = quieto;
                }
                abierta = false;
                synchronized (cola) { vaciaA = false; cola.notifyAll(); }
            }
            if (b == null) {
                synchronized (cola) { t = qa.peek(); fin = finA && t == null; }
                if (t == null) {
                    if (fin && abierta && !sonidoFin) finSonido();
                    espera(10);
                    continue;
                }
                q = dolby(t.d, t.n);
                if (q == null) { Log.w(T, "paquete de sonido raro, se descodifica aquí"); break; }
                long pos = posicion();
                if (!abierta) {
                    if (t.pts + q[0] * 1000000000L / q[1] <= pos) { saca(t); continue; }
                    if (t.pts - pos > 250 * MS) { tarda = true; if (!vivo) return; espera(10); continue; }
                    int mascara = q[2] > 6 ? AudioFormat.CHANNEL_OUT_7POINT1_SURROUND : q[2] > 2 ? AudioFormat.CHANNEL_OUT_5POINT1 : AudioFormat.CHANNEL_OUT_STEREO;
                    boolean eac3 = ca.equals("AC3 PLUS");
                    cod = mejorDirecto(eac3, atmos, q[1], mascara);
                    if (cod == 0) { Log.i(T, "la salida no admite " + ca + " sin descodificar"); break; }
                    try { abrePista(q[1], q[2], mascara, cod, eac3 ? 128 << 10 : 48 << 10, t.pts); }
                    catch (Throwable e) { Log.w(T, "no abre sin descodificar", e); sinDirecto = true; break; }
                    abierta = true; tarda = false;
                } else synchronized (reloj) {
                    if (q[1] != hz) { abierta = false; continue; }
                    long dif = t.pts - (base + escritas * 1000000000L / hz);
                    if (Math.abs(dif) > 80 * MS) base += dif;
                }
                b = ByteBuffer.allocateDirect(t.n);
                b.put(t.d, 0, t.n); b.flip();
            }
            int n = pista.write(b, b.remaining(), AudioTrack.WRITE_NON_BLOCKING);
            if (n < 0) { Log.w(T, "pista directa " + n); sinDirecto = true; break; }
            if (!b.hasRemaining()) {
                synchronized (reloj) { escritas += q[0]; }
                saca(t); b = null;
            } else if (n == 0) {
                // llena: si además lleva rato en marcha sin moverse, es que no suena
                boolean mudo;
                synchronized (reloj) { mudo = anda && !movido && System.nanoTime() - desdeAnda > 2500 * MS; }
                if (mudo) { Log.w(T, "la pista directa no avanza"); sinDirecto = true; break; }
                espera(6);
            }
        }
        tarda = false;
        if (vivo) synchronized (reloj) {
            quieto = posicion();
            if (pista != null) { pista.release(); pista = null; }
            escritas = 0; base = quieto; desfase = NADA; desdeAnda = System.nanoTime();
        }
    }

    private void saca(Trozo t) {
        synchronized (cola) { if (qa.peek() == t) { qa.poll(); ba -= t.n; devuelve(t.d); } }
    }

    /** Lo que queda en la pista suena solo; el reloj sigue con el del sistema. */
    private void finSonido() {
        synchronized (reloj) { posicion(); sonidoFin = true; if (pista != null && anda) pista.stop(); }
    }

    private int escribe(ByteBuffer b, int canales) {
        int n = pista.write(b, b.remaining(), AudioTrack.WRITE_NON_BLOCKING);
        if (n < 0) throw new IllegalStateException("pista " + n);
        synchronized (reloj) { escritas += n / (canales * 2); }
        return n / (canales * 2);
    }

    private void abrePista(int h, int n, int mascara) { abrePista(h, n, mascara, AudioFormat.ENCODING_PCM_16BIT, 0, NADA); }

    private void abrePista(int h, int n, int mascara, int cod, int hueco, long desde) {
        if (mascara == 0) mascara = n == 1 ? AudioFormat.CHANNEL_OUT_MONO : n == 2 ? AudioFormat.CHANNEL_OUT_STEREO
            : n == 3 ? 0x1c : n == 4 ? AudioFormat.CHANNEL_OUT_QUAD : n == 5 ? AudioFormat.CHANNEL_OUT_QUAD | 0x10
            : n == 6 ? AudioFormat.CHANNEL_OUT_5POINT1 : n == 7 ? AudioFormat.CHANNEL_OUT_5POINT1 | 0x400 : AudioFormat.CHANNEL_OUT_7POINT1_SURROUND;
        int min = AudioTrack.getMinBufferSize(h, mascara, cod);
        AudioTrack p = new AudioTrack(new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_MOVIE).build(),
            new AudioFormat.Builder().setSampleRate(h).setChannelMask(mascara).setEncoding(cod).build(),
            hueco > 0 ? Math.max(min, hueco) : Math.max(min * 2, h * n * 2 * 2 / 5), AudioTrack.MODE_STREAM, AudioManager.AUDIO_SESSION_ID_GENERATE);
        if (p.getState() != AudioTrack.STATE_INITIALIZED) { p.release(); throw new IllegalStateException("la tele no abre " + n + " canales a " + h); }
        synchronized (reloj) {
            long pos = posicion();
            if (pista != null) pista.release();
            pista = p; hz = h; escritas = 0; base = desde == NADA ? pos : desde; quieto = pos; sonidoFin = false; movido = false;
            if (anda) { desdeAnda = System.nanoTime(); desfase = NADA; ultMarca = 0; p.play(); }
        }
        Log.i(T, "sonido " + ca + " " + n + " canales " + h + " Hz" + (hueco > 0 ? " sin descodificar, formato " + cod : ""));
    }

    private static int adts(byte[] d, int n) {
        return n > 7 && (d[0] & 0xff) == 0xff && (d[1] & 0xf6) == 0xf0 ? ((d[1] & 1) != 0 ? 7 : 9) : 0;
    }

    private MediaCodec abreAudio(byte[] d) throws Exception {
        String m = ca.equals("AC3") ? "audio/ac3" : ca.equals("AC3 PLUS") ? "audio/eac3" : ca.equals("DTS") ? "audio/vnd.dts" : "audio/mp4a-latm";
        int h = 48000, n = ca.equals("AAC") ? 2 : 6;
        MediaFormat f;
        if (ca.equals("AAC") && adts(d, d.length) > 0) {
            int[] r = {96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350};
            int ob = ((d[2] >> 6) & 3) + 1, i = (d[2] >> 2) & 15, k = ((d[2] & 1) << 2) | ((d[3] >> 6) & 3);
            h = i < r.length ? r[i] : 48000;
            n = k == 7 ? 8 : Math.max(1, k);
            f = MediaFormat.createAudioFormat(m, h, n);
            f.setByteBuffer("csd-0", ByteBuffer.wrap(new byte[] {(byte) (ob << 3 | i >> 1), (byte) ((i & 1) << 7 | k << 3)}));
        } else f = MediaFormat.createAudioFormat(m, h, n);
        f.setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 65536);
        MediaCodec c = MediaCodec.createDecoderByType(m);
        c.configure(f, null, null, 0);
        c.start();
        Log.i(T, "descodificador " + c.getName());
        return c;
    }

    /** Qué sabe descodificar la tele, en el formato que lee la interfaz. */
    static final class Capacidades {
        static boolean dolbyVision, hdr;

        private static MediaCodecInfo[] todos;
        /** La lista se pide una vez: cada petición cuesta decenas de ms y el arranque hace nueve. */
        private static synchronized MediaCodecInfo[] lista() {
            if (todos == null) todos = new MediaCodecList(MediaCodecList.REGULAR_CODECS).getCodecInfos();
            return todos;
        }

        static String elige(String mime, int perfil) {
            String blando = null;
            for (MediaCodecInfo i : lista()) {
                if (i.isEncoder() || i.getName().contains("secure")) continue;
                for (String t : i.getSupportedTypes()) {
                    if (!t.equalsIgnoreCase(mime)) continue;
                    if (perfil != 0) {
                        boolean si = false;
                        for (MediaCodecInfo.CodecProfileLevel l : i.getCapabilitiesForType(t).profileLevels) si |= l.profile == perfil;
                        if (!si) continue;
                    }
                    if (i.getName().startsWith("OMX.google") || i.getName().startsWith("c2.android")) { if (blando == null) blando = i.getName(); }
                    else return i.getName();
                }
            }
            return blando;
        }

        static String tabla(Activity a) throws Exception {
            JSONArray v = new JSONArray(), s = new JSONArray();
            String[][] vs = {{"H264", "video/avc"}, {"H265", "video/hevc"}, {"VP9", "video/x-vnd.on2.vp9"}, {"AV1", "video/av01"}};
            for (String[] x : vs) {
                String n = elige(x[1], 0);
                if (n == null) continue;
                boolean blando = n.startsWith("OMX.google") || n.startsWith("c2.android");
                if (blando && (x[0].equals("VP9") || x[0].equals("AV1"))) continue;
                MediaCodecInfo.VideoCapabilities c = null;
                for (MediaCodecInfo i : lista())
                    if (i.getName().equals(n)) c = i.getCapabilitiesForType(x[1]).getVideoCapabilities();
                v.put(new JSONObject().put("name", x[0]).put("maxWidth", c.getSupportedWidths().getUpper())
                    .put("maxHeight", c.getSupportedHeights().getUpper()).put("maxFrameRate", Math.min(120, c.getSupportedFrameRates().getUpper())));
            }
            String[][] as = {{"AAC", "audio/mp4a-latm", "8"}, {"AC3", "audio/ac3", "6"}, {"EAC3", "audio/eac3", "8"}, {"DTS", "audio/vnd.dts", "8"}};
            for (String[] x : as) if (elige(x[1], 0) != null) s.put(new JSONObject().put("name", x[0]).put("channels", Integer.parseInt(x[2])));
            android.view.Display.HdrCapabilities h = Build.VERSION.SDK_INT >= 24 ? a.getWindowManager().getDefaultDisplay().getHdrCapabilities() : null;
            if (h != null) for (int t : h.getSupportedHdrTypes()) { if (t == 1) dolbyVision = true; if (t == 2) hdr = true; }
            dolbyVision &= elige("video/dolby-vision", 0x20) != null;
            return new JSONObject().put("videoCodecs", v).put("audioCodecs", s).toString();
        }
    }
}

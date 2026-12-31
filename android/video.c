// Puente entre la interfaz nativa (ffi_android.rs) y Reproductor.java.
#include <jni.h>
#include <pthread.h>
#include <stdint.h>
#include <stddef.h>

typedef void (*mv_oye)(uint32_t epoca, int tipo, int64_t num, const char *texto);
static JavaVM *vm;
static jclass C;
static jmethodID m_ventana, m_coloca, m_carga, m_da, m_marcha, m_salta, m_fin, m_suelta;
static mv_oye oye;
static pthread_key_t llave;

static void suelta_hilo(void *x) { (void)x; (*vm)->DetachCurrentThread(vm); }
static JNIEnv *env(void) {
    JNIEnv *e = NULL;
    if ((*vm)->GetEnv(vm, (void **)&e, JNI_VERSION_1_6) == JNI_OK) return e;
    if ((*vm)->AttachCurrentThread(vm, &e, NULL) != JNI_OK) return NULL;
    pthread_setspecific(llave, e);
    return e;
}
static int bien(JNIEnv *e) {
    if (!(*e)->ExceptionCheck(e)) return 1;
    (*e)->ExceptionDescribe(e); (*e)->ExceptionClear(e);
    return 0;
}

JNIEXPORT void JNICALL Java_es_queren_medusatv_Reproductor_evento(JNIEnv *e, jclass c, jint ep, jint t, jlong n, jstring s) {
    (void)c;
    if (!oye) return;
    const char *x = s ? (*e)->GetStringUTFChars(e, s, NULL) : NULL;
    oye((uint32_t)ep, t, n, x);
    if (x) (*e)->ReleaseStringUTFChars(e, s, x);
}

JNIEXPORT jint JNI_OnLoad(JavaVM *v, void *r) {
    (void)r; vm = v;
    JNIEnv *e;
    if ((*v)->GetEnv(v, (void **)&e, JNI_VERSION_1_6) != JNI_OK) return -1;
    pthread_key_create(&llave, suelta_hilo);
    jclass c = (*e)->FindClass(e, "es/queren/medusatv/Reproductor");
    if (!c) return -1;
    C = (*e)->NewGlobalRef(e, c);
#define M(v, n, f) if (!(v = (*e)->GetStaticMethodID(e, C, n, f))) return -1
    M(m_ventana, "ventana", "(Z)V"); M(m_coloca, "coloca", "(IIIIII)V"); M(m_carga, "carga", "(Ljava/lang/String;I)I");
    M(m_da, "da", "(Ljava/nio/ByteBuffer;IJI)I"); M(m_marcha, "marcha", "(Z)I"); M(m_salta, "salta", "(J)I");
    M(m_fin, "fin", "()V"); M(m_suelta, "suelta", "()V");
    return JNI_VERSION_1_6;
}

void mv_escucha(mv_oye f) { oye = f; }
void mv_ventana(int si) { JNIEnv *e = env(); if (e) { (*e)->CallStaticVoidMethod(e, C, m_ventana, (jboolean)(si != 0)); bien(e); } }
void mv_coloca(int sw, int sh, int x, int y, int w, int h) { JNIEnv *e = env(); if (e) { (*e)->CallStaticVoidMethod(e, C, m_coloca, sw, sh, x, y, w, h); bien(e); } }
int mv_carga(const char *p, uint32_t ep) {
    JNIEnv *e = env(); if (!e) return 0;
    jstring s = (*e)->NewStringUTF(e, p);
    if (!s) { bien(e); return 0; }
    int r = (*e)->CallStaticIntMethod(e, C, m_carga, s, (jint)ep);
    if (!bien(e)) r = 0;
    (*e)->DeleteLocalRef(e, s);
    return r;
}
int mv_da(const uint8_t *p, uint32_t n, int64_t pts, int es) {
    JNIEnv *e = env(); if (!e) return 'e';
    jobject b = (*e)->NewDirectByteBuffer(e, (void *)p, n);
    if (!b) { bien(e); return 'e'; }
    int r = (*e)->CallStaticIntMethod(e, C, m_da, b, (jint)n, (jlong)pts, (jint)es);
    if (!bien(e)) r = 'e';
    (*e)->DeleteLocalRef(e, b);
    return r;
}
int mv_marcha(int si) { JNIEnv *e = env(); if (!e) return 0; int r = (*e)->CallStaticIntMethod(e, C, m_marcha, (jboolean)(si != 0)); return bien(e) ? r : 0; }
int mv_salta(int64_t ns) { JNIEnv *e = env(); if (!e) return 0; int r = (*e)->CallStaticIntMethod(e, C, m_salta, (jlong)ns); return bien(e) ? r : 0; }
void mv_fin(void) { JNIEnv *e = env(); if (e) { (*e)->CallStaticVoidMethod(e, C, m_fin); bien(e); } }
void mv_suelta(void) { JNIEnv *e = env(); if (e) { (*e)->CallStaticVoidMethod(e, C, m_suelta); bien(e); } }

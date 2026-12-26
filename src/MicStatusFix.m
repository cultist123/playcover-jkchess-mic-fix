// PlayTools user plugin. In this game build, Unity's microphone status query was
// compiled out and always answers "denied". This registers a replacement, through
// the engine's exported il2cpp_add_internal_call, that reports the REAL macOS state.
// It patches no code bytes, touches no security component, and never invents a grant:
// undecided, restricted or denied in macOS is still reported to the game as "no".
#import <AVFoundation/AVFoundation.h>
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import <os/log.h>

typedef bool (*HasAuthFn)(int);
typedef void (*AddFn)(const char *, void *);
typedef void *(*ResolveFn)(const char *);
static const char *const kName = "UnityEngine.Application::HasUserAuthorization";
enum { kUnityMicrophone = 2 };
static HasAuthFn gOriginal;
static int gTries;

static os_log_t MFLog(void) {
    static os_log_t l; static dispatch_once_t o;
    dispatch_once(&o, ^{ l = os_log_create("local.mic-status-fix", "mic"); });
    return l;
}
static bool MFHasUserAuthorization(int mode) {
    if (mode != kUnityMicrophone) return gOriginal(mode);
    AVAuthorizationStatus s = [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio];
    os_log(MFLog(), "game asked; macOS status=%ld", (long)s);
    return s == AVAuthorizationStatusAuthorized;
}
static void *MFEngine(void) {
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char *n = _dyld_get_image_name(i);
        const char *b = n ? strrchr(n, '/') : NULL;
        if (b && !strcmp(b, "/UnityFramework")) return dlopen(n, RTLD_NOW | RTLD_NOLOAD);
    }
    return NULL;
}
// Runs on the main thread, the thread Unity itself uses.
static void MFTry(void) {
    void *h = MFEngine();
    AddFn add = h ? (AddFn)dlsym(h, "il2cpp_add_internal_call") : NULL;
    ResolveFn resolve = h ? (ResolveFn)dlsym(h, "il2cpp_resolve_icall") : NULL;
    void *cur = (add && resolve) ? resolve(kName) : NULL;
    if (cur) {
        gOriginal = (HasAuthFn)cur;
        add(kName, (void *)MFHasUserAuthorization);
        os_log(MFLog(), "registered=%d", resolve(kName) == (void *)MFHasUserAuthorization);
        return;
    }
    if (++gTries > 600) { os_log(MFLog(), "engine not found, gave up"); return; }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 100 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ MFTry(); });
}
__attribute__((constructor)) static void MFInit(void) {
    os_log(MFLog(), "loaded");
    __block id token = [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
        object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n) {
            if (!token) return;
            [[NSNotificationCenter defaultCenter] removeObserver:token]; token = nil;
            if ([AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio] == AVAuthorizationStatusNotDetermined)
                [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^(BOOL ok) { os_log(MFLog(), "user answered: %d", ok); }];
        }];
    dispatch_async(dispatch_get_main_queue(), ^{ MFTry(); });
}

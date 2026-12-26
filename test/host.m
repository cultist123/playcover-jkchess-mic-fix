#import <AVFoundation/AVFoundation.h>
#import <objc/runtime.h>
#import <dlfcn.h>
static long S; static long fake(id a,SEL b,id c){return S;}
static void spin(double t){[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:t]];}
int main(int c,char**v){@autoreleasepool{int bad=0;
 method_setImplementation(class_getClassMethod(AVCaptureDevice.class,@selector(authorizationStatusForMediaType:)),(IMP)fake);
 if(!dlopen(v[1],RTLD_NOW)){puts(dlerror());return 1;} spin(.3);
 void*h=dlopen(v[2],RTLD_NOW|RTLD_LOCAL); if(!h){puts(dlerror());return 1;} spin(.3);
 ((void(*)(void))dlsym(h,"mock_start"))(); void*(*r)(const char*)=dlsym(h,"il2cpp_resolve_icall");
 const char*full="UnityEngine.Application::HasUserAuthorization(UnityEngine.UserAuthorization)";
 S=3; printf("before: granted -> %d (expect 0)\n",((bool(*)(int))r(full))(2)); spin(.5);
 bool(*f)(int)=r(full); int want[]={0,0,0,1};
 for(S=0;S<4;S++){int g=f(2);printf("macOS status %ld -> %d (expect %d)\n",S,g,want[S]);bad|=g!=want[S];}
 printf("webcam passthrough -> %d (expect 1)\n",f(1)); bad|=!f(1); puts(bad?"FAIL":"PASS"); return bad;}}

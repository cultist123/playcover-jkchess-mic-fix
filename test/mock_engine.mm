#include <map>
#include <string>
// mock of the engine: same exports, same overwrite-on-add map, stub that always says "no"
static std::map<std::string,void*> m; static bool stub(int k){return k==1;}
extern "C" void il2cpp_add_internal_call(const char*n,void*f){m[n]=f;}
extern "C" void*il2cpp_resolve_icall(const char*n){std::string s(n);auto i=m.find(s.substr(0,s.find('(')));return i==m.end()?nullptr:i->second;}
extern "C" void mock_start(){m["UnityEngine.Application::HasUserAuthorization"]=(void*)stub;}

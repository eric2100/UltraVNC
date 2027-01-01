#pragma once
#include <sodium.h>
#include <string>
#include <mutex>
namespace EnhancedAuth {
constexpr wchar_t keyName[] = L"SOFTWARE\\UltraVNC\\EnhancedArgon2";
struct Policy {
    bool enabled = true;
    char fingerprint[42] = {};
    char control[crypto_pwhash_STRBYTES] = {};
    char view[crypto_pwhash_STRBYTES] = {};
    Policy() {
        HKEY k = nullptr;
        LONG status = RegOpenKeyExW(HKEY_LOCAL_MACHINE,keyName,0,KEY_QUERY_VALUE | KEY_WOW64_64KEY,&k);
        if (status == ERROR_FILE_NOT_FOUND) enabled = false;
        if (status != ERROR_SUCCESS) return;
        auto read = [k](const char* name, char* out, DWORD size) {
            DWORD bytes = size, type = 0;
            if (RegQueryValueExA(k,name,nullptr,&type,(BYTE*)out,&bytes) != ERROR_SUCCESS ||
                type != REG_SZ || !bytes || bytes > size || out[bytes-1]) out[0] = 0;
        };
        read("Certificate",fingerprint,sizeof(fingerprint));
        read("operator",control,sizeof(control));
        read("observer",view,sizeof(view));
        RegCloseKey(k);
    }
    bool verify(const std::string& user, const std::string& password, bool& readonly) const {
        static std::mutex budget;
        std::unique_lock<std::mutex> guard(budget,std::try_to_lock);
        if (!guard || sodium_init()<0 || password.empty() || password.size()>255) return false;
        readonly = user=="observer";
        const char* stored = readonly && *view ? view : control;
        if (strncmp(stored,"$argon2id$",10) ||
            crypto_pwhash_str_needs_rehash(stored,3,64ULL*1024*1024)!=0) return false;
        return crypto_pwhash_str_verify(stored,password.data(),password.size())==0 &&
            (user=="operator" || (readonly && *view));
    }
};
inline const Policy& policy() { static const Policy value; return value; }

// Receive a UTF-8 password on a private stdin pipe, never on the command line.
inline int enroll(const char* role) {
    HANDLE input = GetStdHandle(STD_INPUT_HANDLE);
    if (GetFileType(input)!=FILE_TYPE_PIPE || sodium_init()<0) return 1;
    unsigned char buf[256] = {};
    DWORD count=0, got=0;
    while(count<sizeof(buf) && ReadFile(input,buf+count,sizeof(buf)-count,&got,nullptr) && got) count+=got;
    char hash[crypto_pwhash_STRBYTES] = {};
    bool ok = count>=12 && count<=255 && !memchr(buf,0,count) &&
        crypto_pwhash_str_alg(hash,(char*)buf,count,3,64ULL*1024*1024,crypto_pwhash_ALG_ARGON2ID13)==0;
    sodium_memzero(buf,sizeof(buf));
    if (!ok) return 2;
    HKEY k=nullptr;
    if (RegOpenKeyExW(HKEY_LOCAL_MACHINE,keyName,0,KEY_SET_VALUE|KEY_WOW64_64KEY,&k)!=ERROR_SUCCESS) return 3;
    LONG result=RegSetValueExA(k,role,0,REG_SZ,(BYTE*)hash,(DWORD)strlen(hash)+1);
    RegCloseKey(k);
    return result==ERROR_SUCCESS ? 0 : 4;
}
}

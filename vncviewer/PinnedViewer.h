#pragma once
#include <string>
inline const std::string& EnhancedPin() {
    static const std::string pin = []() {
        char s[66] = {};
        DWORD n = GetEnvironmentVariableA("UVNC_REQUIRED_CERT_SHA256",s,sizeof(s));
        if (!n && GetLastError()==ERROR_ENVVAR_NOT_FOUND) return std::string();
        return n==64 ? std::string(s) : std::string("invalid");
    }();
    return pin;
}

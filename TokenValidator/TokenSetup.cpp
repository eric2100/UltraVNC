// This file is part of UltraVNC
// https://github.com/ultravnc/UltraVNC
// https://uvnc.com/
//
// SPDX-License-Identifier: GPL-3.0-or-later
//
// SPDX-FileCopyrightText: Copyright (C) 2002-2025 UltraVNC Team Members. All Rights Reserved.
//

// TokenSetup.exe
//
// Registers a user for UltraVNC VeNCrypt TOTP authentication.
//
// Usage:
//   TokenSetup.exe <username> [base32-secret]
//
// If the secret is omitted, a random 160-bit base32 secret is generated.
// The tool stores the secret in Windows Credential Manager and in a
// DPAPI-encrypted INI file next to TokenValidator.dll/TokenSetup.exe so the
// WinVNC token validation DLL can read it even when running as SYSTEM.
// It also emits an otpauth:// provisioning URI and a QR-code BMP image that
// can be scanned by Microsoft Authenticator, Google Authenticator, Authy, etc.

#include "TokenCore.h"
#include "../common/ScramSha256.h"

#include <windows.h>
#include <stdio.h>
#include <string.h>
#include <string>
#include <vector>
#include <algorithm>
#include <conio.h>
#include "../common/ConsoleUtf8Output.h"


static bool SetStoragePathsFromExeDir()
{
    char exePath[MAX_PATH] = {};
    if (!GetModuleFileNameA(NULL, exePath, MAX_PATH))
        return false;

    char* lastSlash = strrchr(exePath, '\\');
    if (!lastSlash)
        return false;

    // Prefer the matching TokenValidator DLL next to us so the DLL and this
    // tool share the same INI fallback.
    char baseName[MAX_PATH] = {};
    strncpy_s(baseName, sizeof(baseName), exePath, lastSlash - exePath + 1);

    for (const char* dllName : { "TokenValidator.dll", "TokenValidator32.dll" })
    {
        char candidate[MAX_PATH] = {};
        sprintf_s(candidate, "%s%s", baseName, dllName);
        if (GetFileAttributesA(candidate) != INVALID_FILE_ATTRIBUTES)
        {
            TokenCore::SetSecretStorePathsFromDllPath(candidate);
            return true;
        }
    }

    // No DLL found: use the INI next to this executable.
    TokenCore::SetSecretStorePathsFromDllPath(exePath);
    return true;
}

int main(int argc, char* argv[])
{
    ConsoleUtf8Output consoleOutput;
    if (argc < 2)
    {
        fprintf(stderr, "用法：%s <username> [base32-secret]\n", argv[0]);
        fprintf(stderr, "       %s -password <username> [password]   （設定 SCRAM-SHA-256）\n", argv[0]);
        fprintf(stderr, "       %s list                                  （列出使用者和認證方式）\n", argv[0]);
        fprintf(stderr, "       %s delete <username>                   （移除所有認證資料）\n", argv[0]);
        fprintf(stderr, "省略 Base32 密鑰時，會隨機產生 160 位元密鑰。\n");
        return 1;
    }

    SetStoragePathsFromExeDir();

    // ---------------- list all users and their credential types ----------------
    if (strcmp(argv[1], "list") == 0)
    {
        std::vector<std::string> totp = TokenCore::ListTotpUsers();
        std::vector<std::string> scram = TokenCore::ListProtectedKeys("SCRAM");
        std::vector<std::string> sess = TokenCore::ListProtectedKeys("SessionTokens");

        std::vector<std::string> all = totp;
        for (const auto& u : scram)
            if (std::find(all.begin(), all.end(), u) == all.end()) all.push_back(u);
        for (const auto& u : sess)
            if (std::find(all.begin(), all.end(), u) == all.end()) all.push_back(u);
        std::sort(all.begin(), all.end());

        if (all.empty())
            printf("尚未設定使用者。\n");
        for (const auto& u : all)
        {
            std::string factors;
            if (std::find(totp.begin(), totp.end(), u) != totp.end()) factors += " TOTP";
            if (std::find(scram.begin(), scram.end(), u) != scram.end()) factors += " SCRAM";
            if (std::find(sess.begin(), sess.end(), u) != sess.end()) factors += " SESSION(pending)";
            printf("%-24s %s\n", u.c_str(), factors.c_str());
        }
        printf("INI: %s\n", TokenCore::GetSecretStoreIniPath().c_str());
        return 0;
    }

    // ---------------- delete a user across all credential types ----------------
    if (strcmp(argv[1], "delete") == 0)
    {
        if (argc < 3)
        {
            fprintf(stderr, "用法：%s delete <username>\n", argv[0]);
            return 1;
        }
        const char* user = argv[2];
        TokenCore::DeleteTotpSecret(user);
        TokenCore::DeleteProtectedValue("SCRAM", user);
        TokenCore::DeleteProtectedValue("SessionTokens", user);
        TokenCore::DeleteProtectedValue("TotpLastStep", user);
        printf("已移除「%s」的 TOTP、SCRAM 及工作階段認證資料。\n", user);
        return 0;
    }

    // ---------------- SCRAM-SHA-256 password provisioning ----------------
    if (strcmp(argv[1], "-password") == 0)
    {
        if (argc < 3)
        {
            fprintf(stderr, "用法：%s -password <username> [password]\n", argv[0]);
            return 1;
        }
        const char* user = argv[2];
        std::string password;
        if (argc >= 4)
        {
            password = argv[3];
        }
        else
        {
            // Read without echo.
            fprintf(stdout, "請輸入「%s」的密碼：", user);
            fflush(stdout);
            int c;
            while ((c = _getch()) != '\r' && c != '\n' && c != EOF)
                password.push_back((char)c);
            fprintf(stdout, "\n");
        }
        if (password.empty())
        {
            fprintf(stderr, "密碼不可空白。\n");
            return 1;
        }
        ScramSha256::Verifier v;
        if (!ScramSha256::MakeVerifier(password, v))
        {
            fprintf(stderr, "無法產生 SCRAM 驗證資料。\n");
            return 1;
        }
        if (!TokenCore::WriteProtectedValue("SCRAM", user, ScramSha256::VerifierToString(v)))
        {
            fprintf(stderr, "無法儲存 SCRAM 驗證資料。\n");
            return 1;
        }
        printf("已儲存「%s」的 SCRAM-SHA-256 驗證資料（疊代 %u 次）。\n",
               user, (unsigned)v.iterations);
        printf("INI: %s\n", TokenCore::GetSecretStoreIniPath().c_str());
        return 0;
    }


    const char* user = argv[1];
    std::string secretBase32;

    if (argc >= 3)
    {
        secretBase32 = argv[2];
        std::string cleaned;
        for (char c : secretBase32)
        {
            if (c == ' ' || c == '-')
                continue;
            cleaned.push_back(static_cast<char>(toupper(static_cast<unsigned char>(c))));
        }
        secretBase32 = cleaned;
    }
    else
    {
        if (!TokenCore::GenerateRandomBase32Secret(secretBase32))
        {
            fprintf(stderr, "無法產生隨機密鑰。\n");
            return 1;
        }
    }

    if (!TokenCore::ValidateBase32(secretBase32))
    {
        fprintf(stderr, "Base32 密鑰無效（長度須為 8 的倍數，字元限 A–Z 和 2–7）。\n");
        return 1;
    }

    if (!TokenCore::WriteTotpSecret(user, secretBase32))
    {
        fprintf(stderr, "警告：無法將密鑰儲存至認證管理員或備援 INI。\n");
    }

    std::string uri = TokenCore::BuildOtpAuthUri(user, secretBase32);

    // Write QR image next to this executable.
    char bmpPath[MAX_PATH] = {};
    if (GetModuleFileNameA(NULL, bmpPath, MAX_PATH))
    {
        char* dot = strrchr(bmpPath, '.');
        if (dot)
        {
            char suffix[256] = {};
            sprintf_s(suffix, "_%s_totp.bmp", user);
            strcpy_s(dot, MAX_PATH - (dot - bmpPath), suffix);
        }
    }
    if (!bmpPath[0])
        sprintf_s(bmpPath, "%s_totp.bmp", user);

    if (!TokenCore::WriteQrBmpToFile(uri, bmpPath, 6, 4))
    {
        fprintf(stderr, "警告：無法儲存 QR 碼圖片。\n");
        bmpPath[0] = '\0';
    }

    printf("使用者：%s\n", user);
    printf("Base32 密鑰：%s\n", secretBase32.c_str());
    printf("設定用 URI：%s\n", uri.c_str());
    if (bmpPath[0])
        printf("QR 碼圖片：%s\n", bmpPath);
    printf("認證管理員項目：UltraVNC_TOTP_%s\n", user);
    printf("備援 INI：%s\n", TokenCore::GetSecretStoreIniPath().c_str());
    return 0;
}

#pragma once

#include <windows.h>
#include <cstdio>

class ConsoleUtf8Output
{
public:
    ConsoleUtf8Output() : previousCodePage(GetConsoleOutputCP())
    {
        if (previousCodePage && previousCodePage != CP_UTF8)
            SetConsoleOutputCP(CP_UTF8);
    }

    ~ConsoleUtf8Output()
    {
        if (previousCodePage && previousCodePage != CP_UTF8) {
            std::fflush(stdout);
            std::fflush(stderr);
            SetConsoleOutputCP(previousCodePage);
        }
    }

    ConsoleUtf8Output(const ConsoleUtf8Output&) = delete;
    ConsoleUtf8Output& operator=(const ConsoleUtf8Output&) = delete;

private:
    const UINT previousCodePage;
};

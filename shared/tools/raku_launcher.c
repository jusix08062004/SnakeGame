#define WIN32_LEAN_AND_MEAN
#include <windows.h>

int WINAPI wWinMain(HINSTANCE hInst, HINSTANCE hPrev, PWSTR cmdLine, int showCmd) {
    (void)hInst; (void)hPrev; (void)cmdLine; (void)showCmd;
    wchar_t dir[MAX_PATH];
    DWORD len = GetModuleFileNameW(NULL, dir, MAX_PATH);
    if (len == 0 || len >= MAX_PATH) return 1;
    for (DWORD i = len; i > 0; --i) {
        if (dir[i - 1] == L'\\' || dir[i - 1] == L'/') {
            dir[i - 1] = L'\0';
            break;
        }
    }
    SetCurrentDirectoryW(dir);

    wchar_t cmd[1024];
    wsprintfW(cmd, L"rakupp -I lib SnakeGame.raku");
    STARTUPINFOW si = { sizeof(si) };
    PROCESS_INFORMATION pi = { 0 };
    if (!CreateProcessW(NULL, cmd, NULL, NULL, FALSE, CREATE_NO_WINDOW, NULL, dir, &si, &pi)) {
        wchar_t envDir[MAX_PATH], local[MAX_PATH + 128];
        DWORD envLen = GetEnvironmentVariableW(L"LOCALAPPDATA", envDir, MAX_PATH);
        if (envLen > 0) {
            wsprintfW(local, L"\"%s\\Programs\\rakupp\\bin\\rakupp.exe\" -I lib SnakeGame.raku", envDir);
            if (CreateProcessW(NULL, local, NULL, NULL, FALSE, CREATE_NO_WINDOW, NULL, dir, &si, &pi)) {
                CloseHandle(pi.hThread);
                CloseHandle(pi.hProcess);
                return 0;
            }
        }
        MessageBoxW(NULL, L"Raku++ runtime (rakupp) not found.", L"Raku++ Snake Game", MB_OK | MB_ICONERROR);
        return 1;
    }
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    return 0;
}

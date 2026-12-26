#define WIN32_LEAN_AND_MEAN
#include <windows.h>

static int run_target(const wchar_t *exe1, const wchar_t *exe2, const wchar_t *args) {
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

    const wchar_t *cands[2] = { exe1, exe2 };
    for (int i = 0; i < 2; ++i) {
        if (!cands[i]) continue;
        wchar_t cmd[2048];
        wsprintfW(cmd, L"%s %s", cands[i], args);
        STARTUPINFOW si = { sizeof(si) };
        PROCESS_INFORMATION pi = { 0 };
        if (CreateProcessW(NULL, cmd, NULL, NULL, FALSE, CREATE_NO_WINDOW, NULL, dir, &si, &pi)) {
            CloseHandle(pi.hThread);
            CloseHandle(pi.hProcess);
            return 0;
        }
    }
    MessageBoxW(NULL, L"Python runtime not found in PATH.", L"Python Snake Game", MB_OK | MB_ICONERROR);
    return 1;
}

int WINAPI wWinMain(HINSTANCE hInst, HINSTANCE hPrev, PWSTR cmdLine, int showCmd) {
    (void)hInst; (void)hPrev; (void)cmdLine; (void)showCmd;
    return run_target(L"pythonw", L"python", L"main.py");
}

#pragma once

#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#define NOGDI
#define NOUSER
#include <windows.h>
#include <libloaderapi.h>

#ifndef MAKEINTRESOURCEW
#define MAKEINTRESOURCEW(i) ((LPWSTR)((ULONG_PTR)((WORD)(i))))
#endif
#ifndef RT_RCDATA
#define RT_RCDATA MAKEINTRESOURCEW(10)
#endif

namespace snake {

/// Loads a read-only RCDATA resource embedded in the executable.
inline const unsigned char* GetEmbeddedResource(int id, DWORD* outSize) {
    HRSRC hRes = FindResourceW(nullptr, MAKEINTRESOURCEW(id), RT_RCDATA);
    if (!hRes) {
        if (outSize) *outSize = 0;
        return nullptr;
    }
    HGLOBAL hMem = LoadResource(nullptr, hRes);
    if (!hMem) {
        if (outSize) *outSize = 0;
        return nullptr;
    }
    if (outSize) {
        *outSize = SizeofResource(nullptr, hRes);
    }
    return static_cast<const unsigned char*>(LockResource(hMem));
}

} // namespace snake

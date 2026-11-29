#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <string.h>
#include <stdlib.h>

// ============================================================================
// DLL Proxy Forwarding: Forward USERENV.dll exports to SysWOW64\userenv.dll
// (For 32-bit WOW64 processes, C:\Windows\System32 resolves to SysWOW64)
// ============================================================================
#pragma comment(linker, "/export:CreateEnvironmentBlock=C:\\Windows\\System32\\userenv.CreateEnvironmentBlock")
#pragma comment(linker, "/export:DestroyEnvironmentBlock=C:\\Windows\\System32\\userenv.DestroyEnvironmentBlock")

// ============================================================================
// Typedefs & Globals
// ============================================================================
typedef FARPROC (WINAPI *PFN_GetProcAddress)(HMODULE, LPCSTR);
typedef HANDLE  (WINAPI *PFN_OpenEventA)(DWORD, BOOL, LPCSTR);
typedef BOOL    (WINAPI *PFN_PostMessageA)(HWND, UINT, WPARAM, LPARAM);
typedef LRESULT (WINAPI *PFN_SendMessageA)(HWND, UINT, WPARAM, LPARAM);
typedef BOOLEAN (WINAPI *PFN_SetSuspendState)(BOOLEAN, BOOLEAN, BOOLEAN);

static PFN_GetProcAddress  g_RealGetProcAddress  = NULL;
static PFN_OpenEventA      g_RealOpenEventA      = NULL;
static PFN_PostMessageA    g_RealPostMessageA    = NULL;
static PFN_SendMessageA    g_RealSendMessageA    = NULL;
static PFN_SetSuspendState g_RealSetSuspendState = NULL;

static char g_IniPath[MAX_PATH] = {0};

// ============================================================================
// Config Reader (HControlHook.ini in same directory)
// ============================================================================
static void GetActionMode(const char *key, const char *defVal, char *outBuf, DWORD bufSize) {
    if (g_IniPath[0]) {
        GetPrivateProfileStringA("Hotkeys", key, defVal, outBuf, bufSize, g_IniPath);
    } else {
        lstrcpynA(outBuf, defVal, bufSize);
    }
}

static DWORD WINAPI EcoLockThread(LPVOID lpParam) {
    int doLock = (int)(INT_PTR)lpParam;
    if (doLock) {
        LockWorkStation();
        Sleep(500);
    } else {
        Sleep(150);
    }
    if (g_RealSendMessageA) {
        g_RealSendMessageA(HWND_BROADCAST, WM_SYSCOMMAND, SC_MONITORPOWER, 2);
    } else {
        SendMessageA(HWND_BROADCAST, WM_SYSCOMMAND, SC_MONITORPOWER, 2);
    }
    return 0;
}

// ============================================================================
// Hooked Functions
// ============================================================================

// 1. Fn + F1 Hook (PowrProf.dll!SetSuspendState)
static BOOLEAN WINAPI Hook_SetSuspendState(BOOLEAN Hibernate, BOOLEAN ForceCritical, BOOLEAN DisableWakeEvent) {
    char mode[64] = {0};
    GetActionMode("FnF1", "NoOp", mode, sizeof(mode));

    if (_stricmp(mode, "Hibernate") == 0) {
        if (g_RealSetSuspendState) {
            return g_RealSetSuspendState(TRUE, ForceCritical, DisableWakeEvent);
        }
        return FALSE;
    } else if (_stricmp(mode, "Lock") == 0) {
        LockWorkStation();
        return TRUE;
    } else if (_stricmp(mode, "EcoLock") == 0) {
        HANDLE h = CreateThread(NULL, 0, EcoLockThread, (LPVOID)1, 0, NULL);
        if (h) CloseHandle(h);
        return TRUE;
    }
    // Default: NoOp (Chặn S3 Sleep Deadlock)
    return TRUE;
}

// 2. Intercept GetProcAddress to hook dynamic SetSuspendState lookup
static FARPROC WINAPI Hook_GetProcAddress(HMODULE hModule, LPCSTR lpProcName) {
    FARPROC proc = g_RealGetProcAddress(hModule, lpProcName);
    if (proc && ((ULONG_PTR)lpProcName > 0xFFFF)) {
        if (strcmp(lpProcName, "SetSuspendState") == 0) {
            g_RealSetSuspendState = (PFN_SetSuspendState)proc;
            return (FARPROC)Hook_SetSuspendState;
        }
    }
    return proc;
}

// 3. Fn + F7 Hook (Block hardware EC backlight cut event)
static HANDLE WINAPI Hook_OpenEventA(DWORD dwDesiredAccess, BOOL bInheritHandle, LPCSTR lpName) {
    if (lpName && _stricmp(lpName, "Global\\ASUS ASLDRSrv Monitor Power Event") == 0) {
        char mode[64] = {0};
        GetActionMode("FnF7", "EcoLock", mode, sizeof(mode));
        if (_stricmp(mode, "Original") != 0) {
            SetLastError(ERROR_FILE_NOT_FOUND);
            return NULL;
        }
    }
    return g_RealOpenEventA(dwDesiredAccess, bInheritHandle, lpName);
}

// 4. Fn + F7 Hook (Intercept SC_MONITORPOWER = 2)
static BOOL HandleMonitorPower(LPARAM lParam) {
    if (lParam != 2) return FALSE;
    char mode[64] = {0};
    GetActionMode("FnF7", "EcoLock", mode, sizeof(mode));

    if (_stricmp(mode, "Original") == 0) {
        return FALSE;
    } else if (_stricmp(mode, "Win32DisplayOff") == 0) {
        HANDLE h = CreateThread(NULL, 0, EcoLockThread, (LPVOID)0, 0, NULL);
        if (h) CloseHandle(h);
        return TRUE;
    } else if (_stricmp(mode, "EcoLock") == 0) {
        HANDLE h = CreateThread(NULL, 0, EcoLockThread, (LPVOID)1, 0, NULL);
        if (h) CloseHandle(h);
        return TRUE;
    }
    // NoOp
    return TRUE;
}

static BOOL WINAPI Hook_PostMessageA(HWND hWnd, UINT Msg, WPARAM wParam, LPARAM lParam) {
    if (Msg == WM_SYSCOMMAND && wParam == SC_MONITORPOWER && lParam == 2) {
        if (HandleMonitorPower(lParam)) {
            return TRUE;
        }
    }
    return g_RealPostMessageA(hWnd, Msg, wParam, lParam);
}

static LRESULT WINAPI Hook_SendMessageA(HWND hWnd, UINT Msg, WPARAM wParam, LPARAM lParam) {
    if (Msg == WM_SYSCOMMAND && wParam == SC_MONITORPOWER && lParam == 2) {
        if (HandleMonitorPower(lParam)) {
            return 0;
        }
    }
    return g_RealSendMessageA(hWnd, Msg, wParam, lParam);
}

// ============================================================================
// IAT Patching Engine (32-bit PE)
// ============================================================================
static void PatchIAT(HMODULE hMod, const char *targetDll, const char *funcName, void *newFunc, void **oldFunc) {
    if (!hMod) return;
    PIMAGE_DOS_HEADER dos = (PIMAGE_DOS_HEADER)hMod;
    if (dos->e_magic != IMAGE_DOS_SIGNATURE) return;

    PIMAGE_NT_HEADERS nt = (PIMAGE_NT_HEADERS)((BYTE *)hMod + dos->e_lfanew);
    if (nt->Signature != IMAGE_NT_SIGNATURE) return;

    DWORD impRva = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress;
    if (!impRva) return;

    PIMAGE_IMPORT_DESCRIPTOR imp = (PIMAGE_IMPORT_DESCRIPTOR)((BYTE *)hMod + impRva);
    for (; imp->Name; imp++) {
        const char *dllName = (const char *)((BYTE *)hMod + imp->Name);
        if (_stricmp(dllName, targetDll) != 0) continue;

        PIMAGE_THUNK_DATA origThunk = (PIMAGE_THUNK_DATA)((BYTE *)hMod + (imp->OriginalFirstThunk ? imp->OriginalFirstThunk : imp->FirstThunk));
        PIMAGE_THUNK_DATA iatThunk  = (PIMAGE_THUNK_DATA)((BYTE *)hMod + imp->FirstThunk);

        for (; origThunk->u1.AddressOfData; origThunk++, iatThunk++) {
            if (IMAGE_SNAP_BY_ORDINAL(origThunk->u1.Ordinal)) continue;
            PIMAGE_IMPORT_BY_NAME ibn = (PIMAGE_IMPORT_BY_NAME)((BYTE *)hMod + origThunk->u1.AddressOfData);
            if (strcmp((const char *)ibn->Name, funcName) == 0) {
                DWORD oldProt = 0;
                if (VirtualProtect(&iatThunk->u1.Function, sizeof(ULONG_PTR), PAGE_READWRITE, &oldProt)) {
                    if (oldFunc && !(*oldFunc)) {
                        *oldFunc = (void *)(ULONG_PTR)iatThunk->u1.Function;
                    }
                    iatThunk->u1.Function = (ULONG_PTR)newFunc;
                    VirtualProtect(&iatThunk->u1.Function, sizeof(ULONG_PTR), oldProt, &oldProt);
                }
                return;
            }
        }
    }
}

static void InstallHooks(HMODULE hSelf) {
    char exePath[MAX_PATH] = {0};
    GetModuleFileNameA(NULL, exePath, MAX_PATH);
    const char *base = strrchr(exePath, '\\');
    base = base ? base + 1 : exePath;

    // Only hook inside HControl.exe
    if (_stricmp(base, "HControl.exe") != 0) return;

    // Resolve HControlHook.ini path next to this DLL
    if (GetModuleFileNameA(hSelf, g_IniPath, MAX_PATH)) {
        char *slash = strrchr(g_IniPath, '\\');
        if (slash) {
            lstrcpynA(slash + 1, "HControlHook.ini", (int)(MAX_PATH - (slash + 1 - g_IniPath)));
        }
    }

    HMODULE hExe = GetModuleHandleA(NULL);
    g_RealSendMessageA = (PFN_SendMessageA)GetProcAddress(GetModuleHandleA("USER32.dll"), "SendMessageA");

    PatchIAT(hExe, "KERNEL32.dll", "GetProcAddress", (void *)Hook_GetProcAddress, (void **)&g_RealGetProcAddress);
    PatchIAT(hExe, "KERNEL32.dll", "OpenEventA",     (void *)Hook_OpenEventA,     (void **)&g_RealOpenEventA);
    PatchIAT(hExe, "USER32.dll",   "PostMessageA",   (void *)Hook_PostMessageA,   (void **)&g_RealPostMessageA);
    PatchIAT(hExe, "USER32.dll",   "SendMessageA",   (void *)Hook_SendMessageA,   (void **)&g_RealSendMessageA);
}

BOOL APIENTRY DllMain(HMODULE hModule, DWORD ul_reason_for_call, LPVOID lpReserved) {
    if (ul_reason_for_call == DLL_PROCESS_ATTACH) {
        DisableThreadLibraryCalls(hModule);
        InstallHooks(hModule);
    }
    return TRUE;
}

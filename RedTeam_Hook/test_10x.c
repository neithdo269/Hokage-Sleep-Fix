#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
#include <string.h>

typedef BOOL (WINAPI *PFN_CreateEnv)(LPVOID*, HANDLE, BOOL);
typedef BOOL (WINAPI *PFN_DestroyEnv)(LPVOID);
typedef BOOLEAN (WINAPI *PFN_SetSuspendState)(BOOLEAN, BOOLEAN, BOOLEAN);

// Import USERENV functions statically so our test EXE has an IAT entry for USERENV.dll
__declspec(dllimport) BOOL WINAPI CreateEnvironmentBlock(LPVOID *lpEnvironment, HANDLE hToken, BOOL bInherit);
__declspec(dllimport) BOOL WINAPI DestroyEnvironmentBlock(LPVOID lpEnvironment);

int main(void) {
    printf("==========================================================\n");
    printf("   RED TEAM HOOK - 10X STRESS & VERIFICATION TEST RUN     \n");
    printf("==========================================================\n");

    // 1. Test that USERENV.dll proxy forwarding works
    LPVOID env = NULL;
    if (!CreateEnvironmentBlock(&env, NULL, FALSE)) {
        printf("[FAIL] CreateEnvironmentBlock forward failed (err=%lu)\n", GetLastError());
        return 1;
    }
    if (!DestroyEnvironmentBlock(env)) {
        printf("[FAIL] DestroyEnvironmentBlock forward failed (err=%lu)\n", GetLastError());
        return 1;
    }
    printf("[OK] Forwarded USERENV.dll exports (CreateEnvironmentBlock / DestroyEnvironmentBlock) work!\n");

    // 2. Test loading USERENV.dll from ATK Hotkey 10 times
    const char *dllPath = "C:\\Program Files (x86)\\ASUS\\ATK Package\\ATK Hotkey\\USERENV.dll";
    int pass = 0;
    for (int i = 1; i <= 10; i++) {
        HMODULE hMod = LoadLibraryA(dllPath);
        if (!hMod) {
            printf("[Run %02d/10] FAIL: LoadLibraryA failed (err=%lu)\n", i, GetLastError());
            continue;
        }
        FARPROC p1 = GetProcAddress(hMod, "CreateEnvironmentBlock");
        FARPROC p2 = GetProcAddress(hMod, "DestroyEnvironmentBlock");
        if (!p1 || !p2) {
            printf("[Run %02d/10] FAIL: GetProcAddress returned NULL\n", i);
            FreeLibrary(hMod);
            continue;
        }
        // Call forwarded CreateEnvironmentBlock / DestroyEnvironmentBlock
        LPVOID e = NULL;
        BOOL ok1 = ((PFN_CreateEnv)p1)(&e, NULL, FALSE);
        BOOL ok2 = ok1 ? ((PFN_DestroyEnv)p2)(e) : FALSE;
        FreeLibrary(hMod);

        if (ok1 && ok2) {
            pass++;
            printf("[Run %02d/10] PASS: Proxy loaded, exports resolved & forwarded cleanly.\n", i);
        } else {
            printf("[Run %02d/10] FAIL: Forwarded call failed (ok1=%d, ok2=%d)\n", i, ok1, ok2);
        }
    }

    printf("----------------------------------------------------------\n");
    printf("Result: %d/10 PASSED\n", pass);
    return (pass == 10) ? 0 : 1;
}

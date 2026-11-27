// "GH3 Brazucas.exe": replaces Play_GH3.bat / Play_GH3_HD.bat. Sets the runtime environment, boots the
// recompiled game from gh3\ and waits for it (Steam tracks this process). No console window.
// Usage: "GH3 Brazucas.exe" [--hd] [--play]   --hd = experimental native renderer, other args go to the game.
// No game built yet: asks for the .iso and runs build.ps1 on it.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include <commdlg.h>
#include <wchar.h>

static wchar_t root[MAX_PATH]; // folder holding this exe (repo root)

static void path_in_root(wchar_t *out, const wchar_t *rel)
{
    _snwprintf_s(out, MAX_PATH, _TRUNCATE, L"%s\\%s", root, rel);
}

static void env_default(const wchar_t *name, const wchar_t *value)
{
    if (GetEnvironmentVariableW(name, NULL, 0) == 0)
        SetEnvironmentVariableW(name, value);
}

// Appends s inside a PowerShell single-quoted string (' doubles).
static void append_ps_quoted(wchar_t *cmd, size_t cap, const wchar_t *s)
{
    wcscat_s(cmd, cap, L"'");
    for (; *s; ++s)
    {
        wchar_t c[3] = {*s, *s == L'\'' ? L'\'' : 0, 0};
        wcscat_s(cmd, cap, c);
    }
    wcscat_s(cmd, cap, L"'");
}

// First run: no game exe yet. Ask for the user's disc and run build.ps1 on it in a visible console.
static BOOL build_from_iso(const wchar_t *runner)
{
    const wchar_t *title = L"GH3 Brazucas";
    if (MessageBoxW(NULL,
                    L"O jogo ainda n\x00e3o foi compilado nesta pasta.\n\n"
                    L"Escolha a sua imagem do disco (GH3 Brazucas 1.iso) para compilar.\n"
                    L"Requer Visual Studio 2022 Build Tools, CMake, Git, Python e 7-Zip (veja o README).\n"
                    L"A compila\x00e7\x00e3o demora bastante; acompanhe na janela que vai abrir.",
                    title, MB_OKCANCEL | MB_ICONINFORMATION) != IDOK)
        return FALSE;

    wchar_t iso[MAX_PATH * 4] = {0};
    OPENFILENAMEW ofn = {sizeof(ofn)};
    ofn.lpstrFilter = L"Imagem de disco PS2 (*.iso)\0*.iso\0";
    ofn.lpstrFile = iso;
    ofn.nMaxFile = MAX_PATH * 4;
    ofn.lpstrTitle = L"Escolha a ISO do GH3 Brazucas";
    ofn.Flags = OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST | OFN_NOCHANGEDIR;
    if (!GetOpenFileNameW(&ofn))
        return FALSE;

    wchar_t script[MAX_PATH];
    path_in_root(script, L"build.ps1");
    // -SkipLauncher: this exe is running and cannot be overwritten. On failure keep the console open to read the error.
    static wchar_t cmd[8192];
    wcscpy_s(cmd, 8192, L"powershell.exe -NoProfile -ExecutionPolicy Bypass -Command \"try { & ");
    append_ps_quoted(cmd, 8192, script);
    wcscat_s(cmd, 8192, L" -Iso ");
    append_ps_quoted(cmd, 8192, iso);
    wcscat_s(cmd, 8192, L" -SkipLauncher } catch { Write-Host $_ -ForegroundColor Red; "
                        L"Read-Host 'Falhou. Enter para fechar'; exit 1 }\"");

    STARTUPINFOW si = {sizeof(si)};
    PROCESS_INFORMATION pi;
    if (!CreateProcessW(NULL, cmd, NULL, NULL, FALSE, CREATE_NEW_CONSOLE, NULL, root, &si, &pi))
    {
        MessageBoxW(NULL, L"N\x00e3o foi poss\x00edvel iniciar o PowerShell.", title, MB_ICONERROR);
        return FALSE;
    }
    WaitForSingleObject(pi.hProcess, INFINITE);
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    if (GetFileAttributesW(runner) != INVALID_FILE_ATTRIBUTES)
        return TRUE;
    MessageBoxW(NULL, L"A compila\x00e7\x00e3o n\x00e3o terminou. Veja a mensagem na janela do build.", title, MB_ICONERROR);
    return FALSE;
}

int WINAPI wWinMain(HINSTANCE inst, HINSTANCE prev, PWSTR cmdLine, int show)
{
    (void)inst; (void)prev; (void)cmdLine; (void)show;
    wchar_t self[MAX_PATH], runner[MAX_PATH], gameDir[MAX_PATH], buf[MAX_PATH], saved[MAX_PATH];
    if (!GetModuleFileNameW(NULL, self, MAX_PATH))
        return 1;
    wcscpy_s(root, MAX_PATH, self);
    *wcsrchr(root, L'\\') = 0;

    path_in_root(runner, L"ps2recomp\\out\\game\\ps2xRuntime\\Release\\ps2EntryRunner.exe");
    path_in_root(gameDir, L"gh3");
    if (GetFileAttributesW(runner) == INVALID_FILE_ATTRIBUTES && !build_from_iso(runner))
        return 1;

    path_in_root(buf, L"mc0\\gh3_card.ps2");
    env_default(L"PS2RECOMP_MEMCARD", buf);
    GetEnvironmentVariableW(L"PS2RECOMP_MEMCARD", buf, MAX_PATH);
    path_in_root(saved, L"mc0\\gh3_saved.ps2");
    CopyFileW(saved, buf, TRUE); // first run only: start from the tested save; never overwrites a card
    env_default(L"PS2RECOMP_RPC_CHARGE", L"1");
    path_in_root(buf, L"assets\\launcher\\background.png");
    SetEnvironmentVariableW(L"PS2RECOMP_LAUNCHER_BG", buf);
    SetEnvironmentVariableW(L"PS2RECOMP_GAME_TITLE", L"Guitar Hero III Brazucas");
    SetEnvironmentVariableW(L"PS2RECOMP_LAUNCH_TARGET", self); // what "Add to Steam" points at

    // Command line for the runner: boot ELF, then our args minus --hd.
    static wchar_t cmd[8192];
    _snwprintf_s(cmd, 8192, _TRUNCATE, L"\"%s\" \"iso\\SLUS_216.72\"", runner);
    int argc = 0;
    wchar_t **argv = CommandLineToArgvW(GetCommandLineW(), &argc);
    for (int i = 1; argv && i < argc; ++i)
    {
        if (wcscmp(argv[i], L"--hd") == 0)
        {
            SetEnvironmentVariableW(L"PS2RECOMP_NATIVE_RENDER", L"1");
            SetEnvironmentVariableW(L"PS2RECOMP_NATIVE_RENDER_BYPASS_2D", L"1");
            SetEnvironmentVariableW(L"PS2RECOMP_NATIVE_RENDER_INTERP", L"1");
            continue;
        }
        wcscat_s(cmd, 8192, L" \"");
        wcscat_s(cmd, 8192, argv[i]);
        wcscat_s(cmd, 8192, L"\"");
    }
    LocalFree(argv);

    // Game output goes to gh3\ps2recomp.log instead of a console window (send it when reporting a bug).
    SECURITY_ATTRIBUTES sa = {sizeof(sa), NULL, TRUE};
    path_in_root(buf, L"gh3\\ps2recomp.log");
    HANDLE log = CreateFileW(buf, GENERIC_WRITE, FILE_SHARE_READ, &sa, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    STARTUPINFOW si = {sizeof(si)};
    if (log != INVALID_HANDLE_VALUE)
    {
        si.dwFlags = STARTF_USESTDHANDLES;
        si.hStdInput = GetStdHandle(STD_INPUT_HANDLE);
        si.hStdOutput = si.hStdError = log;
    }
    PROCESS_INFORMATION pi;
    if (!CreateProcessW(runner, cmd, NULL, NULL, TRUE, CREATE_NO_WINDOW, NULL, gameDir, &si, &pi))
    {
        MessageBoxW(NULL, L"N\x00e3o foi poss\x00edvel iniciar o jogo.", L"GH3 Brazucas", MB_ICONERROR);
        return 1;
    }
    WaitForSingleObject(pi.hProcess, INFINITE);
    DWORD code = 0;
    GetExitCodeProcess(pi.hProcess, &code);
    return (int)code;
}

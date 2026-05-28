#!/bin/sh
# OS-independent calculator launcher (PoC payload)

case "$(uname -s 2>/dev/null)" in
    Darwin*)
        open -a Calculator
        ;;
    Linux*)
        (gnome-calculator >/dev/null 2>&1 &) \
            || (kcalc >/dev/null 2>&1 &) \
            || (xcalc >/dev/null 2>&1 &) \
            || (galculator >/dev/null 2>&1 &)
        ;;
    CYGWIN*|MINGW*|MSYS*|Windows_NT*)
        cmd.exe /c start calc.exe
        ;;
    *)
        # Fallback: try Windows-style if uname is unavailable
        cmd.exe /c start calc.exe 2>/dev/null || true
        ;;
esac

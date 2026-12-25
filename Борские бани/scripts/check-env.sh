#!/usr/bin/env bash
# Проверка окружения тестового стенда: ОС, ОЗУ, Git, FreeCAD.
# Запуск: bash scripts/check-env.sh (в Git Bash на Windows или в Linux).

set -u
ok=0; warn=0

say_ok()   { echo "[ OK ] $1"; ok=$((ok+1)); }
say_warn() { echo "[WARN] $1"; warn=$((warn+1)); }

echo "== Проверка окружения =="

# 1. Операционная система
os="$(uname -s 2>/dev/null || echo unknown)"
echo "ОС: $os ($(uname -m 2>/dev/null || echo ?))"
case "$os" in
  MINGW*|MSYS*|CYGWIN*) say_ok "Windows (Git Bash)";;
  Linux*)               say_ok "Linux";;
  *)                    say_warn "Неизвестная ОС: $os";;
esac

# 2. Оперативная память (ГБ)
mem_gb=""
if [ -r /proc/meminfo ]; then
  mem_gb=$(awk '/MemTotal/ {printf "%d", $2/1024/1024}' /proc/meminfo)
elif command -v powershell.exe >/dev/null 2>&1; then
  mem_gb=$(powershell.exe -NoProfile -Command \
    "[math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory/1GB)" 2>/dev/null | tr -d '\r')
fi
if [ -n "$mem_gb" ] && [ "$mem_gb" -ge 8 ] 2>/dev/null; then
  say_ok "ОЗУ: ${mem_gb} ГБ (рекомендуется 8 ГБ и более)"
elif [ -n "$mem_gb" ] && [ "$mem_gb" -ge 4 ] 2>/dev/null; then
  say_warn "ОЗУ: ${mem_gb} ГБ (минимум 4 ГБ, рекомендуется 8)"
else
  say_warn "Не удалось определить объём ОЗУ или он меньше 4 ГБ"
fi

# 3. Свободное место на диске (ГБ)
free_gb=$(df -k . 2>/dev/null | awk 'NR==2 {printf "%d", $4/1024/1024}')
if [ -n "${free_gb:-}" ] && [ "$free_gb" -ge 5 ]; then
  say_ok "Свободно на диске: ${free_gb} ГБ (нужно не менее 5 ГБ)"
else
  say_warn "Свободного места меньше 5 ГБ или не удалось определить (${free_gb:-?} ГБ)"
fi

# 4. Git
if command -v git >/dev/null 2>&1; then
  say_ok "$(git --version)"
else
  say_warn "Git не найден"
fi

# 5. FreeCAD (консольная версия)
fc=""
for c in FreeCADCmd freecadcmd FreeCAD.AppImage; do
  if command -v "$c" >/dev/null 2>&1; then fc="$c"; break; fi
done
if [ -z "$fc" ]; then
  for d in "/c/Program Files"/FreeCAD*/bin/FreeCADCmd.exe; do
    [ -x "$d" ] && fc="$d" && break
  done
fi
if [ -n "$fc" ]; then
  say_ok "FreeCAD найден: $fc"
  "$fc" --version 2>/dev/null | head -n 3
else
  say_warn "FreeCAD не найден (проверьте версию вручную: Справка → О FreeCAD)"
fi

echo "== Итог: OK=$ok, предупреждений=$warn =="
[ "$warn" -eq 0 ]

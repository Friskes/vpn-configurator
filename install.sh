#!/usr/bin/env bash
# Универсальный скрипт установки VPN Configurator для Linux
set -e

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DESKTOP_DIR="$HOME/.local/share/applications"
DESKTOP_FILE="$DESKTOP_DIR/vpn-configurator.desktop"

echo "=== Установка VPN Configurator ==="

# --- 1. Определение пакетного менеджера и установка системных зависимостей ---
install_deps() {
    echo "--> Проверка и установка системных зависимостей..."

    if command -v pacman &> /dev/null; then
        echo "Обнаружен Arch Linux (pacman)."
        sudo pacman -S --needed --noconfirm python tk kdialog ttf-dejavu noto-fonts
    elif command -v apt-get &> /dev/null; then
        echo "Обнаружен Debian/Ubuntu (apt)."
        sudo apt-get update
        sudo apt-get install -y python3 python3-tk python3-venv kdialog zenity fonts-noto-core
    elif command -v dnf &> /dev/null; then
        echo "Обнаружен Fedora (dnf)."
        sudo dnf install -y python3 python3-tkinter kdialog zenity google-noto-sans-fonts
    elif command -v zypper &> /dev/null; then
        echo "Обнаружен openSUSE (zypper)."
        sudo zypper install -y python3 python3-tk kdialog zenity noto-sans-fonts
    else
        echo "⚠️  Не удалось определить пакетный менеджер."
        echo "Пожалуйста, убедитесь, что у вас установлены: python3, python3-tk (или python3-tkinter), kdialog или zenity и шрифты Noto Sans."
    fi
}

# --- 2. Установка uv (если его нет) ---
install_uv() {
    if ! command -v uv &> /dev/null && [ ! -x "$HOME/.local/bin/uv" ]; then
        echo "--> uv не найден. Устанавливаем через официальный скрипт..."
        curl -LsSf https://astral.sh/uv/install.sh | sh
    else
        echo "--> uv уже установлен."
    fi
    export PATH="$HOME/.local/bin:$PATH"
}

install_deps
install_uv

# --- 3. Установка Python-зависимостей на базе СИСТЕМНОГО Python ---
echo "--> Синхронизация Python-окружения..."
cd "$APP_DIR"

if [ -x "/usr/bin/python3" ]; then
    SYS_PYTHON="/usr/bin/python3"
else
    SYS_PYTHON="$(command -v python3)"
fi

rm -rf "$APP_DIR/.venv"
uv sync --python "$SYS_PYTHON"

# --- 4. Определение безопасной UTF-8 локали для запуска ---
if locale -a 2>/dev/null | grep -qiE '^ru_RU\.utf-?8$'; then
    EXEC_PREFIX="env LC_ALL=ru_RU.UTF-8 LANG=ru_RU.UTF-8 "
elif locale -a 2>/dev/null | grep -qiE '^C\.utf-?8$'; then
    EXEC_PREFIX="env LC_ALL=C.UTF-8 LANG=C.UTF-8 "
else
    EXEC_PREFIX=""
fi

# --- 5. Создание ярлыка ---
echo "--> Создание ярлыка в меню приложений..."
mkdir -p "$DESKTOP_DIR"

cat > "$DESKTOP_FILE" <<DESKTOP_EOF
[Desktop Entry]
Name=VPN Configurator
Name[ru]=VPN Конфигуратор
Comment=Split tunneling for WireGuard
Comment[ru]=Настройка раздельного туннелирования для WireGuard
Path=$APP_DIR
Exec=${EXEC_PREFIX}"$APP_DIR/.venv/bin/python" "$APP_DIR/vpn_configurator.py"
Icon=network-vpn
Terminal=false
Type=Application
Categories=Network;Utility;
StartupWMClass=VPN Configurator
DESKTOP_EOF

chmod +x "$DESKTOP_FILE"

# --- 6. Обновление кэша меню ---
echo "--> Обновление кэша меню..."
if command -v kbuildsycoca6 &> /dev/null; then kbuildsycoca6 2>/dev/null || true
elif command -v kbuildsycoca5 &> /dev/null; then kbuildsycoca5 2>/dev/null || true
fi

if command -v update-desktop-database &> /dev/null; then
    update-desktop-database "$DESKTOP_DIR" 2>/dev/null || true
fi

echo "=== Установка успешно завершена! ==="
echo "Программа доступна в меню приложений."

#!/bin/bash

# --- Color Definitions ---
RESET='\033[0m'
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'

# --- Variables ---
# Replaces Windows %~dp0 to get the script's current directory accurately
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"
SETTINGS_FILE="${SCRIPT_DIR}/ytdownloader.settings"
COOKIES_PARAM=""
HAS_FFMPEG=0
YTDLP=""
FFMPEG=""
URL=""

# --- Functions ---

theend() {
    echo -e "\nDownload completed.\n"
    echo "you can find your download youtube videos in:"
    echo -e "${CYAN}${SCRIPT_DIR}/download folder${RESET}\n"
    read -n 1 -s -r -p "press any key to close this script..."
    echo ""
    exit 0
}

ListFormats() {
    echo -e "\nListing available formats for $URL"
    echo "==================================="
    echo -e "\n"
    
    if [[ -n "$COOKIES_PARAM" ]]; then
        "$YTDLP" --cookies "$COOKIES_PARAM" -F "$URL"
    else
        "$YTDLP" -F "$URL"
    fi
}

DownloadWithThumbnail() {
    ListFormats
    echo -e "\n\n\nEnter the format code to download.\n"
    echo -e "how to use: ${GREEN}[VIDEO FORMAT NUMBER]${RESET}+${GREEN}[AUDIO FORMAT NUMBER]${RESET} "
    echo -e "for example: ${GREEN}298+140${RESET}\n"
    read -p "the format code: " format
    
    echo -e "\ndownloading with thumbnail...\n"
    if [[ -n "$COOKIES_PARAM" ]]; then
        "$YTDLP" --cookies "$COOKIES_PARAM" -f "$format" --embed-thumbnail "$URL"
    else
        "$YTDLP" -f "$format" --embed-thumbnail "$URL"
    fi
    theend
}

DownloadWithoutThumbnail() {
    ListFormats
    echo -e "\n\n\nEnter the format code to download.\n"
    echo -e "how to use: ${GREEN}[VIDEO FORMAT NUMBER]${RESET}+${GREEN}[AUDIO FORMAT NUMBER]${RESET} "
    echo -e "for example: ${GREEN}298+140${RESET}\n"
    read -p "the format code: " format
    
    echo -e "\ndownloading...\n"
    if [[ -n "$COOKIES_PARAM" ]]; then
        "$YTDLP" --cookies "$COOKIES_PARAM" -f "$format" "$URL"
    else
        "$YTDLP" -f "$format" "$URL"
    fi
    theend
}

enableCookies() {
    clear
    echo "enter the path to your cookies file."
    echo 'note: make sure you use quotations for your cookiesfile path. for example: "/home/user/cookies.txt"'
    echo ""
    echo 'type "back"/"b" to go back.'
    read -p "> " cookie_path

    # Check for back command
    if [[ "${cookie_path,,}" == "back" || "${cookie_path,,}" == "b" ]]; then
        cookiesMenu
        return
    fi

    # Native Bash regex to validate that input starts and ends with double quotes (replaces temp file & findstr)
    if [[ ! "$cookie_path" =~ ^\".*\"$ ]]; then
        echo -e "\nerror: your path must start and end with a quotation mark."
        read -n 1 -s -r -p "Press any key to continue..."
        enableCookies
        return
    fi

    echo "cookiesPath=$cookie_path" > "$SETTINGS_FILE"
    echo -e "\nsettings saved successfully."
    read -n 1 -s -r -p "Press any key to continue..."
    cookiesMenu
}

changeCookies() {
    if [[ ! -f "$SETTINGS_FILE" ]]; then
        echo -e "\nsettings file not found. enable cookies first."
        read -n 1 -s -r -p "Press any key to continue..."
        cookiesMenu
        return
    fi
    # Opens default terminal editor (nano, vim, etc.) replacing Windows notepad
    ${EDITOR:-nano} "$SETTINGS_FILE"
    cookiesMenu
}

disableCookies() {
    if [[ ! -f "$SETTINGS_FILE" ]]; then
        echo -e "\nsettings file not found. cookies are already disabled."
        read -n 1 -s -r -p "Press any key to continue..."
        cookiesMenu
        return
    fi
    echo ""
    read -p "do you want to disable cookies? [Y / N]: " confirm
    if [[ "${confirm,,}" == "y" ]]; then
        rm -f "$SETTINGS_FILE"
        echo -e "\ncookies disabled. settings file deleted."
        read -n 1 -s -r -p "Press any key to continue..."
    fi
    cookiesMenu
}

cookiesMenu() {
    clear
    echo "cookies settings"
    echo "A) enable cookies"
    echo "S) change cookies file path"
    echo "D) disable cookies"
    echo "W) exit"
    echo ""
    read -n 1 -p "press letter keys on the menu to choose: " choice
    echo ""
    
    # Process menu selection (,, forces lowercase in Bash 4+)
    case "${choice,,}" in
        a) enableCookies ;;
        s) changeCookies ;;
        d) disableCookies ;;
        w) exit 0 ;;
        *) cookiesMenu ;;
    esac
}

mainFlow() {
    # 1. Load cookie settings if file exists
    if [[ -f "$SETTINGS_FILE" ]]; then
        while IFS='=' read -r key value; do
            if [[ "$key" == "cookiesPath" ]]; then
                # Strip the quotes we enforced earlier so yt-dlp reads the raw path cleanly
                COOKIES_PARAM=$(echo "$value" | sed 's/^"//;s/"$//')
            fi
        done < "$SETTINGS_FILE"
    fi

    # 2. Check yt-dlp dependencies (Replaces 'where' with 'command -v')
    if [[ -f "${SCRIPT_DIR}/yt-dlp" ]]; then
        YTDLP="${SCRIPT_DIR}/yt-dlp"
    elif command -v yt-dlp >/dev/null 2>&1; then
        YTDLP="yt-dlp"
    else
        echo ""
        echo "Error: yt-dlp not found!"
        echo "Make sure yt-dlp is in the same folder OR added to PATH."
        read -n 1 -s -r -p "Press any key to exit..."
        echo ""
        exit 1
    fi

    # 3. Check ffmpeg dependencies
    if [[ -f "${SCRIPT_DIR}/ffmpeg" ]]; then
        FFMPEG="${SCRIPT_DIR}/ffmpeg"
        HAS_FFMPEG=1
    elif command -v ffmpeg >/dev/null 2>&1; then
        FFMPEG="ffmpeg"
        HAS_FFMPEG=1
    else
        echo -e "\nnote: ffmpeg not found.\n"
        echo "you can continue using this script to download youtube videos but you can't download"
        echo "youtube videos with thumbnail"
        echo ""
        echo "if you want to download youtube videos with thumbnail, install ffmpeg (e.g. sudo apt install ffmpeg)"
        echo "and put ffmpeg in the same folder as this script OR added to the PATH variable"
    fi

    # 4. Handle Directory and CD into it
    DL_DIR="${SCRIPT_DIR}/download folder"
    if [[ ! -d "$DL_DIR" ]]; then
        mkdir -p "$DL_DIR"
    fi
    cd "$DL_DIR" || exit 1

    # 5. Inputs
    echo -e "\n\n====================================="
    echo "  piepod - youtube video downloader"
    echo "====================================="
    echo ""
    read -p "the youtube video URL you want to download: " URL

    # 6. Thumbnail Choice logic (Replaces CHOICE and PowerShell color formatting)
    echo -e "\n\nChoose an option:\n"
    if [[ "$HAS_FFMPEG" == "1" ]]; then
        echo -e "[1] Download video ${YELLOW}with${RESET} thumbnail"
        echo -e "[2] Download video ${RED}without${RESET} thumbnail\n\n"
        read -p "Enter your choice (1 or 2): " choice
        
        if [[ "$choice" == "1" ]]; then
            DownloadWithThumbnail
        elif [[ "$choice" == "2" ]]; then
            DownloadWithoutThumbnail
        else
            echo "Invalid choice. Exiting."
            exit 1
        fi
    else
        echo -e "[1] Download video ${YELLOW}with${RESET} thumbnail ${RED}(unavailable)${RESET}"
        echo -e "[2] Download video ${RED}without${RESET} thumbnail\n\n"
        echo "WARNING: since you don't have ffmpeg put in the same folder as this script OR added to the environment PATH variable then you cannot download youtube videos with thumbnail."
        echo ""
        echo -e "you can install ffmpeg via your linux package manager: ${CYAN}sudo apt install ffmpeg${RESET}\n\n"
        
        read -p "Enter your choice (only 2 is available): " choice
        if [[ "$choice" == "2" ]]; then
            DownloadWithoutThumbnail
        else
            echo "Invalid choice. Exiting."
            exit 1
        fi
    fi
}

# --- Script Entry Point ---
clear
if [[ "${1,,}" == "--cookies" || "${1,,}" == "-c" ]]; then
    cookiesMenu
else
    mainFlow
fi
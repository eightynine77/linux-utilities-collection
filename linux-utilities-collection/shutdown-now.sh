#!/bin/bash

# this script shuts down your system
# NOTE: you must use a linux distro that supports systemctl or have systemctl installed

# you can also run this script from a .desktop file by using this command for the Exec:
# Exec=/linux_programs/terminal_programs/shutdown-now.sh
# add it like this: 
# [Desktop Entry]
# Version=1.0
# Type=Application
# Name=shutdown
# Comment=Power off the computer
# Exec=/linux_programs/terminal_programs/shutdown-now.sh
# Icon=system-shutdown
# Terminal=true
# Categories=System;

while true; do
    echo shutdown menu
    echo ""
    echo ""
    echo "[a] shutdown"
    echo "[s] restart"
    echo "[d] sleep"
    echo "[f] cancel"
    echo -n "> "
    IFS= read -n1 choice
    echo

    case "$choice" in
        a|A|' ') 
echo shutting down system...
systemctl poweroff
break 
;;  
        s|S) 
echo restarting system...
systemctl reboot
break 
;; 
d|D) 
echo 'putting the system into sleep/suspend...'
systemctl suspend
break 
;; 
        f|F) break ;;     
        *) 
echo "invalid choice"
continue 
;;    
    esac
done

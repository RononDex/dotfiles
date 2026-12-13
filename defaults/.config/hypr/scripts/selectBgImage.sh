#!/bin/bash

wallpapersDir="${HOME}/wallpapers/"
backgroundImage=$(find "$wallpapersDir" -type f | shuf -n 1) # select random backgroundImage
mkdir -p ~/.cache/wal
printf '%s\n' "$backgroundImage" >~/.cache/wal/bgImage

wallust run "$backgroundImage" -s
awww img "$backgroundImage" --transition-type wipe --transition-angle 30 --transition-fps 60
kill -SIGUSR1 $(pgrep kitty)

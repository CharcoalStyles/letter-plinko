#!/bin/bash
# CI: writes the licensed fonts (kept out of the repo) into assets/fonts from base64 secrets.
# A missing secret just skips that font, and the game falls back to Flixel's default font.
set -e
mkdir -p assets/fonts
if [ -n "$HEARTH_GRAND" ]; then echo "$HEARTH_GRAND" | base64 -d > assets/fonts/PixelType-HearthGrand.ttf; fi
if [ -n "$HEARTH_BOLD_CUSTOM" ]; then echo "$HEARTH_BOLD_CUSTOM" | base64 -d > assets/fonts/PixelType-HearthBold-Custom.ttf; fi

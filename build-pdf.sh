#!/usr/bin/env bash
# Build script for character-sheet.html -> character-sheet.pdf
# Supports Debian/Ubuntu (apt), Arch (pacman), and Fedora/RHEL (dnf).
set -e

echo "== 1. Install system libraries WeasyPrint needs (Pango, Cairo, GDK-Pixbuf) =="

if command -v pacman >/dev/null 2>&1; then
    echo "   Detected Arch (pacman)"
    sudo pacman -Sy --needed --noconfirm \
        pango cairo gdk-pixbuf2 libffi shared-mime-info \
        ttf-dejavu poppler python-pip

elif command -v apt-get >/dev/null 2>&1; then
    echo "   Detected Debian/Ubuntu (apt)"
    sudo apt-get update
    sudo apt-get install -y \
        libpango-1.0-0 libpangocairo-1.0-0 libcairo2 \
        libgdk-pixbuf2.0-0 libffi-dev shared-mime-info \
        fonts-dejavu-core poppler-utils

elif command -v dnf >/dev/null 2>&1; then
    echo "   Detected Fedora/RHEL (dnf)"
    sudo dnf install -y \
        pango cairo gdk-pixbuf2 libffi-devel shared-mime-info \
        dejavu-sans-fonts poppler-utils

else
    echo "   No supported package manager found (apt/pacman/dnf)."
    echo "   Install Pango, Cairo, GDK-Pixbuf, libffi, shared-mime-info, and"
    echo "   poppler-utils manually, then re-run this script."
    exit 1
fi

echo "== 2. Install Python packages =="
pip install --break-system-packages weasyprint fonttools

echo "== 3. Download fonts (Cinzel + Spectral, from Google Fonts' GitHub mirror) =="
mkdir -p fonts
cd fonts

curl -sL -o Cinzel-Variable.ttf \
  "https://raw.githubusercontent.com/google/fonts/main/ofl/cinzel/Cinzel%5Bwght%5D.ttf"

for w in Regular Bold Italic Medium SemiBold; do
  curl -sL -o "Spectral-${w}.ttf" \
    "https://raw.githubusercontent.com/google/fonts/main/ofl/spectral/Spectral-${w}.ttf"
done

echo "== 4. Cinzel ships only as a variable font (weight axis). =="
echo "==    WeasyPrint needs static weight instances, so extract them: =="
python3 - <<'PY'
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.ttLib import TTFont

for weight, name in [(400, "Regular"), (700, "Bold"), (900, "Black")]:
    f = TTFont("Cinzel-Variable.ttf")
    inst = instantiateVariableFont(f, {"wght": weight})
    inst.save(f"Cinzel-{name}.ttf")
    print(f"saved Cinzel-{name}.ttf")
PY

cd ..
echo "Fonts ready in ./fonts/"

echo "== 5. Convert HTML -> PDF =="
python3 -m weasyprint character-sheet.html character-sheet.pdf

echo "== 6. (Optional) Rasterize pages to PNG for a quick visual check =="
# requires poppler-utils/poppler (installed above)
pdftoppm -png -r 150 character-sheet.pdf preview

echo "Done. Output: character-sheet.pdf"

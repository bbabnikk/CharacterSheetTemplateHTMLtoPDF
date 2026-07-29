# Character Sheet Template
Simple single file html template and one click script

# Source Files

Three files:
- `character-sheet.html` — the full HTML/CSS source (self-contained, one file)
- `build-pdf.sh` — installs dependencies, fetches fonts, converts HTML → PDF
- `fonts/` — you'll create this by running the script
The PDF is built by rendering the HTML/CSS with **WeasyPrint** (a Python library that
converts HTML+CSS directly to PDF — no headless browser involved). It reads the same
`@font-face` rules a browser would, so the fonts have to be sitting next to the HTML
file (or installed system-wide) before conversion.

## Quick start

```bash
chmod +x build-pdf.sh
./build-pdf.sh
```

That does everything: installs WeasyPrint and its system libraries, downloads the two
font families, generates the specific font files the CSS references, and runs the
conversion. Output is `character-sheet.pdf`, note that it installs fontools and weasyprint to system python if that's your default pip.

## Fonts used

The `fonts/` folder in this repo already contains the exact files referenced by
the CSS, so `character-sheet.html` will convert correctly as-is. The links and steps
below are for reproducing them from scratch (e.g. if you want the original variable-font source).

| Role | Font | Google Fonts page | Source used |
|---|---|---|---|
| Display / headers | **Cinzel** | https://fonts.google.com/specimen/Cinzel | https://github.com/google/fonts/tree/main/ofl/cinzel |
| Body / data | **Spectral** | https://fonts.google.com/specimen/Spectral | https://github.com/google/fonts/tree/main/ofl/spectral |

Both are open-source (OFL-licensed) and free to use/embed.

**Note on Cinzel:** Google Fonts only distributes it as a *variable* font (a single
file with a weight axis), but WeasyPrint wants static weight files. `build-pdf.sh`
downloads the variable font and uses `fonttools` to carve out Regular/Bold/Black
instances from it. Spectral ships as normal static files, so no extra step is needed
there.

## Manual installation (if you don't want to run the script, or you're on windows and don't want to use wsl, noting that I haevn't and won't be adjusting these commands for pwoershell)

**1. Download the files**

```bash
mkdir fonts && cd fonts
curl -LO "https://raw.githubusercontent.com/google/fonts/main/ofl/cinzel/Cinzel%5Bwght%5D.ttf"
curl -LO "https://raw.githubusercontent.com/google/fonts/main/ofl/spectral/Spectral-Regular.ttf"
curl -LO "https://raw.githubusercontent.com/google/fonts/main/ofl/spectral/Spectral-Bold.ttf"
curl -LO "https://raw.githubusercontent.com/google/fonts/main/ofl/spectral/Spectral-Italic.ttf"
curl -LO "https://raw.githubusercontent.com/google/fonts/main/ofl/spectral/Spectral-Medium.ttf"
curl -LO "https://raw.githubusercontent.com/google/fonts/main/ofl/spectral/Spectral-SemiBold.ttf"
```

**2. Extract static weights from the Cinzel variable font**

```bash
pip install fonttools
python3 -c "
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.ttLib import TTFont
for weight, name in [(400,'Regular'),(700,'Bold'),(900,'Black')]:
    f = TTFont('Cinzel[wght].ttf')
    instantiateVariableFont(f, {'wght': weight}).save(f'Cinzel-{name}.ttf')
"
```

**3. Install the fonts system-wide (so any app can use them, not just this HTML file)**

```bash
sudo mkdir -p /usr/share/fonts/truetype/custom
sudo cp fonts/*.ttf /usr/share/fonts/truetype/custom/
sudo fc-cache -f
```

Or per-user, no sudo needed:

```bash
mkdir -p ~/.local/share/fonts
cp fonts/*.ttf ~/.local/share/fonts/
fc-cache -f
```

Verify they're registered:

```bash
fc-list | grep -i "cinzel\|spectral"
```

> The HTML's `@font-face` rules point at `fonts/*.ttf` with a **relative path**, so as
> long as the `fonts/` folder sits next to `character-sheet.html`, system installation
> isn't actually required for WeasyPrint — the relative path resolves on its own. The
> system-install step above is only useful if you want these fonts available to *other*
> apps too.

## Converting HTML → PDF

The actual conversion is one line, once WeasyPrint is installed:

```bash
pip install weasyprint
python3 -m weasyprint character-sheet.html character-sheet.pdf
```

WeasyPrint needs a few system graphics libraries (Pango, Cairo, GDK-Pixbuf) to render
text and shapes — `build-pdf.sh` installs these via `apt` `pacman` or `dnf`, 

## Notes on the HTML itself

- Two `<div class="page">` blocks, one per side, each fixed to `8.5in × 11in`
  (US Letter) with `page-break-after: always` on the first.
- All colors/fonts are set directly in a single `<style>` block — no external CSS.
- Checkboxes, ruled lines, and blank fill-in fields are plain CSS (bordered `<span>`s),
  not form fields — this is meant to be printed and written on by hand, not filled in
  as a PDF form.
- If you resize or reflow content, double-check the page count afterward
  (`pdfinfo character-sheet.pdf | grep Pages` or `qpdf --show-npages character-sheet.pdf`).
  WeasyPrint's flex-layout page-breaking gets unpredictable near the page-height limit. Small content changes near the bottom of either page
  are worth a re-check rather than assuming they'll just flow gracefully.

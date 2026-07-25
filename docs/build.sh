#!/usr/bin/env bash
#
# Regenerate the shareable design PDFs under docs/ for the v1.0
# pico6809 project:
#
#   pico6809-schematic.pdf     Multi-sheet schematic PDF
#   pico6809-pcb.pdf           Layer-plot PDF, one page per layer
#   pico6809-pcb-front.pdf     Front-side composite: Edge.Cuts, Margin,
#                              In1.Cu (visible under F.Cu voids), F.Cu,
#                              F.Mask, F.Paste, F.Silkscreen, F.Adhesive
#   pico6809-pcb-back.pdf      Back-side composite (mirrored so
#                              silkscreen reads correctly), B.* + In2.Cu
#   pico6809-pcb-fab.pdf       Front-side fabrication view:
#                              Edge.Cuts, F.Silkscreen, F.Courtyard,
#                              F.Fab (drill marks via --drill-shape-opt)
#
# Usage: run from anywhere.
#   ./docs/build.sh
#
# Assumes KiCad 10 installed at the default macOS path.  Override with
# KICAD_CLI=/path/to/kicad-cli ./docs/build.sh
#

set -euo pipefail

KICAD_CLI="${KICAD_CLI:-/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli}"

DOCS=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$DOCS/.." && pwd)

# 4-layer stack.
LAYERS="F.Cu,In1.Cu,In2.Cu,B.Cu,F.Silkscreen,B.Silkscreen,F.Mask,B.Mask,F.Paste,B.Paste,Edge.Cuts"

# Layer subsets for the front, back, and fab composite views.
LAYERS_FRONT="Edge.Cuts,Margin,In1.Cu,F.Cu,F.Mask,F.Paste,F.Silkscreen,F.Adhesive"
LAYERS_BACK="Edge.Cuts,Margin,In2.Cu,B.Cu,B.Mask,B.Paste,B.Silkscreen,B.Adhesive"
LAYERS_FAB="Edge.Cuts,F.Silkscreen,F.Courtyard,F.Fab"

# export_project <sch_file> <pcb_file> <output_basename>
export_project() {
    local sch="$1" pcb="$2" base="$3"

    echo "==> $base: schematic PDF"
    "$KICAD_CLI" sch export pdf \
        --output "$DOCS/${base}-schematic.pdf" \
        "$sch"

    echo "==> $base: PCB layer plot PDF"
    "$KICAD_CLI" pcb export pdf \
        --output "$DOCS/${base}-pcb.pdf" \
        --layers "$LAYERS" \
        --mode-multipage \
        --include-border-title \
        "$pcb"

    echo "==> $base: PCB front view PDF"
    "$KICAD_CLI" pcb export pdf \
        --output "$DOCS/${base}-pcb-front.pdf" \
        --layers "$LAYERS_FRONT" \
        --mode-single \
        --drill-shape-opt 2 \
        --subtract-soldermask \
        "$pcb"

    echo "==> $base: PCB back view PDF (mirrored)"
    "$KICAD_CLI" pcb export pdf \
        --output "$DOCS/${base}-pcb-back.pdf" \
        --layers "$LAYERS_BACK" \
        --mode-single \
        --mirror \
        --drill-shape-opt 2 \
        --subtract-soldermask \
        "$pcb"

    echo "==> $base: PCB front Fab view PDF"
    "$KICAD_CLI" pcb export pdf \
        --output "$DOCS/${base}-pcb-fab.pdf" \
        --layers "$LAYERS_FAB" \
        --mode-single \
        "$pcb"
}

export_project \
    "$ROOT/pico6809.kicad_sch" \
    "$ROOT/pico6809.kicad_pcb" \
    "pico6809"

echo
echo "Done.  Artefacts in $DOCS:"
(cd "$DOCS" && ls -lh *.pdf 2>/dev/null | awk '{ printf "  %-38s %s\n", $NF, $5 }')

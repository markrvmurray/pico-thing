#!/usr/bin/env bash
#
# Regenerate the shareable project artefacts under docs/:
#
#   <name>-schematic.pdf     Multi-sheet schematic PDF
#   <name>-pcb.pdf           Layer-plot PDF, one page per layer
#   <name>-pcb-front.pdf     Front-side composite: Edge.Cuts, Margin,
#                            In1.Cu (visible under F.Cu voids), F.Cu,
#                            F.Mask, F.Paste, F.Silkscreen, F.Adhesive
#   <name>-pcb-back.pdf      Back-side composite (mirrored so silkscreen
#                            reads correctly), B.* + In2.Cu equivalents
#   <name>-pcb-fab.pdf       Front-side fabrication view: Edge.Cuts,
#                            F.Silkscreen, F.Courtyard, F.Fab (drill
#                            marks appear via --drill-shape-opt default)
#   <name>-bom.csv           Flat CSV BOM, grouped by Value+Footprint,
#                            DNPs marked (not excluded)
#   <name>-gerbers.zip       Gerbers + Excellon drill files (+ drill map)
#
# for both the main pico-thing project and the mezzanine sub-project.
#
# Also rebuilds hand-authored LaTeX documents (dat-mmu.pdf) via three
# pdflatex passes so table-of-contents / cross-references settle.
#
# Usage: run from anywhere.
#   ./docs/build.sh
#
# Assumes KiCad 10 installed at the default macOS path.  Override with
# KICAD_CLI=/path/to/kicad-cli ./docs/build.sh
#

set -euo pipefail

KICAD_CLI="${KICAD_CLI:-/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli}"
PDFLATEX="${PDFLATEX:-pdflatex}"

DOCS=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$DOCS/.." && pwd)

# Both boards are 4-layer with the same stack.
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

    echo "==> $base: BOM CSV"
    "$KICAD_CLI" sch export bom \
        --output "$DOCS/${base}-bom.csv" \
        --group-by "Value,Footprint" \
        "$sch"

    echo "==> $base: Gerbers + drill"
    local tmp
    tmp=$(mktemp -d "$DOCS/.${base}-gerbers.XXXXXX")

    "$KICAD_CLI" pcb export gerbers \
        --output "$tmp/" \
        --layers "$LAYERS" \
        "$pcb"

    "$KICAD_CLI" pcb export drill \
        --output "$tmp/" \
        --format excellon \
        --excellon-units mm \
        --generate-map \
        "$pcb"

    rm -f "$DOCS/${base}-gerbers.zip"
    (cd "$tmp" && zip -qr "$DOCS/${base}-gerbers.zip" .)
    rm -rf "$tmp"
}

export_project \
    "$ROOT/pico-thing.kicad_sch" \
    "$ROOT/pico-thing.kicad_pcb" \
    "pico-thing"

export_project \
    "$ROOT/mezzanine/mezzanine.kicad_sch" \
    "$ROOT/mezzanine/mezzanine.kicad_pcb" \
    "mezzanine"

# build_latex <basename>   e.g. build_latex dat-mmu
# Runs pdflatex three times so ToC / cross-references converge,
# then cleans the intermediate auxiliary files.
build_latex() {
    local base="$1"

    echo "==> $base: LaTeX (3 pdflatex passes)"
    (cd "$DOCS" && \
        "$PDFLATEX" -interaction=nonstopmode -halt-on-error "${base}.tex" >/dev/null && \
        "$PDFLATEX" -interaction=nonstopmode -halt-on-error "${base}.tex" >/dev/null && \
        "$PDFLATEX" -interaction=nonstopmode -halt-on-error "${base}.tex" >/dev/null)
    (cd "$DOCS" && rm -f \
        "${base}.aux" "${base}.log" "${base}.out" \
        "${base}.toc" "${base}.lof" "${base}.lot")
}

build_latex "dat-mmu"

echo
echo "Done.  Artefacts in $DOCS:"
(cd "$DOCS" && ls -lh *.pdf *.zip 2>/dev/null | awk '{ printf "  %-38s %s\n", $NF, $5 }')

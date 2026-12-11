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
#   <name>-bom.csv           Flat CSV BOM with sourcing columns, grouped
#                            by Value+Footprint+MPN, DNPs marked (not
#                            excluded)
#   <name>-bom-jlcpcb.csv    JLCPCB assembly BOM: SMD parts only (mount
#                            type read from the board), DNPs and solder
#                            jumpers excluded.  Omitted for a board with
#                            no SMD parts.
#   <name>-cpl-jlcpcb.csv    Matching JLCPCB placement (CPL) file, same
#                            designators as the BOM above
#   <name>-gerbers.zip       Gerbers + Excellon drill files (+ drill map)
#
# for both the main pico-thing project and the mezzanine sub-project.
#
# Also rebuilds hand-authored LaTeX documents (dat-mmu.pdf) via three
# pdflatex passes so table-of-contents / cross-references settle.
#
# First of all, runs the test vectors in GAL/*.si against each GAL, and
# stops if any vector fails.  Nothing in GAL/ is written.
#
# Usage: run from anywhere.
#   ./docs/build.sh
#
# Assumes KiCad 10 installed at the default macOS path, python3 on PATH,
# and LinCUPL's cupl and csim on PATH.  Override with
# KICAD_CLI=/path/to/kicad-cli PYTHON=/path/to/python3 CUPL=/path/to/cupl
# CSIM=/path/to/csim ./docs/build.sh
#

set -euo pipefail

KICAD_CLI="${KICAD_CLI:-/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli}"
PDFLATEX="${PDFLATEX:-pdflatex}"
PYTHON="${PYTHON:-python3}"
CUPL="${CUPL:-cupl}"
CSIM="${CSIM:-csim}"

command -v "$PYTHON" >/dev/null 2>&1 || {
    echo "error: $PYTHON not found - needed to build the JLCPCB SMT BOM." >&2
    echo "       Override with PYTHON=/path/to/python3 ./docs/build.sh" >&2
    exit 1
}

for tool in "$CUPL" "$CSIM"; do
    command -v "$tool" >/dev/null 2>&1 || {
        echo "error: $tool not found - LinCUPL's cupl and csim run the GAL" >&2
        echo "       test vectors.  Override with CUPL=/path/to/cupl" >&2
        echo "       CSIM=/path/to/csim ./docs/build.sh" >&2
        exit 1
    }
done

DOCS=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$DOCS/.." && pwd)

# test_gals
#
# Runs each GAL/<name>.si twice: against the design compiled from
# <name>.PLD, and with csim -f against the fuse map in <name>.jed, which
# is what gets programmed into the part.  The first catches a source
# change that breaks the vectors; the second a .jed that was not rebuilt
# after one.  Everything runs in a scratch directory, so the committed
# .jed and .doc files (built with WinCUPL) are never overwritten.
test_gals() {
    local gal="$ROOT/GAL" tmp si name failed=0
    tmp=$(mktemp -d "${TMPDIR:-/tmp}/gal-test.XXXXXX")

    for si in "$gal"/*.si; do
        name=$(basename "$si" .si)
        echo "==> $name: test vectors"
        mkdir "$tmp/$name" "$tmp/$name/jed"
        cp "$gal/$name.PLD" "$si" "$tmp/$name/"
        cp "$gal/$name.PLD" "$si" "$gal/$name.jed" "$tmp/$name/jed/"

        if ! (cd "$tmp/$name" && "$CUPL" -ja "$name.PLD" >cupl.log 2>&1); then
            echo "    error: $name.PLD does not compile:" >&2
            sed 's/^/    /' "$tmp/$name/cupl.log" >&2
            failed=1
            continue
        fi

        # csim exits 1 when a vector fails; its listing marks each
        # failing output with ^ and a "user expected" line beneath it.
        # csim -f takes the signal names from the .PLD beside the .jed.
        local ok=1 dir file flag
        for file in PLD jed; do
            if [ "$file" = PLD ]; then dir="$tmp/$name"; flag=""
            else dir="$tmp/$name/jed"; flag="-f"; fi
            (cd "$dir" && "$CSIM" $flag "$name" >csim.log 2>&1) && continue
            echo "    error: vectors fail against $name.$file:" >&2
            grep -B2 -A2 'user expected\|\[00[0-9][0-9]sa\]' "$dir/csim.log" \
                | sed 's/^/    /' >&2
            ok=0
            failed=1
        done
        if [ "$ok" -eq 1 ]; then
            echo "    $(grep -c '^[0-9][0-9]*:' "$tmp/$name/csim.log")" \
                "vectors pass against the .PLD and the .jed"
        fi
    done

    rm -rf "$tmp"
    if [ "$failed" -ne 0 ]; then
        echo "error: GAL test vectors failed" >&2
        return 1
    fi
}

test_gals

# KiCad's bundled fontconfig has Homebrew's /opt/homebrew/etc/fonts baked
# in as its config directory.  When the installed Homebrew fontconfig is
# newer than KiCad's, its conf.d files use syntax KiCad's copy rejects,
# and every kicad-cli call prints dozens of "Fontconfig warning" lines.
# Give kicad-cli a private config holding just the macOS font directories
# instead.  An FONTCONFIG_FILE already set in the environment wins.
if [ -z "${FONTCONFIG_FILE:-}" ]; then
    FONTCONFIG_FILE=$(mktemp "${TMPDIR:-/tmp}/kicad-fonts.XXXXXX")
    trap 'rm -f "$FONTCONFIG_FILE"' EXIT
    cat > "$FONTCONFIG_FILE" <<EOF
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <dir>/System/Library/Fonts</dir>
  <dir>/Library/Fonts</dir>
  <dir>$HOME/Library/Fonts</dir>
  <cachedir>$HOME/Library/Caches/kicad-cli-fontconfig</cachedir>
</fontconfig>
EOF
    export FONTCONFIG_FILE
fi

# Both boards are 4-layer with the same stack.
LAYERS="F.Cu,In1.Cu,In2.Cu,B.Cu,F.Silkscreen,B.Silkscreen,F.Mask,B.Mask,F.Paste,B.Paste,Edge.Cuts"

# Layer subsets for the front, back, and fab composite views.
LAYERS_FRONT="Edge.Cuts,Margin,In1.Cu,F.Cu,F.Mask,F.Paste,F.Silkscreen,F.Adhesive"
LAYERS_BACK="Edge.Cuts,Margin,In2.Cu,B.Cu,B.Mask,B.Paste,B.Silkscreen,B.Adhesive"
LAYERS_FAB="Edge.Cuts,F.Silkscreen,F.Courtyard,F.Fab"

# export_jlcpcb_bom <sch_file> <pcb_file> <output_basename>
#
# Writes <base>-bom-jlcpcb.csv and <base>-cpl-jlcpcb.csv: a JLCPCB
# assembly BOM and matching placement file covering only the parts the
# pick-and-place can actually fit.  Both are generated from one filtered
# list, so their designators cannot drift apart.
#
# The SMD set comes from the *board*, not the schematic -- kicad-cli's
# "pcb export pos --smd-only" reads each footprint's SMD attribute, which
# is the only authoritative record of mount type.  Solder jumpers are
# copper features rather than parts, so they carry no SMD attribute and
# fall out here; the explicit jumper filter below keeps that intentional
# rather than incidental.
#
# Columns follow JLCPCB's documented format (Comment, Designator,
# Footprint, LCSC Part #).  Quantity/MPN/Manufacturer trail them as
# ignored extras -- this project sources by MPN, so they are what makes
# the part matching step reviewable by hand.  The LCSC column comes from
# each symbol's LCSC field; a blank one leaves JLCPCB guessing from the
# description.
#
# A symbol whose Assembly field is "Hand" is an SMD part JLCPCB cannot
# source (U302: LCSC stocks no SOIC DS12885), so it is left off both
# files and fitted by hand with the through-hole parts.
export_jlcpcb_bom() {
    local sch="$1" pcb="$2" base="$3"

    echo "==> $base: JLCPCB SMT BOM + CPL"

    # Placement coordinates and the Gerbers must share an origin, or the
    # assembler puts every part in the wrong place.  Both are written
    # relative to the board's drill/place file origin, which must sit on
    # the board's lower-left corner (Place > Drill/Place File Origin).
    # KiCad leaves it out of the file until it is set; without it the
    # coordinates are page-relative, so a board with parts to place
    # stops here rather than get a CPL that looks plausible and places
    # nothing correctly.
    local tmp
    tmp=$(mktemp -d "$DOCS/.${base}-jlcpcb.XXXXXX")

    # Authoritative SMD list, straight off the board.
    "$KICAD_CLI" pcb export pos \
        --output "$tmp/pos.csv" \
        --format csv \
        --units mm \
        --side both \
        --smd-only \
        --exclude-dnp \
        --use-drill-file-origin \
        "$pcb"

    if [ "$(wc -l < "$tmp/pos.csv")" -gt 1 ] && ! grep -q '(aux_axis_origin ' "$pcb"; then
        echo "    error: $pcb has no drill/place file origin; set it on the" >&2
        echo "           board's lower-left corner before building JLCPCB files" >&2
        rm -rf "$tmp"
        return 1
    fi

    # One row per symbol, ungrouped, so the join below is by reference.
    "$KICAD_CLI" sch export bom \
        --output "$tmp/flat.csv" \
        --fields "Reference,Value,Footprint,MPN,Manufacturer,LCSC,Assembly" \
        --labels "Reference,Value,Footprint,MPN,Manufacturer,LCSC,Assembly" \
        --group-by "" \
        --ref-range-delimiter "" \
        --exclude-dnp \
        "$sch"

    local rc=0
    set +e
    "$PYTHON" - "$tmp/pos.csv" "$tmp/flat.csv" \
        "$DOCS/${base}-bom-jlcpcb.csv" "$DOCS/${base}-cpl-jlcpcb.csv" <<'PY'
import csv, re, sys, collections

pos_path, bom_path, out_bom, out_cpl = sys.argv[1:5]

# Footprints that are board features, not placeable parts.
NOT_A_PART = re.compile(r'jumper|testpoint|fiducial|mounting|heatsink', re.I)

# Packages where JLCPCB's pick-and-place convention differs from KiCad's.
# Not corrected automatically -- a wrong auto-rotation is worse than a
# prompt to eyeball it, and the right offset depends on the footprint's
# own pin-1 orientation.  See docs in the jlcpcb notes.
ROT_SUSPECT = re.compile(r'SOT-23|SOT-223|SOIC|SSOP|MSOP|QFN|DFN|SMA|SMB|SMC', re.I)

placements = []
with open(pos_path, newline='') as f:
    for row in csv.DictReader(f):
        if NOT_A_PART.search(row['Package']):
            continue
        placements.append(row)

parts = {}
with open(bom_path, newline='') as f:
    for row in csv.DictReader(f):
        parts[row['Reference']] = row

# The schematic writes values in BS 1852 form, where the unit letter is
# also the decimal point (m15 = 150 uF, 4k7 = 4.7 kOhm).  JLCPCB's part
# matcher does not read that, so the Comment column restates capacitor
# and resistor values in plain engineering notation, in ASCII: u for
# micro, and resistors as a bare number with k or M (4.7k, 270), the
# way JLCPCB's own catalogue writes them.  Anything that is not a
# recognisable R or C value passes through unchanged.
from decimal import Decimal
import unicodedata

BS1852 = re.compile(r'^(\d*)([pnuµmkMR]?)(\d*)$')
CAP = {'p': Decimal('1e-12'), 'n': Decimal('1e-9'), 'u': Decimal('1e-6'),
       'µ': Decimal('1e-6'), 'm': Decimal('1e-3')}
RES = {'': Decimal(1), 'R': Decimal(1), 'k': Decimal('1e3'), 'M': Decimal('1e6')}
CAP_UNITS = [(Decimal('1e-6'), 'uF'), (Decimal('1e-9'), 'nF'), (Decimal('1e-12'), 'pF')]
RES_UNITS = [(Decimal('1e6'), 'M'), (Decimal('1e3'), 'k'), (Decimal(1), '')]

# JLCPCB's BOM upload mangles anything outside ASCII, so every BOM cell
# goes through this (the CPL holds only designators and numbers): the unit symbols get ASCII spellings,
# and accented letters lose their accents (Würth -> Wurth).
ASCII_SPELLING = {'µ': 'u', 'μ': 'u', 'Ω': 'ohm', '°': 'deg', '±': '+/-'}

def ascii_only(cell):
    text = ''.join(ASCII_SPELLING.get(ch, ch) for ch in str(cell))
    return unicodedata.normalize('NFKD', text).encode('ascii', 'ignore').decode()

def plain_value(value, refs):
    m = BS1852.match(value.strip())
    if not m or not (m.group(1) or m.group(3)):
        return value
    kind = re.match(r'[A-Z]+', refs[0]).group(0)
    table, units = {'C': (CAP, CAP_UNITS),
                    'R': (RES, RES_UNITS), 'RN': (RES, RES_UNITS)}.get(kind, (None, None))
    if table is None or m.group(2) not in table:
        return value
    number = Decimal((m.group(1) or '0') + '.' + (m.group(3) or '0'))
    amount = number * table[m.group(2)]
    for scale, unit in units:
        if amount >= scale:
            break
    text = format((amount / scale).normalize(), 'f')
    return text + unit

def natural(ref):
    m = re.match(r'([^\d]*)(\d*)', ref)
    return (m.group(1), int(m.group(2) or 0))

placements.sort(key=lambda r: natural(r['Ref']))

groups, missing, by_hand = collections.OrderedDict(), [], []
for row in placements:
    p = parts.get(row['Ref'])
    if p is None:                       # symbol is excluded from the BOM
        missing.append(row['Ref'])
        continue
    if p['Assembly'].strip().lower() == 'hand':
        by_hand.append(row['Ref'])
        continue
    key = (p['Value'], p['Footprint'], p['MPN'], p['Manufacturer'], p['LCSC'])
    groups.setdefault(key, []).append(row['Ref'])

if missing:
    print('    warning: SMD footprints with no BOM entry: ' + ', '.join(missing),
          file=sys.stderr)
if by_hand:
    print('    hand-fitted SMD parts left off: ' + ', '.join(by_hand))

if not groups:
    print('    no SMD components - not writing a JLCPCB BOM/CPL')
    sys.exit(2)

placed = {r for refs in groups.values() for r in refs}

with open(out_bom, 'w', newline='') as f:
    w = csv.writer(f)
    w.writerow(['Comment', 'Designator', 'Footprint', 'LCSC Part #',
                'Quantity', 'MPN', 'Manufacturer'])
    for (value, footprint, mpn, mfr, lcsc), refs in groups.items():
        w.writerow([ascii_only(c) for c in (
                    plain_value(value, refs),
                    ','.join(refs),
                    footprint.split(':', 1)[-1],   # JLCPCB wants the bare package name
                    lcsc,
                    len(refs),
                    mpn,
                    mfr)])

# The CPL is written from the same filtered set as the BOM, so the two
# files always list exactly the same designators -- a mismatch is the
# most common reason JLCPCB kicks an assembly order back.
suspect = []
with open(out_cpl, 'w', newline='') as f:
    w = csv.writer(f)
    w.writerow(['Designator', 'Mid X', 'Mid Y', 'Layer', 'Rotation'])
    for row in placements:
        if row['Ref'] not in placed:
            continue
        w.writerow([row['Ref'],
                    '%.4fmm' % float(row['PosX']),
                    '%.4fmm' % float(row['PosY']),
                    row['Side'].capitalize(),
                    '%g' % (float(row['Rot']) % 360)])   # -90 -> 270
        if ROT_SUSPECT.search(row['Package']):
            suspect.append('%s (%s)' % (row['Ref'], row['Package']))

print('    %d unique parts, %d placements' % (len(groups), len(placed)))
if suspect:
    print('    check rotation before ordering: ' + ', '.join(suspect))

PY

    rc=$?
    set -e

    # Exit 2 means "nothing to place" - drop any stale artefact and carry on.
    if [ "$rc" -eq 2 ]; then
        rm -f "$DOCS/${base}-bom-jlcpcb.csv" "$DOCS/${base}-cpl-jlcpcb.csv"
    elif [ "$rc" -ne 0 ]; then
        rm -rf "$tmp"
        return "$rc"
    fi

    rm -rf "$tmp"
}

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

    # MPN is part of the grouping so that a part with a blank MPN gets a
    # row of its own instead of hiding inside a populated neighbour's.
    echo "==> $base: BOM CSV"
    "$KICAD_CLI" sch export bom \
        --output "$DOCS/${base}-bom.csv" \
        --fields 'Reference,Value,Footprint,${QUANTITY},MPN,Manufacturer,Farnell,CPC,RS,LCSC,${DNP}' \
        --labels 'Refs,Value,Footprint,Qty,MPN,Manufacturer,Farnell,CPC,RS,LCSC,DNP' \
        --group-by "Value,Footprint,MPN" \
        "$sch"

    export_jlcpcb_bom "$sch" "$pcb" "$base"

    echo "==> $base: Gerbers + drill"
    local tmp
    tmp=$(mktemp -d "$DOCS/.${base}-gerbers.XXXXXX")

    # Gerbers and drill files use the drill/place file origin too, so
    # they line up with the JLCPCB placement file.  On a board with no
    # origin set it defaults to the page origin, as before.
    "$KICAD_CLI" pcb export gerbers \
        --output "$tmp/" \
        --layers "$LAYERS" \
        --use-drill-file-origin \
        "$pcb"

    # Plated and non-plated holes go in separate files, so a fab that
    # ignores KiCad's per-tool plating attributes cannot plate the
    # mounting holes.
    "$KICAD_CLI" pcb export drill \
        --output "$tmp/" \
        --drill-origin plot \
        --format excellon \
        --excellon-units mm \
        --excellon-separate-th \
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

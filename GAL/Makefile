# Build the GAL fuse maps with LinCUPL and run their test vectors.
#
#   make            compile every .PLD to .jed and .doc
#   make test       run each .si against the compiled design and the .jed
#                   as it stands: a .jed not rebuilt after a source
#                   change fails, rather than being rebuilt
#   make compare    prove each .jed behaves like the one committed at REF
#   make clean      remove the intermediate files (not .jed or .doc)
#
# make compare checks behaviour, not fuses: two compilers can minimise
# the same source to different fuse maps that do the same thing.
# REF defaults to HEAD; name another commit to compare against it, e.g.
#   make compare REF=fea3251

CUPL      ?= cupl
CSIM      ?= csim
JEDCMP    ?= jedcompare
REF       ?= HEAD

# -j .jed, -a .abs for csim, -x equations and -f fuse plot and chip
# diagram in the .doc, as WinCUPL wrote it
CUPLFLAGS ?= -jaxf

# Enough for the largest design to finish (RAM_GLUE_1 needs ~67 million)
JEDCMPFLAGS ?= --sequential --max-transitions 100000000

NAMES := $(basename $(wildcard *.PLD))
TESTS := $(basename $(wildcard *.si))

.PHONY: all test compare clean

all: $(NAMES:=.jed)

%.jed %.doc: %.PLD
	$(CUPL) $(CUPLFLAGS) $< > $*.cupl.log 2>&1 || { cat $*.cupl.log; exit 1; }
	@rm -f $*.cupl.log

# The simulator's input alone, so testing never rewrites a .jed or .doc
%.abs: %.PLD
	$(CUPL) -a $< > $*.cupl.log 2>&1 || { cat $*.cupl.log; exit 1; }
	@rm -f $*.cupl.log

# csim exits 1 when a vector fails; its listing marks each failing
# output with ^ and a "user expected" line beneath it.  csim -f takes
# the signal names from the .PLD beside the .jed.
test: $(TESTS:=.abs)
	@failed=0; \
	for n in $(TESTS); do \
	    ok=1; \
	    for flag in "" -f; do \
	        what=$$( [ -z "$$flag" ] && echo $$n.PLD || echo $$n.jed ); \
	        if $(CSIM) $$flag $$n > $$n.csim.log 2>&1; then \
	            continue; \
	        fi; \
	        echo "FAIL $$what"; \
	        grep -B2 -A2 'user expected\|\[00[0-9][0-9]sa\]' $$n.csim.log; \
	        ok=0; failed=1; \
	    done; \
	    [ $$ok -eq 1 ] && echo "ok   $$n: $$(grep -c '^[0-9][0-9]*:' \
	        $$n.csim.log) vectors pass against the .PLD and the .jed"; \
	    rm -f $$n.csim.log; \
	done; \
	exit $$failed

compare: $(NAMES:=.jed)
	@failed=0; tmp=$$(mktemp -d); \
	for n in $(NAMES); do \
	    if ! git show $(REF):./$$n.jed > $$tmp/$$n.jed 2>/dev/null; then \
	        echo "skip $$n: no $$n.jed at $(REF)"; \
	        continue; \
	    fi; \
	    if $(JEDCMP) $(JEDCMPFLAGS) $$tmp/$$n.jed $$n.jed > $$tmp/$$n.log 2>&1; then \
	        echo "ok   $$n: $$(tail -1 $$tmp/$$n.log)"; \
	    else \
	        echo "FAIL $$n: differs from $(REF)"; \
	        sed 's/^/     /' $$tmp/$$n.log; \
	        failed=1; \
	    fi; \
	done; \
	rm -rf $$tmp; exit $$failed

clean:
	rm -f $(NAMES:=.abs) $(NAMES:=.sim) $(NAMES:=.lst) $(NAMES:=.so) \
	    $(NAMES:=.wo) $(NAMES:=.cupl.log) $(NAMES:=.csim.log)

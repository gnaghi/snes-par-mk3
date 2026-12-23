# Pro Action Replay MK3 - BIOS build with ca65/ld65 (cc65).
#
#   make            v1.0U and v1.0G (build/par_mk3_u.sfc, build/par_mk3_g.sfc) + MD5 check
#   make u | make g a single version
#   make gfx        regenerate assets/gfx/*.pal|chr from edited PNGs
#   make clean
#
# On Windows: mingw32-make PYTHON=python (with a POSIX shell, e.g. Git Bash). Equivalent: python build.py
# CC65 = directory containing ca65/ld65 (default tools/cc65/bin, otherwise the PATH).

CC65   ?= tools/cc65/bin
CA65   := $(if $(wildcard $(CC65)/ca65*),$(CC65)/ca65,ca65)
LD65   := $(if $(wildcard $(CC65)/ld65*),$(CC65)/ld65,ld65)
PYTHON ?= python3

CFG     := src/par_mk3.cfg
INC     := src/include
COMMON  := $(wildcard src/bios/*.s) $(wildcard src/data/*.s) $(wildcard assets/gfx/*.s)
DEPS    := $(wildcard $(INC)/*.inc) $(wildcard assets/gfx/*.pal assets/gfx/*.chr assets/gfx/*.bin)
FLAGS   := --cpu 65816 -I $(INC) --bin-include-dir assets/gfx

MD5_u := e04ac2e71b840f0e1a35c9afde75e5ce
MD5_g := 4968ecd7a755f8ca7949902512ebdbc9

.PHONY: all u g gfx clean
all: u g

# objects: build/obj/<version>/<same path as the source>.o
define VERSION
SRCS_$(1) := $(COMMON) $(wildcard assets/text/$(1)/*.s) $(wildcard assets/cheats/$(1)/*.s)
OBJS_$(1) := $$(patsubst %.s,build/obj/$(1)/%.o,$$(SRCS_$(1)))

build/obj/$(1)/%.o: %.s $(DEPS)
	@mkdir -p $$(dir $$@)
	$(CA65) $(FLAGS) $(2) -o $$@ $$<

build/par_mk3_$(1).sfc: $$(OBJS_$(1)) $(CFG)
	$(LD65) -C $(CFG) -m build/par_mk3_$(1).map -Ln build/par_mk3_$(1).lbl -o $$@ $$(OBJS_$(1))
	@$(PYTHON) -c "import hashlib,sys; h=hashlib.md5(open('$$@','rb').read()).hexdigest(); print('$$@', h, 'IDENTICAL' if h=='$(MD5_$(1))' else 'DIFFERENT'); sys.exit(h!='$(MD5_$(1))')"

$(1): build/par_mk3_$(1).sfc
endef

$(eval $(call VERSION,u,))
$(eval $(call VERSION,g,-D LANG_G=1))

gfx:
	$(PYTHON) tools/assets_tool.py png2bin

clean:
	rm -rf build/obj build/par_mk3_*.sfc build/par_mk3_*.map build/par_mk3_*.lbl

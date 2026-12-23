; game_start.s — game launch and WRAM trampoline at $1000
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import build_cheat_stubs, launch_setup, nmi_entry, write_slot
.export launch_auto_region, mh_start_game

.segment "GAME_START"


; -----------------------------------------------------------------------------
; launch_auto_region ($9655) — Forces $44=0 (NTSC region: Control A = $40, forced NTSC video) then launches
; -----------------------------------------------------------------------------
launch_auto_region:
	.a8
	.i16
	sep #$20
	lda #$00	; 0 = forced NTSC (Control A $40)
	sta z:region_pal

; -----------------------------------------------------------------------------
; mh_start_game ($965B) — START GAME menu: sets up slots/NMI/stubs, $94=$ABCD, NMI hook in slots 5/6, Control A, copies WRAM trampoline $1000 and jml
; -----------------------------------------------------------------------------
mh_start_game:
	jsr launch_setup
	jsr build_cheat_stubs
	rep #$20
	.a16
	; No effect: text_color (and the unused DP byte $22) = 0. No text is drawn
	; before the game starts, and the next BIOS run (cold or warm boot) clears
	; text_color again in boot_video_init.
	lda #$0000
	sta z:text_color
	; warm_magic = $ABCD: the next RESET will be a warm boot.
	lda #BOOT_MAGIC
	sta z:warm_magic
	lda #$0000
	sta z:stub_index	; the NMI starts with stub 0
	; NMI hook: slot 5 = $00:FFEA <- $00, slot 6 = $00:FFEB <- $70.
	; The native NMI vector read by the CPU becomes $7000 (nmi_entry).
	; code_buf = [bank, mid, lo, value].
	lda #NMI_VEC_NATIVE & $FF00
	sta z:code_buf	; bank $00, mid $FF
	lda #<NMI_VEC_NATIVE | (<nmi_entry << 8)
	sta z:code_buf+2	; lo $EA, value $00
	sep #$20
	.a8
	lda #LAUNCH_SLOT_NMI_LO
	jsr write_slot
	rep #$20
	.a16
	lda #NMI_VEC_NATIVE & $FF00
	sta z:code_buf	; bank $00, mid $FF
	lda #<(NMI_VEC_NATIVE+1) | (>nmi_entry << 8)
	sta z:code_buf+2	; lo $EB, value $70
	sep #$20
	.a8
	lda #LAUNCH_SLOT_NMI_HI
	jsr write_slot
	; NMI disabled, Control A and C to 0, then Control A = forced video (NTSC/PAL).
	; Control A bit 4 stays 0: the BIOS EPROM still responds.
	sep #$30
	.i8
	lda #$00
	sta a:NMITIMEN	; no more BIOS NMI
	lda #$00
	sta f:PAR_CTRL_A
	sta f:PAR_CTRL_C	; ? Control C = 0: SRAM writable under H-CC (hdl/README.md); its real effect is unverified on hardware
	lda z:region_pal
	cmp #$00
	beq start_game_ntsc
	lda #CTRL_A_PAL
	sta f:PAR_CTRL_A
	bra start_game_copy_wram
start_game_ntsc:	; $96B5
	lda #CTRL_A_NTSC
	sta f:PAR_CTRL_A
start_game_copy_wram:	; $96BB
	; Copies the trampoline to WRAM $1000 and jumps there: the code that switches to game
	; mode must not run from the EPROM that is about to disappear.
	sep #$20
	rep #$10
	.i16
	ldx #$0000
start_game_copy_loop:	; $96C2
	lda f:launch_wram_src,x
	sta f:launch_wram,x
	inx
	cpx #LAUNCH_WRAM_COPY
	bne start_game_copy_loop
	jml f:launch_wram	; run from WRAM $00:1000

; ==== relocated block "launch_wram": copied from $96D4 ($79 bytes), executed at $001000
launch_wram_src:	; ROM address of the block (copy source)
.org $001000

; -----------------------------------------------------------------------------
; launch_wram ($1000) — WRAM trampoline (copied from $96D4): D=0, DB=0, screen off, Control B=1, emulation mode, jmp ($FFFC)
; -----------------------------------------------------------------------------
launch_wram:
	; D = 0, B = 0 (2-byte pha / 1-byte plb: unbalanced stack, which does not
	; matter since the game restarts from its RESET).
	rep #$20
	.a16
	lda #$0000
	tcd	; D = 0
	pha
	plb	; B = 0
	sep #$30
	.a8
	.i8
	lda #$80
	sta a:INIDISP	; screen off (force blank)
	; Control B = 1: the BIOS disappears, the game ROM appears. Emulation mode,
	; then the game's RESET vector read from its own ROM.
	lda #$01
	sta f:PAR_CTRL_B	; game mode: the BIOS disappears
	sec
	xce	; emulation mode, as after a RESET

; -----------------------------------------------------------------------------
; launch_wram_jmp_reset ($1017) — jmp ($FFFC) to the game RESET
; -----------------------------------------------------------------------------
launch_wram_jmp_reset:
	jmp ($FFFC)	; game RESET

; -----------------------------------------------------------------------------
; launch_wram_alt_entry ($101A) — Unreferenced entry point (no code or data points to $101A): bra to jmp ($FFFC)
; -----------------------------------------------------------------------------
launch_wram_alt_entry:
	.i16
	bra launch_wram_jmp_reset

; -----------------------------------------------------------------------------
; launch_wram_raster_irq ($101C) — Dead interrupt handler in the trampoline: color 0 according to $4207 (table $9729)
; -----------------------------------------------------------------------------
launch_wram_raster_irq:
	; Dead code: nothing references $101C (no BIOS vector, and the game installs
	; its own vectors). It reads HTIMEL (write-only register, hence open bus) to
	; pick a color 0 in raster_colors, read from its ROM copy ($9729), which would
	; be unmapped anyway once Control B = 1.
	php
	rep #$30
	.a16
	pha
	phx
	lda #$0000
	sep #$20
	.a8
	lda #$30
	sta a:HTIMEL
	lda #$00
	sta a:HTIMEH
	lda a:HTIMEL	; HTIMEL is write-only
	lsr a
	lsr a
	lsr a
	lsr a
	asl a
	tax
	sep #$20
	lda #$00
	sta a:CGADD
	lda f:launch_wram_src+raster_colors-launch_wram,x
	sta a:CGDATA
	inx
	lda f:launch_wram_src+raster_colors-launch_wram,x
	sta a:CGDATA
	rep #$30
	.a16
	plx
	pla
	plp
	.a8
	rti
raster_colors:
	.byte $00,$01,$00,$02,$00,$03,$00,$04,$00,$05,$00,$06,$00,$07,$00,$08
	.byte $00,$09,$00,$0A,$00,$0B,$00,$0C,$00,$0D,$00,$0E,$00,$0F,$00,$10
	.byte $00,$11,$00,$12
.reloc

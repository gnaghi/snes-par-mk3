; cheat_engine.s — WRAM cheat stubs, trainer, game header
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import clear_bg1_buffer, clear_bg2_buffer, print_hex_byte, print_hex_word, print_string, put_char
.import set_text_pos, upload_text_buffers, wait_vblank
.export build_cheat_stubs, print_cart_title, read_cart_header, trainer_clear

.segment "CHEAT_ENGINE"


; -----------------------------------------------------------------------------
; count_cheat_groups ($A1DC) — Counts entries per group: ON->$98, A->$99, B->$9A
; -----------------------------------------------------------------------------
count_cheat_groups:
	.a8
	.i16
	pha
	phy
	phx
	php
	rep #$20
	.a16
	lda z:ptr_c2
	pha
	lda z:ptr_c2+2
	pha
	lda #$0013	; debug trace
	sta z:trace_id
	; Resets the three counters then walks the 100 entries at $6300
	; reading the group field: 1 = ON, 2 = A, 3 = B (0 = OFF, ignored).
	; build_cheat_stubs uses the counters to compute the gate jumps.
	sep #$20
	.a8
	lda #$00
	sta z:count_group_on
	sta z:count_group_a
	sta z:count_group_b
	rep #$30
	.a16
	lda #cheat_list
	sta z:ptr_c2
	lda #^cheat_list
	sta z:ptr_c2+2
ccg_loop:	; $A203
	sep #$20
	.a8
	ldy #CHEAT_GROUP
	lda [ptr_c2],y
	cmp #GROUP_ON
	bne ccg_not_on
	inc z:count_group_on
	bra ccg_next
ccg_not_on:	; $A212
	cmp #GROUP_A
	bne ccg_not_a
	inc z:count_group_a
	bra ccg_next
ccg_not_a:	; $A21A
	cmp #GROUP_B
	bne ccg_next
	inc z:count_group_b
ccg_next:	; $A220
	rep #$20
	.a16
	lda z:ptr_c2
	clc
	adc #CHEAT_SIZE
	sta z:ptr_c2
	cmp #cheat_list_end
	bne ccg_loop
	rep #$20
	pla
	sta z:ptr_c2+2
	pla
	sta z:ptr_c2
	plp
	.a8
	plx
	ply
	pla
	rts

; -----------------------------------------------------------------------------
; build_cheat_stubs ($A23C) — Generates the 9-byte WRAM stubs at $6600 (ON, gate A, group A, gate B, group B, stz $96)
; -----------------------------------------------------------------------------
build_cheat_stubs:
	; Layout of the stubs generated at $6600 (one slot = STUB_SIZE = 9 bytes;
	; the PAR NMI runs ONE slot per frame, the one at index stub_index):
	;   [0 .. on-1]            one poke stub per group ON entry
	;   [on, on+1]             gate A (18 b): group A inactive -> stub_index = on+a+2
	;   [on+2 .. on+a+1]       one poke stub per group A entry
	;   [on+a+2, on+a+3]       gate B (18 b): group B inactive -> stub_index = 0
	;   [on+a+4 .. ]           one poke stub per group B entry
	;   [last]                 stz stub_index / rts: back to the start of the chain
	; Each poke stub does "lda #val / sta $bbmmll / inc stub_index / rts".
	; An active gate does inc stub_index and falls into its 2nd half (inc / rts):
	; it thus takes two frames. The WRAM patch is replayed in a loop, one entry per frame.
	jsr count_cheat_groups
	rep #$30
	.a16
	lda #$0014
	sta z:trace_id
	lda #cheat_stubs
	sta z:ptr_c6
	lda #^cheat_stubs
	sta z:ptr_c6+2
	; Pass 1: group ON. Walks the whole $6300 list (ptr_c2).
	lda #cheat_list
	sta z:ptr_c2
	lda #^cheat_list
	sta z:ptr_c2+2
	; No effect: tmp0 = number of entries in the group, but it is never read back
	; (not in this routine, and the next users, write_slot and nmi_run_cheat_stub,
	; overwrite tmp0 before reading it). Same dead store in passes 2 and 3.
	lda #$0000
	sta z:tmp0
	sep #$20
	.a8
	lda z:count_group_on
	sta z:tmp0
bcs_on_scan:	; $A265
	sep #$20
	ldy #CHEAT_GROUP
	lda [ptr_c2],y
	cmp #GROUP_ON
	beq bcs_on_emit
	rep #$20
	.a16
	lda z:ptr_c2
	clc
	adc #CHEAT_SIZE
	sta z:ptr_c2
	cmp #cheat_list_end
	bne bcs_on_scan
	bra bcs_gate_a
bcs_on_emit:	; $A281
	.a8
	; Entry selected: copies the 9-byte template to $6600+9n (ptr_c6)...
	rep #$20
	.a16
	lda #stub_tpl_poke_body
	sta z:ptr_ba
	lda #^stub_tpl_poke_body
	sta z:ptr_ba+2
	ldx #STUB_SIZE
	ldy #$0000
	sep #$20
bcs_on_copy_tpl:	; $A295
	.a8
	lda [ptr_ba],y
	sta [ptr_c6],y
	iny
	dex
	bne bcs_on_copy_tpl
	; ... then stores the value and the 24-bit address of the entry in it
	; (the template's long sta is in lo, mid, bank order).
	ldy #CHEAT_VALUE
	lda [ptr_c2],y
	ldy #CHEATS_STUB_VAL
	sta [ptr_c6],y
	ldy #CHEAT_BANK
	lda [ptr_c2],y
	ldy #CHEATS_STUB_BANK
	sta [ptr_c6],y
	ldy #CHEAT_MID
	lda [ptr_c2],y
	ldy #CHEATS_STUB_MID
	sta [ptr_c6],y
	ldy #CHEAT_LO
	lda [ptr_c2],y
	ldy #CHEATS_STUB_LO
	sta [ptr_c6],y
	; Next stub, next entry.
	rep #$20
	.a16
	lda z:ptr_c6
	clc
	adc #STUB_SIZE
	sta z:ptr_c6
	lda z:ptr_c2
	clc
	adc #CHEAT_SIZE
	sta z:ptr_c2
	cmp #cheat_list_end
	beq bcs_gate_a
	jmp bcs_on_scan
bcs_gate_a:	; $A2DF
	; Gate A: copies the 18-byte template and writes the index of the stub
	; to run if group A is inactive (on + a + 2, the gate itself
	; taking 2 slots).
	rep #$20
	lda #stub_tpl_gate_a
	sta z:ptr_c2
	lda #^stub_tpl_gate_a
	sta z:ptr_c2+2
	ldx #CHEATS_GATE_SIZE
	ldy #$0000
bcs_gate_a_copy:	; $A2F1
	lda [ptr_c2],y	; A in 16 bits: copy by overlapping words (1 extra byte, overwritten later)
	sta [ptr_c6],y
	iny
	dex
	bne bcs_gate_a_copy
	ldy #CHEATS_GATE_SKIP	; gate A lda # operand
	sep #$20
	.a8
	lda z:count_group_a
	clc
	adc z:count_group_on
	inc a	; +2: the two slots
	inc a	; of gate A itself
	sta [ptr_c6],y
	rep #$20
	.a16
	lda z:ptr_c6
	clc
	adc #CHEATS_GATE_SIZE
	sta z:ptr_c6
	; Pass 2: group A (same code as pass 1).
	lda #cheat_list
	sta z:ptr_c2
	lda #^cheat_list
	sta z:ptr_c2+2
	lda #$0000
	sta z:tmp0
	sep #$20
	.a8
	lda z:count_group_a
	sta z:tmp0	; no effect: never read (cf. pass 1)
bcs_a_scan:	; $A326
	sep #$20
	ldy #CHEAT_GROUP
	lda [ptr_c2],y
	cmp #GROUP_A
	beq bcs_a_emit
	rep #$20
	.a16
	lda z:ptr_c2
	clc
	adc #CHEAT_SIZE
	sta z:ptr_c2
	cmp #cheat_list_end
	bne bcs_a_scan
	bra bcs_gate_b
bcs_a_emit:	; $A342
	.a8
	; Poke stub for a group A entry.
	rep #$20
	.a16
	lda #stub_tpl_poke_body
	sta z:ptr_ba
	lda #^stub_tpl_poke_body
	sta z:ptr_ba+2
	ldx #STUB_SIZE
	ldy #$0000
	sep #$20
bcs_a_copy_tpl:	; $A356
	.a8
	lda [ptr_ba],y
	sta [ptr_c6],y
	iny
	dex
	bne bcs_a_copy_tpl
	ldy #CHEAT_VALUE
	lda [ptr_c2],y
	ldy #CHEATS_STUB_VAL
	sta [ptr_c6],y
	ldy #CHEAT_BANK
	lda [ptr_c2],y
	ldy #CHEATS_STUB_BANK
	sta [ptr_c6],y
	ldy #CHEAT_MID
	lda [ptr_c2],y
	ldy #CHEATS_STUB_MID
	sta [ptr_c6],y
	ldy #CHEAT_LO
	lda [ptr_c2],y
	ldy #CHEATS_STUB_LO
	sta [ptr_c6],y
	rep #$20
	.a16
	lda z:ptr_c6
	clc
	adc #STUB_SIZE
	sta z:ptr_c6
	lda z:ptr_c2
	clc
	adc #CHEAT_SIZE
	sta z:ptr_c2
	cmp #cheat_list_end
	beq bcs_gate_b
	jmp bcs_a_scan
bcs_gate_b:	; $A3A0
	; Gate B: 18-byte template, no patching (if B inactive, back to 0).
	rep #$20
	lda #stub_tpl_gate_b
	sta z:ptr_c2
	lda #^stub_tpl_gate_b
	sta z:ptr_c2+2
	ldx #CHEATS_GATE_SIZE
	ldy #$0000
bcs_gate_b_copy:	; $A3B2
	lda [ptr_c2],y	; same as gate A: copy by overlapping words
	sta [ptr_c6],y
	iny
	dex
	bne bcs_gate_b_copy
	rep #$20
	lda z:ptr_c6
	clc
	adc #CHEATS_GATE_SIZE
	sta z:ptr_c6
	; Pass 3: group B.
	lda #cheat_list
	sta z:ptr_c2
	lda #^cheat_list
	sta z:ptr_c2+2
	lda #$0000
	sta z:tmp0
	sep #$20
	.a8
	lda z:count_group_b
	sta z:tmp0	; no effect: never read (cf. pass 1)
bcs_b_scan:	; $A3D9
	sep #$20
	ldy #CHEAT_GROUP
	lda [ptr_c2],y
	cmp #GROUP_B
	beq bcs_b_emit
	rep #$20
	.a16
	lda z:ptr_c2
	clc
	adc #CHEAT_SIZE
	sta z:ptr_c2
	cmp #cheat_list_end
	bne bcs_b_scan
	bra bcs_final_stub
bcs_b_emit:	; $A3F5
	.a8
	; Poke stub for a group B entry.
	rep #$20
	.a16
	lda #stub_tpl_poke_body
	sta z:ptr_ba
	lda #^stub_tpl_poke_body
	sta z:ptr_ba+2
	ldx #STUB_SIZE
	ldy #$0000
	sep #$20
bcs_b_copy_tpl:	; $A409
	.a8
	lda [ptr_ba],y
	sta [ptr_c6],y
	iny
	dex
	bne bcs_b_copy_tpl
	ldy #CHEAT_VALUE
	lda [ptr_c2],y
	ldy #CHEATS_STUB_VAL
	sta [ptr_c6],y
	ldy #CHEAT_BANK
	lda [ptr_c2],y
	ldy #CHEATS_STUB_BANK
	sta [ptr_c6],y
	ldy #CHEAT_MID
	lda [ptr_c2],y
	ldy #CHEATS_STUB_MID
	sta [ptr_c6],y
	ldy #CHEAT_LO
	lda [ptr_c2],y
	ldy #CHEATS_STUB_LO
	sta [ptr_c6],y
	rep #$20
	.a16
	lda z:ptr_c6
	clc
	adc #STUB_SIZE
	sta z:ptr_c6
	lda z:ptr_c2
	clc
	adc #CHEAT_SIZE
	sta z:ptr_c2
	cmp #cheat_list_end
	beq bcs_final_stub
	jmp bcs_b_scan
bcs_final_stub:	; $A453
	; Final stub "stz stub_index / rts": the chain restarts at stub 0.
	sep #$20
	.a8
	ldy #$0000
	lda #CHEATS_OP_STZ_DP	; stz
	sta [ptr_c6],y
	iny
	lda #stub_index	; stub_index
	sta [ptr_c6],y
	iny
	lda #CHEATS_OP_RTS	; rts
	sta [ptr_c6],y
	rts

; -----------------------------------------------------------------------------
; stub_tpl_poke ($A467) — Template (from $A469, 9 bytes): lda #val / sta $bbhhll / inc $96 / rts
; -----------------------------------------------------------------------------
stub_tpl_poke:
	sep #$20
stub_tpl_poke_body:	; $A469
	; Poke template body (copied as 9 bytes, without the preceding sep #$20);
	; build_cheat_stubs replaces the value (+1) and the address (+3..+5).
	lda #$00	; value (byte +1)
	sta f:$7E0000	; address lo/mid/bank (bytes +3..+5)
	inc z:stub_index	; move to the next stub on the next frame
	rts

; -----------------------------------------------------------------------------
; stub_tpl_gate_a ($A472) — 18-byte template: if group A ($9B) inactive, $96 = skip past group A
; -----------------------------------------------------------------------------
stub_tpl_gate_a:
	; Group A inactive: jump straight to gate B. The lda operand
	; (byte +5) is patched at generation time.
	lda z:group_a_enabled
	bne stub_tpl_gate_a_pass
	lda #$00	; index of the 1st stub after group A (patched)
	sta z:stub_index
	rts
stub_tpl_gate_a_pass:	; $A47B
	; 2nd half of the gate (next slot): simply moves on to the next stub.
	inc z:stub_index
	rts
	.byte $EA,$EA,$EA,$EA,$EA,$EA

; -----------------------------------------------------------------------------
; stub_tpl_gate_b ($A484) — 18-byte template: if group B ($9C) inactive, $96 = 0
; -----------------------------------------------------------------------------
stub_tpl_gate_b:
	; Group B inactive: back to the start of the stub chain.
	lda z:group_b_enabled
	bne stub_tpl_gate_b_pass
	stz z:stub_index
	rts
	.byte $EA,$EA
stub_tpl_gate_b_pass:	; $A48D
	inc z:stub_index
	rts
	.byte $EA,$EA,$EA,$EA,$EA,$EA

; -----------------------------------------------------------------------------
; trainer_clear ($A496) — Clears the trainer table, scan pointer $82/$84 = $7E:0000
; -----------------------------------------------------------------------------
trainer_clear:
	.a16
	rep #$30
	lda #$0015
	sta z:trace_id
	; The incremental trainer scan will restart at the start of WRAM ($7E:0000).
	lda #$0000
	sta z:trainer_scan_ptr
	lda #$007E	; bank $7E
	sta z:trainer_scan_ptr+2
	; Zeroes all [bank,hi,lo,val] entries: $00:7800-7FFF, then
	; $02:6000-7FFF, $04:6000-7FFF, $06:6000-7FFF (SRAM pages, bank += 2).
	lda #trainer_table
	sta z:ptr_c2
	lda #^trainer_table
	sta z:ptr_c2+2
tclr_loop:	; $A4B1
	lda z:ptr_c2
	cmp #CHEATS_TRN_CLR_LIMIT
	bcs tclr_next_page
	bra tclr_clear_entry
tclr_next_page:	; $A4BA
	; End of page: moves to the next SRAM page at $6000; stops after bank $06.
	lda #.loword(trainer_page2)
	sta z:ptr_c2
	lda z:ptr_c2+2
	clc
	adc #$0002	; next SRAM bank (02, 04, 06)
	sta z:ptr_c2+2
	cmp #^trainer_page4+2	; after page $06
	bcs tclr_done
tclr_clear_entry:	; $A4CC
	lda #$0000
	sta [ptr_c2]
	ldy #$0002
	sta [ptr_c2],y
	lda z:ptr_c2
	clc
	adc #TRAINER_ENTRY_SIZE
	sta z:ptr_c2
	bra tclr_loop
tclr_done:	; $A4E0
	rts

; -----------------------------------------------------------------------------
; read_cart_header ($A4E1) — Copies the cart_peek stub to $7E8000 and calls it; saves the native NMI in $80; unprintable title -> replacement text; $7E=1 if RESET=0
; -----------------------------------------------------------------------------
read_cart_header:
	rep #$20
	rep #$10
	lda #$0001
	sta z:trace_id
	; Copies the cart_peek block (ROM $A577, right after the replacement text)
	; to WRAM $7E:8000: the BIOS must run outside the EPROM while
	; Control A bit 4 makes the game ROM visible in its place.
	ldy #$0000
	ldx #CHEATS_PEEK_SIZE
	lda #.loword(cart_peek)
	sta z:ptr_c2
	lda #^cart_peek
	sta z:ptr_c2+2
	lda #cart_peek_src	; cart_peek ROM source (follows the text)
	sta z:ptr_c6
	lda #^txt_unprintable
	sta z:ptr_c6+2
	sep #$20
rch_copy_peek:	; $A506
	.a8
	lda [ptr_c6],y
	sta [ptr_c2],y
	iny
	dex
	bne rch_copy_peek
	; Copies the game header $00:FFC0-FFFE into cart_header ($6A00).
	jsl f:cart_peek
	; Saves the game's native NMI vector: the PAR NMI chains to it via jmp ($6180).
	rep #$20
	.a16
	ldx #CHEATS_HDR_NMI	; native NMI vector ($FFEA)
	lda f:cart_header,x
	sta z:game_nmi_vector
	sep #$20
	.a8
	; Checks that the first 16 title characters are within $20..$7A;
	; otherwise the title is replaced by "UNPRINTABLE TEXT".
	rep #$10
	ldx #$0000
rch_check_title:	; $A524
	lda f:cart_header,x
	cmp #' '	; character < space
	bcc cart_title_unprintable
	cmp #'z'+1	; character > "z"
	bcs cart_title_unprintable
	inx
	cpx #CHEATS_TITLE_LEN
	bne rch_check_title

; -----------------------------------------------------------------------------
; cart_check_reset_vector ($A536) — $7E=1 (no cartridge) if the copied RESET vector is 0
; -----------------------------------------------------------------------------
cart_check_reset_vector:
	; No cartridge if the emulation RESET vector ($FFFC) reads 0 -> "NO CARTRIDGE
	; FOUND" in the caller. With no game, nothing drives the bus during the copy in
	; cart_peek (Control A = $10 disables the EPROM; the REF1080 netlist has no pull
	; resistors on D0-D7): the read returns the open-bus value, i.e. the last byte
	; on the bus, which is the bank operand $00 of "lda f:$00FFC0,x". Hence $0000.
	; (The emulator approximates open bus as the address high byte, $FF here, so it
	; does not reproduce this case.)
	sep #$20
	lda #$00
	sta z:result
	rep #$20
	.a16
	ldx #CHEATS_HDR_RESET+CHEATS_HDR_EMU	; emulation RESET vector ($FFFC)
	lda f:cart_header,x
	cmp #$0000
	bne crv_done
	sep #$20
	.a8
	lda #$01
	sta z:result
crv_done:	; $A550
	rts

; -----------------------------------------------------------------------------
; cart_title_unprintable ($A551) — Replaces the title with "UNPRINTABLE TEXT"
; -----------------------------------------------------------------------------
cart_title_unprintable:
	; Copies the 17 bytes of replacement text over the title, then
	; joins the RESET vector test.
	sep #$20
	ldx #$0000
ctu_copy:	; $A556
	lda f:txt_unprintable,x
	sta f:cart_header,x
	inx
	cpx #CHEATS_UNPRINTABLE_LEN
	bne ctu_copy
	bra cart_check_reset_vector
txt_unprintable:
.ifdef LANG_G
	.byte "NICHT DARSTELLBAR"
.else
	.byte "UNPRINTABLE TEXT "
.endif

; ==== relocated block "cart_peek": copied from $A577 ($2A bytes), executed at $7E8000
cart_peek_src:	; ROM address of the block (copy source)
.org $7E8000

; -----------------------------------------------------------------------------
; cart_peek ($7E8000) — Relocated to $7E8000: Control A=$10 (game ROM visible), copies $00:FFC0-FFFE -> $6A00, Control A=0, rtl
; -----------------------------------------------------------------------------
cart_peek:
	; Runs from WRAM $7E:8000: while Control A = $10, the BIOS EPROM
	; is replaced by the game ROM over the whole /ROMSEL range.
	sep #$20
	lda #CTRL_A_GAME_ROM	; game ROM visible in place of the EPROM
	sta f:PAR_CTRL_A
	rep #$10
	; trace_id = 2 (written as absolute $619F, equivalent here to z:trace_id)
	lda #$02
	sta a:sram_dp+trace_id
	ldx #$0000
	ldy #CHEATS_HDR_COPY_LEN
	sep #$20
cart_peek_copy:	; $7E8017
	lda f:CHEATS_GAME_HEADER,x
	sta f:cart_header,x
	inx
	dey
	bne cart_peek_copy
	; Restores the BIOS EPROM before returning (rtl to the code in ROM).
	lda #$00	; BIOS EPROM visible again
	sta f:PAR_CTRL_A
	rtl
.reloc

; -----------------------------------------------------------------------------
; print_cart_title ($A5A1) — Displays the 16 title characters ($6A00)
; -----------------------------------------------------------------------------
print_cart_title:
	.a16
	pha
	phy
	phx
	php
	rep #$20
	lda z:ptr_c2
	pha
	lda z:ptr_c2+2
	pha
	; Prints the 16 title characters copied to $6A00 (put_char keeps only the low byte).
	rep #$20
	ldy #$0000
	ldx #CHEATS_TITLE_LEN
	lda #cart_header
	sta z:ptr_c2
	lda #^cart_header
	sta z:ptr_c2+2
pct_loop:	; $A5BF
	lda [ptr_c2],y
	jsr put_char
	iny
	dex
	bne pct_loop
	rep #$30
	pla
	sta z:ptr_c2+2
	pla
	sta z:ptr_c2
	plp
	plx
	ply
	pla
	rts

; -----------------------------------------------------------------------------
; dead_cart_info_screen ($A5D5) — Dead code: cartridge details screen (chip, country, version, vectors)
; -----------------------------------------------------------------------------
dead_cart_info_screen:
	.a8
	sep #$20
	; Dead code: cartridge details screen. Each line prints the native
	; and emulation words of a vector (column 6), then its label
	; (column $10). set_text_pos takes A = column<<8 | row.
	; The labels are the strings following the rts (no label possible).
	lda #$06
	sta z:text_color
	rep #$20
	.a16
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	lda #$0603
	jsr set_text_pos
	lda #txt_game_details	; "GAME DETAILS"
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	rep #$20
	lda #cart_header
	sta z:ptr_c2
	lda #^cart_header
	sta z:ptr_c2+2
	pha
	php
	rep #$20
	lda #$0605
	jsr set_text_pos
	plp
	pla
	sep #$20
	.a8
	lda #$05
	sta z:text_color
	ldy #$0000
	ldx #CHEATS_TITLE_LEN
dcis_title_loop:	; $A61A
	lda [ptr_c2],y
	jsr put_char
	iny
	dex
	bne dcis_title_loop
	lda #$01
	sta z:text_color
	rep #$20
	.a16
	pha
	php
	rep #$20
	; COP vectors ($FFE4 / $FFF4), label "CO-PROCESSOR" (sic).
	lda #$0607
	jsr set_text_pos
	plp
	pla
	ldy #CHEATS_HDR_COP
	lda [ptr_c2],y
	jsr print_hex_word
	lda #$2020
	jsr put_char
	ldy #CHEATS_HDR_COP+CHEATS_HDR_EMU
	lda [ptr_c2],y
	jsr print_hex_word
	lda #$1007
	jsr set_text_pos
	lda #txt_co_processor	; "CO-PROCESSOR"
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	pha
	php
	rep #$20
	; BRK vectors ($FFE6 / $FFF6).
	lda #$0609
	jsr set_text_pos
	plp
	pla
	ldy #CHEATS_HDR_BRK
	lda [ptr_c2],y
	jsr print_hex_word
	lda #$2020
	jsr put_char
	ldy #CHEATS_HDR_BRK+CHEATS_HDR_EMU
	lda [ptr_c2],y
	jsr print_hex_word
	lda #$1009
	jsr set_text_pos
	lda #txt_brk_vector	; "BRK VECTOR"
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	pha
	php
	rep #$20
	; ABORT vectors ($FFE8 / $FFF8).
	lda #$060B
	jsr set_text_pos
	plp
	pla
	ldy #CHEATS_HDR_ABORT
	lda [ptr_c2],y
	jsr print_hex_word
	lda #$2020
	jsr put_char
	ldy #CHEATS_HDR_ABORT+CHEATS_HDR_EMU
	lda [ptr_c2],y
	jsr print_hex_word
	lda #$100B
	jsr set_text_pos
	lda #txt_abort_vector	; "ABORT VECTOR"
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	pha
	php
	rep #$20
	; NMI vectors ($FFEA / $FFFA).
	lda #$060D
	jsr set_text_pos
	plp
	pla
	ldy #CHEATS_HDR_NMI
	lda [ptr_c2],y
	jsr print_hex_word
	lda #$2020
	jsr put_char
	ldy #CHEATS_HDR_NMI+CHEATS_HDR_EMU
	lda [ptr_c2],y
	jsr print_hex_word
	lda #$100D
	jsr set_text_pos
	lda #txt_nmi_vector	; "NMI VECTOR"
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	pha
	php
	rep #$20
	; "RESET" vectors ($FFEC unused / $FFFC).
	lda #$060F
	jsr set_text_pos
	plp
	pla
	ldy #CHEATS_HDR_RESET
	lda [ptr_c2],y
	jsr print_hex_word
	lda #$2020
	jsr put_char
	ldy #CHEATS_HDR_RESET+CHEATS_HDR_EMU
	lda [ptr_c2],y
	jsr print_hex_word
	lda #$100F
	jsr set_text_pos
	lda #txt_reset_vector	; "RESET VECTOR"
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	pha
	php
	rep #$20
	; IRQ vectors ($FFEE / $FFFE).
	lda #$0611
	jsr set_text_pos
	plp
	pla
	ldy #CHEATS_HDR_IRQ
	lda [ptr_c2],y
	jsr print_hex_word
	lda #$2020
	jsr put_char
	ldy #CHEATS_HDR_IRQ+CHEATS_HDR_EMU
	lda [ptr_c2],y
	jsr print_hex_word
	lda #$1011
	jsr set_text_pos
	lda #txt_irq_vector	; "IRQ VECTOR"
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	pha
	php
	rep #$20
	; Byte $FFD6: cartridge type / special chip.
	lda #$0613
	jsr set_text_pos
	plp
	pla
	ldy #CHEATS_HDR_CHIPSET
	lda [ptr_c2],y
	jsr print_hex_byte
	lda #$2020
	jsr put_char
	lda #$1013
	jsr set_text_pos
	lda #txt_custom_chip	; "CUSTOM CHIP"
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	pha
	php
	rep #$20
	; Byte $FFD9: country.
	lda #$0615
	jsr set_text_pos
	plp
	pla
	ldy #CHEATS_HDR_COUNTRY
	lda [ptr_c2],y
	jsr print_hex_byte
	lda #$2020
	jsr put_char
	lda #$1015
	jsr set_text_pos
	lda #txt_country	; "COUNTRY"
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	pha
	php
	rep #$20
	; Byte $FFDB: version (displayed + 1).
	lda #$0617
	jsr set_text_pos
	plp
	pla
	ldy #CHEATS_HDR_VERSION
	lda [ptr_c2],y
	inc a	; version + 1
	jsr print_hex_byte
	lda #$2020
	jsr put_char
	lda #$1017
	jsr set_text_pos
	lda #txt_version_no	; "VERSION NO"
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	jsr wait_vblank
	jsr upload_text_buffers
	rts
txt_custom_chip:
	.byte "CUSTOM CHIP",$00
txt_country:
	.byte "COUNTRY",$00
txt_version_no:
	.byte "VERSION NO",$00
txt_game_details:
	.byte "GAME DETAILS",$00
txt_co_processor:
	.byte "CO-PROCESSOR",$00
txt_brk_vector:
	.byte "BRK VECTOR",$00
txt_abort_vector:
	.byte "ABORT VECTOR",$00
txt_nmi_vector:
	.byte "NMI VECTOR",$00
txt_reset_vector:
	.byte "RESET VECTOR",$00
txt_irq_vector:
	.byte "IRQ VECTOR",$00

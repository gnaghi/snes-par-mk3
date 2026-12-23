; launch.s — BIOS NMI, game launch setup, comparators
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import cheat_list_find, cheat_list_load, nmi_entry, par_nmi_src, set_backdrop_color
.export bios_nmi, clear_cheat_list, launch_setup, write_slot

.segment "LAUNCH"


; -----------------------------------------------------------------------------
; bios_nmi ($905B) — BIOS NMI: backdrop color, frame/second counters, moving background scroll
; -----------------------------------------------------------------------------
bios_nmi:
	.a8
	.i8
	; BIOS NMI (menus): called with any register sizes,
	; it saves A/X/Y before php; the final plp restores sizes before the pulls.
	sei	; mask IRQs
	phx
	phy
	pha
	php
	jsr set_backdrop_color
	sep #$30
	; Frame counter -> seconds. ? Reset to 0 when frames reaches 59 (NTSC) or
	; 49 (PAL): the "second" lasts 59/49 frames.
	lda z:frames
	clc
	adc #$01
	sta z:frames
	lda z:ppu_pal_flag	; PAL console?
	bne bios_nmi_pal
	lda z:frames
	cmp #LAUNCH_FRAMES_NTSC
	bne bios_nmi_scroll
	bra bios_nmi_new_second
bios_nmi_pal:	; $9078
	lda z:frames
	cmp #LAUNCH_FRAMES_PAL
	bne bios_nmi_scroll
bios_nmi_new_second:	; $907E
	lda #$00
	sta z:frames
	lda z:seconds
	clc
	adc #$01
	sta z:seconds
bios_nmi_scroll:	; $9089
	; Animated background: diagonal BG3 scroll (H and V = same counter).
	sep #$20
	lda z:moving_bg
	beq bios_nmi_exit
	rep #$20
	.a16
	lda z:bg_scroll
	inc a
	sta z:bg_scroll
	sep #$20
	.a8
	lda z:bg_scroll	; BG3: identical X and Y (diagonal)
	sta a:BG3HOFS
	lda z:bg_scroll+1
	sta a:BG3HOFS
	lda z:bg_scroll
	sta a:BG3VOFS
	lda z:bg_scroll+1
	sta a:BG3VOFS
bios_nmi_exit:	; $90AC
	plp
	pla
	ply
	plx
	cli
	rti

; -----------------------------------------------------------------------------
; clear_cheat_list ($90B2) — Fills the 100 entries of $6300 with 7E 00 00 00 00 00 00
; -----------------------------------------------------------------------------
clear_cheat_list:
	; Each entry becomes the empty pseudo-code 7E000000, description 0, group OFF.
	php
	rep #$20
	.a16
	.i16
	rep #$10
	lda #cheat_list
	sta z:ptr_c2
	lda #^cheat_list
	sta z:ptr_c2+2
	ldx #CHEAT_COUNT
	ldy #$0000
	sep #$20
clear_cheat_loop:	; $90C9
	.a8
	lda #NMI_WRAM_BANK_LO	; bank 7E: empty pseudo-code 7E000000
	sta [ptr_c2],y
	iny
	lda #$00
	sta [ptr_c2],y
	iny
	lda #$00
	sta [ptr_c2],y
	iny
	lda #$00
	sta [ptr_c2],y
	iny
	lda #$00
	sta [ptr_c2],y
	iny
	lda #$00
	sta [ptr_c2],y
	iny
	lda #$00
	sta [ptr_c2],y
	iny
	dex
	bne clear_cheat_loop
	plp
	.a16
	rts

; -----------------------------------------------------------------------------
; launch_setup ($90F1) — Clears slots 0-7, copies NMI engine $AE12->$7000, pseudo-code 00600000, TRAINER-START, ROM codes into slots, DEADC0DE
; -----------------------------------------------------------------------------
launch_setup:
	.a8
	; Prepares hardware and SRAM before launching the game (called by mh_start_game).
	rep #$10
	rep #$20
	.a16
	; 1. Clears slots 0 to 7 (code 00000000). ? Index 7 lands on $10:001C-1F:
	;    Control A is also reset to 0.
	lda #$0000
	sta z:code_buf
	sta z:code_buf+2
	jsr write_slot
	lda #$0001
	jsr write_slot
	lda #$0002
	jsr write_slot
	lda #$0003
	jsr write_slot
	lda #$0004
	jsr write_slot
	lda #$0005
	jsr write_slot
	lda #$0006
	jsr write_slot
	lda #$0007
	jsr write_slot
	; 2. Copies the NMI engine ($AE12, $5E5 bytes) to SRAM $7000.
	rep #$20
	lda #par_nmi_src
	sta z:ptr_c6
	lda #^par_nmi_src
	sta z:ptr_c6+2
	lda #nmi_entry	; destination: SRAM $00:7000
	sta z:ptr_c2
	lda #^nmi_entry
	sta z:ptr_c2+2
	ldx #NMI_ENGINE_SIZE
	ldy #$0000
	sep #$20
launch_copy_nmi_loop:	; $9147
	.a8
	lda [ptr_c6],y
	sta [ptr_c2],y
	iny
	dex
	bne launch_copy_nmi_loop
	; 3. Pseudo-code 00600000 present: the engine does not chain the game's NMI
	;    (jmp ($6180) at $728B replaced by RTI).
	rep #$20
	.a16
	lda #$6000	; code_buf = 00 60 00 00
	sta z:code_buf
	lda #$0000
	sta z:code_buf+2
	jsr cheat_list_find
	sep #$20
	.a8
	lda z:result
	cmp #$FF
	beq launch_trainer_key
	lda #NMI_OP_RTI
	sta f:nmi_chain_op	; jmp ($6180) -> RTI
launch_trainer_key:	; $916C
	; 4. Trainer key START: the engine's 8 combo constants (Select+...)
	;    are increased by 4, Select (bit 2) becoming Start (bit 3).
	sep #$20
	lda z:trainer_key_start
	beq launch_rom_codes
	rep #$20
	.a16
	lda f:nmi_combo_consts	; cmp Select+X
	clc
	adc #NMI_PAD_START-NMI_PAD_SELECT
	sta f:nmi_combo_consts
	lda f:nmi_combo_consts+5	; cmp Select+B
	clc
	adc #NMI_PAD_START-NMI_PAD_SELECT
	sta f:nmi_combo_consts+5
	lda f:nmi_combo_consts+10	; cmp Select+Y
	clc
	adc #NMI_PAD_START-NMI_PAD_SELECT
	sta f:nmi_combo_consts+10
	lda f:nmi_combo_consts+15	; cmp Select+A
	clc
	adc #NMI_PAD_START-NMI_PAD_SELECT
	sta f:nmi_combo_consts+15
	lda f:nmi_combo_consts+20	; cmp Select+Up
	clc
	adc #NMI_PAD_START-NMI_PAD_SELECT
	sta f:nmi_combo_consts+20
	lda f:nmi_combo_consts+25	; cmp Select+Down
	clc
	adc #NMI_PAD_START-NMI_PAD_SELECT
	sta f:nmi_combo_consts+25
	lda f:nmi_combo_consts+30	; cmp Select+L
	clc
	adc #NMI_PAD_START-NMI_PAD_SELECT
	sta f:nmi_combo_consts+30
	lda f:nmi_combo_consts+35	; cmp Select+R
	clc
	adc #NMI_PAD_START-NMI_PAD_SELECT
	sta f:nmi_combo_consts+35
launch_rom_codes:	; $91D4
	; 5. Active ROM codes (not 7E/7F, non-zero group) into the slots, from slot 0.
	;    Up to 7 slots here, but slots 5/6 will be taken over by the NMI hook
	;    (mh_start_game) and 1-4 by a possible DEADC0DE: 5 usable ROM codes.
	sep #$20
	.a8
	lda #$00
	sta z:slot_index
	sta z:tmp2
launch_rom_code_loop:	; $91DC
	sep #$20
	lda z:tmp2	; search start index
	jsr find_next_rom_code
	sep #$20
	lda z:result
	sta z:tmp2
	cmp #$FF
	beq launch_dc0de
	lda z:slot_index
	jsr write_slot
	sep #$20
	lda z:tmp2	; resume after the found code
	inc a
	sta z:tmp2
	lda z:slot_index
	inc a
	sta z:slot_index
	cmp #LAUNCH_SLOT_COUNT
	bne launch_rom_code_loop
launch_dc0de:	; $9202
	; 6. DEADC0DE: the next line gives the address AAAAAA to hook. Slots 1-4
	;    substitute "JML $006A80" (5C 80 6A 00) there over 4 consecutive bytes.
	rep #$20
	.a16
	lda #$DEAD	; code_buf = DE AD C0 DE
	xba
	sta z:code_buf
	lda #$C0DE
	xba
	sta z:code_buf+2
	jsr cheat_list_find
	sep #$20
	.a8
	lda z:result
	cmp #$FF
	bne launch_dc0de_found
	jmp launch_setup_done
launch_dc0de_found:	; $921E
	sep #$20
	lda z:result
	inc a	; address line AAAAAANN
	sta z:tmp_pos
	sta z:cheat_index
	jsr cheat_list_load
	sep #$20
	lda #LAUNCH_OP_JML	; slot 1 DTA: JML opcode
	sta z:code_buf+3
	lda #$01
	jsr write_slot
	; Address + 1 (mid:lo word, no carry into the bank).
	rep #$20
	.a16
	lda z:code_buf+1	; mid:lo word (bytes swapped)
	xba
	inc a
	xba
	sta z:code_buf+1
	rep #$20
	lda #<dc0de_code	; slot 2 DTA: low byte of $6A80
	sep #$20
	.a8
	sta z:code_buf+3
	lda #$02
	jsr write_slot
	rep #$20
	.a16
	lda z:code_buf+1
	xba
	inc a
	xba
	sta z:code_buf+1
	rep #$20
	lda #dc0de_code & $FF00	; slot 3 DTA: middle byte of $6A80
	xba
	sep #$20
	.a8
	sta z:code_buf+3
	lda #$03
	jsr write_slot
	rep #$20
	.a16
	lda z:code_buf+1
	xba
	inc a
	xba
	sta z:code_buf+1
	rep #$20
	lda #^dc0de_code	; slot 4 DTA: bank of $6A80
	sep #$20
	.a8
	sta z:code_buf+3
	lda #$04
	jsr write_slot
	; Copies to $6A80 all entries following the address line, up to the
	; last one (99), 4 bytes [bank,mid,lo,val] each: NN is not checked here.
	rep #$20
	.a16
	lda #dc0de_code
	sta z:ptr_c6
	lda #^dc0de_code
	sta z:ptr_c6+2
	sep #$20
	.a8
	lda z:tmp_pos
	inc a	; 1st code line after the address
	sta z:tmp_pos
launch_dc0de_copy_loop:	; $928E
	sep #$20
	lda z:tmp_pos
	sta z:cheat_index
	jsr cheat_list_load
	rep #$20
	.a16
	lda z:code_buf
	sta [ptr_c6]	; bank,mid
	ldy #$0002
	lda z:code_buf+2
	sta [ptr_c6],y	; lo,value
	lda z:ptr_c6
	clc
	adc #$0004
	sta z:ptr_c6
	sep #$20
	.a8
	lda z:tmp_pos
	inc a
	sta z:tmp_pos
	cmp #CHEAT_COUNT
	bne launch_dc0de_copy_loop

; -----------------------------------------------------------------------------
; launch_setup_done ($92B7) — Exit of launch_setup
; -----------------------------------------------------------------------------
launch_setup_done:
	rts

; -----------------------------------------------------------------------------
; write_slot ($92B8) — Writes comparator #A ($10:0000+4A): DTA=$7A, LSB=$79, MID=$78, MSB=$77
; -----------------------------------------------------------------------------
write_slot:
	; Comparator number A: 4 bytes at $10:0000 + 4xA, in order DTA, LSB, MID, MSB.
	pha
	php
	rep #$20
	.a16
	rep #$10
	and #$00FF	; slot number
	asl a	; x 4 bytes per slot
	asl a
	ldx #$0000
	tax
	sep #$20
	.a8
	lda z:code_buf+3
	sta f:PAR_SLOT0_DTA,x	; DTA = substituted value
	inx
	lda z:code_buf+2
	sta f:PAR_SLOT0_DTA,x	; LSB = address low byte
	inx
	lda z:code_buf+1
	sta f:PAR_SLOT0_DTA,x	; MID
	inx
	lda z:code_buf
	sta f:PAR_SLOT0_DTA,x	; MSB = bank
	plp
	pla
	rts

; -----------------------------------------------------------------------------
; find_next_rom_code ($92E7) — Searches from index A for the next active non-7E/7F code (skips DEADC0DE+NN+1) -> $77-$7A, index $7E (FF=none)
; -----------------------------------------------------------------------------
find_next_rom_code:
	; Walks the list from index A. Skips: WRAM codes (7E/7F, handled by
	; the stubs), a whole DEADC0DE block (DEADC0DE line, address line and NN lines),
	; group OFF entries. Returns the code in code_buf and its index in result.
	rep #$20
	.a16
	and #$00FF
	sta z:tmp0
find_rom_code_loop:	; $92EE
	sep #$20
	.a8
	sep #$20
	lda #$FF
	sta z:result
	rep #$20
	.a16
	lda #cheat_list
	sta z:ptr_c2
	lda #^cheat_list
	sta z:ptr_c2+2
	; ptr_c2 = cheat_list + 7 x index (8 x index - index).
	lda z:tmp0
	asl a
	asl a
	asl a
	sec
	sbc z:tmp0
	clc
	adc z:ptr_c2
	sta z:ptr_c2
	ldy #$0000
	sep #$20
	.a8
	lda [ptr_c2],y
	cmp #NMI_WRAM_BANK_LO	; WRAM code: handled by the stubs
	beq find_rom_code_next
	cmp #NMI_WRAM_BANK_HI
	beq find_rom_code_next
	; DEADC0DE? (read in 16 bits: DE AD then C0 DE)
	rep #$20
	.a16
	lda [ptr_c2],y
	cmp #$ADDE	; bytes DE AD
	bne find_rom_code_check_group
	ldy #CHEAT_LO
	lda [ptr_c2],y
	cmp #$DEC0	; bytes C0 DE
	bne find_rom_code_check_group
	; Skips NN + 2 lines: NN is the value of the address line.
	sep #$20
	.a8
	ldy #CHEAT_SIZE+CHEAT_VALUE
	lda [ptr_c2],y	; NN of the address line
	inc a
	clc
	adc z:tmp0
	sta z:tmp0
	bra find_rom_code_next
find_rom_code_check_group:	; $9340
	.a16
	sep #$20
	.a8
	ldy #CHEAT_GROUP
	lda [ptr_c2],y	; group OFF: skipped, even a ROM patch
	cmp #GROUP_OFF
	beq find_rom_code_next
	rep #$20
	.a16
	lda [ptr_c2]
	sta z:code_buf
	ldy #CHEAT_LO
	lda [ptr_c2],y
	sta z:code_buf+2
	lda z:tmp0
	sta z:result
	rts
find_rom_code_next:	; $935D
	.a8
	rep #$20
	.a16
	lda z:tmp0
	inc a
	sta z:tmp0
	cmp #CHEAT_COUNT
	bne find_rom_code_loop
	sep #$20
	.a8
	lda #$FF
	sta z:result
	rts

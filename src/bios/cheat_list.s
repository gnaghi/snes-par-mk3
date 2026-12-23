; cheat_list.s — SRAM cheat list, cheat database access
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import cheat_db, cheat_desc_masks, cheat_desc_words, menu_run, print_string, put_char
.export cheat_in_list, cheat_list_find, cheat_list_find_free, cheat_list_load, cheat_list_store, db_get_cheat_count
.export db_get_game_cheat, db_get_game_name, print_cheat_desc, trainer_count, trainer_get_entry

.segment "CHEAT_LIST"


; -----------------------------------------------------------------------------
; cheat_list_store ($974D) — Writes entry $4D: code $77/$79, desc $4F (bytes swapped) at +4, group $51 at +6
; -----------------------------------------------------------------------------
cheat_list_store:
	pha
	phy
	phx
	php
	rep #$20
	.a16
	.i16
	lda z:ptr_c2
	pha
	lda z:ptr_c2+2
	pha
	lda #$0003
	sta z:trace_id
	; Address of entry number tmp0: $6300 + 7 x n (7n computed as 8n - n).
	lda z:tmp0
	and #$00FF
	sta z:tmp0
	lda z:tmp0
	asl a
	asl a
	asl a
	sec
	sbc z:tmp0
	sta z:tmp0
	lda #cheat_list
	sta z:ptr_c2
	lda #^cheat_list
	sta z:ptr_c2+2
	lda z:ptr_c2
	clc
	adc z:tmp0
	sta z:ptr_c2
	; Writes the code [bank,mid,lo,val] from code_buf, the description tmp1
	; (stored big-endian, hence the xba) and the group tmp2.
	lda z:code_buf
	sta [ptr_c2]
	ldy #CHEAT_LO
	lda z:code_buf+2
	sta [ptr_c2],y
	ldy #CHEAT_DESC
	lda z:tmp1
	xba	; description stored big-endian
	sta [ptr_c2],y
	sep #$20
	.a8
	ldy #CHEAT_GROUP
	lda z:tmp2
	sta [ptr_c2],y
	rep #$30
	.a16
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
; trainer_get_entry ($97A9) — Reads trainer entry #A (7800 / 02,04,06:6000) -> $77/$79
; -----------------------------------------------------------------------------
trainer_get_entry:
	.a16
	sta z:tmp0
	pha
	phy
	phx
	php
	rep #$20
	lda z:ptr_c2
	pha
	lda z:ptr_c2+2
	pha
	lda z:tmp0
	pha
	lda #$0004
	sta z:trace_id
	; Selects the trainer table page from the index (in 4-byte entries):
	;   [0, $2BC)        $00:7800
	;   [$2BC, $AB8)     $02:6000
	;   [$AB8, $12B4)    $04:6000
	;   [$12B4, $1AB0)   $06:6000
	;   beyond           nothing (code_buf unchanged)
	; BUG (confirmed by tools/emu/check_bios.py, U and G): the NMI and trainer_count
	; store $1FD (509) entries in $7800-$7FF0 and $7FD per $6000 page, and the
	; trainer list (trainer_list_line) splits at $1FC / $7FC, but the 1st page
	; threshold here is $2BC = 700 (= CHEAT_COUNT x CHEAT_SIZE, apparently copied
	; from the cheat list code). Indexes 509..511 read $00:7FF4-7FFF, 512..699 read
	; the EPROM ($00:8000-82EF; index 600 returns the bytes at $00:8160), index 700
	; is the 1st entry of $02:6000, and every later page is shifted.
	; Reachable: the only caller, mh_trainer_toggle, passes the clicked row +
	; trainer_scroll, which goes up to trainer_valid_count. With more than 508
	; candidates left, clicking a row at index >= 508 adds/removes a code other than
	; the one displayed.
	rep #$30
	lda #trainer_table
	sta z:ptr_c2
	lda #^trainer_table
	sta z:ptr_c2+2
	lda z:tmp0
	cmp #CHEATS_TRN_FIRST_P2
	bcc tge_in_main
	cmp #CHEATS_TRN_FIRST_P3
	bcc tge_in_page2
	cmp #CHEATS_TRN_FIRST_P4
	bcc tge_in_page3
	cmp #CHEATS_TRN_INDEX_END
	bcc tge_in_page4
	bra tge_exit
tge_in_page4:	; $97E3
	lda #.loword(trainer_page4)
	sta z:ptr_c2
	lda z:ptr_c2+2
	clc
	adc #^trainer_page4
	sta z:ptr_c2+2
	lda z:tmp0
	sec
	sbc #CHEATS_TRN_FIRST_P4
	sta z:tmp0
	bra tge_read
tge_in_page3:	; $97FA
	lda #.loword(trainer_page3)
	sta z:ptr_c2
	lda z:ptr_c2+2
	clc
	adc #^trainer_page3
	sta z:ptr_c2+2
	lda z:tmp0
	sec
	sbc #CHEATS_TRN_FIRST_P3
	sta z:tmp0
	bra tge_read
tge_in_page2:	; $9811
	lda #.loword(trainer_page2)
	sta z:ptr_c2
	lda z:ptr_c2+2
	clc
	adc #^trainer_page2
	sta z:ptr_c2+2
	lda z:tmp0
	sec
	sbc #CHEATS_TRN_FIRST_P2
	sta z:tmp0
tge_in_main:	; $9826
	bra tge_read	; no effect: branch to the next instruction
tge_read:	; $9828
	; Reads the [bank,hi,lo,val] entry into code_buf (PAR code format).
	lda z:tmp0
	asl a	; x TRAINER_ENTRY_SIZE
	asl a
	sta z:tmp0
	clc
	adc z:ptr_c2
	sta z:ptr_c2
	ldy #$0002
	lda [ptr_c2]
	sta z:code_buf
	lda [ptr_c2],y
	sta z:code_buf+2
tge_exit:	; $983E
	rep #$30
	pla
	sta z:tmp0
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
; trainer_count ($984E) — Counts valid entries (bank 7E/7F) -> $90; $7E=1 if none
; -----------------------------------------------------------------------------
trainer_count:
	.a8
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
	lda #$0005
	sta z:trace_id
	; Counts entries whose bank is $7E/$7F (the others are free),
	; walking $00:7800-7FF0 then $02/$04/$06:6000-7FF0, like the NMI.
	rep #$20
	lda #trainer_table
	sta z:ptr_c2
	lda #^trainer_table
	sta z:ptr_c2+2
	lda #$0000
	sta z:trainer_valid_count
tcnt_loop:	; $9870
	sep #$20
	.a8
	lda [ptr_c2]
	cmp #$7F	; WRAM bank $7F
	beq tcnt_valid
	cmp #$7E	; WRAM bank $7E
	bne tcnt_next
tcnt_valid:	; $987C
	rep #$20
	.a16
	lda z:trainer_valid_count
	clc
	adc #$0001
	sta z:trainer_valid_count
tcnt_next:	; $9886
	rep #$20
	lda z:ptr_c2
	cmp #CHEATS_TRN_LAST
	bcs tcnt_next_page
	clc
	adc #TRAINER_ENTRY_SIZE
	sta z:ptr_c2
	bra tcnt_loop
tcnt_next_page:	; $9897
	lda z:ptr_c2+2
	clc
	adc #$0002	; next SRAM bank (02, 04, 06)
	sta z:ptr_c2+2
	cmp #^trainer_page4+2	; after page $06
	bcs tcnt_done
	lda #.loword(trainer_page2)
	sta z:ptr_c2
	bra tcnt_loop
tcnt_done:	; $98AB
	; result = 1 if no valid entry, 0 otherwise.
	rep #$20
	lda z:trainer_valid_count
	beq tcnt_empty
	sep #$20
	.a8
	lda #$00
	sta z:result
	bra tcnt_exit
tcnt_empty:	; $98B9
	.a16
	sep #$20
	.a8
	lda #$01
	sta z:result
tcnt_exit:	; $98BF
	rep #$30
	.a16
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
; cheat_list_load ($98CC) — Reads entry $76 -> $77-$7D
; -----------------------------------------------------------------------------
cheat_list_load:
	pha
	phx
	phy
	php
	rep #$20
	.a16
	lda z:ptr_c2
	pha
	lda z:ptr_c2+2
	pha
	lda z:tmp0
	pha
	lda #$0006
	sta z:trace_id
	lda #cheat_list
	sta z:ptr_c2
	lda #^cheat_list
	sta z:ptr_c2+2
	; Address of entry number cheat_index: $6300 + 7 x n, then copies the
	; 7 bytes [bank,mid,lo,val,desc_hi,desc_lo,group] into code_buf.
	rep #$20
	lda z:cheat_index
	and #$00FF
	sta z:tmp0
	asl a
	asl a
	asl a
	sec
	sbc z:tmp0
	clc
	adc z:ptr_c2
	sta z:ptr_c2
	lda [ptr_c2]
	sta z:code_buf
	ldy #CHEAT_LO
	lda [ptr_c2],y
	sta z:code_buf+2
	ldy #CHEAT_DESC
	lda [ptr_c2],y
	sta z:code_buf+4
	ldy #CHEAT_GROUP
	sep #$20
	.a8
	lda [ptr_c2],y
	sta z:code_buf+6
	rep #$20
	.a16
	pla
	sta z:tmp0
	pla
	sta z:ptr_c2+2
	pla
	sta z:ptr_c2
	plp
	.a8
	ply
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; cheat_list_find ($9929) — Searches the list for code $77-$7A -> index $7E (FF = not found)
; -----------------------------------------------------------------------------
cheat_list_find:
	.a16
	pha
	phx
	phy
	php
	rep #$20
	lda z:ptr_c2
	pha
	lda z:ptr_c2+2
	pha
	lda #$0007
	sta z:trace_id
	lda #cheat_list
	sta z:ptr_c2
	lda #^cheat_list
	sta z:ptr_c2+2
	; Compares the first 4 bytes [bank,mid,lo,val] of each entry with
	; code_buf (two 16-bit words); result = index, or $FF if absent.
	; The value is part of the key: same address + other value = other code.
	ldx #$0000
clf_loop:	; $9947
	ldy #CHEAT_LO
	lda [ptr_c2]
	cmp z:code_buf
	bne clf_next
	lda [ptr_c2],y
	cmp z:code_buf+2
	bne clf_next
	bra clf_found
clf_next:	; $9958
	lda z:ptr_c2
	clc
	adc #CHEAT_SIZE
	sta z:ptr_c2
	inx
	cpx #CHEAT_COUNT
	bne clf_loop
	sep #$20
	.a8
	lda #$FF	; absent
	sta z:result
	bra clf_exit
clf_found:	; $996E
	.a16
	sep #$20
	.a8
	txa
	sta z:result
clf_exit:	; $9973
	rep #$20
	.a16
	pla
	sta z:ptr_c2+2
	pla
	sta z:ptr_c2
	plp
	ply
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; dead_set_trace_8 ($9980) — Dead code: $9F=8
; -----------------------------------------------------------------------------
dead_set_trace_8:
	.a8
	rep #$20
	.a16
	lda #$0008
	sta z:trace_id
	rts

; -----------------------------------------------------------------------------
; cheat_list_find_free ($9988) — Finds the first empty entry (7E000000) -> $7E (FF = full)
; -----------------------------------------------------------------------------
cheat_list_find_free:
	pha
	phy
	phx
	php
	rep #$20
	lda z:ptr_c2
	pha
	lda z:ptr_c2+2
	pha
	lda #$0009
	sta z:trace_id
	rep #$30
	lda #cheat_list
	sta z:ptr_c2
	lda #^cheat_list
	sta z:ptr_c2+2
	; An empty entry holds the pseudo-code 7E000000 (bank $7E, mid/lo/val zero).
	ldx #$0000
clff_loop:	; $99A8
	ldy #CHEAT_LO
	lda [ptr_c2]
	cmp #$007E	; bank $7E, mid $00
	bne clff_next
	lda [ptr_c2],y
	cmp #$0000	; lo $00, value $00
	bne clff_next
	sep #$20
	.a8
	txa
	sta z:result
	bra clff_exit
clff_next:	; $99C0
	.a16
	rep #$20
	lda z:ptr_c2
	clc
	adc #CHEAT_SIZE
	sta z:ptr_c2
	inx
	cpx #CHEAT_COUNT
	bne clff_loop
	sep #$20
	.a8
	lda #$FF	; list full
	sta z:result
clff_exit:	; $99D6
	rep #$20
	.a16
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
; print_cheat_desc ($99E3) — Displays description #$7B (bank 2 mask, bytes >=$80 = dictionary words)
; -----------------------------------------------------------------------------
print_cheat_desc:
	pha
	phx
	phy
	php
	rep #$20
	lda z:ptr_c6
	pha
	lda z:ptr_c6+2
	pha
	lda z:ptr_ba
	pha
	lda z:ptr_ba+2
	pha
	lda z:tmp1
	pha
	lda z:tmp2
	pha
	lda #$000A
	sta z:trace_id
	; The description number is stored big-endian at code_buf+4: xba.
	; Skips n zero-terminated strings in the mask table (bank 2).
	rep #$20
	lda z:code_buf+4
	xba	; description number (big-endian -> little-endian)
	tay
	lda #.loword(cheat_desc_masks)
	sta z:ptr_ba
	lda #^cheat_desc_masks
	sta z:ptr_ba+2
	cpy #$0000
	beq pcd_mask_found
pcd_skip_mask:	; $9A15
	sep #$20
	.a8
	lda [ptr_ba]
	cmp #$00
	beq pcd_mask_end
	rep #$20
	.a16
	inc z:ptr_ba
	bra pcd_skip_mask
pcd_mask_end:	; $9A23
	.a8
	rep #$20
	.a16
	inc z:ptr_ba
	dey
	beq pcd_mask_found
	bra pcd_skip_mask
pcd_mask_found:	; $9A2C
	; Prints the mask: byte < $80 = character, 0 = end,
	; byte >= $80 = dictionary word number (byte & $7F), followed by a space.
	ldy #$0000
pcd_char_loop:	; $9A2F
	sep #$20
	.a8
	lda [ptr_ba]
	bmi pcd_word	; byte >= $80: dictionary word
	cmp #$00
	beq pcd_exit
	jsr put_char
	rep #$20
	.a16
	inc z:ptr_ba
	sep #$20
	.a8
	bra pcd_char_loop
pcd_word:	; $9A44
	; Dictionary word: skips (byte & $7F) strings in cheat_desc_words.
	rep #$20
	.a16
	and #$007F
	sta z:tmp2
	rep #$20
	lda #.loword(cheat_desc_words)
	sta z:ptr_c2
	lda #^cheat_desc_words
	sta z:ptr_c2+2
	ldy #$0000	; useless (overwritten immediately)
	ldy z:tmp2
	cpy #$0000
	beq pcd_print_word
pcd_skip_word:	; $9A61
	sep #$20
	.a8
	lda [ptr_c2]
	beq pcd_word_end
	rep #$20
	.a16
	inc z:ptr_c2
	bra pcd_skip_word
pcd_word_end:	; $9A6D
	.a8
	rep #$20
	.a16
	inc z:ptr_c2
	dey
	bne pcd_skip_word
pcd_print_word:	; $9A74
	; Prints the word, a space, and resumes the mask.
	rep #$20
	lda z:ptr_c2
	sta z:text_ptr
	lda z:ptr_c2+2
	sta z:text_ptr+2
	jsr print_string
	lda #' '
	jsr put_char
	rep #$20
	inc z:ptr_ba
	sep #$20
	.a8
	bra pcd_char_loop
pcd_exit:	; $9A8F
	rep #$20
	.a16
	pla
	sta z:tmp2
	pla
	sta z:tmp1
	pla
	sta z:ptr_ba+2
	pla
	sta z:ptr_ba
	pla
	sta z:ptr_c6+2
	pla
	sta z:ptr_c6
	plp
	ply
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; cheat_in_list ($9AA8) — Tests whether code $77-$7A is already in the list -> $7E=1/0
; -----------------------------------------------------------------------------
cheat_in_list:
	.a8
	pha
	phy
	phx
	php
	rep #$20
	.a16
	lda z:ptr_c6
	pha
	lda z:ptr_c6+2
	pha
	lda #$000B
	sta z:trace_id
	lda #cheat_list
	sta z:ptr_c6
	lda #^cheat_list
	sta z:ptr_c6+2
	; Same comparison as cheat_list_find (4 bytes, value included), but
	; with Y as offset into the list; result = 1 if present, 0 otherwise.
	ldy #$0000
cil_loop:	; $9AC6
	rep #$20
	lda [ptr_c6],y
	cmp z:code_buf
	bne cil_skip_lo
	iny
	iny
	lda [ptr_c6],y
	cmp z:code_buf+2
	bne cil_next
	bra cil_found
cil_skip_lo:	; $9AD8
	iny
	iny
cil_next:	; $9ADA
	iny
	iny
	iny
	iny
	iny
	cpy #CHEAT_COUNT*CHEAT_SIZE	; end of list
	beq cil_absent
	bra cil_loop
cil_found:	; $9AE6
	sep #$20
	.a8
	lda #$01
	sta z:result
	bra cil_exit
cil_absent:	; $9AEE
	.a16
	sep #$20
	.a8
	lda #$00
	sta z:result
cil_exit:	; $9AF4
	rep #$20
	.a16
	pla
	sta z:ptr_c6+2
	pla
	sta z:ptr_c6
	plp
	.a8
	plx
	ply
	pla
	rts

; -----------------------------------------------------------------------------
; dead_menu_redisplay ($9B01) — Dead code: redisplays the current menu ($A6/$A8)
; -----------------------------------------------------------------------------
dead_menu_redisplay:
	rep #$20
	.a16
	lda z:menu_head_ptr
	sta z:menu_item_ptr
	lda z:menu_head_ptr+2
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; db_get_game_cheat ($9B0E) — Cheat $76 of game $74 -> $77-$7C (6 bytes: bank,mid,lo,val,desc); $7E=0 ok, 1 no game, 2 out of range
; -----------------------------------------------------------------------------
db_get_game_cheat:
	.a8
	pha
	phx
	phy
	php
	rep #$20
	.a16
	lda z:ptr_c6
	pha
	lda z:ptr_c6+2
	pha
	lda z:tmp0
	pha
	; Database walk (bank 2): each game starts with its 16-bit size
	; (skip to the next one). Advances db_game_index games; a zero size
	; (end of database) met along the way gives result = 1.
	; BUG (confirmed by tools/emu/check_bios.py): the size of the game reached is
	; not tested. An index = number of games thus lands on the end marker, whose
	; remainder ("ZOOL", 2 codes) is read as one more game.
	rep #$20
	lda #.loword(cheat_db)
	sta z:ptr_c6
	lda #^cheat_db
	sta z:ptr_c6+2
	lda z:db_game_index
	tay
	cmp #$0000
	beq dgc_game_found
dgc_walk:	; $9B31
	lda [ptr_c6]
	cmp #$0000
	beq dgc_no_game
	clc
	adc z:ptr_c6
	sta z:ptr_c6
	dey
	beq dgc_game_found
	bra dgc_walk
dgc_no_game:	; $9B42
	jmp dgc_err_no_game
dgc_game_found:	; $9B45
	; Skips the size (2 b) and the 1st character of the name, then the rest of the name
	; up to the terminating 0.
	lda z:ptr_c6	; useless
	rep #$20
	inc z:ptr_c6	; skip the size...
	inc z:ptr_c6
	inc z:ptr_c6	; ... and the 1st character of the name
	sep #$20
dgc_skip_name:	; $9B51
	.a8
	lda [ptr_c6]
	cmp #$00
	beq dgc_name_end
	rep #$20
	.a16
	inc z:ptr_c6
	sep #$20
	.a8
	bra dgc_skip_name
dgc_name_end:	; $9B5F
	; Next byte = number of codes for the game: cheat_index must be < nb (otherwise result = 2).
	rep #$20
	.a16
	inc z:ptr_c6
	sep #$20
	.a8
	lda z:ptr_c6	; useless
	lda [ptr_c6]
	dec a	; nb - 1 < cheat_index: out of range
	cmp z:cheat_index
	bcc dgc_err_range
	rep #$20
	.a16
	; Skips nb, then cheat_index x DB_CODE_SIZE (6n = 4n + 2n) bytes.
	inc z:ptr_c6
	rep #$20
	lda z:cheat_index
	and #$00FF
	asl a
	asl a
	sta z:tmp0
	lda z:cheat_index
	and #$00FF
	asl a
	clc
	adc z:tmp0
	sta z:tmp0
	sta z:tmp0	; duplicate
	lda z:ptr_c6
	clc
	adc z:tmp0
	sta z:ptr_c6
	lda z:ptr_c6
	sep #$20
	.a8
	; Copies [bank,mid,lo,val,desc_hi,desc_lo] into code_buf, group = 0 (OFF).
	ldy #$0000
	ldx #$0000
dgc_copy:	; $9B9B
	lda [ptr_c6],y
	sta z:code_buf,x
	inx
	iny
	cpy #DB_CODE_SIZE
	bne dgc_copy
	lda #$00
	sta z:code_buf,x	; group OFF
	sep #$20
	lda #$00	; ok
	sta z:result
	bra dgc_exit
dgc_err_no_game:	; $9BB2
	.a16
	sep #$20
	.a8
	lda #$01	; no game (end of database)
	sta z:result
	bra dgc_exit
dgc_err_range:	; $9BBA
	sep #$20
	lda #$02	; code index out of range
	sta z:result
	bra dgc_exit
dgc_exit:	; $9BC2
	rep #$20
	.a16
	pla
	sta z:tmp0
	pla
	sta z:ptr_c6+2
	pla
	sta z:ptr_c6
	plp
	.a8
	ply
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; db_get_cheat_count ($9BD2) — Cheat count of game $74 -> $77
; -----------------------------------------------------------------------------
db_get_cheat_count:
	pha
	phx
	phy
	php
	rep #$20
	.a16
	lda z:ptr_c6
	pha
	lda z:ptr_c6+2
	pha
	lda z:tmp0
	pha
	lda #$000C
	sta z:trace_id
	; Same walk as db_get_game_cheat; returns the game's number of codes
	; in code_buf (word). If the end of database is reached, neither code_buf nor result
	; is modified.
	rep #$20
	lda #.loword(cheat_db)
	sta z:ptr_c6
	lda #^cheat_db
	sta z:ptr_c6+2
	lda z:db_game_index
	tay
	cmp #$0000
	beq dcc_game_found
dcc_walk:	; $9BFA
	lda [ptr_c6]
	cmp #$0000
	beq dcc_no_game
	clc
	adc z:ptr_c6
	sta z:ptr_c6
	dey
	beq dcc_game_found
	bra dcc_walk
dcc_no_game:	; $9C0B
	jmp dcc_exit
dcc_game_found:	; $9C0E
	lda z:ptr_c6	; useless
	rep #$20
	inc z:ptr_c6
	inc z:ptr_c6
	inc z:ptr_c6
	sep #$20
dcc_skip_name:	; $9C1A
	.a8
	lda [ptr_c6]
	cmp #$00
	beq dcc_name_end
	rep #$20
	.a16
	inc z:ptr_c6
	sep #$20
	.a8
	bra dcc_skip_name
dcc_name_end:	; $9C28
	rep #$20
	.a16
	inc z:ptr_c6
	sep #$20
	.a8
	lda [ptr_c6]
	sta z:code_buf
	lda #$00
	sta z:code_buf+1
dcc_exit:	; $9C36
	rep #$20
	.a16
	pla
	sta z:tmp0
	pla
	sta z:ptr_c6+2
	pla
	sta z:ptr_c6
	plp
	.a8
	ply
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; db_get_game_name ($9C46) — Pointer to name of game $74 -> $77/$79 (bank 2); $7E=1 if end of database
; -----------------------------------------------------------------------------
db_get_game_name:
	.a16
	pha
	phx
	phy
	php
	rep #$20
	lda z:ptr_c6
	pha
	lda z:ptr_c6+2
	pha
	lda #$000D
	sta z:trace_id
	; Same walk; code_buf = long pointer to the name (size + 2).
	; result = 1 if the end of database is passed. BUG (confirmed by
	; tools/emu/check_bios.py): since the game reached is not checked, the game
	; list also shows the leftover "ZOOL" placed after the end marker, as entry 212
	; in U (index 211) and 207 in G (index 206).
	rep #$20
	lda #.loword(cheat_db)
	sta z:ptr_c6
	lda #^cheat_db
	sta z:ptr_c6+2
	sta z:code_buf+2	; name pointer bank
	lda z:db_game_index
	tay
	cmp #$0000
	beq dgn_found
dgn_walk:	; $9C6D
	lda [ptr_c6]
	cmp #$0000
	beq dgn_end_of_db
	clc
	adc z:ptr_c6
	sta z:ptr_c6
	dey
	beq dgn_found
	bra dgn_walk
dgn_end_of_db:	; $9C7E
	sep #$20
	.a8
	lda #$01
	sta z:result
	bra dgn_exit
dgn_found:	; $9C86
	.a16
	rep #$20
	lda z:ptr_c6
	inc a	; skip the size: start of name
	inc a
	sta z:code_buf
	sep #$20
	.a8
	lda #$00
	sta z:result
dgn_exit:	; $9C94
	rep #$20
	.a16
	pla
	sta z:ptr_c6+2
	pla
	sta z:ptr_c6
	plp
	ply
	plx
	pla
	rts

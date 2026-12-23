; game_genie.s — Game Genie -> PAR conversion
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import editor_redraw
.export mh_gg_convert

.segment "GAME_GENIE"


; -----------------------------------------------------------------------------
; mh_gg_convert ($A86A) — CONV: Game Genie -> PAR conversion then redraw
; -----------------------------------------------------------------------------
mh_gg_convert:
	.a8
	.i16
	jsr gg_to_par
	jmp editor_redraw

; -----------------------------------------------------------------------------
; gg_to_par ($A870) — Descrambles the Game Genie code from $77-$7A into $37-$3A (address + value)
; -----------------------------------------------------------------------------
gg_to_par:
	; Game Genie code entered in code_buf: 8 hex digits n0..n7
	; (n0 = high nibble of code_buf). Each digit is first translated by
	; gg_digit_table (GG alphabet DF4709156BC8A23E). After translation:
	;   n2 n3 n4 n5 n6 n7 = ijkl qrst opab cduv wxef ghmn
	; the PAR address is abcdefgh ijklmnop qrstuvwx and the value n0n1.
	; B (high byte of C) is set to 0: gg_*_nibble index via tax with 16-bit X.
	rep #$20
	.a16
	lda #$0000	; B = 0: tax in gg_*_nibble will give a clean index
	sep #$20
	.a8
	; Bank = abcd efgh: abcd taken from n4/n5, efgh from n6/n7.
	lda #$02
	sta z:tmp0
	sta z:tmp1
	jsr gg_combine_bits
	lda z:result
	sta z:edit_code
	lda #$03
	sta z:tmp0
	sta z:tmp1
	jsr gg_combine_bits
	lda z:result	; useless (reloaded immediately)
	lda z:edit_code
	asl a
	asl a
	asl a
	asl a
	clc
	adc z:result
	sta z:edit_code
	; Middle byte = ijkl (n2) mn (n7 bits 1-0) op (n4 bits 3-2).
	lda #$01
	jsr gg_high_nibble
	lda z:result
	jsr gg_decode_digit
	lda z:result
	sta z:edit_code+1
	lda #$03
	jsr gg_low_nibble
	lda z:result
	jsr gg_decode_digit
	lda z:result
	and #$03
	asl a
	asl a
	sta z:tmp0
	lda #$02
	jsr gg_high_nibble
	lda z:result
	jsr gg_decode_digit
	lda z:result
	and #$0C
	lsr a
	lsr a
	clc
	adc z:tmp0
	sta z:tmp0
	lda z:edit_code+1
	asl a
	asl a
	asl a
	asl a
	clc
	adc z:tmp0
	sta z:edit_code+1
	; Low byte = qrst (n3) uv (n5 bits 1-0) wx (n6 bits 3-2).
	lda #$01
	jsr gg_low_nibble
	lda z:result
	jsr gg_decode_digit
	lda z:result
	sta z:edit_code+2
	lda #$02
	jsr gg_low_nibble
	lda z:result
	jsr gg_decode_digit
	lda z:result
	and #$03
	asl a
	asl a
	sta z:tmp0
	lda #$03
	jsr gg_high_nibble
	lda z:result
	jsr gg_decode_digit
	lda z:result
	and #$0C
	lsr a
	lsr a
	clc
	adc z:tmp0
	sta z:tmp0
	lda z:edit_code+2
	asl a
	asl a
	asl a
	asl a
	clc
	adc z:tmp0
	sta z:edit_code+2
	; Value = n0 n1 (not scrambled, only translated).
	lda #$00
	jsr gg_high_nibble
	lda z:result
	jsr gg_decode_digit
	lda z:result
	asl a
	asl a
	asl a
	asl a
	sta z:tmp0
	lda #$00
	jsr gg_low_nibble
	lda z:result
	jsr gg_decode_digit
	lda z:result
	clc
	adc z:tmp0
	sta z:edit_code+3
	rts

; -----------------------------------------------------------------------------
; gg_combine_bits ($A93E) — Combines 2 bits of two GG digits (index $4D/$4F) -> $7E
; -----------------------------------------------------------------------------
gg_combine_bits:
	; result = (high GG digit of code_buf[tmp0] & 3) << 2
	;        | (low GG digit of code_buf[tmp1] >> 2) & 3
	sep #$20
	lda z:tmp0
	jsr gg_high_nibble
	lda z:result
	jsr gg_decode_digit
	lda z:result
	and #$03
	asl a
	asl a
	sta z:tmp0
	lda z:tmp1
	jsr gg_low_nibble
	lda z:result
	jsr gg_decode_digit
	lda z:result
	and #$0C
	lsr a
	lsr a
	sta z:tmp1	; tmp1 overwritten (harmless)
	clc
	adc z:tmp0
	sta z:result
	rts

; -----------------------------------------------------------------------------
; gg_high_nibble ($A96A) — High nibble of $77+A -> $7E
; -----------------------------------------------------------------------------
gg_high_nibble:
	ldx #$0000	; useless: tax overwrites X (B:A in 16 bits)
	tax
	lda z:code_buf,x
	lsr a
	lsr a
	lsr a
	lsr a
	and #$0F
	sta z:result
	rts

; -----------------------------------------------------------------------------
; gg_low_nibble ($A979) — Low nibble of $77+A -> $7E
; -----------------------------------------------------------------------------
gg_low_nibble:
	ldx #$0000	; useless: tax overwrites X (B:A in 16 bits)
	tax
	lda z:code_buf,x
	and #$0F
	sta z:result
	rts

; -----------------------------------------------------------------------------
; gg_decode_digit ($A984) — Value of a GG digit via table $A98C -> $7E
; -----------------------------------------------------------------------------
gg_decode_digit:
	tax
	lda f:gg_digit_table,x
	sta z:result
	rts
gg_digit_table:
	.byte $04,$06,$0D,$0E,$02,$07,$08,$03,$0B,$05,$0C,$09,$0A,$00,$0F,$01

; pclink.s — PC link (Datel development tool)
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.export pclink_send_byte

.segment "PCLINK"


; -----------------------------------------------------------------------------
.ifdef LANG_G
; dead_pclink_read_ctrl ($D4C5) — Dead code: waits for ready state then reads $D520
.else
; dead_pclink_read_ctrl ($D4B4) — Dead code: waits for ready state then reads $D500
.endif
; -----------------------------------------------------------------------------
dead_pclink_read_ctrl:
	.a8
	.i8
	php
	sep #$20
	lda #$00
	xba
	jsr pclink_wait_ready
	lda f:pclink_ctrl
	plp
	rts

; -----------------------------------------------------------------------------
.ifdef LANG_G
; pclink_wait_ready ($D4D4) — Waits for (read $D521 & $C1) == $81
.else
; pclink_wait_ready ($D4C3) — Waits for (read $D501 & $C1) == $81
.endif
; -----------------------------------------------------------------------------
pclink_wait_ready:
	; PC link (Datel development tool): the "registers" are EPROM
	; addresses ($D500... in U, $D520... in G) whose reads are captured by the development hardware.
	php
	sep #$20
pclink_wait_loop:	; $D4C6
	lda f:pclink_status
	and #$C1	; waits for bit 7 = 1, bit 6 = 0, bit 0 = 1
	; ? Meaning of these status bits unknown: they come from the external
	; development hardware, which is not documented.
	cmp #$81
	bne pclink_wait_loop
	plp
	rts

; -----------------------------------------------------------------------------
.ifdef LANG_G
; pclink_send_byte ($D4E3) — Sends A bit by bit by reading $D529+x (1st bit: $D52D/$D52F, next: $D529/$D52B)
.else
; pclink_send_byte ($D4D2) — Sends A bit by bit by reading $D509+x (1st bit: $D50D/$D50F, next: $D509/$D50B)
.endif
; -----------------------------------------------------------------------------
pclink_send_byte:
	.i16
	; Sends A, most significant bit first. For each bit: waits for the ready state, then
	; reads pclink_strobe + X, with X = 0 (bit 0) or 2 (bit 1), +4 for the 1st bit.
	php
	sep #$20
	rep #$10
	phx
	phy
	ldx #$0004	; 1st bit: strobes +4/+6
	ldy #$0008	; 8 bits
pclink_bit_loop:	; $D4DF
	pha
pclink_wait_bit_ready:	; $D4E0
	lda f:pclink_status
	and #$C2	; waits for bit 7 = 1, bit 6 = 0, bit 1 = 0
	; ? Meaning unknown (external development hardware, see pclink_wait_ready).
	cmp #$80
	bne pclink_wait_bit_ready
	pla
	asl a	; most significant bit first
	bcc pclink_strobe_bit
	inx	; bit set: strobe +2
	inx
pclink_strobe_bit:	; $D4F0
	pha
	lda f:pclink_strobe,x	; the read itself sends the bit
	pla
	ldx #$0000	; following bits: strobes +0/+2
	dey
	bne pclink_bit_loop
	ply
	plx
	plp
	rts
.ifdef LANG_G
	.byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
.else
.endif
pclink_ctrl:
	.byte $00
pclink_status:
	.byte $00,$00,$00,$00,$00,$00,$00,$00
pclink_strobe:
	.byte $00,$00,$00,$00,$00,$00,$00

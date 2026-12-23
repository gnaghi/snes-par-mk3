; header.s — date, title and vectors ($00:FFB0)
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import bios_nmi, brk_handler, reset

.segment "HEADER"

; ROM date and title (no standard SNES header: no checksum)
	.byte "19/7/95",$00
	.byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,"DAMON BARWIN 95 "
	.byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	.byte $FF,$FF,$FF,$FF
; interrupt vectors
	.addr $FFFF	; COP
	.addr brk_handler	; BRK
	.addr $FFFF	; ABORT
	.addr bios_nmi	; NMI
	.addr $FFFF
	.addr $FFFF	; IRQ
	.addr $FFFF
	.addr $FFFF
	.addr $FFFF	; COP (emulation)
	.addr $FFFF
	.addr $FFFF	; ABORT (emulation)
	.addr $FFFF	; NMI (emulation)
	.addr reset	; RESET
	.addr $FFFF	; IRQ/BRK (emulation)

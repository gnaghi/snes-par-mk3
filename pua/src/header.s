; header.s — ROM date, title and vectors ($00:FFB0-FFFF)
; Part of the ca65 source of the Datel Programmable Universal Adapter v1.0 firmware (1994).

.include "pua.inc"

.import reset
.export rom_date

.segment "HEADER"

rom_date:	; $FFB0: printed on the credits screen
	.byte "06/07/94", TXT_END	; 6 July 1994
	.res $FFC0 - $FFB9, $FF

	; $FFC0: no SNES header, only the programmer's name
	.byte "DAMON BARWIN    "
	.res $FFFC - $FFD0, $FF	; native vectors $FFE4-$FFEF and emulation $FFF4-$FFFB: $FFFF

	; Emulation-mode vectors
	.addr reset	; $FFFC RESET
	.word $0000	; $FFFE IRQ/BRK: 0 (interrupts are never enabled)

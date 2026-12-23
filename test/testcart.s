; Test cartridge for the emulator: minimal LoROM game exposing observation
; points for PAR MK3 cheats.
;   $7E0010 : main loop counter (16 bits)
;   $7E0012 : value read at patch_site+1 (immediate patchable by a ROM code)
;   $7E0014 : counter incremented by hook_site (DEADC0DE target)
;   $7E0020 : game NMI counter (proves jmp ($6180) chaining)
;   $7E0030 : WRAM cheat target (never written by the game)
.p816
.smart -

.segment "CODE"
reset:
	sei
	clc
	xce
	rep #$30
	.a16
	.i16
	ldx #$1FFF
	txs
	lda #$0000
	tcd
	stz $10
	stz $12
	stz $14
	stz $20
	stz $30
	sep #$20
	.a8
	pha
	plb
	lda #$81                ; NMI + joypad auto-read
	sta $4200
main:
	rep #$20
	.a16
	inc $10
	sep #$20
	.a8
patch_site:
	lda #$11                ; a ROM code on patch_site+1 replaces $11
	sta $12
hook_site:                      ; 4 bytes replaced by JML $006A80 (DEADC0DE)
	lda $14                 ; A5 14
	inc a                   ; 1A
	nop                     ; EA
	sta $14
	wai
	bra main

nmi:
	rep #$20
	pha
	sep #$20
	lda $4210
	rep #$20
	inc $20
	pla
	rti

.export patch_site, hook_site

.segment "HEADER"               ; $00:FFC0
	.byte "PAR TEST CART        "
	.byte $20, $00, $08, $00, $01, $33, $00
	.word $0000, $FFFF
	.word 0, 0, 0, 0, 0, nmi, 0, 0           ; native vectors ($FFE0-$FFEF)
	.word 0, 0, 0, 0, 0, 0, reset, 0          ; emulation vectors ($FFF0-$FFFF)

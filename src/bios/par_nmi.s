; par_nmi.s — NMI engine copied to SRAM $7000 (cheats, trainer, slow motion, LEDs)
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.export nmi_entry, par_nmi_src

.segment "PAR_NMI"


; ==== relocated block "par_nmi": copied from $AE12 ($5E5 bytes), executed at $007000
par_nmi_src:	; ROM address of the block (copy source)
.org $007000

; -----------------------------------------------------------------------------
; nmi_entry ($7000) — PAR NMI: self-modified NOP (RTI = guard), save, D=$6100, Control C=0, $7000=RTI, freeze poke
; -----------------------------------------------------------------------------
nmi_entry:
	.a8
	.i8
	; In-game NMI entry point: slots 5/6 make the CPU read $7000
	; instead of the game's $00:FFEA vector. The engine runs on the game's stack,
	; with the BIOS direct page in SRAM ($6100).
	; This 1st byte is self-modified: NOP ($EA) = armed, RTI ($40) = NMI already running.
	; The engine may last several frames (slow motion, waiting for button release):
	; an NMI arriving meanwhile exits immediately through this RTI.
	nop	; self-modified: NOP (armed) / RTI (NMI running)
	php
	; Full save: A/X/Y in 16 bits, then D and B.
	rep #$20
	.a16
	rep #$10
	.i16
	pha
	phy
	phx
	sep #$20
	.a8
	sep #$10
	.i8
	phd
	phb
	; D = $6100 (BIOS variables in SRAM).
	rep #$20
	.a16
	lda #sram_dp
	tcd
	sep #$20
	.a8
	; Control C = 0, then $7000 = RTI. Every SRAM write of the NMI (guard, DP,
	; stubs, trainer table) happens between this write and Control C = 1 in nmi_exit.
	; ? Whether Control C = 0 really lifts an SRAM write protection is hypothesis
	; H-CC (hdl/README.md): the emulator and the VHDL implement it, but the real
	; LZ95G72 behaviour is unverified on hardware.
	lda #$00
	sta f:PAR_CTRL_C	; ? SRAM writable (H-CC, unverified on hardware)
	lda #NMI_OP_RTI
	sta f:nmi_guard_op	; $7000 = RTI: reentrancy guard

; -----------------------------------------------------------------------------
; nmi_freeze_poke ($7023) — lda #val / sta $bbhhll self-modified by nmi_freeze_first (placeholder $00:8000)
; -----------------------------------------------------------------------------
nmi_freeze_poke:
	; Freeze poke, run on every NMI: "lda #value / sta f:address".
	; Neutral at first (writes $00 to ROM $00:8000); nmi_freeze_first (Select+R) copies
	; into it the address and current value of the 1st trainer entry, which is then frozen.
	lda #$00	; self-modified: frozen value
	sta f:$008000	; self-modified: frozen address (neutral: ROM $00:8000)
	; Joypad read on the previous NMI? If so, process the combos; otherwise read it
	; now (it will be processed on the next NMI). Buttons are therefore evaluated
	; every other frame.
	lda z:joy_lo
	bne nmi_combos
	jsr nmi_read_pad
	jmp nmi_run_stub_slowmo

; -----------------------------------------------------------------------------
; nmi_read_pad ($7033) — Manual serial read of both joypads -> $1B = pad1 XOR pad2 (16 bits)
; -----------------------------------------------------------------------------
nmi_read_pad:
	; Waits for joypad auto-read to finish (HVBJOY bit 0) so as not to
	; disturb it, then reads both joypads manually: latch pulse on
	; $4016, then 16 serial reads. Each bit enters from the left (ror): the 1st bit read
	; (B) ends up in bit 0. The order thus differs from $4218: see NMI_PAD_*.
	sep #$20
nmi_pad_wait_autoread:	; $7035
	lda f:HVBJOY	; bit 0: auto-read in progress
	lsr a
	bcs nmi_pad_wait_autoread
	rep #$20
	sep #$10
	.a16
	lda #$0000
	sta z:tmp1
	sta z:tmp2
	ldy #$00
	sty a:JOYSER0
	sty a:JOYSER1
	ldy #$07	; latch = 1
	sty a:JOYSER0
	sty a:JOYSER1
	ldy #$00	; latch = 0
	sty a:JOYSER0
	sty a:JOYSER1
	ldx #$0F	; 16 bits
nmi_pad_bit_loop:	; $7061
	ldy a:JOYSER0	; joypad 1 serial bit
	tya
	lsr a
	ror z:tmp1
	ldy a:JOYSER1	; joypad 2 serial bit
	tya
	lsr a
	ror z:tmp2
	dex
	bpl nmi_pad_bit_loop
	; The result combines both joypads: with no 2nd joypad, it is the 1st one.
	lda z:tmp2
	eor z:tmp1	; joypad 1 XOR joypad 2
	sta z:joy_lo
	; No effect: the latch is already 0 (cleared before the bit loop), so writing 0
	; to $4016 changes nothing, and $4017 is read-only on the CPU side.
	ldy #$00
	sty a:JOYSER0
	sty a:JOYSER1
	sty a:JOYSER0
	sty a:JOYSER1
	rts

; -----------------------------------------------------------------------------
; nmi_combos ($7087) — Select (or Start)+X/B/Y/A/Up/Down/L/R/Start combos (constants patched if TRAINER-START)
; -----------------------------------------------------------------------------
nmi_combos:
	.a8
	; Whole-word comparison: only these exact combos are recognized.
	; The operands of the first 8 cmp (nmi_combo_consts, $708E...) are increased by 4
	; by launch_setup if the trainer key is START: Select ($04) becomes Start ($08).
	; Select+Start ($70B5) is not modified.
	rep #$20
	.a16
	rep #$10
	.i16
	lda z:joy_lo	; 16-bit serial word (NMI_PAD_*)
	cmp #NMI_PAD_SELECT|NMI_PAD_X	; self-modified (+4 if START)
	beq nmi_combo_same
	cmp #NMI_PAD_SELECT|NMI_PAD_B	; self-modified (+4 if START)
	beq nmi_combo_changed
	cmp #NMI_PAD_SELECT|NMI_PAD_Y	; self-modified (+4 if START)
	beq nmi_combo_decreased
	cmp #NMI_PAD_SELECT|NMI_PAD_A	; self-modified (+4 if START)
	beq nmi_combo_increased
	cmp #NMI_PAD_SELECT|NMI_PAD_UP	; self-modified (+4 if START)
	beq nmi_combo_group_a
	cmp #NMI_PAD_SELECT|NMI_PAD_DOWN	; self-modified (+4 if START)
	beq nmi_combo_group_b
	cmp #NMI_PAD_SELECT|NMI_PAD_L	; self-modified (+4 if START)
	beq nmi_combo_slowmo
	cmp #NMI_PAD_SELECT|NMI_PAD_R	; self-modified (+4 if START)
	beq nmi_combo_freeze
	cmp #NMI_PAD_SELECT|NMI_PAD_START	; never modified
	beq nmi_combo_trainer_reset
	; No combo: discard the reading and go on to the cheats.
	jmp nmi_clear_pad

; -----------------------------------------------------------------------------
; nmi_combo_freeze ($70BD) — Select+R: freezes the first trainer entry
; -----------------------------------------------------------------------------
nmi_combo_freeze:
	jsr nmi_freeze_first
	jmp nmi_after_combo

; -----------------------------------------------------------------------------
; nmi_combo_slowmo ($70C3) — Select+L: toggles slow motion $F3
; -----------------------------------------------------------------------------
nmi_combo_slowmo:
	sep #$20
	.a8
	lda z:slowmo_enabled
	eor #$01
	sta z:slowmo_enabled
	jmp nmi_wait_release

; -----------------------------------------------------------------------------
; nmi_combo_trainer_reset ($70CE) — Select+Start: resets the trainer
; -----------------------------------------------------------------------------
nmi_combo_trainer_reset:
	.a16
	jmp nmi_trainer_reset

; -----------------------------------------------------------------------------
; nmi_combo_same ($70D1) — Select+X: trainer mode 0 (value unchanged)
; -----------------------------------------------------------------------------
nmi_combo_same:
	rep #$20
	lda #NMI_TMODE_SAME
	sta z:tmp_pos	; tmp_pos = trainer mode
	jmp nmi_trainer_compare

; -----------------------------------------------------------------------------
; nmi_combo_changed ($70DB) — Select+B: trainer mode 3 (value changed)
; -----------------------------------------------------------------------------
nmi_combo_changed:
	rep #$20
	lda #NMI_TMODE_DIFF
	sta z:tmp_pos	; tmp_pos = trainer mode
	jmp nmi_trainer_compare

; -----------------------------------------------------------------------------
; nmi_combo_decreased ($70E5) — Select+Y: trainer mode 1 (value decreased)
; -----------------------------------------------------------------------------
nmi_combo_decreased:
	rep #$20
	lda #NMI_TMODE_DEC
	sta z:tmp_pos	; tmp_pos = trainer mode
	jmp nmi_trainer_compare

; -----------------------------------------------------------------------------
; nmi_combo_increased ($70EF) — Select+A: trainer mode 2 (value increased or equal)
; -----------------------------------------------------------------------------
nmi_combo_increased:
	rep #$20
	lda #NMI_TMODE_INC
	sta z:tmp_pos	; tmp_pos = trainer mode
	jmp nmi_trainer_compare

; -----------------------------------------------------------------------------
; nmi_combo_group_a ($70F9) — Select+Up: toggles group A ($9B) and LED1 mode
; -----------------------------------------------------------------------------
nmi_combo_group_a:
	; LED1 shows the active groups: led1_mode bit 0 = group A, bit 1 = group B
	; (1 = fast, 2 = slow, 3 = steady). The LED is turned off right away to start
	; from a known state.
	sep #$20
	.a8
	lda z:group_a_enabled
	eor #$01
	sta z:group_a_enabled
	lda z:led1_mode
	and #<~NMI_LED1
	sta z:tmp_pos
	lda z:group_a_enabled
	clc
	adc z:tmp_pos	; bit 0 = group A
	sta z:led1_mode
	lda z:led_latch
	and #<~NMI_LED1
	sta z:led_latch
	sta f:PAR_LEDS	; LED1 off
	jmp nmi_wait_release

; -----------------------------------------------------------------------------
; nmi_combo_group_b ($711B) — Select+Down: toggles group B ($9C) and LED1 mode
; -----------------------------------------------------------------------------
nmi_combo_group_b:
	.a16
	sep #$20
	.a8
	lda z:group_b_enabled
	eor #$01
	sta z:group_b_enabled
	lda z:led1_mode
	and #<~NMI_LED2
	sta z:tmp_pos
	lda z:group_b_enabled
	asl a	; bit 1 = group B
	clc
	adc z:tmp_pos
	sta z:led1_mode
	lda z:led_latch
	and #<~NMI_LED1
	sta z:led_latch
	sta f:PAR_LEDS	; LED1 off
	jmp nmi_wait_release

; -----------------------------------------------------------------------------
; nmi_after_combo ($713E) — Updates trainer LED2 state then waits for release
; -----------------------------------------------------------------------------
nmi_after_combo:
	.a16
	jsr nmi_trainer_led_state

; -----------------------------------------------------------------------------
; nmi_wait_release ($7141) — Waits until the joypad is released, then for the start of VBlank
; -----------------------------------------------------------------------------
nmi_wait_release:
	; Holds the game (inside the NMI) until all buttons are released, then
	; resyncs on a VBlank start: a combo only acts once.
	jsr nmi_read_pad
	rep #$20
	lda z:joy_lo
	cmp #$0000
	bne nmi_wait_release
	sep #$20
nmi_release_wait_vbl_end:	; $714F
	.a8
	lda f:HVBJOY
	and #NMI_HVBJOY_VBLANK
	bne nmi_release_wait_vbl_end
nmi_release_wait_vbl_start:	; $7157
	lda f:HVBJOY
	and #NMI_HVBJOY_VBLANK
	beq nmi_release_wait_vbl_start

; -----------------------------------------------------------------------------
; nmi_clear_pad ($715F) — $1B/$1C = 0
; -----------------------------------------------------------------------------
nmi_clear_pad:
	sep #$20
	lda #$00
	sta z:joy_lo
	sta z:joy_hi

; -----------------------------------------------------------------------------
; nmi_run_stub_slowmo ($7167) — Runs a cheat stub then, if slow motion is active ($F3,$46), waits $46 frames
; -----------------------------------------------------------------------------
nmi_run_stub_slowmo:
	; Runs ONE WRAM cheat stub (round-robin, one per frame).
	jsr nmi_run_cheat_stub
	; Slow motion (Select+L): waits slowmo_speed extra frames before returning to the game.
	sep #$30
	.i8
	lda z:slowmo_enabled
	beq nmi_leds_exit
	lda z:slowmo_speed
	ldx #$00	; useless: overwritten by tax
	tax
	cpx #$00
	beq nmi_leds_exit

; -----------------------------------------------------------------------------
; nmi_slowmo_wait ($7179) — Waits one frame (aborts if $00:FFEA no longer reads $7000)
; -----------------------------------------------------------------------------
nmi_slowmo_wait:
	; On each wait frame, checks that $00:FFEA still reads $7000: if the NMI hook
	; is gone (switch flipped, pass-through cartridge), the wait is abandoned.
	; One frame = end of VBlank then start of the next VBlank.
	rep #$20
	.a16
	lda f:NMI_VEC_NATIVE	; does the CPU still read the hook?
	cmp #nmi_entry
	beq nmi_slowmo_poll_end
	bra nmi_leds_exit
nmi_slowmo_poll_end:	; $7186
	sep #$20
	.a8
	lda f:HVBJOY
	and #NMI_HVBJOY_VBLANK
	bne nmi_slowmo_wait
nmi_slowmo_wait_vbl:	; $7190
	rep #$20
	.a16
	lda f:NMI_VEC_NATIVE
	cmp #nmi_entry
	beq nmi_slowmo_poll_start
	bra nmi_leds_exit
nmi_slowmo_poll_start:	; $719D
	sep #$20
	.a8
	lda f:HVBJOY
	and #NMI_HVBJOY_VBLANK
	beq nmi_slowmo_wait_vbl
	dex
	bne nmi_slowmo_wait

; -----------------------------------------------------------------------------
; nmi_leds_exit ($71AA) — Waits for VBlank, re-arms $7000=NOP, handles LED1/LED2 blinking
; -----------------------------------------------------------------------------
nmi_leds_exit:
	; Exit: waits to be in VBlank, re-arms $7000 (NOP), then advances the
	; blink counter (0..$20).
	sep #$20
	rep #$10
	.i16
	lda f:HVBJOY
	and #NMI_HVBJOY_VBLANK
	beq nmi_leds_exit
	lda #NMI_OP_NOP
	sta f:nmi_guard_op	; $7000 = NOP: re-armed
	sep #$20
	lda z:led_timer
	inc a
	sta z:led_timer
	cmp #NMI_BLINK_WRAP
	bne nmi_led1
	stz z:led_timer

; -----------------------------------------------------------------------------
; nmi_led1 ($71C9) — LED1 according to $FC: 1 fast blink, 2 slow, 3 steady
; -----------------------------------------------------------------------------
nmi_led1:
	; LED1 per led1_mode: 1 = toggles at $10 and $20 (fast), 2 = toggles at $20
	; (slow), 3 = on. Mode 0: the LED keeps its state.
	lda z:led1_mode
	cmp #NMI_LEDM_FAST
	beq nmi_led1_fast
	cmp #NMI_LEDM_SLOW
	beq nmi_led1_slow
	cmp #NMI_LEDM_ON
	beq nmi_led1_on
	bra nmi_led2
nmi_led1_on:	; $71D9
	lda z:led_latch
	and #<~NMI_LED1
	eor #NMI_LED1
	sta z:led_latch
	bra nmi_led2
nmi_led1_slow:	; $71E3
	lda z:led_timer
	cmp #NMI_BLINK_SLOW
	bne nmi_led2
	lda z:led_latch
	and #NMI_LED1
	eor #NMI_LED1
	sta z:tmp_pos
	lda z:led_latch
	and #<~NMI_LED1
	clc
	adc z:tmp_pos
	sta z:led_latch
	bra nmi_led2
nmi_led1_fast:	; $71FC
	lda z:led_timer
	cmp #NMI_BLINK_FAST
	beq nmi_led1_toggle
	cmp #NMI_BLINK_SLOW
	bne nmi_led2
nmi_led1_toggle:	; $7206
	lda z:led_latch
	and #NMI_LED1
	eor #NMI_LED1
	sta z:tmp_pos
	lda z:led_latch
	and #<~NMI_LED1
	clc
	adc z:tmp_pos
	sta z:led_latch
	bra nmi_led2

; -----------------------------------------------------------------------------
; nmi_led2 ($7219) — LED2 according to $FD: 1 fast blink, 2 slow, 3 steady, 0 off
; -----------------------------------------------------------------------------
nmi_led2:
	; LED2 per led2_mode (trainer state), same encoding; 0 = off.
	sep #$20
	lda z:led2_mode
	cmp #NMI_LEDM_FAST
	beq nmi_led2_fast
	cmp #NMI_LEDM_SLOW
	beq nmi_led2_slow
	cmp #NMI_LEDM_ON
	beq nmi_led2_on
	lda z:led_latch
	and #<~NMI_LED2
	sta z:led_latch
	bra nmi_exit
nmi_led2_on:	; $7231
	lda z:led_latch
	and #<~NMI_LED2
	eor #NMI_LED2
	sta z:led_latch
	bra nmi_exit
nmi_led2_slow:	; $723B
	lda z:led_timer
	cmp #NMI_BLINK_SLOW
	bne nmi_exit
	lda z:led_latch
	and #NMI_LED2
	eor #NMI_LED2
	sta z:tmp_pos
	lda z:led_latch
	and #<~NMI_LED2
	clc
	adc z:tmp_pos
	sta z:led_latch
	bra nmi_exit
nmi_led2_fast:	; $7254
	lda z:led_timer
	cmp #NMI_BLINK_FAST
	beq nmi_led2_toggle
	cmp #NMI_BLINK_SLOW
	bne nmi_exit
nmi_led2_toggle:	; $725E
	lda z:led_latch
	and #NMI_LED2
	eor #NMI_LED2
	sta z:tmp_pos
	lda z:led_latch
	and #<~NMI_LED2
	clc
	adc z:tmp_pos
	sta z:led_latch
	bra nmi_exit

; -----------------------------------------------------------------------------
; nmi_exit ($7271) — Writes LEDs, Control C=1, restores, jmp ($6180) (patched to RTI by 00600000)
; -----------------------------------------------------------------------------
nmi_exit:
	; Writes the LED state, Control C = 1 (SRAM protected during the game under H-CC),
	; restores the registers in 16 bits then the game's P.
	lda z:led_latch
	sta f:PAR_LEDS	; bits 0/1 = LED1/LED2
	lda #$01
	sta f:PAR_CTRL_C	; ? SRAM write-protected (H-CC, unverified on hardware); no SRAM write follows
	sep #$10
	.i8
	sep #$20
	plb
	pld
	rep #$10
	.i16
	rep #$20
	.a16
	plx
	ply
	pla
	plp
	.a8
	.i8
	; Chains to the game's native NMI (vector saved at $6180 by read_cart_header).
	; Self-modified: launch_setup writes RTI ($40) here if pseudo-code 00600000 is present.
	jmp (sram_dp+game_nmi_vector)	; self-modified: RTI if 00600000

; -----------------------------------------------------------------------------
; nmi_run_cheat_stub ($728E) — Calls stub $6600+9*$96 (round-robin) via jmp ($614D)
; -----------------------------------------------------------------------------
nmi_run_cheat_stub:
	; Jumps to stub number stub_index (address $6600 + 9 x index) via jmp ($614D).
	; The stub pokes its value, advances stub_index and does the rts of this jsr.
	rep #$20
	lda z:stub_index
	asl a	; x 8
	asl a
	asl a
	clc
	adc z:stub_index	; + index = x 9 (STUB_SIZE)
	sta z:tmp0
	.a16
	lda #cheat_stubs
	clc
	adc z:tmp0
	sta z:tmp0
	sep #$20
	jmp (sram_dp+tmp0)	; jmp ($614D)

; -----------------------------------------------------------------------------
; nmi_trainer_compare ($72A7) — Trainer comparison pass according to mode $AE; eliminates non-matching entries
; -----------------------------------------------------------------------------
nmi_trainer_compare:
	.i16
	; One trainer search pass (mode in tmp_pos): for each valid entry
	; (bank 7E/7F), compares the current WRAM byte with the stored value; the entry is
	; eliminated (set to 0) if the mode condition is false, otherwise the value is updated.
	; Then: compaction (nmi_trainer_compact) and refill (nmi_trainer_refill).
	; Table: $00:7800-7FF3, then $02/$04/$06:6000-7FEF.
	rep #$20
	rep #$10
	lda #trainer_table
	sta z:ptr_c2
	lda #^trainer_table
	sta z:ptr_c2+2

; -----------------------------------------------------------------------------
; nmi_trainer_cmp_loop ($72B5) — Loop over the trainer table (7800, then 02/04/06:6000)
; -----------------------------------------------------------------------------
nmi_trainer_cmp_loop:
	sep #$20
	.a8
	lda [ptr_c2]	; entry bank (0 = empty)
	cmp #NMI_WRAM_BANK_LO
	beq nmi_trainer_cmp_entry
	cmp #NMI_WRAM_BANK_HI
	beq nmi_trainer_cmp_entry
nmi_trainer_cmp_next:	; $72C1
	; Next entry; at end of page, moves to the next SRAM bank ($6000).
	rep #$20
	.a16
	lda z:ptr_c2
	cmp #NMI_TRAINER_PAGE_END
	bcs nmi_trainer_cmp_next_page
	lda z:ptr_c2
	clc
	adc #TRAINER_ENTRY_SIZE
	sta z:ptr_c2
	bra nmi_trainer_cmp_loop
nmi_trainer_cmp_next_page:	; $72D4
	lda z:ptr_c2+2
	clc
	adc #NMI_TRAINER_BANK_STEP
	sta z:ptr_c2+2
	cmp #NMI_TRAINER_BANK_END
	bcs nmi_trainer_cmp_done
	lda #.loword(trainer_page2)
	sta z:ptr_c2
	bra nmi_trainer_cmp_loop
nmi_trainer_cmp_done:	; $72E8
	jmp nmi_trainer_compact

; -----------------------------------------------------------------------------
; nmi_trainer_refill_entry ($72EB) — Unreferenced entry point (no jump, no $72EB word in the ROM, not a mode table slot): jmp nmi_trainer_refill
; -----------------------------------------------------------------------------
nmi_trainer_refill_entry:
	.a8
	jmp nmi_trainer_refill

; -----------------------------------------------------------------------------
; nmi_trainer_cmp_entry ($72EE) — Reads the current value at [bank:hi:lo] and dispatches jmp ($61B6)
; -----------------------------------------------------------------------------
nmi_trainer_cmp_entry:
	; ptr_ba = 24-bit address of the entry ([bank], then hi,lo word swapped by xba).
	; trainer_mode_vec = nmi_trainer_mode_table + 3 x mode (3-byte jmp).
	rep #$30
	.a16
	lda [ptr_c2]
	and #$00FF	; bank
	sta z:ptr_ba+2
	ldy #NMI_TE_HI
	lda [ptr_c2],y	; hi,lo
	xba	; -> lo,hi
	sta z:ptr_ba
	rep #$20
	lda z:tmp_pos
	asl a
	sta z:trainer_mode_vec
	clc
	adc z:tmp_pos
	sta z:trainer_mode_vec
	lda #nmi_trainer_mode_table
	clc
	adc z:trainer_mode_vec
	sta z:trainer_mode_vec
	jmp (sram_dp+trainer_mode_vec)	; jmp ($61B6)

; -----------------------------------------------------------------------------
; nmi_trainer_mode_table ($7316) — Table of the 4 comparison modes
; -----------------------------------------------------------------------------
nmi_trainer_mode_table:
	; Jump table indexed by mode (3 bytes per entry).
	jmp nmi_trainer_mode_same
nmi_trainer_jmp_dec:	; $7319
	jmp nmi_trainer_mode_dec
nmi_trainer_jmp_inc:	; $731C
	jmp nmi_trainer_mode_inc
nmi_trainer_jmp_diff:	; $731F
	jmp nmi_trainer_mode_diff

; -----------------------------------------------------------------------------
; nmi_trainer_mode_same ($7322) — Mode 0: keep if unchanged
; -----------------------------------------------------------------------------
nmi_trainer_mode_same:
	sep #$20
	.a8
	rep #$10
	ldy #NMI_TE_VALUE
	lda [ptr_ba]	; current value
	cmp [ptr_c2],y	; stored value
	bne nmi_trainer_eliminate	; changed: eliminated
	jmp nmi_trainer_cmp_next

; -----------------------------------------------------------------------------
; nmi_trainer_mode_dec ($7332) — Mode 1: keep if decreased (stores value)
; -----------------------------------------------------------------------------
nmi_trainer_mode_dec:
	.a16
	sep #$20
	.a8
	rep #$10
	ldy #NMI_TE_VALUE
	lda [ptr_ba]
	cmp [ptr_c2],y
	bcs nmi_trainer_eliminate	; not decreased: eliminated
	sta [ptr_c2],y	; store the new value
	jmp nmi_trainer_cmp_next

; -----------------------------------------------------------------------------
; nmi_trainer_mode_inc ($7344) — Mode 2: keep if >= (stores value)
; -----------------------------------------------------------------------------
nmi_trainer_mode_inc:
	.a16
	sep #$20
	.a8
	rep #$10
	ldy #NMI_TE_VALUE
	lda [ptr_ba]
	cmp [ptr_c2],y
	bcc nmi_trainer_eliminate	; decreased: eliminated
	sta [ptr_c2],y	; store the new value
	jmp nmi_trainer_cmp_next

; -----------------------------------------------------------------------------
; nmi_trainer_mode_diff ($7356) — Mode 3: keep if different (stores value)
; -----------------------------------------------------------------------------
nmi_trainer_mode_diff:
	.a16
	sep #$20
	.a8
	rep #$10
	ldy #NMI_TE_VALUE
	lda [ptr_ba]
	cmp [ptr_c2],y
	beq nmi_trainer_eliminate	; unchanged: eliminated
	sta [ptr_c2],y	; store the new value
	jmp nmi_trainer_cmp_next

; -----------------------------------------------------------------------------
; nmi_trainer_eliminate ($7368) — Clears the entry (00000000)
; -----------------------------------------------------------------------------
nmi_trainer_eliminate:
	rep #$20
	.a16
	ldy #NMI_TE_LO
	lda #$0000
	sta [ptr_c2]
	sta [ptr_c2],y
	jmp nmi_trainer_cmp_next

; -----------------------------------------------------------------------------
; nmi_trainer_compact ($7377) — Compacts the table: moves non-zero entries into the holes
; -----------------------------------------------------------------------------
nmi_trainer_compact:
	; Compaction: ptr_c6 = 1st hole in the table (otherwise table full: nothing to refill).
	; Then ptr_c2 looks for each non-empty entry beyond it and moves it into the hole;
	; entries keep their order and the holes end up at the tail of the table.
	rep #$30
	lda #trainer_table
	sta z:ptr_c6
	lda #^trainer_table
	sta z:ptr_c6+2
nmi_compact_find_hole:	; $7383
	lda [ptr_c6]	; bank,hi zero = hole
	cmp #$0000
	beq nmi_compact_start
	lda z:ptr_c6
	clc
	adc #TRAINER_ENTRY_SIZE
	sta z:ptr_c6
	cmp #NMI_TRAINER_PAGE_END
	bcs nmi_compact_hole_page
	bra nmi_compact_find_hole
nmi_compact_hole_page:	; $7399
	lda z:ptr_c6+2
	clc
	adc #NMI_TRAINER_BANK_STEP
	sta z:ptr_c6+2
	cmp #NMI_TRAINER_BANK_END
	bcs nmi_compact_table_full
	lda #.loword(trainer_page2)
	sta z:ptr_c6
	bra nmi_compact_find_hole
nmi_compact_table_full:	; $73AD
	jmp nmi_after_combo
nmi_compact_start:	; $73B0
	rep #$20
	lda z:ptr_c6
	sta z:ptr_c2
	lda z:ptr_c6+2
	sta z:ptr_c2+2
nmi_compact_find_entry:	; $73BA
	lda [ptr_c2]
	cmp #$0000
	beq nmi_compact_skip_hole
	bra nmi_compact_move
nmi_compact_skip_hole:	; $73C3
	lda z:ptr_c2
	clc
	adc #TRAINER_ENTRY_SIZE
	sta z:ptr_c2
	cmp #NMI_TRAINER_PAGE_END
	bcs nmi_compact_skip_page
	bra nmi_compact_find_entry
nmi_compact_skip_page:	; $73D2
	lda z:ptr_c2+2
	clc
	adc #NMI_TRAINER_BANK_STEP
	sta z:ptr_c2+2
	cmp #NMI_TRAINER_BANK_END
	bcs nmi_trainer_refill
	lda #.loword(trainer_page2)
	sta z:ptr_c2
	bra nmi_compact_find_entry
nmi_compact_move:	; $73E6
	; Moves entry [ptr_c2] to [ptr_c6], clears the source, advances the destination.
	rep #$20
	ldy #NMI_TE_LO
	lda [ptr_c2]	; bank,hi
	sta [ptr_c6]
	lda [ptr_c2],y	; lo,value
	sta [ptr_c6],y
	lda #$0000
	sta [ptr_c2]
	sta [ptr_c2],y
	lda z:ptr_c6
	clc
	adc #TRAINER_ENTRY_SIZE
	sta z:ptr_c6
	cmp #NMI_TRAINER_PAGE_END
	bcs nmi_compact_dest_page
	bra nmi_compact_find_entry
nmi_compact_dest_page:	; $7409
	lda z:ptr_c6+2
	clc
	adc #NMI_TRAINER_BANK_STEP
	sta z:ptr_c6+2
	lda #.loword(trainer_page2)
	sta z:ptr_c6
	bra nmi_compact_find_entry

; -----------------------------------------------------------------------------
; nmi_trainer_refill ($7418) — Fills the holes with the next WRAM addresses ($82/$84) and their values
; -----------------------------------------------------------------------------
nmi_trainer_refill:
	; Refill: the tail holes receive the next WRAM addresses
	; (trainer_scan_ptr, from $7E:0000 to $7F:FFFF) with their current value.
	; The table is thus a sliding window over the whole WRAM.
	rep #$30
	lda z:trainer_scan_ptr
	sta z:ptr_c6
	lda z:trainer_scan_ptr+2
	sta z:ptr_c6+2
	lda z:ptr_c6+2	; WRAM fully scanned?
	cmp #NMI_WRAM_BANK_END
	bcs nmi_refill_done
	lda #trainer_table
	sta z:ptr_c2
	lda #^trainer_table
	sta z:ptr_c2+2
nmi_refill_loop:	; $7433
	rep #$20
	lda [ptr_c2]	; hole?
	cmp #$0000
	bne nmi_refill_next
	; Writes [bank,00] then, at +1, the hi,lo word: the entry becomes [bank,hi,lo].
	ldy #NMI_TE_HI
	lda z:ptr_c6+2
	sta [ptr_c2]
	lda z:ptr_c6
	xba
	sta [ptr_c2],y
	ldy #NMI_TE_VALUE
	sep #$20
	.a8
	lda [ptr_c6]	; current value of the WRAM byte
	sta [ptr_c2],y
	rep #$20
	.a16
	lda z:ptr_c6	; next WRAM address
	clc
	adc #$0001
	sta z:ptr_c6
	cmp #$0000
	bne nmi_refill_next
	lda z:ptr_c6+2	; carry into the bank
	clc
	adc #$0001
	sta z:ptr_c6+2
	cmp #NMI_WRAM_BANK_END
	bcs nmi_refill_done
nmi_refill_next:	; $746D
	rep #$20
	lda z:ptr_c2
	clc
	adc #TRAINER_ENTRY_SIZE
	sta z:ptr_c2
	cmp #NMI_TRAINER_PAGE_END
	bcs nmi_refill_next_page
	bra nmi_refill_loop
nmi_refill_next_page:	; $747E
	lda z:ptr_c2+2
	clc
	adc #NMI_TRAINER_BANK_STEP
	sta z:ptr_c2+2
	cmp #NMI_TRAINER_BANK_END
	bcs nmi_refill_done
	lda #.loword(trainer_page2)
	sta z:ptr_c2
	bra nmi_refill_loop
nmi_refill_done:	; $7492
	rep #$20
	lda z:ptr_c6
	sta z:trainer_scan_ptr
	lda z:ptr_c6+2
	sta z:trainer_scan_ptr+2
	jmp nmi_after_combo

; -----------------------------------------------------------------------------
; nmi_trainer_reset ($749F) — Clears the table, scan restarts at $7E:0000
; -----------------------------------------------------------------------------
nmi_trainer_reset:
	; Select+Start: clears the whole table and restarts the scan at $7E:0000.
	; The next pass will fill the table from the start of WRAM.
	rep #$30
	lda #$0000
	sta z:trainer_scan_ptr
	lda #NMI_WRAM_BANK_LO	; restart at $7E:0000
	sta z:trainer_scan_ptr+2
	lda #trainer_table
	sta z:ptr_c2
	lda #^trainer_table
	sta z:ptr_c2+2
nmi_reset_loop:	; $74B5
	lda z:ptr_c2
	cmp #NMI_TRAINER_CLEAR_END
	bcs nmi_reset_next_page
	bra nmi_reset_clear_entry
nmi_reset_next_page:	; $74BE
	lda #.loword(trainer_page2)
	sta z:ptr_c2
	lda z:ptr_c2+2
	clc
	adc #NMI_TRAINER_BANK_STEP
	sta z:ptr_c2+2
	cmp #NMI_TRAINER_BANK_END
	bcs nmi_reset_done
nmi_reset_clear_entry:	; $74D0
	lda #$0000
	sta [ptr_c2]
	ldy #NMI_TE_LO
	sta [ptr_c2],y
	lda z:ptr_c2
	clc
	adc #TRAINER_ENTRY_SIZE
	sta z:ptr_c2
	bra nmi_reset_loop
nmi_reset_done:	; $74E4
	jmp nmi_after_combo

; -----------------------------------------------------------------------------
; nmi_freeze_first ($74E7) — Copies the first trainer entry (value read, address) into the freeze poke $7023
; -----------------------------------------------------------------------------
nmi_freeze_first:
	; Select+R: if the 1st trainer entry is valid, reads its current value and
	; copies it, with the address, into the freeze poke operands ($7023).
	rep #$20
	lda #trainer_table
	sta z:ptr_c2
	lda #^trainer_table
	sta z:ptr_c2+2
	lda #nmi_freeze_poke	; freeze poke operands
	sta z:ptr_c6
	lda #^nmi_freeze_poke
	sta z:ptr_c6+2
	sep #$20
	.a8
	rep #$10
	ldy #$0000
	lda [ptr_c2],y
	cmp #NMI_WRAM_BANK_LO
	beq nmi_freeze_copy
	cmp #NMI_WRAM_BANK_HI
	beq nmi_freeze_copy
	bra nmi_freeze_none
nmi_freeze_copy:	; $7510
	ldy #$0000
	lda [ptr_c2],y
	sta z:freeze_src_ptr+2
	iny
	lda [ptr_c2],y
	sta z:freeze_src_ptr+1
	iny
	lda [ptr_c2],y
	sta z:freeze_src_ptr
	lda [freeze_src_ptr]	; current value of the frozen byte
	ldy #NMI_TE_VALUE
	sta [ptr_c2],y	; stored in the entry
	ldy #nmi_freeze_value-nmi_freeze_poke
	sta [ptr_c6],y	; -> lda #value
	ldy #NMI_TE_LO
	lda [ptr_c2],y
	ldy #nmi_freeze_addr-nmi_freeze_poke
	sta [ptr_c6],y	; -> sta f: (low byte)
	ldy #NMI_TE_HI
	lda [ptr_c2],y
	ldy #nmi_freeze_addr-nmi_freeze_poke+1
	sta [ptr_c6],y	; -> high byte
	ldy #$0000
	lda [ptr_c2],y
	ldy #nmi_freeze_addr-nmi_freeze_poke+2
	sta [ptr_c6],y	; -> bank
	rts
nmi_freeze_none:	; $754C
	rts

; -----------------------------------------------------------------------------
; nmi_trainer_led_state ($754D) — Counts entries ($CA) -> $FD: 0 entries=steady, 1=fast blink, stable for 4 passes=slow
; -----------------------------------------------------------------------------
nmi_trainer_led_state:
	.a16
	; Counts entries (up to the 1st hole, the table being compacted) and derives LED2:
	; 0 entries = steady, 1 entry = fast (found!), count stable over 4 passes and
	; < 500 = slow, otherwise off.
	rep #$20
	lda #trainer_table
	sta z:ptr_c2
	lda #^trainer_table
	sta z:ptr_c2+2
	lda #$0000
	sta z:trainer_nmi_count
nmi_ledst_count_loop:	; $755E
	lda [ptr_c2]
	cmp #$0000
	beq nmi_ledst_counted	; hole = end of entries (compacted table)
	lda z:trainer_nmi_count
	clc
	adc #$0001
	sta z:trainer_nmi_count
	lda z:ptr_c2
	clc
	adc #TRAINER_ENTRY_SIZE
	sta z:ptr_c2
	cmp #NMI_TRAINER_PAGE_END
	bcs nmi_ledst_next_page
	bra nmi_ledst_count_loop
nmi_ledst_next_page:	; $757C
	lda z:ptr_c2+2
	clc
	adc #NMI_TRAINER_BANK_STEP
	sta z:ptr_c2+2
	cmp #NMI_TRAINER_BANK_END
	bcs nmi_ledst_counted
	lda #.loword(trainer_page2)
	sta z:ptr_c2
	bra nmi_ledst_count_loop
nmi_ledst_counted:	; $7590
	; Stable count (non-zero, < 500, equal to the previous one): one more pass.
	rep #$20
	lda z:trainer_nmi_count
	cmp #$0000
	beq nmi_ledst_changed
	cmp #NMI_TRAINER_MAX
	bcs nmi_ledst_changed
	lda z:trainer_nmi_count
	cmp z:trainer_prev_count	; same count as the previous pass?
	bne nmi_ledst_changed
	sep #$20
	.a8
	lda z:trainer_stable_cnt
	clc
	adc #$01
	sta z:trainer_stable_cnt
	cmp #NMI_TRAINER_STABLE
	bcc nmi_ledst_by_count
	bra nmi_ledst_stable
nmi_ledst_changed:	; $75B3
	.a16
	sep #$20
	.a8
	lda #$00
	sta z:trainer_stable_cnt
nmi_ledst_by_count:	; $75B9
	rep #$20
	.a16
	lda z:trainer_nmi_count
	sta z:trainer_prev_count
	cmp #$0000
	beq nmi_ledst_empty
	cmp #$0001
	beq nmi_ledst_single
	sep #$20
	.a8
	lda #NMI_LEDM_OFF
	sta z:led2_mode
	rts
nmi_ledst_empty:	; $75D0
	.a16
	sep #$20
	.a8
	lda #NMI_LEDM_ON
	sta z:led2_mode
	rts
nmi_ledst_single:	; $75D7
	.a16
	sep #$20
	.a8
	lda #NMI_LEDM_FAST
	sta z:led2_mode
	rts
nmi_ledst_stable:	; $75DE
	sep #$20
	lda #NMI_LEDM_SLOW
	sta z:led2_mode
	rts
.reloc

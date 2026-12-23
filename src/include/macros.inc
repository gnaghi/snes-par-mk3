; BIOS data macros

; ---- cheat database (bank 2)
; Game: [length:2][name\0][code count]; the length runs up to the next game's label.
.macro GAME next, name, count
	.local start
start:
	.word next - start
	.asciiz name
	.byte count
.endmacro

; Code: 24-bit address, value, description number (16-bit big-endian)
.macro CHEAT addr, val, desc
	.byte ^(addr), >(addr), <(addr), val, >(desc), <(desc)
.endmacro

; ---- menus (see menu_engine.s)
; [suivant:2][ligne][colonne][largeur][hauteur][type][handler:3][0][texte1:3][0]...
MENU_BUTTON = 0
MENU_LIST   = 1
MENU_OPTION = 2
MENU_KEYPAD = 3

; Item with 2 texts (button, list, keypad): help (bottom line) then label (inside the box)
.macro MENU_ITEM next, row, col, width, height, type, handler, help, label
	.word next
	.byte row, col, width, height, type
	.faraddr handler
	.byte 0
	.faraddr help
	.byte 0
	.faraddr label
	.byte 0
.endmacro

; Cycling option: help, DP variable + list of choice labels (MENU_CHOICE ...) ended by MENU_END
.macro MENU_OPTION next, row, col, width, height, handler, help, var
	.word next
	.byte row, col, width, height, MENU_OPTION
	.faraddr handler
	.byte 0
	.faraddr help
	.byte 0
	.word var
.endmacro

.macro MENU_CHOICE text
	.faraddr text
	.byte 0
.endmacro

; End of list (of items or of choices)
.macro MENU_END
	.word 0
.endmacro

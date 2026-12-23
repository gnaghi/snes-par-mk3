; texts.s — user interface texts
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.export txt_0_1_2_3, txt_0_1_2_3_2, txt_a, txt_accept, txt_accept_code_to_transfer, txt_action_replay_iii_programming
.export txt_activate_game_cartridge, txt_active_method, txt_all, txt_are_you_sure_you, txt_b, txt_back_to_cheat_entry
.export txt_background_off, txt_background_on, txt_box_type_01, txt_box_type_02, txt_box_type_03, txt_box_type_04
.export txt_box_type_05, txt_box_type_06, txt_box_type_07, txt_box_type_selection, txt_cancel, txt_cheat_screen
.export txt_cheat_selection, txt_choose_new_description, txt_choose_speed_of_slow, txt_clear_cheats, txt_clears_all_entered_cheats, txt_conv
.export txt_convert_code_to_action, txt_copy_codes_to_cheat, txt_current_code, txt_current_description, txt_current_parameter_description, txt_current_parameter_value
.export txt_datel_electronics_c_1995, txt_display_valid_trainer_entries, txt_dont_reset, txt_down_cheat_list_by, txt_down_cheat_list_by_2, txt_down_cheat_list_by_3
.export txt_down_cheat_list_by_4, txt_enter_cheats, txt_enter_cheats_2, txt_enter_new_cheat_codes, txt_enter_new_codes, txt_game_selection
.export txt_games_list, txt_joypad, txt_keyboard, txt_keypad_to_enter_new, txt_leave_the_cheat_list, txt_main_menu
.export txt_menu, txt_moving_background_on_off, txt_no_cartridge_found, txt_no_frills_standard_mode, txt_no_possibilities_in_trainer, txt_o_k
.export txt_off, txt_ok_reset, txt_on, txt_options, txt_parameter, txt_parameter_2
.export txt_parameter_3, txt_parameters, txt_possibilities, txt_preset, txt_quick_menu, txt_remove_all
.export txt_remove_codes_from_cheat, txt_reset_current_code_to, txt_resets_the_whole_list, txt_return_to_main_screen, txt_rst, txt_select_preset_game_entry
.export txt_select_start_clear_trainer, txt_selects_activation_method, txt_slowmo_off, txt_special_functions, txt_speed_one, txt_speed_three
.export txt_speed_two, txt_start_game, txt_start_select_clear_trainer, txt_this_will_reset_the, txt_toggle_this_cheat_code, txt_toggles_between_pal_and
.export txt_toggles_trainer_key, txt_trainer_controls, txt_trainer_select, txt_trainer_start, txt_transfer_all, txt_transfer_codes_into_cheat
.export txt_u_k_eur, txt_up_cheat_list_by, txt_up_cheat_list_by_2, txt_up_cheat_list_by_3, txt_up_cheat_list_by_4, txt_update_cheat
.export txt_update_current_cheat_code, txt_update_current_game_code, txt_update_parameter, txt_usa_jap, txt_view_and_edit_stored, txt_x
.export txt_x_2, txt_x_3

.segment "TEXTS"

txt_no_possibilities_in_trainer:
	.byte "  KEINE PARAMETER VORHANDEN.",$0A,$0D,"BITTE STARTEN SIE DEN TRAINER",$0A,$0D,"  WAEHREND DES SPIELS ERNEUT.",$00
txt_trainer_controls:
	.byte "ZEIGT DIE TASTENBELEGUNG AN",$00
txt_joypad:
	.byte "JOYPAD",$00
txt_moving_background_on_off:
	.byte "BEWEGENDER HINTERGRUND EIN/AUS",$00
txt_background_on:
	.byte "HINTERGRUND AN ",$00
txt_background_off:
	.byte "HINTERGRUND AUS",$00
txt_toggles_trainer_key:
	.byte "AENDERT D. TRAINER-BELEGUNG",$00
txt_trainer_select:
	.byte "TRAINER-SELECT",$00
txt_trainer_start:
	.byte "TRAINER-START ",$00
txt_back_to_cheat_entry:
	.byte "ZURUECK ZUM CODEMENUE",$00
txt_cheat_screen:
	.byte "CODEMENUE",$00
txt_box_type_selection:
	.byte "FORMAUSWAHL DER MENUEFELDER",$00
txt_box_type_01:
	.byte "MENUEFELD 01",$00
txt_box_type_02:
	.byte "MENUEFELD 02",$00
txt_box_type_03:
	.byte "MENUEFELD 03",$00
txt_box_type_04:
	.byte "MENUEFELD 04",$00
txt_box_type_05:
	.byte "MENUEFELD 05",$00
txt_box_type_06:
	.byte "MENUEFELD 06",$00
txt_box_type_07:
	.byte "MENUEFELD 07",$00
	.byte "MENUEFELD 08",$00
txt_options:
	.byte "OPTIONEN",$00
txt_special_functions:
	.byte "SPEZIELLE FUNKTIONEN",$00
	.byte "TEST MENU",$00
txt_convert_code_to_action:
	.byte "WANDELT CODE IN PARAMETER UM",$00
txt_conv:
	.byte "KONV",$00
txt_accept:
	.byte "ACCEPT",$00
txt_cancel:
	.byte "CANCEL",$00
txt_transfer_all:
	.byte "ALLE KOPIEREN",$00
txt_remove_all:
	.byte "ALLE LOESCHEN",$00
txt_remove_codes_from_cheat:
	.byte "CODES AUS DER LISTE ENTFERNEN",$00
txt_copy_codes_to_cheat:
	.byte "KOPIERT DIE CODES IN DIE LISTE",$00
txt_parameter_3:
	.byte "PARAMETER",$00
txt_parameter_2:
	.byte "PARAMETER",$00
txt_parameter:
	.byte "PARAMETER",$00
	.byte "ALL THE FRILLS MODE",$00
	.byte "PRO MODE",$00
txt_enter_new_cheat_codes:
	.byte "NEUE CODES EINGEBEN",$00
txt_enter_cheats:
	.byte "CODES EINGEBEN",$00
txt_are_you_sure_you:
	.byte "   SIND SIE SICHER, DASS DIE",$0A,$0D,"   GANZE LISTE ZURUECKGESETZT",$0A,$0D,"   WERDEN SOLL?",$00
txt_this_will_reset_the:
	.byte "DIES RESETET DIE GANZE LISTE",$00
txt_ok_reset:
	.byte $03,"JA RESET",$00
txt_leave_the_cheat_list:
	.byte "AENDERT NICHTS AN DER LISTE",$00
txt_dont_reset:
	.byte "NEIN, KEIN RESET",$00
txt_select_preset_game_entry:
	.byte "EINGEBAUTE CODES AUSWAEHLEN",$00
txt_preset:
	.byte "VOREING",$00
txt_menu:
	.byte "MENU",$00
txt_all:
	.byte $03,"ALL",$00
txt_resets_the_whole_list:
	.byte "DIE GANZE LISTE RESETEN",$00
txt_rst:
	.byte "RST",$00
txt_reset_current_code_to:
	.byte "AKT. CODE RESETEN 7E000000",$00
txt_o_k:
	.byte "O.K",$00
txt_accept_code_to_transfer:
	.byte "CODE UEBERNEHMEN",$00
txt_up_cheat_list_by:
	.byte "EINE SEITE HERAUF",$00
txt_up_cheat_list_by_2:
	.byte "EINEN CODE HERAUF",$00
txt_down_cheat_list_by:
	.byte "EINE SEITE HERAB",$00
txt_down_cheat_list_by_2:
	.byte "EINEN CODE HERAB",$00
txt_keypad_to_enter_new:
	.byte "TASTATUR ZUR EINGABE VON CODES",$00
txt_transfer_codes_into_cheat:
	.byte "CODES IN DIE LISTE UEBERNEHMEN",$00
txt_parameters:
	.byte "PARAMETERS",$00
txt_update_parameter:
	.byte "CODE EINGEBEN",$00
txt_0_1_2_3:
	.byte "0 1 2 3 4 5",$0A,$0A,$0D,"6 7 8 9 A B",$0A,$0A,$0D,"C D E F ",$AA," ",$A9,$00
txt_no_frills_standard_mode:
	.byte "NO FRILLS - STANDARD MODE",$00
txt_quick_menu:
	.byte "QUICK MENU",$00
txt_update_cheat:
	.byte "CODEMENUE",$00
txt_game_selection:
	.byte "GAME SELECTION",$00
txt_start_game:
	.byte $03,"SPIEL STARTEN",$00
txt_enter_cheats_2:
	.byte "CODES EINGEBEN",$00
txt_possibilities:
	.byte "MOEGLICHKEITEN",$00
txt_display_valid_trainer_entries:
	.byte "ZEIGT GEFUNDENE CODES AN",$00
txt_choose_speed_of_slow:
	.byte "GESCHW. D. ZEITLUPE WAEHLEN",$00
txt_slowmo_off:
	.byte "    ZEITLUPE AUS   ",$00
txt_speed_one:
	.byte " GESCHWINDIGKEIT I ",$00
txt_speed_two:
	.byte "GESCHWINDIGKEIT II ",$00
txt_speed_three:
	.byte "GESCHWINDIGKEIT III",$00
txt_usa_jap:
	.byte " USA / JAP",$00
txt_u_k_eur:
	.byte "  EUROP.  ",$00
txt_toggles_between_pal_and:
	.byte "SCHALTET ZWISCHEN PAL/NTSC UM",$00
txt_main_menu:
	.byte "HAUPTMENUE",$00
txt_cheat_selection:
	.byte "CHEAT SELECTION",$00
txt_x_2:
	.byte $A0,$00
txt_x_3:
	.byte $A1,$00
txt_clear_cheats:
	.byte $03,"CLEAR CHEATS",$00
txt_games_list:
	.byte "GAMES LIST",$00
txt_choose_new_description:
	.byte "CHOOSE NEW DESCRIPTION",$00
	.byte "SCROLL DESCRIPTION LIST",$00
txt_0_1_2_3_2:
	.byte "0 1 2 3 4 5 6 7 8 9",$0D,$0A,$0A,"A B C D E F G H I J",$0D,$0A,$0A,"K L M N O P Q R S T",$0D,$0A,$0A,"U V W X Y Z - , .  ",$00
txt_current_parameter_description:
	.byte "CURRENT PARAMETER DESCRIPTION",$00
txt_current_parameter_value:
	.byte "CURRENT PARAMETER VALUE",$00
txt_off:
	.byte "AUS",$00
txt_on:
	.byte "AN ",$00
txt_a:
	.byte " A ",$00
txt_b:
	.byte " B ",$00
txt_selects_activation_method:
	.byte "CODEGRUPPE AUSWAHLEN",$00
txt_update_current_game_code:
	.byte "UPDATE CURRENT GAME CODE",$00
txt_view_and_edit_stored:
	.byte "VIEW AND EDIT STORED CODES",$00
txt_return_to_main_screen:
	.byte "RUECKKEHR ZUM HAUPTMENUE",$00
txt_update_current_cheat_code:
	.byte "AKTUELLEN CODE AENDERN",$00
txt_toggle_this_cheat_code:
	.byte "CODE IN DIE LISTE KOP./ENTF",$00
txt_up_cheat_list_by_3:
	.byte "EINE SEITE HERAUF",$00
txt_up_cheat_list_by_4:
	.byte "EINEN CODE HERAUF",$00
txt_down_cheat_list_by_3:
	.byte "EINEN CODE HERAB",$00
txt_down_cheat_list_by_4:
	.byte "EINE SEITE HERAB",$00
txt_activate_game_cartridge:
	.byte "AKTIVIERT DAS SPIELMODUL",$00
txt_clears_all_entered_cheats:
	.byte "CLEARS ALL ENTERED CHEATS",$00
txt_enter_new_codes:
	.byte "ZURUECK ZUM CODEMENUE",$00
txt_keyboard:
	.byte "ZEICHENFELD",$00
txt_x:
	.byte "                               ",$00
txt_current_code:
	.byte "AKTUELLER CODE",$00
txt_current_description:
	.byte "CURRENT DESCRIPTION",$00
txt_active_method:
	.byte "ACTIVE METHOD",$00
	.byte "THIS IS THE CHEAT LIST",$0A,$0D,"THIS WILL HOLD 100 CODES",$00
txt_no_cartridge_found:
	.byte $01,"NO CARTRIDGE FOUND",$00
txt_select_start_clear_trainer:
	.byte "SELECT START= TRAINER LOESCHEN",$0A,$0A,$0D,"SELECT X    = GLEICH WIE ZUVOR",$0A,$0A,$0D,"SELECT B    = ANDERS ALS ZUVOR",$0A,$0A,$0D,"SELECT Y    = WENIGER WIE ZUVOR",$0A,$0A,$0D,"SELECT A    = MEHR WIE ZUVOR",$0A,$0A,$0D,"SELECT LT   = ZEITLUPE EIN/AUS",$0A,$0A,$0D,"SELECT RT   = CODE BENUTZEN",$0A,$0A,$0D,"SELECT UP   = GRUPPE A EIN/AUS",$0A,$0A,$0D,"SELECT DOWN = GRUPPE B EIN/AUS",$0A,$0A,$0D,$00
txt_start_select_clear_trainer:
	.byte "START SELECT= TRAINER LOESCHEN",$0A,$0A,$0D,"START X     = GLEICH WIE ZUVOR",$0A,$0A,$0D,"START B     = ANDERS ALS ZUVOR",$0A,$0A,$0D,"START Y     = WENIGER WIE ZUVOR",$0A,$0A,$0D,"START A     = MEHR WIE ZUVOR",$0A,$0A,$0D,"START LT    = ZEITLUPE EIN/AUS",$0A,$0A,$0D,"START RT    = CODE BENUTZEN",$0A,$0A,$0D,"START UP    = GRUPPE A EIN/AUS",$0A,$0A,$0D,"START DOWN  = GRUPPE B EIN/AUS",$0A,$0A,$0D,$00
txt_datel_electronics_c_1995:
	.byte "     DATEL ELECTRONICS",$0A,$0D,"         (C) 1995",$0A,$0A,$0D,"    This product is NOT",$0A,$0D,"   manufactured, licensed,",$0A,$0D,"  endorsed or distributed",$0A,$0D,"by Nintendo of America Inc.",$00
txt_action_replay_iii_programming:
	.byte $0A,$0A,$01,"        ACTION REPLAY III",$0D,$0A,"        -----------------",$0D,$0A,$05,"   programming.... D.P. BARWIN",$0D,$0A,$0A,$06,"   hardware   .... C.R.HARDING",$0D,$0A,$0A,$03,"   design     .... W.H.BECKETT",$0D,$0A,"              .... D.P. BARWIN",$0D,$0A,"              .... M.J.CONNORS",$0D,$0A,"              .... C.R.HARDING",$0D,$0A,"   graphics   .... G. THORNTON",$0D,$0A,$01,"   support    .... M.  WALLACE",$0D,$0A,"              .... T.A. FOSTER",$0D,$0A,$0A,$06,$0A,"   rom date   .... ",$0D,$0A,$0A,"   checksum   .... ",$0D,$0A,$0A,$0A,$01,"         V1.0G (C) 1995",$0D,$0A,"     DATEL ELECTRONICS LTD.",$00
	.byte "THIS IS THE START OF THE END             "

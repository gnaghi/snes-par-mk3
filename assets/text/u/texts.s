; texts.s — user interface texts
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.export txt_0_1_2_3, txt_0_1_2_3_2, txt_a, txt_accept, txt_accept_code_to_transfer, txt_accept_current_settings
.export txt_action_replay_iii_programming, txt_activate_game_cartridge, txt_active_method, txt_all, txt_are_you_sure_you, txt_b
.export txt_back_to_cheat_entry, txt_background_off, txt_background_on, txt_box_type_01, txt_box_type_02, txt_box_type_03
.export txt_box_type_04, txt_box_type_05, txt_box_type_06, txt_box_type_07, txt_box_type_selection, txt_cancel
.export txt_cheat_screen, txt_cheat_selection, txt_choose_new_description, txt_choose_speed_of_slow, txt_clear_cheats, txt_clears_all_entered_cheats
.export txt_conv, txt_convert_code_to_action, txt_copy_codes_to_cheat, txt_current_code, txt_current_description, txt_current_parameter_description
.export txt_current_parameter_value, txt_datel_electronics_c_1995, txt_display_valid_trainer_entries, txt_dont_reset, txt_down_cheat_list_by, txt_down_cheat_list_by_2
.export txt_down_cheat_list_by_3, txt_down_cheat_list_by_4, txt_enter_cheats, txt_enter_cheats_2, txt_enter_new_cheat_codes, txt_enter_new_codes
.export txt_game_selection, txt_games_list, txt_joypad, txt_keyboard, txt_keypad_to_enter_new, txt_leave_the_cheat_list
.export txt_main_menu, txt_menu, txt_moving_background_on_off, txt_no_cartridge_found, txt_no_frills_standard_mode, txt_no_possibilities_in_trainer
.export txt_o_k, txt_off, txt_ok_reset, txt_on, txt_options, txt_parameter
.export txt_parameter_2, txt_parameter_3, txt_parameters, txt_possibilities, txt_preset, txt_quick_menu
.export txt_remove_all, txt_remove_codes_from_cheat, txt_reset_current_code_to, txt_resets_the_whole_list, txt_return_to_main_screen, txt_rst
.export txt_select_preset_game_entry, txt_select_start_clear_trainer, txt_selects_activation_method, txt_slowmo_off, txt_special_functions, txt_speed_one
.export txt_speed_three, txt_speed_two, txt_start_game, txt_start_select_clear_trainer, txt_this_will_reset_the, txt_toggle_this_cheat_code
.export txt_toggles_between_pal_and, txt_toggles_trainer_key, txt_trainer_controls, txt_trainer_select, txt_trainer_start, txt_transfer_all
.export txt_transfer_codes_into_cheat, txt_u_k_eur, txt_up_cheat_list_by, txt_up_cheat_list_by_2, txt_up_cheat_list_by_3, txt_up_cheat_list_by_4
.export txt_update_cheat, txt_update_current_cheat_code, txt_update_current_game_code, txt_update_parameter, txt_usa_jap, txt_view_and_edit_stored
.export txt_x, txt_x_2, txt_x_3

.segment "TEXTS"

txt_no_possibilities_in_trainer:
	.byte "NO POSSIBILITIES IN TRAINER",$0A,$0D,"   PLEASE RESTART TRAINER",$0A,$0D,"      DURING GAMEPLAY",$00
txt_trainer_controls:
	.byte "TRAINER CONTROLS",$00
txt_joypad:
	.byte "JOYPAD",$00
txt_moving_background_on_off:
	.byte "MOVING BACKGROUND ON/OFF",$00
txt_background_on:
	.byte "BACKGROUND ON",$00
txt_background_off:
	.byte "BACKGROUND OFF",$00
txt_toggles_trainer_key:
	.byte "TOGGLES TRAINER KEY",$00
txt_trainer_select:
	.byte "TRAINER-SELECT",$00
txt_trainer_start:
	.byte "TRAINER-START ",$00
txt_back_to_cheat_entry:
	.byte "BACK TO CHEAT ENTRY SCREEN",$00
txt_cheat_screen:
	.byte "CHEAT SCREEN",$00
txt_box_type_selection:
	.byte "BOX TYPE SELECTION",$00
txt_box_type_01:
	.byte "BOX TYPE 01",$00
txt_box_type_02:
	.byte "BOX TYPE 02",$00
txt_box_type_03:
	.byte "BOX TYPE 03",$00
txt_box_type_04:
	.byte "BOX TYPE 04",$00
txt_box_type_05:
	.byte "BOX TYPE 05",$00
txt_box_type_06:
	.byte "BOX TYPE 06",$00
txt_box_type_07:
	.byte "BOX TYPE 07",$00
	.byte "BOX TYPE 08",$00
txt_options:
	.byte "OPTIONS",$00
txt_special_functions:
	.byte "SPECIAL FUNCTIONS",$00
	.byte "TEST MENU",$00
txt_convert_code_to_action:
	.byte "CONVERT CODE TO ACTION REPLAY",$00
txt_conv:
	.byte "CONV",$00
txt_accept_current_settings:
	.byte "ACCEPT CURRENT SETTINGS",$00
txt_accept:
	.byte "ACCEPT",$00
txt_cancel:
	.byte "CANCEL",$00
txt_transfer_all:
	.byte "TRANSFER ALL",$00
txt_remove_all:
	.byte "REMOVE ALL",$00
txt_remove_codes_from_cheat:
	.byte "REMOVE CODES FROM CHEAT LIST",$00
txt_copy_codes_to_cheat:
	.byte "COPY CODES TO CHEAT LIST",$00
txt_parameter_3:
	.byte "PARAMETER",$00
txt_parameter_2:
	.byte "PARAMETER",$00
txt_parameter:
	.byte "PARAMETER",$00
	.byte "ALL THE FRILLS MODE",$00
	.byte "PRO MODE",$00
txt_enter_new_cheat_codes:
	.byte "ENTER NEW CHEAT CODES",$00
txt_enter_cheats:
	.byte "ENTER CHEATS",$00
txt_are_you_sure_you:
	.byte "ARE YOU SURE YOU WISH TO RESET",$0D,$0A,"        THE CHEAT LIST",$00
txt_this_will_reset_the:
	.byte "THIS WILL RESET THE CHEAT LIST",$00
txt_ok_reset:
	.byte $03,"OK RESET",$00
txt_leave_the_cheat_list:
	.byte "LEAVE THE CHEAT LIST AS BEFORE",$00
txt_dont_reset:
	.byte "DONT RESET",$00
txt_select_preset_game_entry:
	.byte "SELECT PRESET GAME ENTRY",$00
txt_preset:
	.byte "PRESET",$00
txt_menu:
	.byte "MENU",$00
txt_all:
	.byte $03,"ALL",$00
txt_resets_the_whole_list:
	.byte "RESETS THE WHOLE LIST",$00
txt_rst:
	.byte "RST",$00
txt_reset_current_code_to:
	.byte "RESET CURRENT CODE TO 7E0000",$00
txt_o_k:
	.byte "O.K",$00
txt_accept_code_to_transfer:
	.byte "ACCEPT CODE TO TRANSFER",$00
txt_up_cheat_list_by:
	.byte "UP CHEAT LIST BY ONE PAGE",$00
txt_up_cheat_list_by_2:
	.byte "UP CHEAT LIST BY ONE LINE",$00
txt_down_cheat_list_by:
	.byte "DOWN CHEAT LIST BY ONE PAGE",$00
txt_down_cheat_list_by_2:
	.byte "DOWN CHEAT LIST BY ONE LINE",$00
txt_keypad_to_enter_new:
	.byte "KEYPAD TO ENTER NEW CHEAT CODE",$00
txt_transfer_codes_into_cheat:
	.byte "TRANSFER CODES INTO CHEAT LIST",$00
txt_parameters:
	.byte "PARAMETERS",$00
txt_update_parameter:
	.byte "UPDATE PARAMETER",$00
txt_0_1_2_3:
	.byte "0 1 2 3 4 5",$0A,$0A,$0D,"6 7 8 9 A B",$0A,$0A,$0D,"C D E F ",$AA," ",$A9,$00
txt_no_frills_standard_mode:
	.byte "NO FRILLS - STANDARD MODE",$00
txt_quick_menu:
	.byte "QUICK MENU",$00
txt_update_cheat:
	.byte "UPDATE CHEAT",$00
txt_game_selection:
	.byte "GAME SELECTION",$00
txt_start_game:
	.byte $03,"START GAME",$00
txt_enter_cheats_2:
	.byte "ENTER CHEATS",$00
txt_possibilities:
	.byte "POSSIBILITIES",$00
txt_display_valid_trainer_entries:
	.byte "DISPLAY VALID TRAINER ENTRIES",$00
txt_choose_speed_of_slow:
	.byte "CHOOSE SPEED OF SLOW MOTION",$00
txt_slowmo_off:
	.byte " SLOWMO OFF",$00
txt_speed_one:
	.byte " SPEED ONE ",$00
txt_speed_two:
	.byte " SPEED TWO ",$00
txt_speed_three:
	.byte "SPEED THREE",$00
txt_usa_jap:
	.byte "USA/JAP",$00
txt_u_k_eur:
	.byte "U.K/EUR",$00
txt_toggles_between_pal_and:
	.byte "TOGGLES BETWEEN PAL AND NTSC",$00
txt_main_menu:
	.byte "MAIN MENU",$00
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
	.byte "OFF",$00
txt_on:
	.byte "ON ",$00
txt_a:
	.byte " A ",$00
txt_b:
	.byte " B ",$00
txt_selects_activation_method:
	.byte "SELECTS ACTIVATION METHOD",$00
txt_update_current_game_code:
	.byte "UPDATE CURRENT GAME CODE",$00
txt_view_and_edit_stored:
	.byte "VIEW AND EDIT STORED CODES",$00
txt_return_to_main_screen:
	.byte "RETURN TO MAIN SCREEN",$00
txt_update_current_cheat_code:
	.byte "UPDATE CURRENT CHEAT CODE",$00
txt_toggle_this_cheat_code:
	.byte "TOGGLE THIS CHEAT CODE",$00
txt_up_cheat_list_by_3:
	.byte "UP CHEAT LIST BY ONE PAGE",$00
txt_up_cheat_list_by_4:
	.byte "UP CHEAT LIST BY ONE LINE",$00
txt_down_cheat_list_by_3:
	.byte "DOWN CHEAT LIST BY ONE LINE",$00
txt_down_cheat_list_by_4:
	.byte "DOWN CHEAT LIST BY ONE PAGE",$00
txt_activate_game_cartridge:
	.byte "ACTIVATE GAME CARTRIDGE",$00
txt_clears_all_entered_cheats:
	.byte "CLEARS ALL ENTERED CHEATS",$00
txt_enter_new_codes:
	.byte "ENTER NEW CODES",$00
txt_keyboard:
	.byte "KEYBOARD",$00
txt_x:
	.byte "                               ",$00
txt_current_code:
	.byte "CURRENT CODE",$00
txt_current_description:
	.byte "CURRENT DESCRIPTION",$00
txt_active_method:
	.byte "ACTIVE METHOD",$00
	.byte "THIS IS THE CHEAT LIST",$0A,$0D,"THIS WILL HOLD 100 CODES",$00
txt_no_cartridge_found:
	.byte $01,"NO CARTRIDGE FOUND",$00
txt_select_start_clear_trainer:
	.byte "SELECT + START = CLEAR TRAINER",$0A,$0A,$0D,"SELECT + X     = SAME AS LAST",$0A,$0A,$0D,"SELECT + B     = DIFF TO LAST",$0A,$0A,$0D,"SELECT + Y     = LESS THAN LAST",$0A,$0A,$0D,"SELECT + A     = MORE THAN LAST",$0A,$0A,$0D,"SELECT + LT    = TOGGLE SLOWMO",$0A,$0A,$0D,"SELECT + RT    = USE CHEAT CODE",$0A,$0A,$0D,"SELECT + UP    = TOGGLE GROUP A",$0A,$0A,$0D,"SELECT + DOWN  = TOGGLE GROUP B",$0A,$0A,$0D,$00
txt_start_select_clear_trainer:
	.byte " START + SELECT= CLEAR TRAINER",$0A,$0A,$0D," START + X     = SAME AS LAST",$0A,$0A,$0D," START + B     = DIFF TO LAST",$0A,$0A,$0D," START + Y     = LESS THAN LAST",$0A,$0A,$0D," START + A     = MORE THAN LAST",$0A,$0A,$0D," START + LT    = TOGGLE SLOWMO",$0A,$0A,$0D," START + RT    = USE CHEAT CODE",$0A,$0A,$0D," START + UP    = TOGGLE GROUP A",$0A,$0A,$0D," START + DOWN  = TOGGLE GROUP B",$0A,$0A,$0D,$00
txt_datel_electronics_c_1995:
	.byte "     DATEL ELECTRONICS",$0A,$0D,"         (C) 1995",$0A,$0A,$0D,"    This product is NOT",$0A,$0D,"   manufactured, licensed,",$0A,$0D,"  endorsed or distributed",$0A,$0D,"by Nintendo of America Inc.",$00
txt_action_replay_iii_programming:
	.byte $0A,$0A,$01,"        ACTION REPLAY III",$0D,$0A,"        -----------------",$0D,$0A,$05,"   programming.... D.P. BARWIN",$0D,$0A,$0A,$06,"   hardware   .... C.R.HARDING",$0D,$0A,$0A,$03,"   design     .... W.H.BECKETT",$0D,$0A,"              .... D.P. BARWIN",$0D,$0A,"              .... M.J.CONNORS",$0D,$0A,"              .... C.R.HARDING",$0D,$0A,"   graphics   .... G. THORNTON",$0D,$0A,$01,"   support    .... M.  WALLACE",$0D,$0A,"              .... T.A. FOSTER",$0D,$0A,$0A,$06,$0A,"   rom date   .... ",$0D,$0A,$0A,"   checksum   .... ",$0D,$0A,$0A,$0A,$01,"         V1.0U (C) 1995",$0D,$0A,"     DATEL ELECTRONICS LTD.",$00
	.byte "THIS IS THE START OF THE END             "

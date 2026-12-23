; menus.s — menu structures
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import mh_cancel_clear_cheats, mh_cancel_reset_list, mh_cheat_editor, mh_clear_cheats, mh_code_edit, mh_code_list
.import mh_code_list_line_down, mh_code_list_line_up, mh_code_list_page_down, mh_code_list_page_up, mh_confirm_clear_cheats, mh_confirm_reset_list
.import mh_cycle_activation, mh_cycle_box_type, mh_cycle_slowmo, mh_editor_accept_code, mh_editor_keypad, mh_editor_line_down
.import mh_editor_line_up, mh_editor_page_down, mh_editor_page_up, mh_editor_pick_entry, mh_editor_reset_all, mh_editor_reset_code
.import mh_editor_set_cursor, mh_expert_menu, mh_games_line_down, mh_games_line_up, mh_games_list, mh_games_page_down
.import mh_games_page_up, mh_gcheats_line_down, mh_gcheats_line_up, mh_gcheats_page_down, mh_gcheats_page_up, mh_gg_convert
.import mh_main_menu, mh_options_menu, mh_param_accept, mh_param_desc_key, mh_param_value_key, mh_remove_all_cheats
.import mh_select_game, mh_start_game, mh_toggle_game_cheat, mh_toggle_moving_bg, mh_toggle_region, mh_toggle_trainer_key
.import mh_trainer_controls, mh_trainer_line_down, mh_trainer_line_up, mh_trainer_page_down, mh_trainer_page_up, mh_trainer_results
.import mh_trainer_toggle, mh_transfer_all_cheats, txt_0_1_2_3, txt_a, txt_accept, txt_accept_code_to_transfer
.import txt_accept_current_settings, txt_activate_game_cartridge, txt_all, txt_b, txt_back_to_cheat_entry, txt_background_off
.import txt_background_on, txt_box_type_01, txt_box_type_02, txt_box_type_03, txt_box_type_04, txt_box_type_05
.import txt_box_type_06, txt_box_type_07, txt_box_type_selection, txt_cancel, txt_cheat_screen, txt_cheat_selection
.import txt_choose_new_description, txt_choose_speed_of_slow, txt_clear_cheats, txt_clears_all_entered_cheats, txt_conv, txt_convert_code_to_action
.import txt_copy_codes_to_cheat, txt_current_parameter_description, txt_current_parameter_value, txt_display_valid_trainer_entries, txt_dont_reset, txt_down_cheat_list_by
.import txt_down_cheat_list_by_2, txt_down_cheat_list_by_3, txt_down_cheat_list_by_4, txt_enter_cheats, txt_enter_cheats_2, txt_enter_new_cheat_codes
.import txt_enter_new_codes, txt_game_selection, txt_games_list, txt_joypad, txt_keypad_to_enter_new, txt_leave_the_cheat_list
.import txt_main_menu, txt_menu, txt_moving_background_on_off, txt_no_frills_standard_mode, txt_o_k, txt_off
.import txt_ok_reset, txt_on, txt_options, txt_parameter, txt_parameter_2, txt_parameter_3
.import txt_parameters, txt_possibilities, txt_preset, txt_quick_menu, txt_remove_all, txt_remove_codes_from_cheat
.import txt_reset_current_code_to, txt_resets_the_whole_list, txt_return_to_main_screen, txt_rst, txt_select_preset_game_entry, txt_selects_activation_method
.import txt_slowmo_off, txt_special_functions, txt_speed_one, txt_speed_three, txt_speed_two, txt_start_game
.import txt_this_will_reset_the, txt_toggle_this_cheat_code, txt_toggles_between_pal_and, txt_toggles_trainer_key, txt_trainer_controls, txt_trainer_select
.import txt_trainer_start, txt_transfer_all, txt_transfer_codes_into_cheat, txt_u_k_eur, txt_up_cheat_list_by, txt_up_cheat_list_by_2
.import txt_up_cheat_list_by_3, txt_up_cheat_list_by_4, txt_update_cheat, txt_update_current_cheat_code, txt_update_current_game_code, txt_update_parameter
.import txt_usa_jap, txt_view_and_edit_stored, txt_x_2, txt_x_3
.export mi_C17D, mi_C209, mi_C296, mi_C3B2, mi_C3DA, mi_C44E
.export mi_C4FB, mi_C587, mi_C634, mi_C6B8, mi_C73F, mi_C754

.segment "MENUS"

mi_C17D:
.ifdef LANG_G
	MENU_ITEM mi_C190, 3, 7, 16, 1, MENU_BUTTON, mh_start_game, txt_activate_game_cartridge, txt_start_game
.else
	MENU_ITEM mi_C190, 3, 8, 14, 1, MENU_BUTTON, mh_start_game, txt_activate_game_cartridge, txt_start_game
.endif
mi_C190:
.ifdef LANG_G
	MENU_OPTION mi_C1AB, 11, 7, 16, 1, mh_toggle_region, txt_toggles_between_pal_and, sram_dp+region_pal
.else
	MENU_OPTION mi_C1AB, 11, 8, 14, 1, mh_toggle_region, txt_toggles_between_pal_and, sram_dp+region_pal
.endif
	MENU_CHOICE txt_usa_jap
	MENU_CHOICE txt_u_k_eur
	MENU_END
mi_C1AB:
.ifdef LANG_G
	MENU_ITEM mi_C1BE, 19, 7, 16, 1, MENU_BUTTON, mh_trainer_results, txt_display_valid_trainer_entries, txt_possibilities
.else
	MENU_ITEM mi_C1BE, 19, 8, 14, 1, MENU_BUTTON, mh_trainer_results, txt_display_valid_trainer_entries, txt_possibilities
.endif
mi_C1BE:
.ifdef LANG_G
	MENU_ITEM mi_C1D1, 7, 7, 16, 1, MENU_BUTTON, mh_cheat_editor, txt_enter_new_cheat_codes, txt_enter_cheats
.else
	MENU_ITEM mi_C1D1, 7, 8, 14, 1, MENU_BUTTON, mh_cheat_editor, txt_enter_new_cheat_codes, txt_enter_cheats
.endif
mi_C1D1:
.ifdef LANG_G
	MENU_OPTION mi_C1F4, 15, 5, 20, 1, mh_cycle_slowmo, txt_choose_speed_of_slow, sram_dp+slowmo_speed
.else
	MENU_OPTION mi_C1F4, 15, 8, 14, 1, mh_cycle_slowmo, txt_choose_speed_of_slow, sram_dp+slowmo_speed
.endif
	MENU_CHOICE txt_slowmo_off
	MENU_CHOICE txt_speed_one
	MENU_CHOICE txt_speed_two
	MENU_CHOICE txt_speed_three
	MENU_END
mi_C1F4:
.ifdef LANG_G
	MENU_ITEM mi_end_C207, 23, 7, 16, 1, MENU_BUTTON, mh_options_menu, txt_special_functions, txt_options
.else
	MENU_ITEM mi_end_C207, 23, 8, 14, 1, MENU_BUTTON, mh_options_menu, txt_special_functions, txt_options
.endif
mi_end_C207:
	MENU_END
mi_C209:
	MENU_ITEM mi_C21C, 3, 8, 14, 1, MENU_BUTTON, mh_main_menu, txt_return_to_main_screen, txt_main_menu
mi_C21C:
	MENU_OPTION mi_C24B, 7, 8, 14, 1, mh_cycle_box_type, txt_box_type_selection, sram_dp+box_type
	MENU_CHOICE txt_box_type_01
	MENU_CHOICE txt_box_type_02
	MENU_CHOICE txt_box_type_03
	MENU_CHOICE txt_box_type_04
	MENU_CHOICE txt_box_type_05
	MENU_CHOICE txt_box_type_06
	MENU_CHOICE txt_box_type_07
	MENU_END
mi_C24B:
.ifdef LANG_G
	MENU_OPTION mi_C266, 11, 7, 16, 1, mh_toggle_moving_bg, txt_moving_background_on_off, sram_dp+moving_bg
.else
	MENU_OPTION mi_C266, 11, 8, 14, 1, mh_toggle_moving_bg, txt_moving_background_on_off, sram_dp+moving_bg
.endif
	MENU_CHOICE txt_background_off
	MENU_CHOICE txt_background_on
	MENU_END
mi_C266:
	MENU_OPTION mi_C281, 15, 8, 14, 1, mh_toggle_trainer_key, txt_toggles_trainer_key, sram_dp+trainer_key_start
	MENU_CHOICE txt_trainer_select
	MENU_CHOICE txt_trainer_start
	MENU_END
mi_C281:
	MENU_ITEM mi_end_C294, 19, 8, 14, 1, MENU_BUTTON, mh_trainer_controls, txt_trainer_controls, txt_joypad
mi_end_C294:
	MENU_END
mi_C296:
	MENU_ITEM mi_C2A9, 4, 18, 8, 19, MENU_LIST, mh_editor_pick_entry, txt_transfer_codes_into_cheat, txt_parameters
mi_C2A9:
	MENU_ITEM mi_C2BC, 4, 2, 8, 1, MENU_KEYPAD, mh_editor_set_cursor, txt_update_parameter, txt_update_parameter
mi_C2BC:
	MENU_ITEM mi_C2CF, 6, 28, 1, 3, MENU_BUTTON, mh_editor_page_up, txt_up_cheat_list_by, txt_x_2
mi_C2CF:
	MENU_ITEM mi_C2E2, 11, 28, 1, 1, MENU_BUTTON, mh_editor_line_up, txt_up_cheat_list_by_2, txt_x_2
mi_C2E2:
	MENU_ITEM mi_C2F5, 18, 28, 1, 3, MENU_BUTTON, mh_editor_page_down, txt_down_cheat_list_by, txt_x_3
mi_C2F5:
	MENU_ITEM mi_C308, 15, 28, 1, 1, MENU_BUTTON, mh_editor_line_down, txt_down_cheat_list_by_2, txt_x_3
mi_C308:
	MENU_ITEM mi_C31B, 8, 2, 13, 7, MENU_KEYPAD, mh_editor_keypad, txt_keypad_to_enter_new, txt_0_1_2_3
mi_C31B:
	MENU_ITEM mi_C32E, 23, 2, 13, 1, MENU_BUTTON, mh_main_menu, txt_return_to_main_screen, txt_menu
mi_C32E:
	MENU_ITEM mi_C341, 17, 2, 3, 1, MENU_BUTTON, mh_editor_accept_code, txt_accept_code_to_transfer, txt_o_k
mi_C341:
	MENU_ITEM mi_C354, 17, 7, 3, 1, MENU_BUTTON, mh_editor_reset_code, txt_reset_current_code_to, txt_rst
mi_C354:
	MENU_ITEM mi_C367, 17, 12, 3, 1, MENU_BUTTON, mh_editor_reset_all, txt_resets_the_whole_list, txt_all
mi_C367:
	MENU_ITEM mi_C37A, 20, 8, 7, 1, MENU_BUTTON, mh_games_list, txt_select_preset_game_entry, txt_preset
mi_C37A:
	MENU_OPTION mi_C39D, 4, 12, 3, 1, mh_cycle_activation, txt_selects_activation_method, sram_dp+activation_method
	MENU_CHOICE txt_off
	MENU_CHOICE txt_on
	MENU_CHOICE txt_a
	MENU_CHOICE txt_b
	MENU_END
mi_C39D:
	MENU_ITEM mi_end_C3B0, 20, 2, 4, 1, MENU_BUTTON, mh_gg_convert, txt_convert_code_to_action, txt_conv
mi_end_C3B0:
	MENU_END
mi_C3B2:
.ifdef LANG_G
	MENU_ITEM mi_C3C5, 10, 10, 10, 3, MENU_BUTTON, mh_confirm_reset_list, txt_this_will_reset_the, txt_ok_reset
.else
	MENU_ITEM mi_C3C5, 10, 4, 10, 3, MENU_BUTTON, mh_confirm_reset_list, txt_this_will_reset_the, txt_ok_reset
.endif
mi_C3C5:
.ifdef LANG_G
	MENU_ITEM mi_end_C3D8, 15, 7, 16, 3, MENU_BUTTON, mh_cancel_reset_list, txt_leave_the_cheat_list, txt_dont_reset
.else
	MENU_ITEM mi_end_C3D8, 10, 17, 10, 3, MENU_BUTTON, mh_cancel_reset_list, txt_leave_the_cheat_list, txt_dont_reset
.endif
mi_end_C3D8:
	MENU_END
mi_C3DA:
	MENU_ITEM mi_C3ED, 19, 2, 27, 5, MENU_BUTTON, mh_cheat_editor, txt_back_to_cheat_entry, txt_cheat_screen
mi_C3ED:
	MENU_ITEM mi_C400, 2, 2, 24, 15, MENU_LIST, mh_select_game, txt_update_current_cheat_code, txt_cheat_selection
mi_C400:
	MENU_ITEM mi_C413, 2, 28, 1, 3, MENU_BUTTON, mh_games_page_up, txt_up_cheat_list_by_3, txt_x_2
mi_C413:
	MENU_ITEM mi_C426, 7, 28, 1, 1, MENU_BUTTON, mh_games_line_up, txt_up_cheat_list_by_4, txt_x_2
mi_C426:
	MENU_ITEM mi_C439, 11, 28, 1, 1, MENU_BUTTON, mh_games_line_down, txt_down_cheat_list_by_3, txt_x_3
mi_C439:
	MENU_ITEM mi_end_C44C, 14, 28, 1, 3, MENU_BUTTON, mh_games_page_down, txt_down_cheat_list_by_4, txt_x_3
mi_end_C44C:
	MENU_END
mi_C44E:
	MENU_ITEM mi_C461, 20, 2, 12, 1, MENU_BUTTON, mh_cheat_editor, txt_back_to_cheat_entry, txt_cheat_screen
mi_C461:
	MENU_ITEM mi_C474, 2, 2, 24, 15, MENU_LIST, mh_toggle_game_cheat, txt_update_current_cheat_code, txt_cheat_selection
mi_C474:
	MENU_ITEM mi_C487, 2, 28, 1, 3, MENU_BUTTON, mh_gcheats_page_up, txt_up_cheat_list_by_3, txt_x_2
mi_C487:
	MENU_ITEM mi_C49A, 7, 28, 1, 1, MENU_BUTTON, mh_gcheats_line_up, txt_up_cheat_list_by_4, txt_x_2
mi_C49A:
	MENU_ITEM mi_C4AD, 11, 28, 1, 1, MENU_BUTTON, mh_gcheats_line_down, txt_down_cheat_list_by_3, txt_x_3
mi_C4AD:
	MENU_ITEM mi_C4C0, 14, 28, 1, 3, MENU_BUTTON, mh_gcheats_page_down, txt_down_cheat_list_by_4, txt_x_3
mi_C4C0:
	MENU_ITEM mi_C4D3, 20, 16, 13, 1, MENU_BUTTON, mh_transfer_all_cheats, txt_copy_codes_to_cheat, txt_transfer_all
mi_C4D3:
	MENU_ITEM mi_C4E6, 23, 16, 13, 1, MENU_BUTTON, mh_remove_all_cheats, txt_remove_codes_from_cheat, txt_remove_all
mi_C4E6:
	MENU_ITEM mi_end_C4F9, 23, 2, 12, 1, MENU_BUTTON, mh_games_list, txt_select_preset_game_entry, txt_preset
mi_end_C4F9:
	MENU_END
mi_C4FB:
	MENU_ITEM mi_C50E, 8, 1, 13, 1, MENU_BUTTON, mh_start_game, txt_activate_game_cartridge, txt_start_game
mi_C50E:
	MENU_ITEM mi_C521, 12, 1, 13, 1, MENU_BUTTON, mh_code_list, txt_enter_new_codes, txt_enter_cheats_2
mi_C521:
	MENU_OPTION mi_C53C, 8, 16, 13, 1, mh_toggle_region, txt_toggles_between_pal_and, sram_dp+region_pal
	MENU_CHOICE txt_usa_jap
	MENU_CHOICE txt_u_k_eur
	MENU_END
mi_C53C:
	MENU_OPTION mi_C55F, 12, 16, 13, 1, mh_cycle_slowmo, txt_choose_speed_of_slow, sram_dp+slowmo_speed
	MENU_CHOICE txt_slowmo_off
	MENU_CHOICE txt_speed_one
	MENU_CHOICE txt_speed_two
	MENU_CHOICE txt_speed_three
	MENU_END
mi_C55F:
	MENU_ITEM mi_C572, 16, 1, 13, 1, MENU_BUTTON, mh_trainer_results, txt_display_valid_trainer_entries, txt_possibilities
mi_C572:
	MENU_ITEM mi_end_C585, 16, 16, 13, 1, MENU_BUTTON, mh_main_menu, txt_no_frills_standard_mode, txt_quick_menu
mi_end_C585:
	MENU_END
mi_C587:
	MENU_ITEM mi_C59A, 20, 2, 12, 1, MENU_BUTTON, mh_expert_menu, txt_return_to_main_screen, txt_main_menu
mi_C59A:
	MENU_ITEM mi_C5AD, 2, 2, 24, 15, MENU_LIST, mh_code_edit, txt_update_current_cheat_code, txt_cheat_selection
mi_C5AD:
	MENU_ITEM mi_C5C0, 2, 28, 1, 3, MENU_BUTTON, mh_code_list_page_up, txt_up_cheat_list_by_3, txt_x_2
mi_C5C0:
	MENU_ITEM mi_C5D3, 7, 28, 1, 1, MENU_BUTTON, mh_code_list_line_up, txt_up_cheat_list_by_4, txt_x_2
mi_C5D3:
	MENU_ITEM mi_C5E6, 11, 28, 1, 1, MENU_BUTTON, mh_code_list_line_down, txt_down_cheat_list_by_3, txt_x_3
mi_C5E6:
	MENU_ITEM mi_C5F9, 14, 28, 1, 3, MENU_BUTTON, mh_code_list_page_down, txt_down_cheat_list_by_4, txt_x_3
mi_C5F9:
	MENU_ITEM mi_C60C, 23, 17, 12, 1, MENU_BUTTON, mh_start_game, txt_activate_game_cartridge, txt_start_game
mi_C60C:
	MENU_ITEM mi_C61F, 23, 2, 12, 1, MENU_BUTTON, mh_clear_cheats, txt_clears_all_entered_cheats, txt_clear_cheats
mi_C61F:
	MENU_ITEM mi_end_C632, 20, 17, 12, 1, MENU_BUTTON, mh_games_list, txt_view_and_edit_stored, txt_games_list
mi_end_C632:
	MENU_END
mi_C634:
	MENU_OPTION mi_C657, 3, 22, 3, 1, mh_cycle_activation, txt_selects_activation_method, sram_dp+activation_method
	MENU_CHOICE txt_off
	MENU_CHOICE txt_on
	MENU_CHOICE txt_a
	MENU_CHOICE txt_b
	MENU_END
mi_C657:
	MENU_ITEM mi_C66A, 23, 17, 12, 1, MENU_BUTTON, mh_code_list, txt_enter_new_codes, txt_cancel
mi_C66A:
	MENU_ITEM mi_C67D, 3, 2, 8, 1, MENU_KEYPAD, mh_param_value_key, txt_current_parameter_value, txt_parameter
mi_C67D:
	MENU_ITEM mi_C690, 7, 2, 27, 1, MENU_KEYPAD, mh_param_desc_key, txt_current_parameter_description, txt_parameter_2
mi_C690:
	MENU_ITEM mi_C6A3, 10, 2, 27, 9, MENU_KEYPAD, mh_param_desc_key, txt_choose_new_description, txt_parameter_3
mi_C6A3:
.ifdef LANG_G
	MENU_ITEM mi_end_C6B6, 23, 2, 12, 1, MENU_BUTTON, mh_param_accept, txt_accept, txt_accept
.else
	MENU_ITEM mi_end_C6B6, 23, 2, 12, 1, MENU_BUTTON, mh_param_accept, txt_accept_current_settings, txt_accept
.endif
mi_end_C6B6:
	MENU_END
mi_C6B8:
	MENU_ITEM mi_C6CB, 5, 28, 1, 3, MENU_BUTTON, mh_trainer_page_up, txt_up_cheat_list_by_3, txt_x_2
mi_C6CB:
	MENU_ITEM mi_C6DE, 10, 28, 1, 1, MENU_BUTTON, mh_trainer_line_up, txt_up_cheat_list_by_4, txt_x_2
mi_C6DE:
	MENU_ITEM mi_C6F1, 14, 28, 1, 1, MENU_BUTTON, mh_trainer_line_down, txt_down_cheat_list_by_3, txt_x_3
mi_C6F1:
	MENU_ITEM mi_C704, 17, 28, 1, 3, MENU_BUTTON, mh_trainer_page_down, txt_down_cheat_list_by_4, txt_x_3
mi_C704:
	MENU_ITEM mi_C717, 5, 17, 8, 15, MENU_LIST, mh_trainer_toggle, txt_toggle_this_cheat_code, txt_cheat_selection
mi_C717:
	MENU_ITEM mi_C72A, 5, 2, 12, 1, MENU_BUTTON, mh_main_menu, txt_return_to_main_screen, txt_main_menu
mi_C72A:
	MENU_ITEM mi_end_C73D, 9, 2, 12, 1, MENU_BUTTON, mh_cheat_editor, txt_enter_new_codes, txt_update_cheat
mi_end_C73D:
	MENU_END
mi_C73F:
	MENU_ITEM mi_end_C752, 2, 2, 24, 15, MENU_LIST, mh_expert_menu, txt_update_current_game_code, txt_game_selection
mi_end_C752:
	MENU_END
mi_C754:
	MENU_ITEM mi_C767, 10, 4, 10, 3, MENU_BUTTON, mh_confirm_clear_cheats, txt_this_will_reset_the, txt_ok_reset
mi_C767:
	MENU_ITEM mi_end_C77A, 10, 17, 10, 3, MENU_BUTTON, mh_cancel_clear_cheats, txt_leave_the_cheat_list, txt_dont_reset
mi_end_C77A:
	MENU_END

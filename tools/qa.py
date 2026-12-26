"""Roguewood headless verification; unimplemented suites fail explicitly."""
import argparse
import concurrent.futures
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
# Captured evidence is output, never a Godot resource. Avoid reimporting every
# journey screenshot before each subsequent check (and on resumed workspaces).
(ROOT / "artifacts").mkdir(exist_ok=True)
(ROOT / "artifacts/.gdignore").touch()
# The Web export (build/web) is output too: an import running beside `qa.py web`
# must not pick up its images while the export replaces them.
(ROOT / "build").mkdir(exist_ok=True)
(ROOT / "build/.gdignore").touch()
VERSION = (ROOT / ".godot-version").read_text().strip()
# QA-5 (owner, 2026-11-20): quiet by default. A passing run prints one PASS line;
# a failing one prints its error lines and the last TAIL lines. Every engine run's
# full output is in a log file either way (the journey's own, or artifacts/qa/).
# --verbose or QA_VERBOSE=1 prints everything as before (CI sets it).
VERBOSE = os.environ.get("QA_VERBOSE") == "1"
TAIL = 40
# journey -> script, success marker, artifact directory, rendered captures, timeout, extra engine flags
JOURNEYS = {
    "JAVN2": ("res://tests/neon_n2_art_journey.gd", "ROGUEWOOD_J03C16_OK", "artifacts/av-n2/native", ("c16_shop", "c16_spare", "c16_glow_strike", "c16_straight", "n2_glow_trail", "n2_spotlight_hit", "n2_grip_hook_reduced", "n2_host_grip") + tuple("n2_"+id+"_paid" for id in ["glow", "prism", "spotlight", "afterimage", "laser_level"]) + tuple("n2_"+place+"_"+id.replace(".","_") for place in ["shop","binder"] for id in ["ball.glow","pin.prism","ball_mod.grip_tape","pin_mod.spotlight","charm.afterimage","charm.laser_level"]), 900, ["--fixed-fps", "60"]),
    "JAVN2C": ("res://tests/neon_n2_contact.gd", "ROGUEWOOD_NEON_N1_CONTACT_OK", "artifacts/av-n2/contact", ("count_0", "count_1", "count_2", "motion"), 180, ["--fixed-fps", "60"]),
    "JAVN2BC": ("res://tests/neon_n2_contact_b.gd", "ROGUEWOOD_NEON_N1_CONTACT_OK", "artifacts/av-n2/contact-b", ("count_0", "count_1", "count_2", "motion"), 180, ["--fixed-fps", "60"]),
    "JAVN1BC": ("res://tests/neon_n1_contact_b.gd", "ROGUEWOOD_NEON_N1_CONTACT_OK", "artifacts/av-n1/contact-b", ("count_0", "count_1", "count_2", "motion"), 180, ["--fixed-fps", "60"]),
    "JAVN1": ("res://tests/neon_n1_art_journey.gd", "ROGUEWOOD_J03C15_OK", "artifacts/av-n1/native", ("c15_shop", "c15_rebound", "c15_curved_strike", "c15_laser", "n1_laser_beam", "n1_laser_paid", "n1_tempo_paid", "n1_rebound_live", "n1_oil_hold", "n1_neon_sign_paid", "n1_blacklight_paid", "n1_bumper_guard_paid", "n1_host_blacklight", "n1_host_bumper_guard") + tuple("n1_" + place + "_" + item.replace(".", "_") for place in ["shop", "binder"] for item in ["ball.oilskin", "ball.laser", "pin.tempo", "charm.neon_sign", "ball_mod.blacklight", "ball_mod.bumper_guard"]), 900, ["--fixed-fps", "60"]),
    "JAVN1C": ("res://tests/neon_n1_contact.gd", "ROGUEWOOD_NEON_N1_CONTACT_OK", "artifacts/av-n1/contact", ("count_0", "count_1", "count_2", "motion"), 180, ["--fixed-fps", "60"]),
    "J21R07": ("res://tests/flicker_art_journey.gd", "ROGUEWOOD_J03C13_OK", "artifacts/e21-r07/champion", tuple("dj_flicker_champion_" + s for s in ["intro", "landscape", "normal", "reduced", "reaction", "defeated"]) + ("champion_seals", "c13_oil_slick", "c13_narrow_lane", "c13_champion"), 900, ["--fixed-fps", "60"]),
    "J21R07DJ": ("res://tests/flicker_regular_art_journey.gd", "ROGUEWOOD_J03C13_OK", "artifacts/e21-r07/regular", tuple("dj_flicker_" + s for s in ["intro", "landscape", "normal", "reduced", "reaction", "defeated"]) + ("c13_oil_slick", "c13_narrow_lane"), 900, ["--fixed-fps", "60"]),
    "J22L02RULEART": ("res://tests/neon_rule_art_journey.gd", "ROGUEWOOD_J03C13_OK", "artifacts/e22-l02-art/rules", ("c13_oil_slick", "c13_narrow_lane", "c13_champion") + tuple("c13_" + rule + "_art_" + mode for rule in ["narrow_lane", "champion"] for mode in ["normal", "reduced", "landscape"]), 900, ["--fixed-fps", "60"]),
    "J22L02LIVEART": ("res://tests/neon_live_art_journey.gd", "ROGUEWOOD_J22L02_OK", "artifacts/e22-l02-art/live", tuple("live_d%02d_opener" % i for i in range(1,9)) + ("live_d02_feature", "live_d03_feature", "live_d08_boss", "live_champion_normal", "live_champion_landscape", "j22n_champion", "j22n_title", "j22n_attempt2"), 1800, ["--fixed-fps", "60"]),
    "J22L02ART": ("res://tests/neon_theme_journey.gd", "ROGUEWOOD_NEON_THEME_OK", "artifacts/e22-l02-art/theme",
        ("house_oil", "long_oil", "two_tone", "lane_reduced", "kit_reduced", "kit_reduced_later", "kit_normal", "kit_drift", "kit_landscape", "lane_landscape"), 240, ["--fixed-fps", "60"]),
    "J22L02ENV": ("res://tests/neon_environment_journey.gd", "ROGUEWOOD_NEON_ENVIRONMENT_OK", "artifacts/e22-l02-art/environment",
        tuple("division_%02d" % i for i in range(1,9)) + ("championship", "reduced", "landscape", "contact"), 180, ["--fixed-fps", "60"]),
    "J21R07C": ("res://tests/flicker_art_contact.gd", "ROGUEWOOD_FLICKER_CONTACT_OK", "artifacts/e21-r07/contact", ("normal", "reduced", "champion_normal", "champion_reduced"), 180, ["--fixed-fps", "60"]),
    "J21R06": ("res://tests/lena_art_journey.gd", "ROGUEWOOD_J03C13_OK", "artifacts/e21-r06/native", ("laser_lena_intro", "laser_lena_landscape", "laser_lena_normal", "laser_lena_reduced", "laser_lena_reaction", "laser_lena_defeated", "c13_oil_slick", "c13_narrow_lane", "c13_champion"), 900, ["--fixed-fps", "60"]),
    "J21R06C": ("res://tests/lena_art_contact.gd", "ROGUEWOOD_LENA_CONTACT_OK", "artifacts/e21-r06/contact", ("normal", "reduced"), 180, ["--fixed-fps", "60"]),
    "J21R05": ("res://tests/slick_art_journey.gd", "ROGUEWOOD_J03C13_OK", "artifacts/e21-r05/native", ("slick_intro", "slick_landscape", "slick_normal", "slick_reduced", "slick_reaction", "slick_defeated", "c13_oil_slick", "c13_narrow_lane", "c13_champion"), 900, ["--fixed-fps", "60"]),
    "J21R05C": ("res://tests/slick_art_contact.gd", "ROGUEWOOD_SLICK_CONTACT_OK", "artifacts/e21-r05/contact", ("normal", "reduced"), 180, ["--fixed-fps", "60"]),
    "JAVT01": ("res://tests/throw_charge_art_journey.gd", "ROGUEWOOD_THROW_CHARGE_ART_OK", "artifacts/av-t01", tuple(f"{v}_{r}_{s}" for v in ["depth", "flat"] for r in ["normal", "motion", "flash"] for s in ["charging", "ready", "full"]) + ("disabled",), 240, ["--fixed-fps", "60"]),
    "JAVH4BC": ("res://tests/house_cleanup_contact.gd", "ROGUEWOOD_H4B_CONTACT_OK", "artifacts/av-h4-b/contact", ("contact", "motion", "counted"), 180, ["--fixed-fps", "60"]),
    "JAVH4AC": ("res://tests/house_tactical_contact.gd", "ROGUEWOOD_H4A_CONTACT_OK", "artifacts/av-h4-a/contact", ("contact", "motion", "counted"), 180, ["--fixed-fps", "60"]),
    "JUIA2": ("res://tests/ui_a2_journey.gd", "ROGUEWOOD_UI_A2_OK", "artifacts/ui-a2", ("phase_a", "phase_b", "base"), 180, ["--fixed-fps", "60"]),
    "JUIA1CSTUDY": ("res://tests/ui_a1_revision_journey.gd", "ROGUEWOOD_UI_A1_OK", "artifacts/ui-a1-c-study", tuple(f"{size}_{option}_{state}_{page}" for size in ["720x1280","1280x720","1024x768"] for option in range(2) for state in ["motion","still"] for page in ["throw","shop"]), 180, ["--fixed-fps", "60"]),
    "JAVH3BC": ("res://tests/house_keepsake_contact.gd", "ROGUEWOOD_H3B_CONTACT_OK", "artifacts/av-h3-b/contact", ("contact", "motion", "counted"), 180, ["--fixed-fps", "60"]),
    "JAVH3AC": ("res://tests/house_equipment_contact.gd", "ROGUEWOOD_H3_CONTACT_OK", "artifacts/av-h3-a/contact", ("contact", "motion"), 180, ["--fixed-fps", "60"]),
    "JUIA1": ("res://tests/ui_a1_journey.gd", "ROGUEWOOD_UI_A1_OK", "artifacts/ui-a1", ("portrait_cards", "portrait_studies", "landscape_cards", "landscape_studies"), 180, ["--fixed-fps", "60"]),
    "JAVC07AC": ("res://tests/upgrade_identity_contact.gd", "ROGUEWOOD_UPGRADE_IDENTITY_OK", "artifacts/av-c07-a/contact", ("contact",), 180, ["--fixed-fps", "60"]),
    "JAVC07BC": ("res://tests/upgrade_identity_contact_b.gd", "ROGUEWOOD_UPGRADE_IDENTITY_OK", "artifacts/av-c07-b/contact", ("contact",), 180, ["--fixed-fps", "60"]),
    "JAVH1AC": ("res://tests/house_identity_contact_a.gd", "ROGUEWOOD_HOUSE_IDENTITY_OK", "artifacts/av-h1-a/contact", ("contact",), 180, ["--fixed-fps", "60"]),
    "JAVH1BC": ("res://tests/house_identity_contact_b.gd", "ROGUEWOOD_HOUSE_IDENTITY_OK", "artifacts/av-h1-b/contact", ("contact",), 180, ["--fixed-fps", "60"]),
    "JAVH2AC": ("res://tests/house_identity_contact_c.gd", "ROGUEWOOD_HOUSE_IDENTITY_OK", "artifacts/av-h2-a/contact", ("contact",), 180, ["--fixed-fps", "60"]),
    "JAVH2BC": ("res://tests/house_identity_contact_d.gd", "ROGUEWOOD_HOUSE_IDENTITY_OK", "artifacts/av-h2-b/contact", ("contact",), 180, ["--fixed-fps", "60"]),
    "J21R03": ("res://tests/proprietor_art_journey.gd", "ROGUEWOOD_J21R03_OK", "artifacts/e21-r03/native",
        ("rival.proprietor_intro", "rival.proprietor_landscape", "proprietor_reduced", "proprietor_reaction", "proprietor_defeated"), 900, ["--fixed-fps", "60"]),
    "J21R04": ("res://tests/house_rival_art_journey.gd", "ROGUEWOOD_J03C05_OK", "artifacts/e21-r04/native",
        ("rival.custodian_champion_intro", "rival.custodian_champion_landscape", "rival.old_lou_intro", "rival.old_lou_landscape", "c05_house_rules", "c05_champion", "c05_house_pins", "rival.old_lou_defeated"), 900, ["--fixed-fps", "60"]),
    "J21RC": ("res://tests/house_rival_contact.gd", "ROGUEWOOD_HOUSE_RIVAL_CONTACT_OK", "artifacts/e21-r03-r04/contact",
        ("rival.proprietor", "rival.old_lou"), 180, ["--fixed-fps", "60"]),
    "J22L01ART": ("res://tests/house_theme_journey.gd", "ROGUEWOOD_HOUSE_THEME_OK", "artifacts/e22-l01-art",
        tuple("division_%02d" % i for i in range(1,9)) + ("championship", "house_oil", "dry_backend", "reduced", "landscape", "contact"), 180, ["--fixed-fps", "60"]),
    "JAVC04CC": ("res://tests/av_c04_contact.gd", "ROGUEWOOD_AV_C04_CONTACT_OK", "artifacts/av-c04-c/contact", ("contact",), 180, ["--fixed-fps", "60"]),
    "JAVC04C": ("res://tests/av_c04_c_journey.gd", "ROGUEWOOD_AV_C03_OK AV-C04-C", "artifacts/av-c04-c/native",
        ("ball_mod_echo_charge_shop", "pin_mod_lantern_shop", "owned_shop", "inventory", "ball_mod_echo_charge_inspector", "ball_mod_echo_charge_binder", "pin_mod_lantern_binder", "ball_mod_echo_charge_host_detail", "charge_hook_shop", "charge_hook_host_detail", "pin_mod_lantern_host_detail", "ball_mod_echo_charge_activation", "pin_mod_lantern_activation", "lantern_unlit", "lantern_reduced", "charge_rolling", "charge_hook_rolling", "stage1_reduced", "stage1_landscape"), 900, ["--fixed-fps", "60"]),
    "JAVC04BC": ("res://tests/av_c04_contact.gd", "ROGUEWOOD_AV_C04_CONTACT_OK", "artifacts/av-c04-b/contact", ("contact",), 180, ["--fixed-fps", "60"]),
    "JAVC04B": ("res://tests/av_c04_b_journey.gd", "ROGUEWOOD_AV_C03_OK AV-C04-B", "artifacts/av-c04-b/native",
        ("ball_mod_chalk_grip_shop", "ball_mod_spin_wax_shop", "ball_mod_coin_slot_shop", "owned_shop", "inventory", "ball_mod_chalk_grip_binder", "ball_mod_spin_wax_binder", "ball_mod_coin_slot_binder", "ball_mod_chalk_grip_inspector", "ball_mod_spin_wax_inspector", "ball_mod_coin_slot_inspector", "ball_mod_chalk_grip_host_detail", "ball_mod_spin_wax_host_detail", "ball_mod_coin_slot_host_detail", "ball_mod_chalk_grip_rolling", "ball_mod_spin_wax_rolling", "ball_mod_coin_slot_rolling", "ball_mod_chalk_grip_activation", "ball_mod_spin_wax_activation", "ball_mod_coin_slot_activation", "wax_trail", "stage1_reduced", "stage1_landscape"), 900, ["--fixed-fps", "60"]),
    "JAVC04AC": ("res://tests/av_c04_contact.gd", "ROGUEWOOD_AV_C04_CONTACT_OK", "artifacts/av-c04-a/contact", ("contact",), 180, ["--fixed-fps", "60"]),
    "JAVC04A": ("res://tests/av_c04_a_journey.gd", "ROGUEWOOD_AV_C03_OK AV-C04-A", "artifacts/av-c04-a/native",
        ("pin_mod_brass_cap_shop", "pin_mod_gilt_leaf_shop", "pin_mod_keystone_shop", "owned_shop", "inventory", "pin_mod_brass_cap_host_detail", "pin_mod_gilt_leaf_host_detail", "pin_mod_keystone_host_detail", "pin_mod_brass_cap_binder", "pin_mod_gilt_leaf_binder", "pin_mod_keystone_binder", "host_overlays", "pin_mod_brass_cap_activation", "pin_mod_gilt_leaf_activation", "pin_mod_keystone_activation", "stage1_reduced", "stage1_landscape"), 900, ["--fixed-fps", "60"]),
    "JAVC03BC": ("res://tests/av_c03_contact.gd", "ROGUEWOOD_AV_C03_CONTACT_OK", "artifacts/av-c03-b/contact", ("contact",), 180, ["--fixed-fps", "60"]),
    "JAVC03B": ("res://tests/av_c03_b_journey.gd", "ROGUEWOOD_AV_C03_OK", "artifacts/av-c03-b/native",
        ("charm_sweet_spot_shop", "charm_back_row_shop", "charm_underdog_shop", "inventory", "charm_sweet_spot_binder", "charm_back_row_binder", "charm_underdog_binder", "charm_sweet_spot_activation", "charm_back_row_activation", "charm_underdog_activation", "back_row_partial", "stage1_reduced", "stage1_landscape"), 900, ["--fixed-fps", "60"]),
    "JAVC03AC": ("res://tests/av_c03_contact.gd", "ROGUEWOOD_AV_C03_CONTACT_OK", "artifacts/av-c03-a/contact", ("contact",), 180, ["--fixed-fps", "60"]),
    "JAVC03A": ("res://tests/av_c03_a_journey.gd", "ROGUEWOOD_AV_C03_OK", "artifacts/av-c03-a/native",
        ("pin_crown_shop", "charm_crown_jewel_shop", "charm_split_specialist_shop", "inventory", "pin_crown_binder", "charm_crown_jewel_binder", "charm_split_specialist_binder", "crown_rack_detail", "pin_crown_activation", "pin_crown_zero_activation", "charm_crown_jewel_activation", "charm_split_specialist_activation", "stage1_reduced", "stage1_landscape"), 900, ["--fixed-fps", "60"]),
    "J12V08C": ("res://tests/ability_v08_contact.gd", "ROGUEWOOD_V08_CONTACT_OK", "artifacts/e20-v08/contact", ("contact",), 180, ["--fixed-fps", "60"]),
    "J12V08": ("res://tests/ability_v08_journey.gd", "ROGUEWOOD_V08_OK", "artifacts/e20-v08/native",
        ("charm_pin_counter_activation", "charm_hot_streak_activation", "charm_last_stand_activation", "charm_tip_jar_activation", "charm_banana_ball_activation", "charm_plumb_line_activation", "charm_glass_cutter_activation", "pin_glass_activation", "glass_ordered_breaks", "stage3_fast", "stage1_reduced", "stage2_reduced", "stage3_reduced", "stage1_landscape", "stage2_landscape", "stage3_landscape"), 900, ["--fixed-fps", "60"]),
    "J19A16": ("res://tests/glass_art_journey.gd", "ROGUEWOOD_GLASS_ART_OK", "artifacts/e19-a16/native",
        ("glass_shop", "glass_inventory", "glass_rack", "glass_rack_detail", "glass_reduced", "glass_landscape", "glass_break", "glass_break_detail", "glass_binder", "glass_restored", "glass_next_rack"), 900, ["--fixed-fps", "60"]),
    "J03C02": ("res://tests/glass_c02_journey.gd", "ROGUEWOOD_J03C02_OK", "artifacts/e18-c02", ("c02_breaks", "c02_reloaded", "c02_second"), 600, ["--fixed-fps", "60"]),
    "J03C05": ("res://tests/house_c05_journey.gd", "ROGUEWOOD_J03C05_OK", "artifacts/e18-c05", ("c05_house_rules", "c05_champion", "c05_house_pins"), 900, ["--fixed-fps", "60"]),
    "J03C19": ("res://tests/neon_c19_journey.gd", "ROGUEWOOD_J03C19_OK", "artifacts/e18-c19", ("c19_shop", "c19_two_tone", "c19_long_oil", "c19_rescue"), 900, ["--fixed-fps", "60"]),
    "J03C18": ("res://tests/neon_c18_journey.gd", "ROGUEWOOD_J03C18_OK", "artifacts/e18-c18", ("c18_shop", "c18_controlled_curve"), 900, ["--fixed-fps", "60"]),
    "J03C17": ("res://tests/neon_c17_journey.gd", "ROGUEWOOD_J03C17_OK", "artifacts/e18-c17", ("c17_shop", "c17_line_call", "c17_dry_side", "c17_lane_reader", "c17_bounce_back"), 900, ["--fixed-fps", "60"]),
    "J03C16": ("res://tests/neon_c16_journey.gd", "ROGUEWOOD_J03C16_OK", "artifacts/e18-c16", ("c16_shop", "c16_spare", "c16_glow_strike", "c16_straight"), 900, ["--fixed-fps", "60"]),
    "J03C15": ("res://tests/neon_c15_journey.gd", "ROGUEWOOD_J03C15_OK", "artifacts/e18-c15", ("c15_shop", "c15_rebound", "c15_curved_strike", "c15_laser"), 900, ["--fixed-fps", "60"]),
    "J03C13": ("res://tests/neon_c13_journey.gd", "ROGUEWOOD_J03C13_OK", "artifacts/e18-c13", ("c13_oil_slick", "c13_narrow_lane", "c13_champion"), 900, ["--fixed-fps", "60"]),
    "J03C20": ("res://tests/salvage_c20_journey.gd", "ROGUEWOOD_J03C20_OK", "artifacts/e18-c20", ("c20_frugal_house", "c20_dull_pins", "c20_champion"), 900, ["--fixed-fps", "60"]),
    "J03C06": ("res://tests/tactics_c06_journey.gd", "ROGUEWOOD_J03C06_OK", "artifacts/e18-c06", ("c06_shop", "c06_reserve_call", "c06_nudge", "c06_feature_frame", "c06_rule_waiver", "c06_surveyor"), 900, ["--fixed-fps", "60"]),
    "J03C07": ("res://tests/upgrades_c07_journey.gd", "ROGUEWOOD_J03C07_OK", "artifacts/e18-c07", ("c07_license", "c07_upgrades", "c07_feature_shop", "c07_division_two"), 900, ["--fixed-fps", "60"]),
    "J03C08": ("res://tests/house_c08_journey.gd", "ROGUEWOOD_J03C08_OK", "artifacts/e18-c08", ("c08_shop", "c08_strike", "c08_open", "c08_holdouts"), 900, ["--fixed-fps", "60"]),
    "J03C09": ("res://tests/house_c09_journey.gd", "ROGUEWOOD_J03C09_OK", "artifacts/e18-c09", ("c09_shop", "c09_rally", "c09_pickup"), 900, ["--fixed-fps", "60"]),
    "J03C10": ("res://tests/house_c10_journey.gd", "ROGUEWOOD_J03C10_OK", "artifacts/e18-c10", ("c10_shop", "c10_strike", "c10_spare", "c10_open", "c10_jar"), 900, ["--fixed-fps", "60"]),
    "J03C11": ("res://tests/house_c11_journey.gd", "ROGUEWOOD_J03C11_OK", "artifacts/e18-c11", ("c11_shop", "c11_called_shot", "c11_double_take", "c11_spare", "c11_lucky_seven"), 900, ["--fixed-fps", "60"]),
    "J22L01": ("res://tests/house_league_journey.gd", "ROGUEWOOD_J22L01_OK", "artifacts/e22-l01", ("j22_routes_d3", "j22_routes_d3_landscape", "j22_high_stakes_d3", "j22_route_payout_d3", "j22_routes_d6", "j22_routes_d6_landscape", "j22_high_stakes_d6", "j22_route_payout_d6", "j22_champion", "j22_title", "j22_awards_kept", "j22_awards_kept_end", "j22_tournament"), 1800, ["--fixed-fps", "60"]),
    "J22L02": ("res://tests/neon_league_journey.gd", "ROGUEWOOD_J22L02_OK", "artifacts/e22-l02", ("j22_routes_d3", "j22_routes_d3_landscape", "j22_routes_d6", "j22_routes_d6_landscape", "j22n_champion", "j22n_title", "j22n_attempt2"), 1800, ["--fixed-fps", "60"]),
    "J22L03": ("res://tests/salvage_league_journey.gd", "ROGUEWOOD_J22L03_OK", "artifacts/e22-l03", ("j22s_d2_grit", "j22s_d3_warped_boards", "j22_routes_d3", "j22_routes_d3_landscape", "j22_routes_d6", "j22_routes_d6_landscape", "j22s_champion", "j22s_title", "j22s_attempt2"), 1800, ["--fixed-fps", "60"]),
    # E22-L04: the full Royal League, opened by the House title (KIT-FIX on its board).
    "J22L04": ("res://tests/royal_league_journey.gd", "ROGUEWOOD_J22L04_OK", "artifacts/e22-l04", ("j22r_locked", "j22r_board", "j22r_lord_tally", "j22r_d2_inlay", "j22r_d3_crowned", "j22_routes_d3", "j22_routes_d3_landscape", "j22_routes_d6", "j22_routes_d6_landscape", "j22r_champion", "j22r_title", "j22r_attempt2"), 1800, ["--fixed-fps", "60"]),
    "J22L05": ("res://tests/spectral_league_journey.gd", "ROGUEWOOD_J22L05_OK", "artifacts/e22-l05", ("j22s_locked", "j22s_board", "j22s_hush", "j22s_d2_mirror", "j22s_d3_ghost_line", "j22_routes_d3", "j22_routes_d3_landscape", "j22_routes_d6", "j22_routes_d6_landscape", "j22s_champion", "j22s_title", "j22s_attempt2"), 1800, ["--fixed-fps", "60"]),
    "J22L06": ("res://tests/foundry_league_journey.gd", "ROGUEWOOD_J22L06_OK", "artifacts/e22-l06", ("j22f_locked", "j22f_board", "j22f_gauge", "j22f_d2_rolling_mill", "j22f_d3_slag_heap", "j22_routes_d3", "j22_routes_d3_landscape", "j22_routes_d6", "j22_routes_d6_landscape", "j22f_kole", "j22f_champion", "j22f_title", "j22f_attempt2"), 1800, ["--fixed-fps", "60"]),
    "J22L07": ("res://tests/nature_league_journey.gd", "ROGUEWOOD_J22L07_OK", "artifacts/e22-l07", ("j22e_locked", "j22e_board", "j22e_wren", "j22e_d2_wind", "j22e_regrown", "j22e_d3_thorns", "j22e_queenie", "j22e_honey", "j22_routes_d3", "j22_routes_d3_landscape", "j22_routes_d6", "j22_routes_d6_landscape", "j22e_d6_moss", "j22e_burl", "j22e_champion", "j22e_title", "j22e_attempt2"), 1800, ["--fixed-fps", "60"]),
    "J03C04": ("res://tests/mods_c04_journey.gd", "ROGUEWOOD_J03C04_OK", "artifacts/e18-c04", ("c04_shop", "c04_strike", "c04_open"), 900, ["--fixed-fps", "60"]),
    "J03C03": ("res://tests/crown_c03_journey.gd", "ROGUEWOOD_J03C03_OK", "artifacts/e18-c03", ("c03_split", "c03_strike"), 600, ["--fixed-fps", "60"]),
    "J03C01": ("res://tests/charm_c01_journey.gd", "ROGUEWOOD_J03C01_OK", "artifacts/e18-c01", ("c01_strike", "c01_streak", "c01_spare", "c01_open"), 600, ["--fixed-fps", "60"]),
    "J11": ("res://tests/clubhouse_journey.gd", "ROGUEWOOD_J11_OK", "artifacts/e16",
            ("clubhouse_locked", "clubhouse_goals", "clubhouse_goal_preview", "clubhouse_goals_landscape", "clubhouse_goal_preview_landscape", "clubhouse_mastered", "clubhouse_trophies", "clubhouse_discovered", "clubhouse_return",
             "clubhouse_case_waiting", "clubhouse_case_gust", "clubhouse_case_drop", "clubhouse_case_lamps", "clubhouse_case_title",
             "how_to_play", "game_settings", "glossary_run", "glossary_lane", "glossary_pocket", "glossary_pocket_left", "glossary_scoring", "glossary_cards", "glossary_landscape", "glossary_overlay"), 1500, ["--fixed-fps", "60"]),
    "J10": ("res://tests/career_journey.gd", "ROGUEWOOD_J10_OK", "artifacts/e15",
            ("career_fresh", "career_unlocked", "career_spare", "career_lost", "career_no_duplicate", "career_practice", "career_menu"), 900, ["--fixed-fps", "60"]),
    "J09": ("res://tests/campaign_journey.gd", "ROGUEWOOD_J09_OK", "artifacts/e14", ("campaign_shop", "campaign_won", "campaign_endless", "campaign_lost"), 1500, ["--fixed-fps", "60"]),
    "J08": ("res://tests/motion_journey.gd", "ROGUEWOOD_J08_OK", "artifacts/e12",
            ("aim", "foil", "rolling", "impact", "scoring", "reaction", "returned"), 900, ["--fixed-fps", "60"]),
    "J01": ("res://tests/shell_smoke.gd", "ROGUEWOOD_SHELL_OK", "artifacts/e03", ("title", "menu", "tutorial", "session", "reset", "returned"), 90, []),
    # UI-13: Learn to Bowl, the tutorial on its practice lane, end to end.
    "JTUT": ("res://tests/tutorial_journey.gd", "ROGUEWOOD_JTUT_OK", "artifacts/ui-13",
             ("tut_welcome", "tut_target", "tut_cards", "tut_aim", "tut_throw", "tut_throw_landscape", "tut_scoring", "tut_shop", "tut_place", "tut_place_preview", "tut_place_confirm",
              "tut_sell", "tut_rival", "tut_ready", "tut_lost", "tut_cards_reduced"), 900, ["--fixed-fps", "60"]),
    "JENDLESS": ("res://tests/endless_journey.gd", "ROGUEWOOD_JENDLESS_OK", "artifacts/endless",
                 tuple(name + suffix for name in ("club", "card_locked", "card", "card_resume", "session_menu", "game_settings", "locked", "kits", "opening", "pit_choice", "pit", "pit_pins", "checkpoint", "inspect", "routes", "tour_shop", "resume", "tour_end", "late_routes") for suffix in ("", "_wide")), 600, ["--fixed-fps", "60"]),
    # W19-13e (Astra's P2, review item 7): Leave One Standing, the Clubhouse puzzle.
    "JWORLD": ("res://tests/world_journey.gd", "ROGUEWOOD_JWORLD_OK", "artifacts/around-world",
               tuple(name + suffix for name in ("types", "rules", "opening", "dart", "second", "spare", "resume", "bull", "finish", "manual") for suffix in ("", "_wide")), 600, ["--fixed-fps", "60"]),
    "JPUZZLE": ("res://tests/anchor_puzzle_journey.gd", "ROGUEWOOD_JPUZZLE_OK", "artifacts/anchor-puzzle",
                ("puzzle_card", "puzzle_card_wide", "puzzle_loading", "puzzle_loading_wide", "puzzle", "puzzle_wide", "puzzle_menu", "puzzle_menu_wide", "puzzle_menu_how", "puzzle_menu_how_wide", "puzzle_menu_settings", "puzzle_menu_settings_wide", "puzzle_menu_data", "puzzle_menu_data_wide", "puzzle_menu_about", "puzzle_menu_about_wide", "short", "short_wide", "hint_wide", "hint", "leave", "solved", "solved_wide", "solved_phone"), 600, ["--fixed-fps", "60"]),
    # W20-23..25: Pattern Recognition, from the pattern page and rack builder to a solve.
    "JPATTERN": ("res://tests/pattern_journey.gd", "ROGUEWOOD_JPATTERN_OK", "artifacts/pattern-puzzle",
                 ("pattern_list", "pattern_list_wide", "pattern_list_phone", "build_empty", "build_empty_wide", "build_full", "build_full_wide", "pattern_aim", "pattern_aim_phone", "pattern_aim_wide",
                  "pattern_roll2", "pattern_solved", "pattern_solved_wide", "pattern_broken", "pattern_broken_wide", "pattern_frame2", "puzzle_select_pattern"), 900, ["--fixed-fps", "60"]),
    "J02": ("res://tests/throw_journey.gd", "ROGUEWOOD_J02_OK", "artifacts/e04",
            ("aim", "cancelled", "rolling", "roll1", "roll2_aim", "frame", "gutter", "target", "magnifier", "curve_right_hold",
             "curve_right", "curve_left", "assist", "magnifier_landscape", "landscape"), 600, ["--fixed-fps", "60"]),
    "J03": ("res://tests/scoring_journey.gd", "ROGUEWOOD_J03_OK", "artifacts/e06",
            ("scoring", "strike", "spare", "open", "celebration_strike"), 600, ["--fixed-fps", "60"]),
    "J04": ("res://tests/deck_journey.gd", "ROGUEWOOD_J04_OK", "artifacts/e07",
            ("hand", "keep", "match_over", "exhausted", "direct"), 900, ["--fixed-fps", "60"]),
    "J05": ("res://tests/shop_journey.gd", "ROGUEWOOD_J05_OK", "artifacts/e08",
            ("offer", "shop", "ledger", "bought", "funds", "place_pin", "carried_mod", "full_slot", "landscape", "match2"), 900, ["--fixed-fps", "60"]),
    "J06": ("res://tests/division_journey.gd", "ROGUEWOOD_J06_OK", "artifacts/e13",
            ("slice_preview", "slice_echo", "slice_inventory", "slice_inventory_lift", "slice_shop", "slice_dead_straight", "celebration_boss", "slice_cleared", "awards_trophy", "awards_summary", "slice_clean_sweep", "slice_won",
             "slice_lost_again", "preview", "shop_preview", "intro", "boss", "lost", "won", "lost_again"), 1500, ["--fixed-fps", "60"]),
    "J07": ("res://tests/save_journey.gd", "ROGUEWOOD_J07_OK", "artifacts/e10",
            ("continue_menu", "resumed_hand", "resumed_roll", "resumed_frame", "resumed_shop", "resumed_reroll",
             "resumed_roll2", "career_kept", "fallback", "no_save"), 300, ["--fixed-fps", "60"]),
}
# Wave 1 presentation extension; production slice content (separate from lab J08).
JOURNEYS["J08A01"] = ("res://tests/ball_art_journey.gd", "ROGUEWOOD_BALL_ART_OK", "artifacts/e19-a01/native",
                       ("ball_inspect", "ball_aim", "ball_scored", "ball_reduced"), 300, ["--fixed-fps", "60"])
# A01 completion evidence: actual offer artwork and House binder slot.
JOURNEYS["J08A01"] = (*JOURNEYS["J08A01"][:3], JOURNEYS["J08A01"][3] + ("ball_shop", "ball_house"), *JOURNEYS["J08A01"][4:])
JOURNEYS["J08A02"] = ("res://tests/pin_art_journey.gd", "ROGUEWOOD_PIN_ART_OK", "artifacts/e19-a02/native",
                       ("pin_rack", "pin_reduced", "pin_fallen", "pin_ruby_shop", "pin_gold_shop", "pin_anchor_shop",
                        "pin_wood_binder", "pin_ruby_binder", "pin_gold_binder", "pin_anchor_binder"), 300, ["--fixed-fps", "60"])
JOURNEYS["J08A02"] = (*JOURNEYS["J08A02"][:3], JOURNEYS["J08A02"][3] + ("pin_rack_detail", "pin_impact_detail"), *JOURNEYS["J08A02"][4:])
# Wave 1 item identity batches share the real purchase/placement/binder journey.
JOURNEYS["J08A03"] = ("res://tests/item_art_journey.gd", "ROGUEWOOD_ITEM_ART_OK", "artifacts/e19-a03/native",
                       ("equipped", "reduced", "scored", "landscape", "rack_detail"), 600, ["--fixed-fps", "60"])
JOURNEYS["J08A04"] = ("res://tests/item_art_journey.gd", "ROGUEWOOD_ITEM_ART_OK", "artifacts/e19-a04/native",
                       ("equipped", "reduced", "scored", "landscape"), 600, ["--fixed-fps", "60"])
JOURNEYS["J08A05"] = ("res://tests/item_art_journey.gd", "ROGUEWOOD_ITEM_ART_OK", "artifacts/e19-a05/native",
                       ("equipped", "reduced", "scored", "landscape"), 600, ["--fixed-fps", "60"])
JOURNEYS["J08A06"] = ("res://tests/item_art_journey.gd", "ROGUEWOOD_ITEM_ART_OK", "artifacts/e19-a06/native",
                       ("equipped", "reduced", "scored", "landscape"), 600, ["--fixed-fps", "60"])
JOURNEYS["J08A06R"] = ("res://tests/rule_art_journey.gd", "ROGUEWOOD_J06_STAGE1_OK", "artifacts/e19-a06/rules",
                       ("slice_preview", "slice_dead_straight", "slice_clean_sweep", "slice_won"), 900, ["--fixed-fps", "60"])
JOURNEYS["J08A07"] = ("res://tests/item_art_journey.gd", "ROGUEWOOD_ITEM_ART_OK", "artifacts/e19-a07/native",
                       ("equipped", "reduced", "scored", "landscape", "kit_house_binder"), 600, ["--fixed-fps", "60"])
JOURNEYS["J12R01"] = ("res://tests/rival_art_journey.gd", "ROGUEWOOD_J06_STAGE1_OK", "artifacts/e21-r01/native",
                       ("slice_dead_straight", "slice_clean_sweep", "slice_won"), 1200, ["--fixed-fps", "60"])
JOURNEYS["J12R02"] = ("res://tests/rival_art_journey.gd", "ROGUEWOOD_J06_STAGE1_OK", "artifacts/e21-r02/native",
                       ("rival_custodian_intro", "slice_dead_straight", "slice_clean_sweep", "slice_won"), 1200, ["--fixed-fps", "60"])
JOURNEYS["J12V01"] = ("res://tests/ability_journey.gd", "ROGUEWOOD_ABILITY_OK", "artifacts/e20-v01/native",
                       ("ball_echo_activation", "charm_encore_activation", "resolved", "reduced", "landscape"), 900, ["--fixed-fps", "60"])
JOURNEYS["J12V02"] = ("res://tests/ability_journey.gd", "ROGUEWOOD_ABILITY_OK", "artifacts/e20-v02/native",
                       ("pin_grower_activation", "charm_patient_investor_activation", "resolved", "reduced", "landscape"), 900, ["--fixed-fps", "60"])
JOURNEYS["J12V03"] = ("res://tests/ability_journey.gd", "ROGUEWOOD_ABILITY_OK", "artifacts/e20-v03/native",
                       ("pin_gold_activation", "charm_gold_rush_activation", "resolved", "reduced", "landscape"), 900, ["--fixed-fps", "60"])
JOURNEYS["J12V04"] = ("res://tests/ability_journey.gd", "ROGUEWOOD_ABILITY_OK", "artifacts/e20-v04/native",
                       ("pin_anchor_activation", "charm_standing_order_activation", "charm_lone_survivor_activation", "resolved", "reduced", "landscape"), 900, ["--fixed-fps", "60"])
JOURNEYS["J12V05"] = ("res://tests/ability_journey.gd", "ROGUEWOOD_ABILITY_OK", "artifacts/e20-v05/native",
                       ("charm_finisher_activation", "charm_turkey_club_activation", "charm_last_chance_activation", "resolved", "reduced", "landscape"), 900, ["--fixed-fps", "60"])
JOURNEYS["J12V06"] = ("res://tests/ability_journey.gd", "ROGUEWOOD_ABILITY_OK", "artifacts/e20-v06/native",
                       ("charm_flat_bonus_activation", "charm_spare_change_activation", "charm_house_favorite_activation", "resolved", "reduced", "landscape"), 900, ["--fixed-fps", "60"])
JOURNEYS["J12V07"] = ("res://tests/ability_journey.gd", "ROGUEWOOD_ABILITY_OK", "artifacts/e20-v07/native",
                       ("ball_hook_activation", "charm_hook_artist_activation", "ball_hammer_activation", "pin_rubber_activation", "pin_wood_activation", "pin_ruby_activation", "resolved", "reduced", "landscape"), 1200, ["--fixed-fps", "60"])
JOURNEYS["J12"] = ("res://tests/dense_ability_journey.gd", "ROGUEWOOD_DENSE_ABILITY_OK", "artifacts/e20-dense/native",
                    ("dense", "controls", "reduced", "landscape", "settlement"), 1200, ["--fixed-fps", "60"])
# Wave 13 theme tail adds normal/reduced native pin-deck captures; retain all prior captures.
_neon_live = JOURNEYS["J22L02LIVEART"]
JOURNEYS["J22L02LIVEART"] = _neon_live[:3] + (_neon_live[3] + ("live_pin_deck_normal", "live_pin_deck_reduced"),) + _neon_live[4:]
# Content set per journey (E13, ADR 008): mechanism journeys keep the lab fixtures;
# the shell journey and J06 stage 1 play the production slice (the game's default).
CONTENT = {"J03C18": "neon", "J03C05": "house_c05", "J09": "slice", "J02": "lab", "J03": "lab", "J04": "lab", "J05": "lab", "J07": "lab", "J08": "lab"}
CONTENT.update({"J21R03": "house_c05", "J21R04": "house_c05", "J22L01": "house", "J22L02": "house", "J22L03": "house", "J22L04": "house", "J22L05": "house", "J22L06": "house", "J22L07": "house"})
CONTENT.update({"J03C13": "neon_c13"})
CONTENT["JWORLD"] = "house"
CONTENT["JPUZZLE"] = "house"
CONTENT["JPATTERN"] = "house"
CONTENT.update({"J03C20": "salvage_c20"})
CONTENT["JENDLESS"] = "house"
# E18-C23 (DC-S1): Salvage's unlock spine on the C20 fixture League.
JOURNEYS["J03C23"] = ("res://tests/salvage_c23_journey.gd", "ROGUEWOOD_J03C23_OK", "artifacts/e18-c23", (), 1200, ["--fixed-fps", "60"])
CONTENT["J03C23"] = "salvage_c20"
# E18-C24 (DC-S2): Salvage's second batch on the C20 fixture League.
JOURNEYS["J03C24"] = ("res://tests/salvage_c24_journey.gd", "ROGUEWOOD_J03C24_OK", "artifacts/e18-c24", (), 1200, ["--fixed-fps", "60"])
CONTENT["J03C24"] = "salvage_c20"
# E18-C25 (DC-S3): Salvage's six initial Charms on the C20 fixture League.
JOURNEYS["J03C25"] = ("res://tests/salvage_c25_journey.gd", "ROGUEWOOD_J03C25_OK", "artifacts/e18-c25", (), 1200, ["--fixed-fps", "60"])
CONTENT["J03C25"] = "salvage_c20"
JOURNEYS["J03C26"] = ("res://tests/salvage_c26_journey.gd", "ROGUEWOOD_J03C26_OK", "artifacts/e18-c26", (), 1200, ["--fixed-fps", "60"])
CONTENT["J03C26"] = "salvage_c20"
JOURNEYS["J03C27"] = ("res://tests/salvage_c27_journey.gd", "ROGUEWOOD_J03C27_OK", "artifacts/e18-c27", (), 1200, ["--fixed-fps", "60"])
CONTENT["J03C27"] = "salvage_c20"
JOURNEYS["JUI53"] = ("res://tests/pins_view_journey.gd", "ROGUEWOOD_UI53_OK", "artifacts/ui-53", ("ui53_pins", "ui53_pull", "ui53_pins_landscape"), 600, ["--fixed-fps", "60"])
CONTENT["JUI53"] = "house"
JOURNEYS["JUI61"] = ("res://tests/lane_view_journey.gd", "ROGUEWOOD_UI61_OK", "artifacts/ui-61", ("ui61_hand", "ui61_house", "ui61_warped", "ui61_two_tone_narrow", "ui61_grit", "ui61_inlay", "ui61_crowned", "ui61_mirror", "ui61_ghost", "ui61_mill", "ui61_slag", "ui61_thorns", "ui61_wind", "ui61_moss", "ui61_landscape", "ui61_mill_landscape", "ui61_slag_landscape", "ui61_thorns_landscape", "ui61_wind_landscape", "ui61_moss_landscape", "ui61_thorns_turned", "ui61_wind_turned", "ui61_moss_turned"), 600, ["--fixed-fps", "60"])
CONTENT["JUI61"] = "house"
# UI-94: the Inventory's Charm tiles, names only and fitted, in three window sizes.
JOURNEYS["JUI94"] = ("res://tests/charm_tiles_journey.gd", "ROGUEWOOD_UI94_OK", "artifacts/ui-94", ("ui94_450x800", "ui94_390x844", "ui94_844x390"), 900, ["--fixed-fps", "60"])
CONTENT["JUI94"] = "house"
JOURNEYS["JUI86"] = ("res://tests/shop_notes_journey.gd", "ROGUEWOOD_UI86_OK", "artifacts/ui-86", ("ui86_header", "ui86_toast", "ui86_slip", "ui86_manage", "ui86_landscape", "ui86_give_up_landscape", "ui86_give_up", "ui86_kept"), 900, ["--fixed-fps", "60"])
CONTENT["JUI86"] = "house"
JOURNEYS["JUI87"] = ("res://tests/install_guide_journey.gd", "ROGUEWOOD_UI87_OK", "artifacts/ui-87", ("ui87_title", "ui87_android", "ui87_ios", "ui87_landscape"), 300, [])
CONTENT["JUI87"] = "house"
JOURNEYS["J03C28"] = ("res://tests/salvage_c28_journey.gd", "ROGUEWOOD_J03C28_OK", "artifacts/e18-c28", (), 1200, ["--fixed-fps", "60"])
CONTENT["J03C28"] = "salvage_c20"
# E18-C29: Royal's rules and lanes on the C29 fixture League.
JOURNEYS["J03C29"] = ("res://tests/royal_c29_journey.gd", "ROGUEWOOD_J03C29_OK", "artifacts/e18-c29", ("c29_mult_cap", "c29_court_order", "c29_champion"), 900, ["--fixed-fps", "60"])
CONTENT["J03C29"] = "royal_c29"
JOURNEYS["J03C34"] = ("res://tests/spectral_c34_journey.gd", "ROGUEWOOD_J03C34_OK", "artifacts/e18-c34", ("c34_silence", "c34_charm_freeze", "c34_fading", "c34_mirror_flash"), 900, ["--fixed-fps", "60"])
CONTENT["J03C34"] = "spectral_c34"
JOURNEYS["J03C36"] = ("res://tests/spectral_c36_journey.gd", "ROGUEWOOD_J03C36_OK", "artifacts/e18-c36", ("c36_revenant", "c36_spectre", "c36_hush"), 900, ["--fixed-fps", "60"])
CONTENT["J03C36"] = "spectral_c34"
JOURNEYS["J03C37"] = ("res://tests/spectral_c37_journey.gd", "ROGUEWOOD_J03C37_OK", "artifacts/e18-c37", ("c37_phase", "c37_wraith", "c37_reflection", "c37_vigil"), 900, ["--fixed-fps", "60"])
CONTENT["J03C37"] = "spectral_c34"
JOURNEYS["J03C38"] = ("res://tests/spectral_c38_journey.gd", "ROGUEWOOD_J03C38_OK", "artifacts/e18-c38", ("c38_ghost_step", "c38_echo_call", "c38_changeling"), 900, ["--fixed-fps", "60"])
CONTENT["J03C38"] = "spectral_c34"
JOURNEYS["J03C39"] = ("res://tests/spectral_c39_journey.gd", "ROGUEWOOD_J03C39_OK", "artifacts/e18-c39", ("c39_echo", "c39_ghost", "c39_vow", "c39_wick"), 900, ["--fixed-fps", "60"])
CONTENT["J03C39"] = "spectral_c34"
JOURNEYS["J03C40"] = ("res://tests/spectral_c40_journey.gd", "ROGUEWOOD_J03C40_OK", "artifacts/e18-c40", ("c40_ouija", "c40_vision", "c40_risen", "c40_apparition", "c40_frozen"), 900, ["--fixed-fps", "60"])
CONTENT["J03C40"] = "spectral_c34"
# E18-C41 (W20-3): Foundry's rules and lanes on the C41 fixture League.
JOURNEYS["J03C41"] = ("res://tests/foundry_c41_journey.gd", "ROGUEWOOD_J03C41_OK", "artifacts/e18-c41", ("c41_blast_doors", "c41_brittle_rack", "c41_champion"), 900, ["--fixed-fps", "60"])
CONTENT["J03C41"] = "foundry_c41"
# E18-C43 (W20-6): Foundry's physics primitives on fixture items in the real game.
JOURNEYS["J03C43"] = ("res://tests/foundry_c43_journey.gd", "ROGUEWOOD_J03C43_OK", "artifacts/e18-c43", ("c43_blasts", "c43_gutter_blast", "c43_gutter_blast_landscape"), 900, ["--fixed-fps", "60"])
CONTENT["J03C43"] = "foundry_c41"
# E18-C44 (W20-7): Foundry's unlock spine on its own fixture League.
JOURNEYS["J03C44"] = ("res://tests/foundry_c44_journey.gd", "ROGUEWOOD_J03C44_OK", "artifacts/e18-c44", ("c44_hand", "c44_hand_landscape", "c44_crucible", "c44_boiler", "c44_detonator", "c44_tempered", "c44_champion", "c44_champion_landscape"), 900, ["--fixed-fps", "60"])
CONTENT["J03C44"] = "foundry_c44"
# E18-C45 (W20-8): Foundry's opening pool on its own fixture League.
JOURNEYS["J03C45"] = ("res://tests/foundry_c45_journey.gd", "ROGUEWOOD_J03C45_OK", "artifacts/e18-c45", ("c45_hand", "c45_hand_landscape", "c45_blasts", "c45_shrapnel", "c45_valve", "c45_mill", "c45_rivet_pick", "c45_rivet_pick_landscape", "c45_slag", "c45_kole", "c45_kole_landscape"), 900, ["--fixed-fps", "60"])
CONTENT["J03C45"] = "foundry_c45"
JOURNEYS["J03C46"] = ("res://tests/foundry_c46_journey.gd", "ROGUEWOOD_J03C46_OK", "artifacts/e18-c46", ("c46_keg_pick", "c46_keg_pick_landscape", "c46_hard_hat", "c46_hard_hat_landscape", "c46_keg", "c46_workshop", "c46_workshop_landscape", "c46_smelt_pick", "c46_smelt_pick_landscape", "c46_smelted", "c46_cast_place", "c46_cast_place_landscape", "c46_blowdown", "c46_blowdown_landscape", "c46_blown"), 900, ["--fixed-fps", "60"])
CONTENT["J03C46"] = "foundry_c46"
# E18-C47 (W20-10): Foundry's mastery items and its goals' metrics on their own fixture League.
JOURNEYS["J03C47"] = ("res://tests/foundry_c47_journey.gd", "ROGUEWOOD_J03C47_OK", "artifacts/e18-c47", ("c47_hand", "c47_hand_landscape", "c47_chain", "c47_light", "c47_cannonball", "c47_cannonball_landscape", "c47_redline", "c47_redline_landscape"), 900, ["--fixed-fps", "60"])
CONTENT["J03C47"] = "foundry_c47"
# E18-C48 (W21-2): Nature's primitives on fixture items in the real game.
JOURNEYS["J03C48"] = ("res://tests/nature_c48_journey.gd", "ROGUEWOOD_J03C48_OK", "artifacts/e18-c48", ("c48_honey", "c48_honey_log", "c48_honey_log_landscape", "c48_vine_log", "c48_beeswax"), 900, ["--fixed-fps", "60"])
CONTENT["J03C48"] = "foundry_c41"
# E18-C49 (W21-8): Nature's rules and lanes on their own fixture League.
JOURNEYS["J03C49"] = ("res://tests/nature_c49_journey.gd", "ROGUEWOOD_J03C49_OK", "artifacts/e18-c49", ("c49_thorns", "c49_wind", "c49_wind_landscape", "c49_wind_locked", "c49_migration", "c49_honeytrap", "c49_overgrowth", "c49_hibernation"), 900, ["--fixed-fps", "60"])
CONTENT["J03C49"] = "nature_c49"
# E18-C50 (W21-9): seasons and the Nature items' other rules, on fixture items.
JOURNEYS["J03C50"] = ("res://tests/nature_c50_journey.gd", "ROGUEWOOD_J03C50_OK", "artifacts/e18-c50", ("c50_spring", "c50_autumn_log", "c50_winter_log", "c50_replant", "c50_kept_honey"), 900, ["--fixed-fps", "60"])
CONTENT["J03C50"] = "nature_c49"
# E18-C51 (W21-10): Nature's six earned items on their own fixture League.
JOURNEYS["J03C51"] = ("res://tests/nature_c51_journey.gd", "ROGUEWOOD_J03C51_OK", "artifacts/e18-c51", ("c51_hand", "c51_hand_landscape", "c51_hive", "c51_hive_log", "c51_heartwood_log", "c51_wildwood", "c51_wildwood_log", "c51_store_log", "c51_goose_migration"), 900, ["--fixed-fps", "60"])
CONTENT["J03C51"] = "nature_c51"
# E18-C52 (W21-11): Nature's opening pool on its own fixture League.
JOURNEYS["J03C52"] = ("res://tests/nature_c52_journey.gd", "ROGUEWOOD_J03C52_OK", "artifacts/e18-c52", ("c52_hand", "c52_hand_landscape", "c52_homing", "c52_honeycomb", "c52_harvest_log", "c52_graft_pick", "c52_graft_pick_landscape", "c52_thorns", "c52_second_crop_log"), 900, ["--fixed-fps", "60"])
CONTENT["J03C52"] = "nature_c52"
# E18-C53 (W21-12): Nature's tactical cards and the Greenhouse, on their own fixture League.
JOURNEYS["J03C53"] = ("res://tests/nature_c53_journey.gd", "ROGUEWOOD_J03C53_OK", "artifacts/e18-c53", ("c53_leap_year", "c53_leap_year_landscape", "c53_smoker", "c53_smoker_log", "c53_tanglevine_pick", "c53_tanglevine_pick_landscape", "c53_tied", "c53_replant_pick", "c53_replant_pick_landscape", "c53_replanted", "c53_replant_log", "c53_keep", "c53_keep_landscape", "c53_kept", "c53_kept_landscape"), 900, ["--fixed-fps", "60"])
CONTENT["J03C53"] = "nature_c53"
# E18-C54 (W21-13): Nature's mastery goals and their four items, on their own fixture League.
JOURNEYS["J03C54"] = ("res://tests/nature_c54_journey.gd", "ROGUEWOOD_J03C54_OK", "artifacts/e18-c54", ("c54_kept_honey", "c54_kept_honey_landscape", "c54_held", "c54_kept_log", "c54_cicada", "c54_cicada_landscape", "c54_four_seasons_log"), 900, ["--fixed-fps", "60"])
CONTENT["J03C54"] = "nature_c54"
JOURNEYS["J03C30"] = ("res://tests/royal_c30_journey.gd", "ROGUEWOOD_J03C30_OK", "artifacts/e18-c30", ("c30_lord_tally", "c30_herald", "c30_champion"), 900, ["--fixed-fps", "60"])
CONTENT["J03C30"] = "royal_c29"
JOURNEYS["J03C31"] = ("res://tests/royal_c31_journey.gd", "ROGUEWOOD_J03C31_OK", "artifacts/e18-c31", ("c31_lord_tally", "c31_herald", "c31_champion"), 900, ["--fixed-fps", "60"])
CONTENT["J03C31"] = "royal_c29"
JOURNEYS["J03C32"] = ("res://tests/royal_c32_journey.gd", "ROGUEWOOD_J03C32_OK", "artifacts/e18-c32", ("c32_decree_pick", "c32_lord_tally", "c32_shop", "c32_champion"), 900, ["--fixed-fps", "60"])
CONTENT["J03C32"] = "royal_c29"
JOURNEYS["J03C33"] = ("res://tests/royal_c33_journey.gd", "ROGUEWOOD_J03C33_OK", "artifacts/e18-c33", ("c33_lord_tally", "c33_champion_open", "c33_champion_strike"), 900, ["--fixed-fps", "60"])
CONTENT["J03C33"] = "royal_c29"
CONTENT.update({"J21R05": "neon_c13"})
CONTENT.update({"J21R06": "neon_c13"})
JOURNEYS["J21R08C"] = ("res://tests/moll_art_contact.gd", "ROGUEWOOD_MOLL_CONTACT_OK", "artifacts/e21-r08/contact", ("normal", "reduced"), 180, ["--fixed-fps", "60"])
JOURNEYS["J21R08"] = ("res://tests/moll_art_journey.gd", "ROGUEWOOD_J03C20_OK", "artifacts/e21-r08/native", tuple("miser_moll_" + s for s in ["intro", "landscape", "normal", "reduced", "reaction", "defeated"]) + ("c20_frugal_house", "c20_dull_pins", "c20_champion"), 900, ["--fixed-fps", "60"])
CONTENT["J21R08"] = "salvage_c20"
JOURNEYS["J21R09C"] = ("res://tests/grimewell_art_contact.gd", "ROGUEWOOD_GRIMEWELL_CONTACT_OK", "artifacts/e21-r09/contact", ("normal", "reduced"), 180, ["--fixed-fps", "60"])
JOURNEYS["J21R09"] = ("res://tests/grimewell_art_journey.gd", "ROGUEWOOD_J03C20_OK", "artifacts/e21-r09/native", tuple("grimewell_" + s for s in ["intro", "landscape", "normal", "reduced", "reaction", "defeated"]) + ("c20_frugal_house", "c20_dull_pins", "c20_champion"), 900, ["--fixed-fps", "60"])
CONTENT["J21R09"] = "salvage_c20"
JOURNEYS["J21R10C"] = ("res://tests/scrapjack_art_contact.gd", "ROGUEWOOD_SCRAPJACK_CONTACT_OK", "artifacts/e21-r10/contact", ("normal", "reduced", "champion_normal", "champion_reduced"), 180, ["--fixed-fps", "60"])
JOURNEYS["J21R10"] = ("res://tests/scrapjack_art_journey.gd", "ROGUEWOOD_J03C20_OK", "artifacts/e21-r10/champion", tuple("scrapjack_" + s for s in ["intro", "landscape", "normal", "reduced", "reaction", "defeated"]) + ("c20_frugal_house", "c20_dull_pins", "c20_champion"), 900, ["--fixed-fps", "60"])
CONTENT["J21R10"] = "salvage_c20"
JOURNEYS["J21R10SJ"] = ("res://tests/scrapjack_regular_art_journey.gd", "ROGUEWOOD_J03C20_OK", "artifacts/e21-r10/regular", tuple("scrapjack_" + s for s in ["intro", "landscape", "normal", "reduced", "reaction", "defeated"]) + ("c20_frugal_house", "c20_dull_pins"), 900, ["--fixed-fps", "60"])
CONTENT["J21R10SJ"] = "salvage_c20"
JOURNEYS["J22L03PAINT"] = ("res://tests/salvage_painted_rooms_journey.gd", "ROGUEWOOD_SALVAGE_PAINT_OK", "artifacts/e22-l03-art/rooms", tuple("salvage_d%d%s_%s" % (d, "c" if c else "", view) for d,c in [(i,False) for i in range(1,9)]+[(8,True)] for view in ["portrait","landscape"]) + ("legacy_mural_overlap",), 300, ["--fixed-fps", "60"])
CONTENT["J22L03PAINT"] = "house"
# E22-L04: Royal's art in the real game (rooms, sign, alley, flank, lanes, pins and balls
# in play, items at game sizes, celebrations, rivals, plaques, trophy).
JOURNEYS["J22L04ART"] = ("res://tests/royal_art_journey.gd", "ROGUEWOOD_ROYAL_ART_OK", "artifacts/e22-l04-art", tuple("royal_d%d%s_%s" % (d, "c" if c else "", view) for d,c in [(i,False) for i in range(1,9)]+[(8,True)] for view in ["portrait","landscape"]) + ("royal_lane_house_oil", "royal_lane_inlay", "royal_lane_crowned", "royal_in_play_pins", "royal_in_play_regent", "royal_in_play_scepter", "royal_in_play_orb", "royal_items_game_sizes", "royal_items_game_sizes_2", "kit2_kits_game_sizes", "royal_celebrations", "royal_rivals_plaques_trophy"), 300, ["--fixed-fps", "60"])
CONTENT["J22L04ART"] = "royal"
JOURNEYS["J22L05ART"] = ("res://tests/spectral_art_journey.gd", "ROGUEWOOD_SPECTRAL_ART_OK", "artifacts/e22-l05-art", tuple("spectral_d%d%s_%s" % (d, "c" if c else "", view) for d,c in [(i,False) for i in range(1,9)]+[(8,True)] for view in ["portrait","landscape"]) + ("spectral_lane_house_oil", "spectral_lane_mirror", "spectral_lane_ghost_line", "spectral_in_play_pins", "spectral_in_play_revenant", "spectral_in_play_spectre", "spectral_in_play_wraith", "spectral_in_play_ghost", "spectral_items_game_sizes", "spectral_items_game_sizes_2", "spectral_items_game_sizes_3", "spectral_celebrations", "spectral_rivals_plaques_trophy"), 300, ["--fixed-fps", "60"])
CONTENT["J22L05ART"] = "spectral"
JOURNEYS["J22L06ART"] = ("res://tests/foundry_art_journey.gd", "ROGUEWOOD_FOUNDRY_ART_OK", "artifacts/e22-l06-art", tuple("foundry_d%d%s_%s" % (d, "c" if c else "", view) for d,c in [(i,False) for i in range(1,9)]+[(8,True)] for view in ["portrait","landscape"]) + ("foundry_lane_house_oil", "foundry_lane_rolling_mill", "foundry_lane_slag_heap", "foundry_in_play_pins", "foundry_in_play_counterweight", "foundry_in_play_wrecking", "foundry_in_play_cannonball", "foundry_in_play_splitter", "foundry_in_play_spark", "foundry_spark_armed", "foundry_in_play_hot_iron", "foundry_items_game_sizes", "foundry_items_game_sizes_2", "foundry_items_game_sizes_3", "foundry_celebrations", "foundry_celebrations_2", "foundry_rivals_plaques_trophy"), 300, ["--fixed-fps", "60"])
CONTENT["J22L06ART"] = "foundry"
JOURNEYS["J22L07ART"] = ("res://tests/nature_art_journey.gd", "ROGUEWOOD_NATURE_ART_OK", "artifacts/e22-l07-art", tuple("nature_d%d%s_%s" % (d, "c" if c else "", view) for d,c in [(i,False) for i in range(1,9)]+[(8,True)] for view in ["portrait","landscape"]) + ("nature_lane_house_oil", "nature_lane_thorns", "nature_lane_wind", "nature_lane_moss", "nature_in_play_pins", "nature_in_play_hive", "nature_in_play_heartwood", "nature_in_play_acorn", "nature_in_play_homing", "nature_growth_lane", "nature_growth_pins", "nature_marks_spring", "nature_marks_summer", "nature_marks_autumn", "nature_marks_winter", "nature_marked_heartwood", "nature_marked_acorn", "nature_marked_moss_wrap", "nature_marked_beeswax", "nature_marked_harvest_edge", "nature_items_game_sizes", "nature_items_game_sizes_2", "nature_items_game_sizes_3", "nature_celebrations", "nature_celebrations_2", "nature_rivals_plaques_trophy"), 300, ["--fixed-fps", "60"])
CONTENT["J22L07ART"] = "nature"
JOURNEYS["J22L03TROPHY"] = ("res://tests/salvage_trophy_contact.gd", "ROGUEWOOD_SALVAGE_TROPHY_OK", "artifacts/e22-l03-art/trophy", ("normal", "reduced"), 180, ["--fixed-fps", "60"])
JOURNEYS["JAVS1"] = ("res://tests/salvage_s1_art_journey.gd", "ROGUEWOOD_J03C23_OK", "artifacts/av-s1/native", tuple("s1_%s_%s_%s" % (boss, view, motion) for boss in ["moll", "grimewell", "rust"] for view in ["portrait", "landscape"] for motion in ["normal", "reduced"]) + tuple("s1_%s_rack_detail" % boss for boss in ["moll", "grimewell", "rust"]) + tuple("s1_paid_" + id + "_" + op for id, op in [("pin_chain","add_value"),("pin_polished","add_value"),("pin_mod_copper_coating","add_value"),("pin_mod_copper_coating","payout"),("ball_rebuilt","add_mult"),("ball_mod_title_weld","add_mult"),("charm_carbon_copy","add_mult")]) + ("s1_paid_polished_dull", "s1_paid_title_rust") + tuple("s1_" + boss + "_effects_off" for boss in ["moll", "grimewell", "rust"]), 1200, ["--fixed-fps", "60"])
CONTENT["JAVS1"] = "salvage_c20"
JOURNEYS["JAVS1C"] = ("res://tests/salvage_s1_contact.gd", "ROGUEWOOD_SALVAGE_S1_CONTACT_OK", "artifacts/av-s1/contact", ("identities_0", "identities_1"), 180, ["--fixed-fps", "60"])
CONTENT.update({"J21R07": "neon_c13", "J21R07DJ": "neon_c13", "J22L02RULEART": "neon_c13", "J22L02LIVEART": "house"})
JOURNEYS["JAVS1B"] = ("res://tests/salvage_s1_binder_journey.gd", "ROGUEWOOD_SALVAGE_S1_BINDER_OK", "artifacts/av-s1/binder", tuple("s1_binder_" + item for item in ["pin_chain", "pin_polished", "pin_mod_copper_coating", "ball_rebuilt", "ball_mod_title_weld", "charm_carbon_copy"]), 180, ["--fixed-fps", "60"])
CONTENT["JAVS1B"] = "salvage_c20"
JOURNEYS["JAVS1S"] = ("res://tests/salvage_s1_shop_journey.gd", "ROGUEWOOD_SALVAGE_S1_SHOP_OK", "artifacts/av-s1/shop", tuple("s1_shop_" + item + "_" + view for item in ["pin_chain", "pin_polished", "pin_mod_copper_coating", "ball_rebuilt", "ball_mod_title_weld", "charm_carbon_copy"] for view in ["portrait", "landscape"]), 300, ["--fixed-fps", "60"])
CONTENT["JAVS1S"] = "salvage_c20"
JOURNEYS["JAVS1N"] = ("res://tests/salvage_s1_negative_journey.gd", "ROGUEWOOD_SALVAGE_S1_NEGATIVE_OK", "artifacts/av-s1/negative", tuple("s1_native_" + mode for mode in ["muted", "skipped", "unmuted", "reduced", "effects_off"]) + tuple("s1_paid_" + mode + "_" + item for mode in ["unmuted", "reduced"] for item in ["pin_chain", "pin_polished", "pin_mod_copper_coating", "charm_carbon_copy", "ball_rebuilt", "ball_mod_title_weld"]), 300, ["--fixed-fps", "60"])
CONTENT["JAVS1N"] = "salvage_c20"
JOURNEYS["JAVS1COPY"] = ("res://tests/salvage_s1_copy_journey.gd", "ROGUEWOOD_SALVAGE_S1_COPY_OK", "artifacts/av-s1/copy", tuple("s1_copy_" + case for case in ["multiplier", "payout", "zero", "missing"]), 300, ["--fixed-fps", "60"])
CONTENT["JAVS1COPY"] = "salvage_c20"
for suffix, mode in [("N","normal"),("M","muted"),("K","skipped"),("R","reduced"),("F","flash"),("E","effects_off")]:
    captures = ("grease_armed", "grease_quiet", "grease_roll") + (("grease_restored",) if mode == "normal" else ())
    JOURNEYS["JAVS4G"+suffix] = ("res://tests/salvage_s4_grease_journey.gd", "ROGUEWOOD_J03C27_OK", "artifacts/av-s4/grease/"+mode, captures, 600, ["--fixed-fps", "60", "--grease-mode="+mode])
    CONTENT["JAVS4G"+suffix] = "salvage_c20"
for suffix, mode in [("N","normal"),("M","muted"),("R","reduced"),("F","flash"),("E","effects_off")]:
    captures = ("bench_mend", "stall_sale", "bench_map") + (("upgrades_restored",) if mode == "normal" else ())
    JOURNEYS["JAVS4U"+suffix] = ("res://tests/salvage_s4_upgrades_journey.gd", "ROGUEWOOD_J03C27_OK", "artifacts/av-s4/upgrades/"+mode, captures, 600, ["--fixed-fps", "60", "--upgrades-mode="+mode])
    CONTENT["JAVS4U"+suffix] = "salvage_c20"
for suffix, mode in [("N","normal"),("M","muted"),("K","skipped"),("R","reduced"),("F","flash"),("E","effects_off")]:
    captures = ("refit_cancel", "refit_transfer") + (("refit_restored",) if mode == "normal" else ())
    JOURNEYS["JAVS4T"+suffix] = ("res://tests/salvage_s4_refit_journey.gd", "ROGUEWOOD_J03C27_OK", "artifacts/av-s4/refit/"+mode, captures, 600, ["--fixed-fps", "60", "--refit-mode="+mode])
    CONTENT["JAVS4T"+suffix] = "salvage_c20"
for suffix, mode in [("N","normal"),("M","muted"),("K","skipped"),("R","reduced"),("F","flash"),("E","effects_off")]:
    captures = ("s4_settings_quiet", "s4_settings_quick_fix", "s4_settings_finished")
    if mode != "skipped": captures += ("s4_settings_paid_pin_patched", "s4_settings_paid_pin_mod_patch")
    if mode == "normal": captures += ("s4_settings_detail_1", "s4_settings_detail_6", "s4_settings_restored")
    JOURNEYS["JAVS4"+suffix] = ("res://tests/salvage_s4_settings_journey.gd", "ROGUEWOOD_J03C26_OK", "artifacts/av-s4/settings/"+mode, captures, 600, ["--fixed-fps", "60", "--repair-mode="+mode])
    CONTENT["JAVS4"+suffix] = "salvage_c20"
JOURNEYS["JAVS4"] = ("res://tests/salvage_s4_art_journey.gd", "ROGUEWOOD_J03C26_OK", "artifacts/av-s4/repair", ("s4_in_play", "s4_quick_fix", "s4_paid_pin_patched", "s4_paid_pin_mod_patch", "s4_rust_map_portrait", "s4_rust_map_landscape"), 600, ["--fixed-fps", "60"])
CONTENT["JAVS4"] = "salvage_c20"
JOURNEYS["JAVS4S"] = ("res://tests/salvage_s4_shop_journey.gd", "ROGUEWOOD_SALVAGE_S4_SHOP_OK", "artifacts/av-s4/shop", tuple("s4_shop_" + item + "_" + view for item in ["pin_patched", "pin_mod_patch", "consumable_quick_fix", "consumable_strip_and_refit", "consumable_elbow_grease", "shop_upgrade_repair_bench", "shop_upgrade_scrap_stall"] for view in ["portrait", "landscape"]), 300, ["--fixed-fps", "60"])
CONTENT["JAVS4S"] = "salvage_c20"
_s5_ids = ["pin_alloy", "charm_mixed_bag", "pin_mod_shared", "consumable_rebuild", "charm_full_kit", "charm_mended", "charm_rust_proof", "charm_scrap_pile"]
# W17-2: the mastery items' effects and sounds on J03C28's run (still in Moll's match, with motion for the champion's).
JOURNEYS["JAVS5E"] = ("res://tests/salvage_s5_effects_journey.gd", "ROGUEWOOD_J03C28_OK", "artifacts/av-s5/effects", tuple("s5_%s_reduced" % i for i in ["pin_alloy", "pin_mod_shared", "charm_mixed_bag", "charm_full_kit", "charm_scrap_pile"]) + tuple("s5_" + i for i in ["pin_alloy", "pin_mod_shared", "consumable_rebuild", "charm_mixed_bag", "charm_full_kit", "charm_mended", "charm_rust_proof", "charm_scrap_pile"]), 1200, ["--fixed-fps", "60"])
CONTENT["JAVS5E"] = "salvage_c20"
JOURNEYS["JAVR4A"] = ("res://tests/royal_c30_effects_journey.gd", "ROGUEWOOD_J03C30_OK", "artifacts/av-r4/a", ('r4_ball_regent', 'r4_charm_bookends', 'r4_charm_bookends_reduced', 'r4_consumable_heralds_call_reduced', 'r4_pin_mod_sash', 'r4_pin_mod_sash_reduced', 'r4_pin_page', 'r4_pin_page_reduced', 'r4_pin_throne', 'r4_pin_throne_reduced'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVR4A"] = "royal_c29"
JOURNEYS["JAVR4B"] = ("res://tests/royal_c31_effects_journey.gd", "ROGUEWOOD_J03C31_OK", "artifacts/av-r4/b", ('r4_ball_scepter_reduced', 'r4_charm_coronation', 'r4_charm_coronation_reduced', 'r4_charm_heirloom', 'r4_charm_heirloom_reduced', 'r4_charm_precedence', 'r4_charm_precedence_reduced', 'r4_pin_coffer', 'r4_pin_coffer_reduced', 'r4_pin_marble', 'r4_pin_marble_reduced', 'r4_pin_mod_spearhead', 'r4_pin_mod_spearhead_reduced'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVR4B"] = "royal_c29"
JOURNEYS["JAVR4C"] = ("res://tests/royal_c32_effects_journey.gd", "ROGUEWOOD_J03C32_OK", "artifacts/av-r4/c", ('r4_charm_rank_and_file', 'r4_charm_rank_and_file_reduced', 'r4_charm_rear_guard', 'r4_charm_rear_guard_reduced', 'r4_charm_sentries', 'r4_charm_sentries_reduced', 'r4_consumable_royal_decree_reduced', 'r4_shop_upgrade_royal_warrant', 'r4_shop_upgrade_treasury'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVR4C"] = "royal_c29"
JOURNEYS["JAVR4D"] = ("res://tests/royal_c33_effects_journey.gd", "ROGUEWOOD_J03C33_OK", "artifacts/av-r4/d", ('r4_ball_orb_reduced', 'r4_charm_chamberlain', 'r4_charm_chamberlain_reduced', 'r4_charm_grace', 'r4_charm_regalia', 'r4_charm_regalia_reduced', 'r4_charm_royal_mint', 'r4_charm_royal_mint_reduced', 'r4_charm_single_combat', 'r4_pin_signet', 'r4_pin_signet_reduced', 'r4_pin_throne', 'r4_pin_throne_reduced'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVR4D"] = "royal_c29"
JOURNEYS["JAVSP2B"] = ("res://tests/spectral_pack2_binder_journey.gd", "ROGUEWOOD_SPECTRAL_PACK2_BINDER_OK", "artifacts/av-sp2/binder", tuple("sp2_binder_" + item + "_" + view for item in ["kit_spectral", "kit_seance", "ball_wraith", "consumable_still_air"] for view in ["portrait", "landscape"]), 600, ["--fixed-fps", "60"])
CONTENT["JAVSP2B"] = "spectral"
# W20-15 (AV-FO2): Foundry's art pack 2 in the Clubhouse Binder.
JOURNEYS["JAVFO2B"] = ("res://tests/foundry_pack2_binder_journey.gd", "ROGUEWOOD_FOUNDRY_PACK2_BINDER_OK", "artifacts/av-fo2/binder", tuple("fo2_binder_" + item + "_" + view for item in ["kit_foundry", "kit_forge", "ball_wrecking", "charm_powder_room"] for view in ["portrait", "landscape"]), 600, ["--fixed-fps", "60"])
CONTENT["JAVFO2B"] = "foundry"
# W21-17 (AV-NA2): Nature's art pack 2 in the Clubhouse Binder.
JOURNEYS["JAVNA2B"] = ("res://tests/nature_pack2_binder_journey.gd", "ROGUEWOOD_NATURE_PACK2_BINDER_OK", "artifacts/av-na2/binder", tuple("na2_binder_" + item + "_" + view for item in ["kit_meadow", "kit_grove", "ball_homing", "pin_orchard", "consumable_tanglevine", "charm_food_chain"] for view in ["portrait", "landscape"]), 600, ["--fixed-fps", "60"])
CONTENT["JAVNA2B"] = "nature"
JOURNEYS["JAVSP3A"] = ("res://tests/spectral_c36_effects_journey.gd", "ROGUEWOOD_J03C36_OK", "artifacts/av-sp3/a", ('sp3_ball_revenant_reduced', 'sp3_ball_spectre_reduced', 'sp3_charm_requiem_reduced', 'sp3_pin_bell_reduced', 'sp3_pin_frost_reduced', 'sp3_pin_phantom', 'sp3_pin_phantom_reduced'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVSP3A"] = "spectral_c34"
JOURNEYS["JAVSP3B"] = ("res://tests/spectral_c37_effects_journey.gd", "ROGUEWOOD_J03C37_OK", "artifacts/av-sp3/b", ('sp3_ball_mod_phase_coat_lane', 'sp3_ball_wraith_reduced', 'sp3_charm_haunting_reduced', 'sp3_charm_reflection', 'sp3_charm_reflection_reduced', 'sp3_charm_second_sight_reduced', 'sp3_charm_vigil', 'sp3_charm_vigil_reduced'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVSP3B"] = "spectral_c34"
JOURNEYS["JAVSP3C"] = ("res://tests/spectral_c38_effects_journey.gd", "ROGUEWOOD_J03C38_OK", "artifacts/av-sp3/c", ('sp3_consumable_echo_call_reduced', 'sp3_consumable_ghost_step_lane', 'sp3_consumable_still_air_lane'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVSP3C"] = "spectral_c34"
JOURNEYS["JAVSP3D"] = ("res://tests/spectral_c39_effects_journey.gd", "ROGUEWOOD_J03C39_OK", "artifacts/av-sp3/d", ('sp3_ball_ghost_lane', 'sp3_ball_mod_second_echo_reduced', 'sp3_charm_bell_tower_reduced', 'sp3_charm_choir_reduced', 'sp3_charm_ember', 'sp3_charm_ember_reduced', 'sp3_charm_stillness', 'sp3_charm_stillness_reduced', 'sp3_charm_vow_of_silence', 'sp3_charm_vow_of_silence_reduced', 'sp3_charm_wick', 'sp3_pin_echo', 'sp3_pin_echo_reduced'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVSP3D"] = "spectral_c34"
JOURNEYS["JAVSP3E"] = ("res://tests/spectral_c40_effects_journey.gd", "ROGUEWOOD_J03C40_OK", "artifacts/av-sp3/e", ('sp3_charm_ouija_ball_lane', 'sp3_consumable_apparition_lane', 'sp3_shop_upgrade_clairvoyance', 'sp3_shop_upgrade_wake_the_dead'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVSP3E"] = "spectral_c34"
JOURNEYS["JAVFO3A"] = ("res://tests/foundry_c44_effects_journey.gd", "ROGUEWOOD_J03C44_OK", "artifacts/av-fo3/a", ('fo3_ball_counterweight_lane', 'fo3_ball_splitter_lane', 'fo3_charm_molten_core', 'fo3_charm_molten_core_cost', 'fo3_charm_molten_core_cost_reduced', 'fo3_pin_boiler', 'fo3_pin_boiler_after_bank', 'fo3_pin_crucible_reduced', 'fo3_pin_detonator_lane', 'fo3_pin_detonator_lane_reduced', 'fo3_pin_tempered', 'fo3_pin_tempered_reduced'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVFO3A"] = "foundry_c44"
JOURNEYS["JAVFO3B"] = ("res://tests/foundry_c45_effects_journey.gd", "ROGUEWOOD_J03C45_OK", "artifacts/av-fo3/b", ('fo3_ball_mod_flux_coat_lane_reduced', 'fo3_ball_mod_hot_iron', 'fo3_ball_mod_hot_iron_overheat', 'fo3_ball_mod_hot_iron_reduced', 'fo3_ball_mod_lead_core_lane_reduced', 'fo3_ball_mod_shrapnel_coat_lane', 'fo3_ball_spark_lane', 'fo3_ball_spark_lane_reduced', 'fo3_ball_wrecking', 'fo3_ball_wrecking_reduced', 'fo3_charm_blast_radius', 'fo3_charm_blast_radius_reduced', 'fo3_charm_clean_hit', 'fo3_charm_dead_weight', 'fo3_charm_dead_weight_reduced', 'fo3_charm_safety_valve', 'fo3_charm_safety_valve_cost', 'fo3_charm_safety_valve_cost_reduced', 'fo3_drawn_strap', 'fo3_drawn_strap_reduced', 'fo3_pin_mod_hairline_crack', 'fo3_pin_mod_hairline_crack_cracked_reduced', 'fo3_pin_mod_hairline_crack_reduced', 'fo3_pin_mod_heat_sink', 'fo3_pin_mod_heat_sink_reduced', 'fo3_pin_mod_lead_weight', 'fo3_pin_mod_lead_weight_reduced', 'fo3_pin_mod_rivet'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVFO3B"] = "foundry_c45"
JOURNEYS["JAVFO3C"] = ("res://tests/foundry_c46_effects_journey.gd", "ROGUEWOOD_J03C46_OK", "artifacts/av-fo3/c", ('fo3_consumable_blowdown_played', 'fo3_consumable_hard_hat_played', 'fo3_consumable_hard_hat_reduced', 'fo3_consumable_powder_keg_lane_reduced', 'fo3_consumable_quench_played', 'fo3_drawn_fuse_reduced', 'fo3_drawn_hats_reduced', 'fo3_shop_pattern', 'fo3_shop_pattern_landscape'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVFO3C"] = "foundry_c46"
JOURNEYS["JAVFO3D"] = ("res://tests/foundry_c47_effects_journey.gd", "ROGUEWOOD_J03C47_OK", "artifacts/av-fo3/d", ('fo3_ball_cannonball', 'fo3_ball_cannonball_reduced', 'fo3_ball_spark_lane_reduced', 'fo3_charm_chain_reaction_lane_reduced', 'fo3_charm_heavy_duty', 'fo3_charm_heavy_duty_reduced', 'fo3_charm_momentum', 'fo3_charm_momentum_cost_reduced', 'fo3_charm_momentum_reduced', 'fo3_charm_overtime_shift', 'fo3_charm_overtime_shift_cost', 'fo3_charm_overtime_shift_cost_reduced', 'fo3_charm_powder_room', 'fo3_charm_powder_room_reduced', 'fo3_charm_pressure_cooker', 'fo3_charm_redline', 'fo3_pin_fuse_lane', 'fo3_pin_fuse_lane_landscape', 'fo3_pin_fuse_lane_reduced'), 1200, ["--fixed-fps", "60"])
CONTENT["JAVFO3D"] = "foundry_c47"
# W21-18 (AV-NA3): the Nature items' effects and sounds, on J03C51 to J03C54's runs.
JOURNEYS["JAVNA3A"] = ("res://tests/nature_c51_effects_journey.gd", "ROGUEWOOD_J03C51_OK", "artifacts/av-na3/a", ("na3_ball_heartwood", "na3_ball_hive", "na3_ball_hive_lane", "na3_charm_wildwood", "na3_charm_wildwood_lane", "na3_charm_winter_store", "na3_moving_bees", "na3_moving_rise", "na3_moving_walk", "na3_pin_goose", "na3_pin_goose_reduced", "na3_pin_mushroom", "na3_pin_mushroom_lane", "na3_pin_mushroom_reduced"), 1200, ["--fixed-fps", "60"])
CONTENT["JAVNA3A"] = "nature_c51"
JOURNEYS["JAVNA3B"] = ("res://tests/nature_c52_effects_journey.gd", "ROGUEWOOD_J03C52_OK", "artifacts/av-na3/b", ("na3_ball_acorn_lane", "na3_ball_mod_beeswax_lane", "na3_ball_mod_beeswax_lane_reduced", "na3_ball_mod_harvest_edge", "na3_ball_mod_moss_wrap_lane_reduced", "na3_charm_almanac", "na3_charm_almanac_reduced", "na3_charm_busy_bees", "na3_charm_food_chain", "na3_charm_food_chain_reduced", "na3_charm_late_bloomer_reduced", "na3_charm_second_crop_reduced", "na3_pin_clover", "na3_pin_clover_lucky", "na3_pin_clover_lucky_reduced", "na3_pin_clover_reduced", "na3_pin_honeycomb", "na3_pin_honeycomb_lane_reduced", "na3_pin_honeycomb_reduced", "na3_pin_mod_graft_reduced", "na3_pin_mod_honey_jar", "na3_pin_mod_ivy", "na3_pin_mod_ivy_reduced", "na3_pin_orchard", "na3_pin_orchard_reduced"), 1200, ["--fixed-fps", "60"])
CONTENT["JAVNA3B"] = "nature_c52"
JOURNEYS["JAVNA3C"] = ("res://tests/nature_c53_effects_journey.gd", "ROGUEWOOD_J03C53_OK", "artifacts/av-na3/c", ("na3_consumable_leap_year_played", "na3_consumable_replant_played", "na3_consumable_smoker_lane", "na3_consumable_tanglevine_lane", "na3_consumable_tanglevine_played", "na3_moving_bees", "na3_moving_rise", "na3_moving_smoke", "na3_pin_honeycomb", "na3_pin_honeycomb_lane", "na3_pin_mushroom", "na3_pin_mushroom_lane"), 1200, ["--fixed-fps", "60"])
CONTENT["JAVNA3C"] = "nature_c53"
JOURNEYS["JAVNA3D"] = ("res://tests/nature_c54_effects_journey.gd", "ROGUEWOOD_J03C54_OK", "artifacts/av-na3/d", ("na3_charm_compost", "na3_charm_queen_bee", "na3_moving_bees", "na3_moving_rise", "na3_pin_cicada", "na3_pin_cicada_count", "na3_pin_honeycomb", "na3_pin_honeycomb_lane", "na3_pin_mod_evergreen", "na3_pin_mushroom", "na3_pin_mushroom_lane", "na3_pin_orchard"), 1200, ["--fixed-fps", "60"])
CONTENT["JAVNA3D"] = "nature_c54"
JOURNEYS["JAVS5C"] = ("res://tests/salvage_s5_contact.gd", "ROGUEWOOD_SALVAGE_S5_CONTACT_OK", "artifacts/av-s5/contact", ("identities_0", "identities_1", "identities_2"), 180, ["--fixed-fps", "60"])
JOURNEYS["JAVS5B"] = ("res://tests/salvage_s5_binder_journey.gd", "ROGUEWOOD_SALVAGE_S5_BINDER_OK", "artifacts/av-s5/binder", tuple("s5_binder_" + item + "_" + view for item in _s5_ids for view in ["portrait", "landscape"]) + tuple("s5_" + tab + "_" + view for tab in ["trophies", "goals"] for view in ["portrait", "landscape"]), 180, ["--fixed-fps", "60"])
JOURNEYS["JAVS5P"] = ("res://tests/salvage_s5_pin_contact.gd", "ROGUEWOOD_SALVAGE_S5_PINS_OK", "artifacts/av-s5/pins", ("s5_pins_close", "s5_pins_far"), 120, ["--fixed-fps", "60"])
JOURNEYS["JAVS5S"] = ("res://tests/salvage_s5_shop_journey.gd", "ROGUEWOOD_SALVAGE_S5_SHOP_OK", "artifacts/av-s5/shop", tuple("s5_shop_" + item + "_" + view for item in _s5_ids for view in ["portrait", "landscape"]), 300, ["--fixed-fps", "60"])
CONTENT["JAVS5S"] = "salvage_c20"
JOURNEYS["JAVS4B"] = ("res://tests/salvage_s4_binder_journey.gd", "ROGUEWOOD_SALVAGE_S4_BINDER_OK", "artifacts/av-s4/binder", tuple("s4_binder_" + item + "_" + view for item in ["pin_patched", "pin_mod_patch", "consumable_quick_fix", "kit_salvage", "consumable_strip_and_refit", "consumable_elbow_grease", "shop_upgrade_repair_bench", "shop_upgrade_scrap_stall"] for view in ["portrait", "landscape"]), 180, ["--fixed-fps", "60"])
CONTENT["JAVS4B"] = "salvage_c20"
JOURNEYS["JAVS4C"] = ("res://tests/salvage_s4_contact.gd", "ROGUEWOOD_SALVAGE_S4_CONTACT_OK", "artifacts/av-s4/contact", ("identities_0", "identities_1", "identities_2"), 180, ["--fixed-fps", "60"])
JOURNEYS["JAVS3W"] = ("res://tests/salvage_s3_workshop_journey.gd", "ROGUEWOOD_SALVAGE_S3_WORKSHOP_OK", "artifacts/av-s3/workshop", tuple("s3_workshop_" + mode + "_" + kind for mode in ["muted", "skipped", "unmuted", "reduced", "flash", "effects_off"] for kind in ["modified", "bare"]) + tuple("s3_workshop_paid_" + mode + "_charm_" + item for mode in ["unmuted", "reduced", "flash"] for item in ["workshop", "bare_metal"]), 900, ["--fixed-fps", "60"])
CONTENT["JAVS3W"] = "salvage_c20"
JOURNEYS["JAVS3D"] = ("res://tests/salvage_s3_dealer_journey.gd", "ROGUEWOOD_SALVAGE_S3_DEALER_OK", "artifacts/av-s3/dealer", ("s3_dealer_sale", "s3_dealer_replacement", "s3_dealer_muted", "s3_dealer_flash", "s3_dealer_effects_off", "s3_dealer_self_sale"), 300, ["--fixed-fps", "60"])
CONTENT["JAVS3D"] = "salvage_c20"
JOURNEYS["JAVS3N"] = ("res://tests/salvage_s3_settings_journey.gd", "ROGUEWOOD_SALVAGE_S3_SETTINGS_OK", "artifacts/av-s3/settings", tuple("s3_settings_" + mode + "_" + kind for mode in ["muted", "skipped", "unmuted", "reduced", "flash", "effects_off"] for kind in ["standing", "strike"]) + tuple("s3_settings_paid_" + mode + "_charm_" + item for mode in ["unmuted", "reduced", "flash"] for item in ["tin_tally", "rubber_band", "cast_iron"]), 900, ["--fixed-fps", "60"])
CONTENT["JAVS3N"] = "salvage_c20"
JOURNEYS["JAVS3S"] = ("res://tests/salvage_s3_shop_journey.gd", "ROGUEWOOD_SALVAGE_S3_SHOP_OK", "artifacts/av-s3/shop", tuple("s3_shop_charm_" + item + "_" + view for item in ["tin_tally", "rubber_band", "cast_iron", "workshop", "bare_metal", "scrap_dealer"] for view in ["portrait", "landscape"]), 300, ["--fixed-fps", "60"])
CONTENT["JAVS3S"] = "salvage_c20"
JOURNEYS["JAVS3"] = ("res://tests/salvage_s3_art_journey.gd", "ROGUEWOOD_J03C25_OK", "artifacts/av-s3/native", tuple("s3_paid_charm_" + name for name in ["tin_tally", "rubber_band", "cast_iron", "workshop", "bare_metal"]), 900, ["--fixed-fps", "60"])
CONTENT["JAVS3"] = "salvage_c20"
JOURNEYS["JAVS3B"] = ("res://tests/salvage_s3_binder_journey.gd", "ROGUEWOOD_SALVAGE_S3_BINDER_OK", "artifacts/av-s3/binder", tuple("s3_binder_" + item + "_" + view for item in ["charm_tin_tally", "charm_rubber_band", "charm_cast_iron", "charm_workshop", "charm_bare_metal", "charm_scrap_dealer"] for view in ["portrait", "landscape"]), 180, ["--fixed-fps", "60"])
CONTENT["JAVS3B"] = "salvage_c20"
JOURNEYS["JAVS3C"] = ("res://tests/salvage_s3_contact.gd", "ROGUEWOOD_SALVAGE_S3_CONTACT_OK", "artifacts/av-s3/contact", ("identities_0", "identities_1"), 180, ["--fixed-fps", "60"])
JOURNEYS["JAVS2C"] = ("res://tests/salvage_s2_contact.gd", "ROGUEWOOD_SALVAGE_S2_CONTACT_OK", "artifacts/av-s2/contact", ("identities_0", "identities_1"), 180, ["--fixed-fps", "60"])
JOURNEYS["JAVS2"] = ("res://tests/salvage_s2_art_journey.gd", "ROGUEWOOD_J03C24_OK", "artifacts/av-s2/native", ("s2_spread_offer", "s2_moll_inventory", "s2_grimewell_inventory", "s2_rust_inventory"), 1200, ["--fixed-fps", "60"])
CONTENT["JAVS2"] = "salvage_c20"
JOURNEYS["JAVS2"] = (*JOURNEYS["JAVS2"][:3], JOURNEYS["JAVS2"][3] + tuple("s2_" + boss + "_" + view for boss in ["moll", "grimewell", "rust"] for view in ["held_gold", "gold_detail", "iron_detail"]), *JOURNEYS["JAVS2"][4:])
JOURNEYS["JAVS2"] = (*JOURNEYS["JAVS2"][:3], JOURNEYS["JAVS2"][3] + tuple("s2_" + boss + "_spread_" + view for boss in ["moll", "grimewell", "rust"] for view in ["map", "deck", "off"]), *JOURNEYS["JAVS2"][4:])
JOURNEYS["JAVS2"] = (*JOURNEYS["JAVS2"][:3], JOURNEYS["JAVS2"][3] + tuple("s2_" + boss + "_" + mod + "_detail" for boss in ["moll", "grimewell", "rust"] for mod in ["ballast", "rail", "strongbox"]) + ("s2_true_rail_roll", "s2_ballast_roll"), *JOURNEYS["JAVS2"][4:])
JOURNEYS["JAVS2"] = (*JOURNEYS["JAVS2"][:3], JOURNEYS["JAVS2"][3] + ("s2_ballast_effects_off", "s2_rail_effects_off"), *JOURNEYS["JAVS2"][4:])
JOURNEYS["JAVS2"] = (*JOURNEYS["JAVS2"][:3], JOURNEYS["JAVS2"][3] + ("s2_moll_strongbox_denied", "s2_paid_pin_mod_strongbox", "s2_ballast_activation", "s2_true_rail_activation", "s2_paid_ball_gold", "s2_paid_pin_iron_first", "s2_paid_pin_iron_base", "s2_paid_pin_mod_spread_5", "s2_paid_pin_mod_spread_9"), *JOURNEYS["JAVS2"][4:])
JOURNEYS["JAVS2"] = (*JOURNEYS["JAVS2"][:3], JOURNEYS["JAVS2"][3] + ("s2_rust_strongbox_denied",) + tuple("s2_spread_" + state + "_" + view for state in ["alternate", "repaired", "restored"] for view in ["map", "deck"]), *JOURNEYS["JAVS2"][4:])
JOURNEYS["JAVS2B"] = ("res://tests/salvage_s2_binder_journey.gd", "ROGUEWOOD_SALVAGE_S2_BINDER_OK", "artifacts/av-s2/binder", tuple("s2_binder_" + item + "_" + view for item in ["ball_gold", "pin_iron", "ball_mod_ballast", "ball_mod_true_rail", "pin_mod_spread", "pin_mod_strongbox"] for view in ["portrait", "landscape"]), 180, ["--fixed-fps", "60"])
CONTENT["JAVS2B"] = "salvage_c20"
JOURNEYS["JAVS2S"] = ("res://tests/salvage_s2_shop_journey.gd", "ROGUEWOOD_SALVAGE_S2_SHOP_OK", "artifacts/av-s2/shop", tuple("s2_shop_" + item + "_" + view for item in ["ball_gold", "pin_iron", "ball_mod_ballast", "ball_mod_true_rail", "pin_mod_spread", "pin_mod_strongbox"] for view in ["portrait", "landscape"]), 300, ["--fixed-fps", "60"])
CONTENT["JAVS2S"] = "salvage_c20"
JOURNEYS["JAVS2N"] = ("res://tests/salvage_s2_settings_journey.gd", "ROGUEWOOD_SALVAGE_S2_SETTINGS_OK", "artifacts/av-s2/settings", tuple("s2_settings_" + mode + "_" + outcome for mode in ["muted", "skipped", "unmuted", "reduced", "flash", "effects_off"] for outcome in ["strike", "standing"]) + tuple("s2_settings_paid_" + mode + "_" + item for mode in ["unmuted", "reduced", "flash"] for item in ["ball_gold", "pin_iron", "ball_mod_ballast", "ball_mod_true_rail", "pin_mod_spread", "pin_mod_strongbox"]), 600, ["--fixed-fps", "60"])
CONTENT["JAVS2N"] = "salvage_c20"
# Multi-stage journeys whose stages are different scripts, content and save
# directories: J06 plays the slice's two Divisions, then the E09 lab Division.
STAGE_RUNS = {"J06": [("res://tests/slice_journey.gd", "slice"), ("res://tests/division_journey.gd", "lab")]}
STAGE_RUNS["J12V08"] = [("res://tests/ability_v08_journey.gd", "slice")] * 3
# Journeys that restart the game: each stage is a separate engine process sharing
# one save directory; stage k prints ROGUEWOOD_<journey>_STAGE<k>_OK.
STAGES = {"J09": 3, "J07": 10, "J10": 3, "J11": 2}
# Owner (2026-11-19): every new run gets its own seed; a restored run keeps it.
JOURNEYS["JSEED"] = ("res://tests/run_seed_journey.gd", "ROGUEWOOD_JSEED_OK", "artifacts/run-seed", (), 600, ["--fixed-fps", "60"])
STAGES["JSEED"] = 2
CONTENT["JSEED"] = "house" # SEED-SAVE: a code's run in another League, beside the player's own
# DATA-1 (owner, 2026-12-04): export and import player data between games.
JOURNEYS["JDATA"] = ("res://tests/player_data_journey.gd", "ROGUEWOOD_JDATA_OK", "artifacts/player-data", (), 600, ["--fixed-fps", "60"])
STAGES["JDATA"] = 4
# KIT-1 (W18-7): a kit earned in one League chosen in another, across a real restart.
JOURNEYS["JKIT1"] = ("res://tests/kit_carry_journey.gd", "ROGUEWOOD_JKIT1_OK", "artifacts/kit1/journey", (), 600, ["--fixed-fps", "60"])
STAGES["JKIT1"] = 2
CONTENT["JKIT1"] = "house"
# MUSIC-LOAD (W18-10): the League's loading screen and its fetched track, as on the Web.
JOURNEYS["JLOAD"] = ("res://tests/league_loading_journey.gd", "ROGUEWOOD_JLOAD_OK", "artifacts/music-load/journey", (), 600, ["--fixed-fps", "60"])
CONTENT["JLOAD"] = "house"
# ABOUT-1: the Clubhouse menu's About page, its version details and update check.
JOURNEYS["JABOUT"] = ("res://tests/about_journey.gd", "ROGUEWOOD_JABOUT_OK", "artifacts/about", ("beta_clubhouse", "beta_title", "about_native", "about_update", "about_landscape", "game_settings_landscape"), 300, [])
CONTENT["JABOUT"] = "house"
# W21-4 (TEXT-2): the Larger Text setting: no text too small or cut short in either
# orientation, and off again everything is what it was.
JOURNEYS["JLARGE"] = ("res://tests/large_text_journey.gd", "ROGUEWOOD_JLARGE_OK", "artifacts/large-text", tuple("large_" + view + side for view in ["club_settings", "club_board", "club_binder", "club_trophies", "club_goals", "menu_settings", "aim", "second_roll", "review", "shop", "offer", "inventory"] for side in ["", "_wide"]), 600, ["--fixed-fps", "60"])
CONTENT["JLARGE"] = "house"
# W21-15 (gaps G25 to G28): pages stay on the screen, and are laid out again when the phone turns.
JOURNEYS["JTURN"] = ("res://tests/turned_sheets_journey.gd", "ROGUEWOOD_JTURN_OK", "artifacts/turned", tuple("turn_" + page + large + side for page in ["pins", "pick", "tactic", "offer", "inventory", "sell", "place", "manage"] for large in ["", "_large"] for side in ["", "_wide"]) + ("turn_notice",), 600, ["--fixed-fps", "60"])
CONTENT["JTURN"] = "house"
# Wave 2: retain the complete J11 flow and add Clubhouse art/layout assertions.
JOURNEYS["J11ART"] = ("res://tests/art_club_journey.gd", "ROGUEWOOD_J11_OK", "artifacts/e16-art/native",
    ("clubhouse_locked_720", "clubhouse_mastered_1280", "clubhouse_trophies_bottom_720", "clubhouse_discovered_1280"), 1200, ["--fixed-fps", "60"])
STAGES["J11ART"] = 2
# Wave 3 D02 previews read both authored and landed design blocks.
for art_batch in range(13, 16):
    JOURNEYS[f"J19A{art_batch:02}"] = ("res://tests/art_d02_preview.gd", "ROGUEWOOD_D02_ART_OK",
        f"artifacts/e19-a{art_batch:02}/preview", ("contact", "comparison"), 180, ["--fixed-fps", "60"])
for art_batch in (13, 14):
    JOURNEYS[f"J19A{art_batch:02}N"] = ("res://tests/art_d02_native_journey.gd", "ROGUEWOOD_D02_NATIVE_ART_OK",
        f"artifacts/e19-a{art_batch:02}/native", ("inventory", "reduced", "landscape", "scored"), 900, ["--fixed-fps", "60"])

# Authored D01 resources stay out of the live catalogue until E18.
for art_batch in range(8, 13):
    JOURNEYS[f"J19A{art_batch:02}"] = ("res://tests/art_d01_preview.gd", "ROGUEWOOD_D01_ART_OK",
        f"artifacts/e19-a{art_batch:02}/preview", ("contact", "comparison"), 180, ["--fixed-fps", "60"])


# UI-A1-B extends the existing card journey without replacing its captures.
JOURNEYS["JUIA1"] = (
    *JOURNEYS["JUIA1"][:3],
    JOURNEYS["JUIA1"][3] + ("portrait_throw", "portrait_shop", "portrait_kit",
                           "landscape_throw", "landscape_shop", "landscape_kit"),
    *JOURNEYS["JUIA1"][4:],
)


# AV-H3-A appends native evidence without dropping the original C10 captures.
JOURNEYS["J03C10"] = (*JOURNEYS["J03C10"][:3], JOURNEYS["J03C10"][3] +
    ("ball_spare_ball_armed", "ball_workhorse_armed", "ball_spare_ball_cue",
     "ball_workhorse_cue", "pin_oak_cue", "ball_workhorse_roll", "ball_spare_ball_roll", "oak_rock"), *JOURNEYS["J03C10"][4:])


# AV-H3-B keeps every earlier capture and adds the native counted-card lifecycle.
JOURNEYS["J03C10"] = (*JOURNEYS["J03C10"][:3], JOURNEYS["J03C10"][3] +
    ("pin_tin_fallen", "pin_tin_after_bank", "charm_spare_jar_after_bank",
     "charm_spare_jar_charm", "charm_consolation_prize_after_bank",
     "jar_before_bank", "jar_drop", "jar_inventory", "jar_skipped", "jar_shop", "jar_rebought"), *JOURNEYS["J03C10"][4:])


# UI-A1-C keeps the original journey and adds revised composition evidence.
JOURNEYS["JUIA1"] = ("res://tests/ui_a1_revision_journey.gd", *JOURNEYS["JUIA1"][1:3],
    JOURNEYS["JUIA1"][3] + JOURNEYS["JUIA1CSTUDY"][3] + ("folded_hand", "folded_details", "left_handed"), *JOURNEYS["JUIA1"][4:])


# Native two-second sky sequence for motion review; preserve every prior capture.
JOURNEYS["JUIA1"] = (*JOURNEYS["JUIA1"][:3], JOURNEYS["JUIA1"][3] +
    tuple("sky_motion_%02d" % i for i in range(24)), *JOURNEYS["JUIA1"][4:])


JOURNEYS["J03C11"] = (*JOURNEYS["J03C11"][:3], JOURNEYS["J03C11"][3] + ("h4_called_shot_ball", "h4_double_take_retrigger", "h4_pin_count_ball", "h4_called_shot_missed"), *JOURNEYS["J03C11"][4:])


JOURNEYS["J03C11"] = (*JOURNEYS["J03C11"][:3], JOURNEYS["J03C11"][3] + ("h4_cleanup_crew", "h4_lucky_seven"), *JOURNEYS["J03C11"][4:])


# AV-T02 retains A captures and adds the spin-in-place matrix.
_avt02 = JOURNEYS["JAVT01"]
JOURNEYS["JAVT01"] = (*_avt02[:3], _avt02[3] + tuple(
    f"model2_{v}_{r}_{s}" for v in ["depth", "flat"]
    for r in ["normal", "motion", "flash"] for s in ["charging", "ready", "full"]
), *_avt02[4:])

# AV-T03 adds building charge and a short native swirl sequence to both models.
_avt03 = JOURNEYS["JAVT01"]
JOURNEYS["JAVT01"] = (*_avt03[:3], _avt03[3] + tuple(
    f"{m}{v}_{r}_{s}" for m in ["", "model2_"] for v in ["depth", "flat"]
    for r in ["normal", "motion", "flash"]
    for s in ["building", "swirl_130", "swirl_135", "swirl_140"]
), *_avt03[4:])

# AV-N3 native art and reduced-motion evidence; original J03C17 retained.
_n3_ids = ["charm.dry_side", "charm.lane_reader", "consumable.hook_shot", "consumable.line_call", "charm.bounce_back", "charm.straight_money"]
_n3_caps = ("c17_shop", "c17_line_call", "c17_dry_side", "c17_lane_reader", "c17_bounce_back") + tuple("n3_"+key for key in ["side", "rescue", "hook", "lane", "hook_shot_armed", "line_call_armed", "dry_side_paid", "lane_reader_paid", "line_call_paid", "bounce_back_paid", "straight_money_paid"]) + tuple("n3_"+place+"_"+id.replace(".","_") for place in ["shop","binder"] for id in _n3_ids)
JOURNEYS["JAVN3"] = ("res://tests/neon_n3_art_journey.gd", "ROGUEWOOD_J03C17_OK", "artifacts/av-n3/native", _n3_caps, 900, ["--fixed-fps", "60"])
JOURNEYS["JAVN3R"] = ("res://tests/neon_n3_reduced_journey.gd", "ROGUEWOOD_J03C17_OK", "artifacts/av-n3/reduced", _n3_caps, 900, ["--fixed-fps", "60"])
JOURNEYS["JAVN3C"] = ("res://tests/neon_n3_contact.gd", "ROGUEWOOD_NEON_N1_CONTACT_OK", "artifacts/av-n3/contact", ("count_0","count_1","count_2","motion"), 180, ["--fixed-fps","60"])
JOURNEYS["JAVN3BC"] = ("res://tests/neon_n3_contact_b.gd", "ROGUEWOOD_NEON_N1_CONTACT_OK", "artifacts/av-n3/contact-b", ("count_0","count_1","count_2","motion"), 180, ["--fixed-fps","60"])

# AV-N4 native art, preserving J03C18's original gameplay assertions.
_n4_ids = ["shop_upgrade.trade_in", "shop_upgrade.specialist_shelf", "ball.comet", "charm.metronome", "consumable.steady_hand"]
_n4_caps = ("c18_shop", "c18_controlled_curve") + tuple("n4_"+key for key in ["trade_sale", "specialist", "specialist_offer", "armed", "comet_trail", "comet_paid", "metronome_paid", "steady_hand_paid", "ribbon_trophies", "mastery_progress"]) + tuple("n4_"+place+"_"+id.replace(".","_") for place in ["shop","binder"] for id in _n4_ids)
for _key, _script, _directory in [("JAVN4", "neon_n4_art_journey", "native"), ("JAVN4R", "neon_n4_reduced_journey", "reduced")]:
    JOURNEYS[_key] = ("res://tests/"+_script+".gd", "ROGUEWOOD_J03C18_OK", "artifacts/av-n4/"+_directory, _n4_caps, 900, ["--fixed-fps", "60"])
    CONTENT[_key] = "neon"
for _key, _script, _directory in [("JAVN4C", "neon_n4_contact", "contact"), ("JAVN4BC", "neon_n4_contact_b", "contact-b")]:
    JOURNEYS[_key] = ("res://tests/"+_script+".gd", "ROGUEWOOD_NEON_N1_CONTACT_OK", "artifacts/av-n4/"+_directory, ("count_0","count_1","count_2","motion"), 180, ["--fixed-fps","60"])

# AV-N5 preserves J03C19's real gameplay and adds presentation evidence.
_n5_ids = ["pin.compass", "charm.split_pattern", "charm.dry_run", "charm.long_game", "charm.second_chance"]
_n5_caps = ("c19_shop", "c19_two_tone", "c19_long_oil", "c19_rescue") + tuple("n5_"+key for key in ["side", "rescue", "lane_two_tone", "lane_long_oil", "lane_house_oil", "compass_paid", "split_pattern_paid", "dry_run_paid", "long_game_paid", "second_chance_paid"]) + tuple("n5_"+place+"_"+id.replace(".","_") for place in ["shop","binder"] for id in _n5_ids) + tuple("n5_"+tab+"_"+id for tab in ["trophies","goals"] for id in ["both_halves","rebound_rescue"])
for _key, _script, _directory in [("JAVN5", "neon_n5_art_journey", "native"), ("JAVN5R", "neon_n5_reduced_journey", "reduced")]:
    JOURNEYS[_key] = ("res://tests/"+_script+".gd", "ROGUEWOOD_J03C19_OK", "artifacts/av-n5/"+_directory, _n5_caps, 900, ["--fixed-fps", "60"])
for _key, _script, _directory in [("JAVN5C", "neon_n5_contact", "contact"), ("JAVN5BC", "neon_n5_contact_b", "contact-b")]:
    JOURNEYS[_key] = ("res://tests/"+_script+".gd", "ROGUEWOOD_NEON_N1_CONTACT_OK", "artifacts/av-n5/"+_directory, ("count_0","count_1","count_2","motion"), 180, ["--fixed-fps","60"])


# UI-A6 native House pin-deck evidence across all nine stages.
_a6_caps = tuple("deck_d%02d_opener" % i for i in range(1,9)) + ("deck_d08_boss",) + tuple("deck_d%02d_%s_%s" % (d,k,v) for d,k in [(2,"feature"),(3,"boss"),(8,"boss")] for v in ["portrait","landscape","roll"]) + ("j22_champion","j22_title","j22_tournament")
JOURNEYS["JUIA6"] = ("res://tests/house_pin_deck_art_journey.gd", "ROGUEWOOD_J22L01_OK", "artifacts/ui-a6", _a6_caps, 1800, ["--fixed-fps","60"])
CONTENT["JUIA6"] = "house"

# AV-FIX1: native before-art specimens and shipping art, no catalogue/save changes.
for _key, _place, _before in [("JAVFIX1B", "binder", False), ("JAVFIX1BB", "binder", True),
                              ("JAVFIX1S", "shop", False), ("JAVFIX1SB", "shop", True)]:
    _suffix = "_before" if _before else ""
    _version = "before" if _before else "after"
    JOURNEYS[_key] = (f"res://tools/capture_spare_jar_{_place}{_suffix}.gd", f"ROGUEWOOD_FIX1_{_place.upper()}_OK",
                     f"artifacts/av-fix1/{_place}/{_version}", (f"{_place}_portrait", f"{_place}_landscape"), 300, ["--fixed-fps", "60"])
    CONTENT[_key] = "house"

# UI-A9-H first storyboards: test-only overrides keep incomplete art out of play.
_a9h_caps = tuple(f"{scene}_{orientation}_{frame}" for scene in
                 ["strike_pinwheel", "strike_domino", "strike_curtain", "strike_score_stamp", "strike_constellation",
                  "spare_last_chair", "spare_magnet", "spare_bookend", "spare_delivery", "spare_lasso", "boss_surveyor_tape",
                  "boss_surveyor_level", "boss_custodian_sweep", "boss_custodian_polish", "boss_proprietor_receipt", "boss_proprietor_keys", "boss_old_lou_record", "boss_old_lou_encore", "boss_custodian_champion_crown", "boss_custodian_champion_house_lights"]
                 for orientation in ["portrait", "landscape"] for frame in ["10", "45", "90"])
_a9h_caps += ("celebration_strike", "scoring", "strike", "spare", "open")
for _key, _script, _directory in [("JUIA9H", "house_celebration_art_journey", "normal"),
                                  ("JUIA9HR", "house_celebration_reduced_journey", "reduced")]:
    JOURNEYS[_key] = (f"res://tests/{_script}.gd", "ROGUEWOOD_UIA9H_OK", f"artifacts/ui-a9-h/{_directory}",
                     _a9h_caps, 300, ["--fixed-fps", "60"])

JOURNEYS["JUIA9HB"] = ("res://tests/house_celebration_boss_journey.gd", "ROGUEWOOD_J22L01_OK", "artifacts/ui-a9-h/boss",
                       tuple(f"boss_d{i:02d}" for i in range(1, 9)) + ("j22_champion", "j22_title", "j22_tournament"), 1800, ["--fixed-fps", "60"])
CONTENT["JUIA9HB"] = "house"

for _key, _orientation in [("JUIA9HP", "portrait"), ("JUIA9HL", "landscape")]:
    JOURNEYS[_key] = (f"res://tests/house_celebration_profile_{_orientation}.gd", "ROGUEWOOD_UIA9H_OK",
                     f"artifacts/ui-a9-h/profile-{_orientation}", (), 300, ["--fixed-fps", "60"])

JOURNEYS["JUIA9HA"] = ("res://tests/house_celebration_audio_journey.gd", "ROGUEWOOD_UIA9HA_OK", "artifacts/ui-a9-h/audio",
                       ("audio_strike", "audio_spare", "audio_boss_defeated"), 180, ["--fixed-fps", "60"])
CONTENT["JUIA9HA"] = "house"

# Default-flash CRT and denser motion evidence; retain the original three-beat review.
JOURNEYS["JUIA9HM"] = ("res://tests/house_celebration_motion_journey.gd", "ROGUEWOOD_UIA9H_OK", "artifacts/ui-a9-h/motion",
                       _a9h_caps, 600, ["--fixed-fps", "60"])

# UI-A8 (Claude, 2026-11-24): the League backdrops in the real game, every room.
JOURNEYS["JUIA8"] = ("res://tests/backdrop_journey.gd", "ROGUEWOOD_UIA8_OK", "artifacts/ui-a8",
                     ("house_d1_portrait", "house_d8c_landscape", "neon_d3_portrait", "neon_d8c_landscape", "house_reduced", "neon_reduced"), 600, [])
CONTENT["JUIA8"] = "house"

# UI-A9-N (Claude, 2026-11-24): the eighteen Neon celebrations, and the live set in a
# full Neon League.
JOURNEYS["JUIA9N"] = ("res://tests/neon_celebration_journey.gd", "ROGUEWOOD_UIA9N_OK", "artifacts/ui-a9-n/scenes",
                      ("strike_laser_sweep", "spare_bank_shot", "boss_dj_flicker_champion_encore_reduced"), 300, [])
JOURNEYS["JUIA9NB"] = ("res://tests/neon_celebration_boss_journey.gd", "ROGUEWOOD_J22L02_OK", "artifacts/ui-a9-n/boss",
                       tuple(f"neon_boss_d{i:02d}" for i in range(1, 9)) + ("j22n_champion",), 1800, ["--fixed-fps", "60"])
CONTENT["JUIA9NB"] = "house"
# UI-A9-S (Claude, 2026-11-30): the eighteen Salvage celebrations (Salvage is not live
# yet; its scene list waits beside the scenes for E22-L03).
JOURNEYS["JUIA9S"] = ("res://tests/salvage_celebration_journey.gd", "ROGUEWOOD_UIA9S_OK", "artifacts/ui-a9-s/scenes",
                      ("strike_crusher", "spare_wrench", "boss_scrapjack_champion_trophy_reduced"), 300, [])

# W19-10a (Claude, 2026-12-12): the eighteen Spectral celebrations (Spectral is not
# live yet; its scene list waits beside the scenes for W19-11, E22-L05).
JOURNEYS["JUIA9SP"] = ("res://tests/spectral_celebration_journey.gd", "ROGUEWOOD_UIA9SP_OK", "artifacts/w19-10a/scenes",
                       ("strike_poltergeist", "spare_echo", "boss_winter_widow_champion_dawn_reduced"), 300, [])
# W20-11 (Claude, 2026-12-21): the twenty Foundry celebrations (Foundry is not live yet;
# its scene list waits beside the scenes for W20-12, E22-L06).
JOURNEYS["JUIA9FO"] = ("res://tests/foundry_celebration_journey.gd", "ROGUEWOOD_UIA9FO_OK", "artifacts/w20-11/scenes",
                       ("strike_drop_forge", "spare_sparks", "boss_iron_mae_champion_cast_reduced"), 300, [])
# W21-14 (Claude, 2026-12-25): the twenty Nature celebrations (live since
# W21-15, E22-L07).
JOURNEYS["JUIA9NA"] = ("res://tests/nature_celebration_journey.gd", "ROGUEWOOD_UIA9NA_OK", "artifacts/w21-14/scenes",
                       ("strike_blossom", "spare_squirrel", "boss_briar_champion_oak_reduced"), 300, [])

JOURNEYS["JUIA9HV"] = ("res://tests/house_celebration_live_journey.gd", "ROGUEWOOD_UIA9HV_OK", "artifacts/ui-a9-h/live",
                       ("live_strike", "live_spare", "celebration_strike", "scoring", "strike", "spare", "open"), 300, ["--fixed-fps", "60"])
CONTENT["JUIA9HV"] = "house"

def engine():
    executable = os.environ.get("GODOT_BIN") or shutil.which("godot") or shutil.which("godot4")
    if not executable:
        raise RuntimeError("Godot not found; install pinned version and set GODOT_BIN")
    version = subprocess.check_output([executable, "--version"], text=True).strip()
    if not version.startswith(VERSION + ".stable."):
        raise RuntimeError(f"Expected {VERSION}.stable, got {version}")
    return executable


def _default_log(args):
    """Where a run with no log of its own keeps its output (QA-5)."""
    name = "run"
    for i, arg in enumerate(args):
        if arg == "--script" and i + 1 < len(args):
            name = Path(args[i + 1]).stem
            break
        if arg in ("--import", "--export-release", "--export-debug"):
            name = arg.strip("-")
        if arg.endswith(".mjs"):
            name = Path(arg).stem
    extra = [a.split("=", 1)[0].strip("-") + "-" + a.split("=", 1)[1] for a in args if a.startswith("--stage=")]
    extra += [a for a in args if a in ("unit", "content", "integration", "physics")]
    return ROOT / "artifacts/qa" / ("-".join([name] + extra) + ".log")


def _excerpt(output, log_path):
    """A failing run's error lines and its last TAIL lines (QA-5)."""
    lines = output.splitlines()
    errors = [l for l in lines if l.startswith(("FAIL", "SCRIPT ERROR", "ERROR:", "   at:", "     at:")) or "TIMEOUT" in l]
    shown = errors[:30]
    tail = [l for l in lines[-TAIL:] if l not in shown]
    print("\n".join(shown + (["..."] if shown and tail else []) + tail))
    print(f"(full output: {log_path.relative_to(ROOT) if log_path.is_relative_to(ROOT) else log_path})")


def run(args, marker=None, log_path=None, timeout=120):
    log_path = log_path or _default_log(args)
    log_path.parent.mkdir(parents=True, exist_ok=True)
    try:
        result = subprocess.run(args, cwd=ROOT, capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired as error:
        def decode(value):
            return value.decode(errors="replace") if isinstance(value, bytes) else (value or "")
        output = decode(error.stdout) + decode(error.stderr) + "\nTIMEOUT\n"
        log_path.write_text(output)
        print(output, end="") if VERBOSE else _excerpt(output, log_path)
        raise RuntimeError(f"Timed out after {timeout}s: {args}") from error
    output = result.stdout + result.stderr
    log_path.write_text(output)
    failed = result.returncode or "SCRIPT ERROR:" in output or "ERROR:" in output or (marker and marker not in output)
    if VERBOSE:
        print(output, end="")
    elif failed:
        _excerpt(output, log_path)
    if result.returncode or "SCRIPT ERROR:" in output or "ERROR:" in output:
        raise RuntimeError(f"Command failed: {args}")
    if marker and marker not in output:
        raise RuntimeError(f"Missing completion marker: {marker}")


# PACK-A (owner, 2026-11-24): the Web download's budget. index.pck measured 46.4 MB
# once painted art imported as lossy WebP (was 124.7 MB). A League's art (Salvage,
# Wave 15) raises it on purpose, in the same change that adds the art.
# E22-L03-ART: reserve 5 MB for Salvage painted rooms/trophy; export measurement pending binding.
# MUSIC-LOAD (W18-10): the League tracks left the pack (17.05 MB, fetched beside it,
# tools/web_music.py); the budget comes down with them, from 60 MB.
# G12 (owner, 2026-12-14): a soft limit of 50 MB, never a failure. Over it, `web` still
# passes; its PASS line, and a local run's own warning, say so (CI does not fail on size).
# G23 (W21-15): 55 MB with Nature live (50.86 MB, from 47.31), leaving room for its art
# pack 2 (W21-17). Claude's call, 2026-12-25, for the owner to change (PR of W21-15).
WEB_PCK_BUDGET_MB = 55
PASS_NOTE = "" # WEB-SIZE: what a command adds to its PASS line


def web_journey(exe, inject_failure):
    import functools, http.server, threading
    target = ROOT / "build/web/index.html"
    shutil.rmtree(target.parent, ignore_errors=True)
    target.parent.mkdir(parents=True)
    run([exe, "--headless", "--path", str(ROOT), "--export-release", "Web", str(target)], timeout=600)
    run([sys.executable, str(ROOT / "tools/web_post.py"), str(target.parent), "--label=Beta"]) # WEB-POST: WEB-SW1, WEB-VER, MUSIC-LOAD and their check; BETA-1: labelled as the GitHub preview is
    sizes = {f.name: f.stat().st_size for f in sorted(target.parent.iterdir()) if f.is_file()}
    sizes.update({"music/" + f.name: f.stat().st_size for f in sorted((target.parent / "music").iterdir())})
    mode = "headless-failure" if inject_failure else "headless"
    artifact_dir = ROOT / "artifacts/e26-w01" / mode
    shutil.rmtree(artifact_dir, ignore_errors=True)
    artifact_dir.mkdir(parents=True)
    (artifact_dir / "sizes.json").write_text(json.dumps(sizes, indent=1))
    print("Web build sizes (bytes):", json.dumps(sizes))
    pck_mb = sizes.get("index.pck", 0) / 1e6
    # WEB-SIZE (W18-9): the pack's size on the PASS line, so every CI run records it.
    global PASS_NOTE
    PASS_NOTE = " · index.pck %.2f MB of %d MB (%s bytes)" % (pck_mb, WEB_PCK_BUDGET_MB, format(sizes.get("index.pck", 0), ","))
    if pck_mb > WEB_PCK_BUDGET_MB:
        PASS_NOTE += " · OVER the %d MB soft limit" % WEB_PCK_BUDGET_MB
        print("WARNING: index.pck is %.1f MB, over the %d MB soft limit (G12): check tools/web_textures.py --check, or raise WEB_PCK_BUDGET_MB with the art that needs it" % (pck_mb, WEB_PCK_BUDGET_MB))

    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *args):
            pass
        def do_POST(self): # TOP10-TOKEN: no token here, said without an error in the browser's console
            self.send_response(200)
            self.send_header("Content-Length", "2")
            self.end_headers()
            self.wfile.write(b"{}")
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=str(target.parent)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        url = "http://127.0.0.1:%d/index.html?qa=1" % server.server_address[1]
        node = shutil.which("node")
        if not node:
            raise RuntimeError("node not found; the web journey needs Node and Playwright")
        command = [node, str(ROOT / "tests/web/web_journey.mjs"), url, str(artifact_dir), "--root=" + str(target.parent)] + (["--inject-failure"] if inject_failure else [])
        run(command, "ROGUEWOOD_JW01_OK", timeout=600)
    finally:
        server.shutdown()
    if not inject_failure: # W20-17: the boards and run codes, served by server/serve.mjs
        run([node, str(ROOT / "tests/web/scores_journey.mjs"), str(target.parent), str(ROOT / "artifacts/top-scores/web")], "ROGUEWOOD_JW02_OK", timeout=600)
        # CRASH-1: what each way a page can end leaves in the crash record.
        run([node, str(ROOT / "tests/web/crash_journey.mjs"), str(target.parent), str(ROOT / "artifacts/crash-record")], "ROGUEWOOD_JW04_OK", timeout=600)
        # WEB-PIN: the GitHub preview's PIN screen, on a sealed copy; build/web itself stays open.
        run([node, str(ROOT / "tests/web/pin_journey.mjs"), str(target.parent), str(ROOT / "artifacts/web-pin")], "ROGUEWOOD_JW03_OK", timeout=600)


SERIAL = ("doctor", " import", " export", " web") # matrix commands that must run alone, first
# QA-10: the long poles start first, so they never finish last on their own.
FIRST = ("tools/qa.py balance", "tools/qa.py slice")


def _workflow_commands(shard=None, part="1/1"):
    """CI's test commands, in order (QA-4): the list in tools/ci_suites.yml that CI runs
    (QA-10). `part` k/n deals a shard's commands across n jobs: every k-th command, with
    doctor, export and web in part 1 only and import in every part."""
    import re
    try:
        import yaml
    except ImportError as error:
        raise RuntimeError("qa.py matrix needs PyYAML (pip install pyyaml)") from error
    suites = yaml.safe_load((ROOT / "tools/ci_suites.yml").read_text())["suites"]
    out = []
    for suite in suites:
        if shard and suite["shard"] != shard:
            continue
        lines = [line.strip() for line in suite["run"].splitlines()]
        i = 0
        while i < len(lines):
            loop = re.match(r"for (\w+) in (.+); do$", lines[i])
            if loop:
                var, items, block = loop.group(1), loop.group(2).split(), []
                i += 1
                while lines[i] != "done":
                    block.append(lines[i])
                    i += 1
                expanded = [b.replace("${%s}" % var, it).replace("$%s" % var, it) for it in items for b in block]
            else:
                expanded = [lines[i]]
            for command in expanded:
                if re.search(r"python3 tools/\w+\.py", command) or "--script" in command:
                    command = command.replace('"', "").replace("$GODOT_BIN", engine())
                    if command not in out:
                        out.append(command)
            i += 1
    k, n = (int(x) for x in part.split("/"))
    if not 1 <= k <= n:
        raise RuntimeError(f"--part {part}: expected k/n with 1 <= k <= n")
    serial = [c for c in out if any(key in c for key in SERIAL)]
    rest = [c for c in out if c not in serial]
    mine = [c for c in serial if k == 1 or " import" in c] + rest[k - 1::n]
    return [c for c in mine if any(key in c for key in FIRST)] + [c for c in mine if not any(key in c for key in FIRST)]


def _run_many(commands, workers, out_dir, timeout=1500):
    """Runs shell commands, `workers` at a time (SERIAL ones alone, first); one line
    each, then every failure's quiet output. Returns the number that failed (QA-4)."""
    import concurrent.futures
    import signal
    import threading
    shutil.rmtree(out_dir, ignore_errors=True)
    out_dir.mkdir(parents=True)
    results = {}
    env = dict(os.environ)
    env.pop("QA_VERBOSE", None) # children stay quiet; their logs keep everything
    # QA-10: `xvfb-run -a` picks the first display without a lock file, so two started
    # together can pick the same one. Displays start one at a time, a second apart.
    display_start = threading.Lock()

    def one(index):
        command = commands[index]
        log = out_dir / ("%03d.log" % (index + 1))
        started = time.monotonic()
        with open(log, "w") as sink:
            if "xvfb-run" in command:
                with display_start:
                    process = subprocess.Popen(["bash", "-c", command], cwd=ROOT, stdout=sink, stderr=subprocess.STDOUT, env=env, start_new_session=True)
                    time.sleep(1.0)
            else:
                process = subprocess.Popen(["bash", "-c", command], cwd=ROOT, stdout=sink, stderr=subprocess.STDOUT, env=env, start_new_session=True)
            try:
                code = process.wait(timeout=max(1, timeout - (time.monotonic() - started)))
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL) # the whole group: Xvfb and Godot too
                process.wait()
                code = 124
        seconds = time.monotonic() - started
        results[index] = (code, seconds)
        with open(out_dir / "results.txt", "a") as table:
            table.write("%d|%d|%.0f|%s\n" % (index + 1, code, seconds, command))
        # WEB-SIZE (W18-9): a child's own PASS note (`web`: the pack's size) on its line.
        note = ""
        if code == 0:
            for line in log.read_text(errors="replace").splitlines():
                if line.startswith("PASS ") and " · " in line:
                    note = line[line.index(" · "):]
        print("%s %4.0f s  %s%s" % ("PASS" if code == 0 else "FAIL", seconds, command.replace(str(ROOT) + "/", ""), note), flush=True)

    serial = [i for i, c in enumerate(commands) if any(k in c for k in SERIAL)]
    # QA-10: the first rendered run goes alone too. It creates user://shader_cache, which
    # rendered runs starting together on a fresh machine race to create; the loser logs
    # "ERROR: Can't create shader cache folder" and fails (CI #718, JUI53).
    serial += [i for i, c in enumerate(commands) if "xvfb-run" in c and i not in serial][:1]
    for i in serial:
        one(i)
    with concurrent.futures.ThreadPoolExecutor(workers) as pool:
        list(pool.map(one, [i for i in range(len(commands)) if i not in serial]))
    failed = sorted(i for i, (code, _) in results.items() if code != 0)
    for i in failed:
        print("\n--- FAIL %s (log %s)" % (commands[i], (out_dir / ("%03d.log" % (i + 1))).relative_to(ROOT)))
        lines = (out_dir / ("%03d.log" % (i + 1))).read_text(errors="replace").splitlines()
        print("\n".join(lines if VERBOSE else lines[-TAIL:])) # QA-10: CI prints a failure's whole log
    total = sum(seconds for _, seconds in results.values())
    print("\n%d of %d passed; %.0f test-min; results in %s" % (len(commands) - len(failed), len(commands), total / 60, (out_dir / "results.txt").relative_to(ROOT)))
    return len(failed)


def _batch_commands(items):
    """`unit content J05 J06:rendered` -> qa.py commands (rendered ones under xvfb)."""
    commands = []
    for item in items:
        name, _, mode = item.partition(":")
        if name in JOURNEYS:
            command = f"python3 tools/qa.py e2e --journey {name}"
            if mode == "rendered":
                command = 'xvfb-run -a -s "-screen 0 1280x1024x24" ' + command + " --rendered" if sys.platform.startswith("linux") else command + " --rendered"
        elif name in ("balance", "kits") and mode: # W19-12b: `balance:house`, one League
            command = f"python3 tools/qa.py {name} --league {mode}"
        else:
            command = f"python3 tools/qa.py {name}"
        commands.append(command)
    return commands


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["doctor", "import", "smoke", "export", "unit", "integration", "content", "physics", "shell", "e2e", "experiment", "slice", "balance", "kits", "web", "scores", "batch", "matrix"])
    parser.add_argument("items", nargs="*", help="batch: suites and journeys to run, e.g. unit content J05 J06:rendered")
    parser.add_argument("--workers", type=int, default=3, help="batch and matrix: commands at once (3 suits 4 cores)")
    parser.add_argument("--shard", choices=["game", "art", "sim"], help="matrix: one CI shard only (tools/ci_suites.yml)")
    parser.add_argument("--part", default="1/1", help="matrix: k/n, this job's share of the shard (QA-10: CI splits art in two)")
    parser.add_argument("--list", action="store_true", help="batch and matrix: print the commands, run nothing")
    parser.add_argument("--endless", action="store_true", help="balance: compare Endless Tour routes by kit and player profile")
    parser.add_argument("--runs", type=int, default=50,
                        help="slice: seeded games per strategy. QA-7: 50 shows the simulation still runs; 400 regenerates ADR 008's balance report")
    parser.add_argument("--journey", choices=sorted(JOURNEYS), default="J01")
    parser.add_argument("--league", choices=["house", "neon", "salvage", "royal", "spectral", "foundry", "nature"],
                        help="balance and kits: one League only (W19-12b: CI runs balance one League per command); batch: balance:house")
    parser.add_argument("--rendered", action="store_true", help="Use a real display; on Linux run via xvfb-run")
    parser.add_argument("--draw", choices=["all", "captures"],
                        help="rendered: draw every frame, or only the frames a capture waits for (QA-8, src/platform/qa_render.gd). "
                             "Default: captures for journeys at a fixed frame rate, all otherwise")
    parser.add_argument("--inject-failure", action="store_true", help="Exercise J01 failure artifacts")
    parser.add_argument("--verbose", action="store_true", help="Print every engine run's full output (or set QA_VERBOSE=1)")
    args = parser.parse_args()
    global VERBOSE
    VERBOSE = VERBOSE or args.verbose
    if args.command in ("batch", "matrix"):
        # QA-4: several commands in parallel, one line each. `matrix` is CI's own list
        # (for a wave close or a CI outage); day to day, run what a change touches.
        if args.command == "batch" and not args.items:
            parser.error("batch needs suites or journeys, e.g. unit content J05 J06:rendered")
        commands = _batch_commands(args.items) if args.command == "batch" else _workflow_commands(args.shard, args.part)
        if args.list:
            print("\n".join(commands))
            sys.exit(0)
        out_dir = ROOT / "artifacts/qa" / args.command
        # W19-12b: a League's `balance` (its builds at 200 seeds) takes CI about 30 minutes, so the sim shard's commands may run an hour.
        sys.exit(1 if _run_many(commands, args.workers, out_dir, 3600 if args.shard == "sim" else 1500) else 0)
    started = time.monotonic()
    _dispatch(args)
    what = args.command + (" " + args.journey + (" rendered" if args.rendered else " headless") if args.command == "e2e" else "")
    if args.command != "doctor":
        print(f"PASS {what} in {time.monotonic() - started:.0f} s{PASS_NOTE}")


def _dispatch(args):
    exe = engine()
    if args.command == "doctor":
        print(f"Godot {VERSION}; Python {sys.version.split()[0]}; project={ROOT}")
        return
    run([exe, "--headless", "--path", str(ROOT), "--editor", "--import"])
    if args.command == "balance" and args.endless:
        run([exe, "--headless", "--path", str(ROOT), "--script", "res://tools/endless_balance.gd", "--", str(args.runs)],
            "ROGUEWOOD_ENDLESS_BALANCE_OK", ROOT / "artifacts/qa/endless-balance.log", timeout=3600)
        return
    if args.command == "content":
        run([sys.executable, str(ROOT / "tools/web_textures.py"), "--check"]) # PACK-A: art import rule
    if args.command in ("unit", "content", "integration"):
        # 300 s (was the 120 s default): CI #776's unit run took 128 s beside the parallel
        # Web export (95 s in #773); about 60 s alone here.
        run([exe, "--headless", "--path", str(ROOT), "--script", "res://tests/run_tests.gd", "--", args.command], "ROGUEWOOD_" + args.command.upper() + "_OK", timeout=300)
    elif args.command == "physics":
        artifact_dir = ROOT / "artifacts/e04"
        artifact_dir.mkdir(parents=True, exist_ok=True)
        report = artifact_dir / "physics-report.json"
        report.unlink(missing_ok=True)
        run([exe, "--headless", "--fixed-fps", "60", "--path", str(ROOT), "--script", "res://tests/run_tests.gd", "--", "physics",
             "--report=" + str(report)], "ROGUEWOOD_PHYSICS_OK", artifact_dir / "physics.log", timeout=600)
    elif args.command == "experiment":
        artifact_dir = ROOT / "artifacts/e07"
        artifact_dir.mkdir(parents=True, exist_ok=True)
        report = artifact_dir / "deck-experiment.json"
        report.unlink(missing_ok=True)
        run([exe, "--headless", "--path", str(ROOT), "--script", "res://tools/deck_experiment.gd", "--", "--runs=1000",
             "--out=" + str(report)], "ROGUEWOOD_EXPERIMENT_OK", artifact_dir / "experiment.log", timeout=600)
    elif args.command == "slice":
        # E13 seeded build-strategy simulation of the vertical slice (ADR 008), with a
        # fresh Career and with both rival unlocks.
        artifact_dir = ROOT / "artifacts/e13"
        artifact_dir.mkdir(parents=True, exist_ok=True)
        for label, flags in [("locked", []), ("unlocked", ["--unlocked"])]:
            report = artifact_dir / ("slice-strategies-%s.json" % label)
            report.unlink(missing_ok=True)
            run([exe, "--headless", "--path", str(ROOT), "--script", "res://tools/slice_strategies.gd", "--", "--runs=%d" % args.runs,
                 "--out=" + str(report), *flags], "ROGUEWOOD_SLICE_SIM_OK", artifact_dir / ("slice-%s.log" % label), timeout=900)
    elif args.command in ("balance", "kits"):
        # E24a: the intended difficulty as budgets (content/balance/E24a.json), checked on
        # fixed-seed simulations of House, Neon, Salvage, (E22-L04) Royal, (E22-L05) Spectral and (E22-L06) Foundry with three player profiles.
        # KIT-1 (W18-7): `kits` plays every live League's kit in every live League with the
        # same budgets and flags each pairing outside them. It reports; it does not fail.
        balance = json.loads((ROOT / "content/balance/E24a.json").read_text())
        budgets = balance["budgets"]
        leagues = ("house", "neon", "salvage", "royal", "spectral", "foundry", "nature")
        if args.league: # W19-12b: CI runs one League per command (the sim shard allows each an hour)
            leagues = (args.league,)
        profiles = ("novice", "average", "accurate")
        if args.command == "balance":
            artifact_dir = ROOT / "artifacts/e24a"
            jobs = [(league, "", profile) for league in leagues for profile in profiles]
        else:
            artifact_dir = ROOT / "artifacts/kit1"
            kits = [kit["id"] for league in leagues for kit in json.loads((ROOT / "content/leagues" / (league + ".json")).read_text())["kits"]]
            jobs = [(league, kit, profile) for kit in kits for league in leagues for profile in profiles]
        artifact_dir.mkdir(parents=True, exist_ok=True)
        # W19-12b (G15): the committed builds, in `balance` only, for the builds budget's profile.
        builds = budgets.get("builds", {})
        def builds_for(league, kit, profile):
            return builds.get("strategies", {}).get(league, []) if not kit and profile == builds.get("profile") else []
        # W19-12b: each committed build plays in a Godot process of its own, beside the
        # budgets' three strategies, so a League's accurate job is not one long process.
        parts = [(job, only) for job in jobs for only in [["smart", "house_only", "random_buyer"]] + [[name] for name in builds_for(*job)]]
        def simulate(part):
            (league, kit, profile), only = part
            stem = "-".join(filter(None, (league, kit, profile, only[0] if len(only) == 1 else "")))
            report = artifact_dir / (stem + ".json")
            report.unlink(missing_ok=True)
            # W19-12b: a committed build plays builds.runs seeds (60 cannot tell 0.02 from 0.075).
            runs = builds.get("runs", budgets["runs"]) if len(only) == 1 and only[0] in builds_for(league, kit, profile) else budgets["runs"]
            run([exe, "--headless", "--path", str(ROOT), "--script", "res://tools/slice_strategies.gd", "--", "--runs=%d" % runs,
                 "--route=think", # W20-13: players judge each route, the random buyer flips a coin
                 "--content=" + league, "--profile=" + profile, "--only=" + ",".join(only), "--out=" + str(report),
                 *(["--kit=" + kit] if kit else [])],
                "ROGUEWOOD_SLICE_SIM_OK", artifact_dir / (stem + ".log"), timeout=3600)
            return (league, kit, profile), json.loads(report.read_text())["summary"]["strategies"]
        results = {}
        with concurrent.futures.ThreadPoolExecutor(max(1, min(4, os.cpu_count() or 2))) as pool:
            for job, strategies in pool.map(simulate, parts):
                results.setdefault(job, {}).update(strategies)
        def measure(strategy, name):
            if name == "title":
                return strategy["win_rate"]
            # Division n cleared: 3n matches won. W20-12: counted from each seed's matches, not
            # summed from the distribution, whose shares are rounded to 0.001 (Neon's novice
            # 27 of 60, exactly the 0.45 floor, summed to 0.449).
            seeds = strategy["matches_won_by_seed"]
            return sum(1 for won in seeds if won >= 3 * int(name[1:])) / len(seeds)
        failures, lines = [], []
        for (league, kit, profile), strategies in sorted(results.items()):
            for check in budgets["checks"]:
                if check["profile"] != profile:
                    continue
                value = measure(strategies[check["strategy"]], check["measure"])
                ok = value >= check.get("min", 0.0) and value <= check.get("max", 1.0)
                line = "%s %s%s %s %s = %.2f (budget %s..%s)" % (league, kit + " " if kit else "", profile, check["strategy"], check["measure"], value, check.get("min", 0), check.get("max", 1))
                lines.append(("PASS " if ok else ("FLAG " if kit else "FAIL ")) + line)
                if not ok:
                    failures.append(line)
        if args.command == "balance" and builds:
            for (league, kit, profile), strategies in sorted(results.items()):
                if profile != builds["profile"]:
                    continue
                inside = [name for name in builds["strategies"].get(league, [])
                          if builds.get("min", 0.0) <= measure(strategies[name], builds["measure"]) <= builds.get("max", 1.0)]
                ok = len(inside) >= builds["at_least"]
                line = "%s %s committed builds with %s in %s..%s: %d of %d (%s; at least %d)" % (league, profile, builds["measure"], builds.get("min", 0), builds.get("max", 1),
                    len(inside), len(builds["strategies"].get(league, [])), ", ".join("%s %.2f" % (n, measure(strategies[n], builds["measure"])) for n in builds["strategies"].get(league, [])), builds["at_least"])
                enforced = builds.get("enforce", True) # W19-12b: true, false, or the Leagues it holds for
                if isinstance(enforced, list):
                    enforced = league in enforced
                lines.append(("PASS " if ok else ("FAIL " if enforced else "FLAG ")) + line)
                if not ok and enforced:
                    failures.append(line)
                elif not ok:
                    print("FLAG (reported, not enforced): " + line)
        suffix = ("-" + args.league) if args.league else ""
        (artifact_dir / (("budgets%s.txt" if args.command == "balance" else "pairings%s.txt") % suffix)).write_text("\n".join(lines) + "\n")
        if VERBOSE or args.command == "kits":
            print("\n".join(lines))
        if failures and args.command == "balance":
            raise RuntimeError("balance budgets missed:\n" + "\n".join(failures))
        if failures:
            print("%d pairing checks outside the budgets (artifacts/kit1/pairings%s.txt)" % (len(failures), suffix))
    elif args.command == "e2e":
        script, marker, artifacts, captures, timeout, engine_flags = JOURNEYS[args.journey]
        flags = ["--audio-driver", "Dummy", *engine_flags]
        if not args.rendered:
            flags.append("--headless")
        mode = "rendered" if args.rendered else "headless"
        if args.inject_failure:
            mode += "-failure"
        artifact_dir = ROOT / artifacts / mode
        artifact_dir.mkdir(parents=True, exist_ok=True)
        for old in artifact_dir.glob("*.png"):
            old.unlink()
        # Every journey saves into its own fresh directory, never the user's saves.
        save_dir = artifact_dir / "saves"
        shutil.rmtree(save_dir, ignore_errors=True)
        save_dir.mkdir(parents=True)
        # W19-13 (owner, 2026-12-17: "Always use initial capitalization"): the game's
        # TextCaseGuard fails a journey that shows text starting lowercase.
        extra = ["--artifact-dir=" + str(artifact_dir), "--save-dir=" + str(save_dir),
                 "--content=" + CONTENT.get(args.journey, "slice"), "--text-case-guard",
                 "--no-top10"]  # TOP10-LOCAL: a run's end asks for initials; JTOP10 (test_scores.py) plays that
        # QA-8 (owner, 2026-11-20): a rendered journey at a fixed frame rate draws only
        # the frames its captures wait for; its logic and timing are unchanged, and its
        # captures match drawing every frame (handoffs/QA.md). Others draw every frame.
        on_demand = args.draw == "captures" or (args.draw is None and "--fixed-fps" in engine_flags)
        draw = ["--qa-render-on-demand"] if args.rendered and on_demand else []
        extra += draw
        stages = STAGES.get(args.journey, 0) or len(STAGE_RUNS.get(args.journey, []))
        if not stages:
            if args.inject_failure:
                extra.append("--inject-failure")
            run([exe, *flags, "--path", str(ROOT), "--script", script, "--", *extra],
                marker, artifact_dir / "journey.log", timeout=timeout)
        else:
            logs = []
            for stage in range(1, stages + 1):
                stage_script, stage_extra = script, extra + ["--stage=%d" % stage]
                if args.journey in STAGE_RUNS:
                    stage_script, content = STAGE_RUNS[args.journey][stage - 1]
                    stage_dir = save_dir / ("stage%d" % stage)
                    stage_dir.mkdir()
                    stage_extra = ["--artifact-dir=" + str(artifact_dir), "--save-dir=" + str(stage_dir), "--content=" + content, "--stage=%d" % stage, "--text-case-guard", "--no-top10"] + draw
                if args.inject_failure and stage == stages:
                    stage_extra.append("--inject-failure")
                stage_marker = marker if stage == stages else marker.replace("_OK", "_STAGE%d_OK" % stage)
                log = artifact_dir / ("journey-stage%d.log" % stage)
                try:
                    run([exe, *flags, "--path", str(ROOT), "--script", stage_script, "--", *stage_extra], stage_marker, log, timeout=timeout)
                finally:
                    if log.is_file():
                        logs.append(log.read_text())
                    (artifact_dir / "journey.log").write_text("".join(logs))
        if args.rendered and not all((artifact_dir / (name + ".png")).is_file() for name in captures):
            raise RuntimeError(f"Rendered {args.journey} missing required screenshots")
    elif args.command == "shell":
        run([exe, "--headless", "--path", str(ROOT), "--script", "res://tests/shell_smoke.gd"], "ROGUEWOOD_SHELL_OK", ROOT / "artifacts/e03/shell.log")
    elif args.command == "smoke":
        run([exe, "--headless", "--path", str(ROOT), "--", "--bootstrap-smoke"], "ROGUEWOOD_BOOT_OK")
    elif args.command == "web":
        # E26-W01: the single-threaded Web export, served locally and played end to end
        # in headless Chromium (tests/web/web_journey.mjs, JW01).
        web_journey(exe, args.inject_failure)
    elif args.command == "scores":
        # W20-17: the score server's own tests, then JTOP10 against a private one.
        mode = "rendered" if args.rendered else "headless" # CI runs both at once: a log each
        run(["node", "--test", "server/scores.test.mjs", "server/runs.test.mjs"], log_path=ROOT / f"artifacts/top-scores/server-{mode}.log")
        run([sys.executable, "tools/test_scores.py", *(["--rendered"] if args.rendered else [])], "PASS JTOP10",
            log_path=ROOT / f"artifacts/top-scores/journey-{mode}.log", timeout=700)
    elif args.command == "export":
        target = ROOT / "build/linux/roguewood.x86_64"
        target.parent.mkdir(parents=True, exist_ok=True)
        run([exe, "--headless", "--path", str(ROOT), "--export-debug", "Linux", str(target)])
        run([str(target), "--headless", "--", "--bootstrap-smoke"], "ROGUEWOOD_BOOT_OK")


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, OSError, subprocess.SubprocessError) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        sys.exit(1)

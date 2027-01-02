#!/usr/bin/env python3
"""Gli scheletri delle mosse (docs/nuovo_sistema/scheletri.md): che tipo di mossa è.

Una mossa ne ha uno; una mista due, e allora sta in due righe. Contano per gli incastri
con gli stati (data/config/interlocks.tres). La tabella viene dalle schede delle mosse.

    python3 tools/skeletons.py            scrive il campo "skeletons" nelle mosse
    python3 tools/skeletons.py --check    controlla e basta
"""
import os
import re
import sys
from glob import glob

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MOVES = os.path.join(ROOT, "data", "moves")

# Nello stesso ordine di TechniqueData.skeletons: ogni riga è un bit.
SKELETONS = {
    "Colpo": """opposites_attract bite_off_more_than_you_can_chew swallow_whole castles_in_the_air by_leaps_and_bounds come_full_circle straight_to_the_point off_with_her_head cough_it_up take_the_plunge chip_off_the_old_block perfect_storm hook_line_and_sinker bigger_fish_to_fry get_the_ball_rolling face_the_music punch_drunk burst_your_bubble no_stone_unturned heads_or_tails hot_pursuit burnout eye_of_the_storm bone_to_pick cutting_edge empty_nest deep_dive pins_and_needles bolt_from_the_blue lights_out memory_lane hot_air rekindle crunch_time pinpoint snout_shot shedding_bolt hair_trigger spare_gill talon_drop ballast_drop assalto head_on hothead lions_tooth buried_bolt glass_quake backlash ball_lightning battering_ram bayonet_charge bloodletting
        blow_a_fuse boulder_toss can_opener chomp clamp_down contagion coil_shot coup_de_grace
        crystal_shower downdraft eye_beam fault_line feast feather_dart flame_lance flare
        flash_flood flash_step fleche flotsam flurry fire_lily forked_lightning frond_fan grave_burst
        ground_pound heartpiercer heatseeker hedgehog hit_and_run hot_breath live_wire miasma
        nectar_theft needlestorm pass_the_torch pile_driver powder_keg railshot ravage rend riposte
        ripple rogue_wave shrapnel sirocco skybolt slipstream spore_burst stampede
        static_pulse tail_sweep taproot thorn_volley tide_cannon tremor undermine unfurl upheaval
        water_jet whetstone whiplash wind_shear wither""",
    "Disturbo": """high_five opposites_attract with_open_arms turn_the_tide a_line_in_the_sand bite_the_dust pearls_before_swine come_full_circle lead_by_the_nose joined_at_the_hip daylight_robbery cough_it_up in_over_your_head family_ties perfect_storm fly_by_night hook_line_and_sinker scratch_the_surface ringside face_the_music punch_drunk break_new_ground thorn_in_the_side hot_pursuit burnout bone_to_pick all_wrapped_up big_mouth hall_of_mirrors pins_and_needles bolt_from_the_blue spotlight lights_out clay_cast memory_lane puff_up hot_air rekindle full_bloom snout_shot drifting_garden velvet_rub shedding_bolt hair_trigger updraft_glide frill_fright spare_gill gill_tide talon_drop grim_visage ballast_drop lodestone shriek hothead hardheaded make_a_wish lions_tooth peekaboo last_laugh buried_bolt glass_quake backdraft ball_lightning can_opener coil_shot contagion crosswind doomlight fire_lily evil_eye fan_the_flames
        full_throttle pile_driver gatekeeper harbinger hot_breath khamsin latch_on miasma ravage scapegoat sea_spray sirocco spore_burst stuzzica
        tangle third_eye tide_cannon transfix tremor upheaval""",
    "Potenziamento": """high_five deep_breath follow_the_leader bloodlust full_throttle incoraggia jump_start nectar_theft overclock pass_the_torch quick_charge
        second_wind stampede whetstone wing_frenzy""",
    "Cura": """full_bloom bloodletting ebb_tide feast hot_spring jump_start lecca_ferite mud_pack taproot""",
    "Difesa": """bare_bones hardheaded backlash bodyguard bubble_guard crosswind hedgehog ironclad mud_pack rampart riparo scapegoat""",
    "Movimento": """by_leaps_and_bounds straight_to_the_point daylight_robbery take_the_plunge fly_by_night get_the_ball_rolling heads_or_tails eye_of_the_storm empty_nest puff_up hoist updraft_glide frill_fright corona_dash lodestone backdraft battering_ram bayonet_charge flash_step fleche flotsam grapple
        ground_pound heatseeker hit_and_run maelstrom riposte rogue_wave slipstream spallata undermine
        unfurl wing_buffet""",
    "Campo": """a_line_in_the_sand break_new_ground cutting_edge hall_of_mirrors drifting_garden corona_dash last_laugh bear_trap blaze_trail blight bramble_patch buca caltrops downpour dust_devil
        fairy_ring flash_flood flytrap frond_fan headwind honeypot lava_flow live_wire
        puffball shadow_brood shrapnel sinkhole sproutlings stormcatcher thunderhead
        tripwire wildfire khamsin""",
}


def table():
    out = {}
    for k, names in enumerate(SKELETONS.values()):
        for name in names.split():
            out[name] = out.get(name, 0) | 1 << k
    return out


def main():
    bits = table()
    checking = "--check" in sys.argv
    wrong = []
    seen = set()
    for path in sorted(glob(os.path.join(MOVES, "*", "*.tres"))):
        name = os.path.basename(path)[:-5]
        with open(path, encoding="utf-8") as file:
            text = file.read()
        if not re.search(r"^move_kind = [1-4]$", text, re.M):
            continue
        if name not in bits:
            wrong.append(name + ": manca nella tabella")
            continue
        seen.add(name)
        if bin(bits[name]).count("1") > 2:
            wrong.append(name + ": più di due scheletri")
        cut = text.index("[resource]")
        head, body = text[:cut], text[cut:]
        row = "skeletons = %d" % bits[name]
        if re.search(r"^skeletons = ", body, re.M):
            new = head + re.sub(r"^skeletons = \d+$", row, body, flags=re.M)
        else:
            new = head + re.sub(r"^(move_kind = \d+)$", r"\1\n" + row, body, count=1, flags=re.M)
        if new != text:
            if checking:
                wrong.append(name + ": il file non dice quello che dice la tabella")
            else:
                with open(path, "w", encoding="utf-8") as file:
                    file.write(new)
    wrong += [name + ": nella tabella ma non fra le mosse" for name in sorted(set(bits) - seen)]
    print("\n".join(wrong) if wrong else "Scheletri: a posto (%d mosse)" % len(seen))
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())

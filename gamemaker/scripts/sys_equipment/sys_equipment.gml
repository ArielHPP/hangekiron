/// @description Banco de itens (equipamentos + pocoes)
//
// Cada item e um struct. slot: 0 arma, 1 escudo, 2 armadura, 3 botas, 4 anel, 5 amuleto, -1 pocao.
// icon  = frame em spr_icons (16x16, desenhado SEM rotacao e com escala inteira -> nao pixela)
// held / held_frame = sprite que aparece na mao (espadas: spr_swords, arcos: spr_bows, escudos: spr_shields)
// wtype = "sword" ou "bow" (so pode ter UMA arma equipada)

enum equip_slot {
    weapon = 0,
    shield = 1,
    armor = 2,
    boots = 3,
    ring = 4,
    amulet = 5
}

enum equip_rarity {
    common = 0,
    uncommon = 1,
    rare = 2,
    epic = 3,
    legendary = 4
}

#macro SLOT_POTION -1

/// Valores padrao de todo item
function _eq_def(_o) {
    var d = {
        name: "?", slot: 0, rarity: 0, wtype: "", icon: 0, held: -1, held_frame: 0, held_anim: 0,
        damage: 0, speed_mult: 1, fire_cd: 24, arrow_spd: 7, multishot: 1, pierce: false,
        special: "", lifesteal_pct: 0, burn_damage: 0, burn_time: 0, freeze_chance: 0, freeze_time: 0,
        parry_window_bonus: 0, thorns_damage: 0, reflect_chance: 0,
        shield_max_bonus: 0, move_speed_penalty: 0, knockback_resist: 0, shield_regen: 0,
        speed_bonus: 0, dash_cost_reduction: 0, stamina_regen_bonus: 0, dash_iframes: false,
        hp_bonus: 0, dmg_bonus: 0, crit_chance: 0, crit_mult: 2, lifesteal: 0,
        shield_start_pct: 0, stamina_max_bonus: 0, parry_damage_bonus: 0, perfect_parry: false,
        armor_def: 0, absorb: 0, dur: 0, art: -1, dmg_mult: 1, potion: "", description: ""
    };
    var k = variable_struct_get_names(_o);
    for (var i = 0; i < array_length(k); i++) d[$ k[i]] = _o[$ k[i]];
    return d;
}

function equip_db_init() {
    global.eqdb = {};
    var db = global.eqdb;

    // ---------------- ESPADAS ----------------
    db.eq_sword_start  = _eq_def({ name: "Hero Sword", slot: 0, rarity: 1, wtype: "sword", icon: 35, held: spr_swords, held_frame: 5, damage: 3, description: "The starting sword. Damage 3" });
    db.eq_bloodsword_plus = _eq_def({ name: "Crimson Bloodsword", slot: 0, rarity: 3, wtype: "sword", icon: 30, held: spr_swords, held_frame: 2, damage: 3, dmg_mult: 1.1, speed_mult: 1.1, special: "lifesteal", lifesteal_pct: 0.15, description: "Damage 3 +10%. 15% lifesteal" });
    db.eq_bloodsword   = _eq_def({ name: "Bloodsword", slot: 0, rarity: 3, wtype: "sword", icon: 30, held: spr_swords, held_frame: 2, damage: 3, speed_mult: 1.1, special: "lifesteal", lifesteal_pct: 0.15, description: "Damage 3. 15% lifesteal" });
    db.eq_sword_fire   = _eq_def({ name: "Flame Blade", slot: 0, rarity: 2, wtype: "sword", icon: 31, held: spr_sword_fire, held_frame: 0, held_anim: 3, damage: 2, special: "burn", burn_damage: 1, burn_time: 120, description: "Damage 2. Burns enemies" });
    db.eq_sword_ice    = _eq_def({ name: "Frostbite", slot: 0, rarity: 2, wtype: "sword", icon: 32, held: spr_sword_ice, held_frame: 0, damage: 2, speed_mult: 0.9, special: "freeze", freeze_chance: 0.2, freeze_time: 60, description: "Damage 2. 20% to freeze" });

    // ---------------- ARCOS (botao esquerdo atira) ----------------
    db.eq_bow_short    = _eq_def({ name: "Short Bow", slot: 0, rarity: 0, wtype: "bow", icon: 0, held: spr_bows, held_frame: 0, damage: 1, fire_cd: 22, arrow_spd: 7, description: "Shoots arrows. Damage 1" });
    db.eq_bow_long     = _eq_def({ name: "Longbow", slot: 0, rarity: 1, wtype: "bow", icon: 1, held: spr_bows, held_frame: 1, damage: 2, fire_cd: 30, arrow_spd: 9, pierce: true, description: "Damage 2. Arrows pierce" });
    db.eq_bow_bone     = _eq_def({ name: "Bone Bow", slot: 0, rarity: 2, wtype: "bow", icon: 2, held: spr_bow_bone, held_frame: 0, damage: 1, fire_cd: 24, arrow_spd: 7, multishot: 3, description: "Shoots 3 arrows" });
    db.eq_bow_fire     = _eq_def({ name: "Flaming Bow", slot: 0, rarity: 3, wtype: "bow", icon: 3, held: spr_bows, held_frame: 3, damage: 2, fire_cd: 20, arrow_spd: 8, special: "burn", burn_damage: 1, burn_time: 120, description: "Damage 2. Arrows burn" });

    // ---------------- ESCUDOS (botao direito defende: leva so 10% do dano) ----------------
    db.eq_shield_wood  = _eq_def({ name: "Wooden Shield", slot: 1, rarity: 0, icon: 4, held: spr_shields, held_frame: 0, description: "Right click: block" });
    db.eq_shield_iron  = _eq_def({ name: "Iron Shield", slot: 1, rarity: 1, icon: 5, held: spr_shields, held_frame: 1, parry_window_bonus: 4, armor_def: 1, description: "Blocks. +1 def, bigger parry" });
    db.eq_shield_spiked= _eq_def({ name: "Spiked Shield", slot: 1, rarity: 2, icon: 6, held: spr_shields, held_frame: 2, special: "thorns", thorns_damage: 2, description: "Blocks and hurts attackers" });
    db.eq_shield_magic = _eq_def({ name: "Arcane Aegis", slot: 1, rarity: 3, icon: 7, held: spr_shield_magic, held_frame: 0, held_anim: 3, special: "aegis", description: "Orbits you and deflects everything for 5s. Recharges 5s" });

    // ---------------- ARMADURAS (icone no canto da tela, nao no personagem) ----------------
    // ARMADURAS (hierarquia): marrom < branca < cavaleiro
    // absorb = parte do dano que a armadura segura, dur = quantos golpes aguenta antes de quebrar
    // variacao rara da armadura de couro (1 em 10): mesmos atributos, outra arte
    db.eq_armor_brown_alt = _eq_def({ name: "Brown Armor", slot: 2, rarity: 0, icon: 8, art: 3, absorb: 0.10, dur: 12, description: "Absorbs 10% damage. Lasts 12 hits" });
    db.eq_armor_brown  = _eq_def({ name: "Brown Armor", slot: 2, rarity: 0, icon: 8, art: 0, absorb: 0.10, dur: 12, description: "Absorbs 10% damage. Lasts 12 hits" });
    db.eq_armor_white  = _eq_def({ name: "White Armor", slot: 2, rarity: 1, icon: 9, art: 2, absorb: 0.20, dur: 20, description: "Absorbs 20% damage. Lasts 20 hits" });
    db.eq_armor_knight = _eq_def({ name: "Knight Armor", slot: 2, rarity: 2, icon: 10, art: 1, absorb: 0.35, dur: 30, description: "Absorbs 35% damage. Lasts 30 hits" });

    // ---------------- BOTAS ----------------

    // ---------------- ANEIS ----------------
    db.eq_ring_hp      = _eq_def({ name: "Ring of Vitality", slot: 4, rarity: 1, icon: 15, hp_bonus: 20, description: "+20 max HP" });
    db.eq_ring_damage  = _eq_def({ name: "Ring of Strength", slot: 4, rarity: 1, icon: 16, dmg_bonus: 1, description: "+1 damage" });
    db.eq_ring_crit    = _eq_def({ name: "Ring of Crits", slot: 4, rarity: 2, icon: 17, crit_chance: 0.15, crit_mult: 2, description: "15% crit chance" });
    db.eq_ring_lifesteal=_eq_def({ name: "Vampire Ring", slot: 4, rarity: 2, icon: 18, lifesteal: 0.1, description: "10% lifesteal" });
    db.eq_ring_folego  = _eq_def({ name: "Ring of Breath", slot: 4, rarity: 0, icon: 39, stamina_max_bonus: 25, description: "+25 max stamina" });
    db.eq_ring_vento   = _eq_def({ name: "Ring of Wind", slot: 4, rarity: 1, icon: 40, speed_bonus: 0.3, description: "Move faster" });
    db.eq_ring_reflexo = _eq_def({ name: "Ring of Reflexes", slot: 4, rarity: 2, icon: 41, parry_window_bonus: 4, description: "Easier parry" });
    db.eq_ring_ancestral=_eq_def({ name: "Ancestral Ring", slot: 4, rarity: 3, icon: 42, hp_bonus: 20, dmg_bonus: 1, description: "+20 HP and +1 damage" });

    // ---------------- AMULETOS ----------------

    // ---------------- POCOES (vao para a mochila, beber com Q ou no inventario) ----------------
    // ARTEFATOS (slot -2): ficam na aba ARTIFACTS do inventario, sempre ativos
    db.art_rose    = _eq_def({ name: "Rose Heart", slot: -2, rarity: 4, icon: 46, description: "Revive once per level" });
    db.art_frost   = _eq_def({ name: "Frost Orb", slot: -2, rarity: 4, icon: 47, description: "25% hits freeze 2s" });
    db.art_verdant = _eq_def({ name: "Verdant Orb", slot: -2, rarity: 4, icon: 48, description: "+1 HP every second" });
    db.art_sun     = _eq_def({ name: "Sun Orb", slot: -2, rarity: 4, icon: 49, description: "Faster attack and speed" });
    db.art_blood   = _eq_def({ name: "Blood Orb", slot: -2, rarity: 4, icon: 50, description: "All damage x1.5" });
    // antigos amuletos (mesma arte) viraram artefatos
    db.art_mirror  = _eq_def({ name: "Mirror Relic", slot: -2, rarity: 4, icon: 19, description: "Deflected shots kill enemies" });
    db.art_phantom = _eq_def({ name: "Phantom Relic", slot: -2, rarity: 4, icon: 20, description: "Invincible dash, costs -10" });
    db.art_vigor   = _eq_def({ name: "Vigor Relic", slot: -2, rarity: 4, icon: 21, description: "Stamina regen +25, dash -10" });
    db.art_life    = _eq_def({ name: "Life Relic", slot: -2, rarity: 4, icon: 45, description: "+60 max HP" });
    // amuletos (arte enviada: icones 19, 20, 21, 45)
    db.pot_hp          = _eq_def({ name: "Health Potion", slot: SLOT_POTION, rarity: 0, icon: 22, potion: "hp", description: "Heals 40 HP" });
    db.pot_armor       = _eq_def({ name: "Repair Potion", slot: SLOT_POTION, rarity: 1, icon: 23, potion: "armor", description: "Repairs your equipped armor" });
    db.pot_stamina     = _eq_def({ name: "Vigor Potion", slot: SLOT_POTION, rarity: 1, icon: 24, potion: "stamina", description: "Infinite stamina for 8s" });
    db.pot_strength    = _eq_def({ name: "Strength Potion", slot: SLOT_POTION, rarity: 2, icon: 25, potion: "strength", description: "Damage x1.5 for 15s" });
    db.pot_swift       = _eq_def({ name: "Swift Potion", slot: SLOT_POTION, rarity: 1, icon: 33, potion: "swift", description: "Move 40% faster for 15s" });
    db.pot_regen       = _eq_def({ name: "Regen Potion", slot: SLOT_POTION, rarity: 1, icon: 34, potion: "regen", description: "Heals 3 HP per second for 15s" });

    // ids e listas por raridade (so equipamentos)
    global.eqdb_ids = variable_struct_get_names(db);
    array_sort(global.eqdb_ids, true);
    global.eqdb_by_rarity = [[], [], [], [], []];
    for (var i = 0; i < array_length(global.eqdb_ids); i++) {
        var _id = global.eqdb_ids[i];
        var d = db[$ _id];
        d.item_id = _id;
        if (d.slot >= 0 && _id != "eq_armor_brown_alt") array_push(global.eqdb_by_rarity[d.rarity], _id); // a variacao sai pelo sorteio da armadura de couro
    }
    global.potion_pool = ["pot_hp", "pot_hp", "pot_hp", "pot_armor", "pot_stamina", "pot_strength", "pot_swift", "pot_regen"];
}

// ==========================================
// HELPERS
// ==========================================

function equip_get(_item_id) {
    if (!is_string(_item_id) || _item_id == "") return undefined;
    if (!variable_global_exists("eqdb")) equip_db_init();
    return global.eqdb[$ item_base(_item_id)];
}

// Durabilidade fica guardada no proprio id do item: "eq_armor_white@7"
function item_base(_id) {
    var k = string_pos("@", _id);
    return (k > 0) ? string_copy(_id, 1, k - 1) : _id;
}
function armor_dur(_id) {
    var d = equip_get(_id);
    if (is_undefined(d) || d.dur <= 0) return 0;
    var k = string_pos("@", _id);
    return (k > 0) ? real(string_delete(_id, 1, k)) : d.dur;
}
function armor_with_dur(_id, _n) {
    return item_base(_id) + "@" + string(_n);
}

function random_potion() {
    return global.potion_pool[irandom(array_length(global.potion_pool) - 1)];
}

/// Sorteia uma raridade conforme a fase (fases mais altas = itens melhores)
function equip_roll_rarity(_bonus) {
    var f = (variable_global_exists("fase_atual") ? global.fase_atual : 1) + _bonus;
    var t = clamp((f - 1) / 19, 0, 1);
    var w = [lerp(0.60, 0.10, t), lerp(0.30, 0.30, t), lerp(0.08, 0.35, t), lerp(0.02, 0.25, t), 0];
    var sum = w[0] + w[1] + w[2] + w[3] + w[4];
    var roll = random(sum);
    for (var i = 0; i < 5; i++) {
        if (roll < w[i]) return i;
        roll -= w[i];
    }
    return 0;
}

/// Sorteia um equipamento. _filtro: -1 = qualquer, 0..5 = slot, "sword"/"bow" = tipo de arma, "gear" = tudo menos arma
/// @param {Real} _bonus
/// @param {Any} [_filtro]
function equip_roll(_bonus, _filtro = -1) {
    var r = equip_roll_rarity(_bonus);
    for (; r >= 0; r--) {
        var list = global.eqdb_by_rarity[r];
        var ok = [];
        for (var i = 0; i < array_length(list); i++) {
            if (_equip_match(global.eqdb[$ list[i]], _filtro)) array_push(ok, list[i]);
        }
        if (array_length(ok) > 0) {
            var _pick = ok[irandom(array_length(ok) - 1)];
            if (_pick == "eq_armor_brown" && random(1) < 0.1) _pick = "eq_armor_brown_alt"; // 1 em cada 10
            return _pick;
        }
    }
    return "eq_sword_start";
}

function _equip_match(_d, _f) {
    if (_d.slot < 0) return false;
    if (is_string(_f)) {
        if (_f == "gear") return _d.slot > 0;
        return _d.wtype == _f;
    }
    if (_f == -1) return true;
    return _d.slot == _f;
}

/// Compatibilidade com o codigo antigo
function equip_roll_for_phase(_bonus) {
    return equip_roll(_bonus, -1);
}

function equip_rarity_color(_r) {
    switch (_r) {
        case 0: return make_color_rgb(200, 200, 200);
        case 1: return make_color_rgb(80, 255, 80);
        case 2: return make_color_rgb(90, 160, 255);
        case 3: return make_color_rgb(210, 110, 255);
        case 4: return c_orange;
    }
    return c_white;
}

function equip_rarity_name(_r) {
    switch (_r) {
        case 0: return "Common";
        case 1: return "Uncommon";
        case 2: return "Rare";
        case 3: return "Epic";
        case 4: return "Legendary";
    }
    return "";
}

function equip_slot_name(_slot) {
    switch (_slot) {
        case SLOT_POTION: return "Potion";
        case equip_slot.weapon: return "Weapon";
        case equip_slot.shield: return "Shield";
        case equip_slot.armor: return "Armor";
        case equip_slot.boots: return "Boots";
        case equip_slot.ring: return "Ring";
        case equip_slot.amulet: return "Amulet";
    }
    return "?";
}

/// Icone vazio de cada slot (desenhado bem apagado)
function equip_slot_icon(_slot) {
    var a = [28, 4, 8, 12, 15, 19];
    return a[clamp(_slot, 0, 5)];
}

/// Desenha o icone do item: SEM rotacao e com escala inteira (nao pixela)
/// Icones do spr_icons que sao arte 8x8 (guardada ampliada 2x): desenhados com METADE da escala
/// dos 16x16 (sem mixel: 1 pixel da arte 8x8 = 1 pixel da arte 16x16)
function icon_is8(_f) { return array_contains([19, 20, 21, 22, 23, 24, 25, 26, 27, 33, 34, 37, 38, 45], _f); }
function icon_sc(_f, _sc) { return icon_is8(_f) ? _sc / 2 : _sc; }

/// Centro do desenho visivel (pixels nao transparentes) de cada quadro: centraliza o icone no quadradinho
function content_center(_spr, _f) {
    if (_spr == spr_armors) {
        if (_f == 3) return [8, 16];
        if (_f == 0) return [8, 17];
        if (_f == 1) return [8, 15.5];
        if (_f == 2) return [8, 17.5];
    }
    if (_spr == spr_bow_bone) return [4, 8];
    if (_spr == spr_bows) {
        if (_f == 0) return [4.5, 7.5];
        if (_f == 1) return [4.5, 7.5];
        if (_f == 2) return [4.5, 7.5];
        if (_f == 3) return [4.5, 7.5];
    }
    if (_spr == spr_shield_magic) {
        if (_f == 0) return [6.5, 10];
        if (_f == 1) return [7, 10.5];
        if (_f == 2) return [7, 9.5];
    }
    if (_spr == spr_shields) {
        if (_f == 0) return [7, 6.5];
        if (_f == 1) return [7, 6.5];
        if (_f == 2) return [6.5, 7];
    }
    if (_spr == spr_sword_fire) {
        if (_f == 0) return [14, 5.5];
        if (_f == 1) return [13, 5.5];
        if (_f == 2) return [14.5, 5];
    }
    if (_spr == spr_sword_ice) {
        if (_f == 0) return [14, 4.5];
    }
    if (_spr == spr_swords) {
        if (_f == 2) return [11, 3.5];
        if (_f == 5) return [8, 3.5];
    }
    return [sprite_get_width(_spr) / 2, sprite_get_height(_spr) / 2];
}

function equip_draw_icon(_item_id, _x, _y, _scale, _alpha = 1) {
    var d = equip_get(_item_id);
    if (is_undefined(d)) return;
    var s = max(1, round(_scale));
    // armaduras: sprite proprio (16x32) na MESMA escala dos outros icones, centralizado pelo desenho
    if (d.art >= 0) {
        var s2 = s, _ac = content_center(spr_armors, d.art);
        draw_sprite_ext(spr_armors, d.art, round(_x - (_ac[0] - sprite_get_xoffset(spr_armors)) * s2), round(_y - (_ac[1] - sprite_get_yoffset(spr_armors)) * s2), s2, s2, 0, c_white, _alpha);
        if (s >= 2 && d.dur > 0) {
            var _pct = armor_dur(_item_id) / d.dur;
            var _x0 = round(_x - 15), _y0 = round(_y + 12 * s2);
            draw_set_color(c_black);
            draw_rectangle(_x0 - 1, _y0 - 1, _x0 + 30, _y0 + 3, false);
            draw_set_color(merge_color(c_red, c_aqua, _pct));
            draw_rectangle(_x0, _y0, _x0 + round(29 * _pct), _y0 + 2, false);
            draw_set_color(c_white);
        }
        return;
    }
    // armas e escudos: o MESMO sprite da mao, centralizado (espada na diagonal, como na mao)
    if (d.held != -1) {
        var _spr = d.held;
        var _rot = (d.wtype == "sword") ? 45 : 0;
        var _cc = content_center(_spr, held_frame_now(d)); // centraliza pelo desenho visivel
        var _ox = (_cc[0] - sprite_get_xoffset(_spr)) * s;
        var _oy = (_cc[1] - sprite_get_yoffset(_spr)) * s;
        var _dx = lengthdir_x(_ox, _rot) + lengthdir_x(_oy, _rot - 90);
        var _dy = lengthdir_y(_ox, _rot) + lengthdir_y(_oy, _rot - 90);
        draw_sprite_ext(_spr, held_frame_now(d), round(_x - _dx), round(_y - _dy), s, s, _rot, c_white, _alpha);
        return;
    }
    var _k = icon_sc(d.icon, _scale);
    draw_sprite_ext(spr_icons, d.icon, round(_x), round(_y), _k, _k, 0, c_white, _alpha);
}

/// Cria o item no chao
function equip_create_pickup(_x, _y, _item_id, _dropped = false) {
    var data = equip_get(_item_id);
    if (is_undefined(data)) return noone;
    var p = instance_create_layer(_x, _y, "instances2", obj_equip_pickup);
    p.equip_id = _item_id;
    p.equip_data = data;
    p.wait_leave = _dropped;   // item jogado fora: so e pego de novo depois de se afastar
    return p;
}

// ==========================================
// EQUIPAR
// ==========================================

/// Garante que existe exatamente UMA arma visual na mao quando ha arma equipada
/// (executar dentro do jogador)
function player_sync_weapon_visual() {
    var _has = is_string(equipment[0]) && equipment[0] != "";
    var _vis = noone;

    with (obj_weapon) {
        if (picked_up) {
            if (_vis == noone) _vis = id;
            else instance_destroy();
        }
    }

    if (_has && _vis == noone) {
        _vis = instance_create_layer(x, y, layer, obj_weapon);
        _vis.picked_up = true;
    }
    if (!_has && _vis != noone) {
        instance_destroy(_vis);
        _vis = noone;
    }

    if (_has && _vis != noone) {
        var d = equip_get(equipment[0]);
        _vis.equip_id = equipment[0];
        _vis.equip_data = d;
        _vis.sprite_index = d.held;
        _vis.image_index = d.held_frame;
        _vis.image_speed = 0;
        _vis.image_blend = c_white;
    }
}

// =====================================================
// POSICOES NA MAO (mesma conta do obj_weapon original)
// =====================================================

/// Posicao da espada parada (sem ataque), igual ao End Step original do obj_weapon
function hand_weapon_pos(_p) {
    var _rh = noone;
    with (obj_hands) if (hand_side == 1) { _rh = id; break; }
    var _ox = (_rh != noone) ? _rh.hand_offset_x : 5;
    var _oy = (_rh != noone) ? _rh.hand_offset_y : 7;
    var _bob = (_rh != noone) ? _rh.hand_bob_offset : 0;
    var _x = _p.x + _ox;
    var _y = _p.y + _oy + _bob;
    if (_p.facing_side != 0) _x = _p.x;
    if (_p.look_left)       { _x -= 2;  _y += 1; }
    else if (_p.look_right) { _x += 2;  _y -= 2; }
    else if (_p.look_down)  { _x += 2;  _y += 1; }
    else if (_p.look_up)    { _x -= 12; _y -= 1; }
    return [_x, _y];
}

/// Posicao do escudo "de lado" (lado oposto da espada)
function hand_shield_side_pos(_p) {
    var _rh = noone;
    with (obj_hands) if (hand_side == 1) { _rh = id; break; }
    var _bob = (_rh != noone) ? _rh.hand_bob_offset : 0;
    var _x = _p.x - 7, _y = _p.y + 9 + _bob;
    if (_p.look_left)       { _x = _p.x + 5; }
    else if (_p.look_right) { _x = _p.x - 5; }
    else if (_p.look_up)    { _x = _p.x + 7; _y = _p.y + 8 + _bob; }
    return [_x, _y];
}

/// Quadro atual do sprite da mao: armas animadas trocam a cada 0,2s (todas sincronizadas)
function held_frame_now(_d) {
    if (_d.held_anim > 0) return (current_time div 200) mod _d.held_anim;
    return _d.held_frame;
}

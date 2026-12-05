/// @description Player Stats System - HP, Armadura, Stamina, Dash, Combate
//
// IMPORTANTE: "health" e uma variavel GLOBAL embutida do GameMaker.
// Usamos "hp" em cada instancia.
//
// Atributos = BASE + equipamentos + cartas de upgrade (player_recalc_stats).
//
// PARRY: atacar (espada ou arco) abre uma janela curta (parry_timer).
// Se um golpe ou tiro inimigo chegar nessa janela, ele e rebatido.
// ESCUDO: segure o botao direito com um escudo equipado -> leva so 10% do dano.

#macro PLAYER_BASE_HP 100
#macro PLAYER_BASE_SHIELD 0   // a protecao agora vem das armaduras (absorb + durabilidade)
#macro PLAYER_BASE_STAMINA 100
#macro PLAYER_BASE_WALK 2
#macro PLAYER_BASE_DASH_COST 25
#macro DASH_LEARN_USES 3
#macro BAG_SIZE 12
#macro BLOCK_DMG_MULT 0.1

function player_stats_init() {
    self.max_health = PLAYER_BASE_HP;
    self.hp = self.max_health;

    self.shield_max = PLAYER_BASE_SHIELD;
    self.shield = self.shield_max;
    self.shield_regen = 3;
    self.shield_regen_delay = 3;
    self.shield_regen_timer = 0;
    self.armor_def = 0;

    self.stamina_max = PLAYER_BASE_STAMINA;
    self.stamina = self.stamina_max;
    self.stamina_regen = 20;
    self.stamina_regen_delay = 0.5;
    self.stamina_regen_timer = 0;

    self.dash_cost = PLAYER_BASE_DASH_COST;
    self.dash_speed = 4.5;
    self.dash_duration = 0.18;
    self.dash_cooldown = 0.3;
    self.dash_iframes = false;
    self.dash_timer = 0;
    self.dash_cooldown_timer = 0;
    self.dashing = false;
    self.dash_dir = 0;

    self.knockback_timer = 0;
    self.knockback_speed = 0;
    self.knockback_direction = 0;
    self.knockback_resist = 0;

    self.invincible_timer = 0;
    self.hit_flash_timer = 0;

    self.coins = 0;
    self.bow_cd = 0;
    self.bow_kick = 0;

    self.attack_damage = 1;
    self.dmg_mult = 1;
    self.attack_speed_mult = 1;
    self.lifesteal = 0;
    self.crit_chance = 0;
    self.crit_mult = 2.0;
    self.parry_damage_bonus = 0;
    self.perfect_parry_enabled = false;
    self.thorns_damage = 0;
    self.reflect_chance = 0;
    self.burn_damage = 0;
    self.burn_time = 0;
    self.freeze_chance = 0;
    self.freeze_time = 0;
    self.shield_start_pct = 0;
    self.absorb = 0;          // parte do dano absorvida pela armadura (0.35 = 35%)

    self.walkspd = PLAYER_BASE_WALK;
    self.runspd = PLAYER_BASE_WALK + 1;

    self.last_attack_id = -1;
    self.attack_id = 0;

    self.equipment = array_create(6, "");
    self.bag = array_create(BAG_SIZE, "");
    self.upgrades = [];

    self.parry_window = 8;
    self.parry_timer = 0;
    self.blocking = false;

    self.buff_str = 0;   // pocao de forca (frames)
    self.buff_spd = 0;   // pocao de rapidez
    self.buff_regen = 0; // pocao de regeneracao
    self.sc_used = false; // Second Chance ja usada nesta fase
    self.adrenaline = false;
    self.spite = 0;
    self.kill_heal = 0;
    self.second_chance = false;
    self.artifacts = [];    // artefatos encontrados
    self.tora_aid = -1;     // ultimo golpe que ja testou as toras
    self.art_revive = false;
    self.art_used = false;
    self.art_regen = false;
    self.art_regen_t = 0;
    self.buff_sta = 0;   // pocao de vigor (frames)

    self.dead = false;
}

/// Recalcula todos os atributos: base + equipamentos + cartas
function player_recalc_stats(_p) {
    with (_p) {
        var _hp_pct = (max_health > 0) ? hp / max_health : 1;

        max_health = PLAYER_BASE_HP;
        shield_max = PLAYER_BASE_SHIELD;
        shield_regen = 3;
        armor_def = 0;
        stamina_max = PLAYER_BASE_STAMINA;
        stamina_regen = 20;
        dash_cost = PLAYER_BASE_DASH_COST;
        dash_iframes = false;
        knockback_resist = 0;
        attack_damage = 1;
        attack_speed_mult = 1;
        lifesteal = 0;
        crit_chance = 0;
        crit_mult = 2.0;
        parry_damage_bonus = 0;
        perfect_parry_enabled = false;
        thorns_damage = 0;
        reflect_chance = 0;
        burn_damage = 0;
        burn_time = 0;
        freeze_chance = 0;
        freeze_time = 0;
        shield_start_pct = 0;
        absorb = 0;
        dmg_mult = 1;           // multiplicador de dano (ex: Bloodsword Carmesim +10%)
        adrenaline = false; spite = 0; kill_heal = 0; second_chance = false; art_revive = false; art_regen = false; // cartas e artefatos
        walkspd = PLAYER_BASE_WALK;
        parry_window = 8;

        for (var _s = 0; _s < 6; _s++) {
            var d = equip_get(equipment[_s]);
            if (is_undefined(d) || d.slot != _s) { equipment[_s] = ""; continue; }

            attack_damage += d.damage + d.dmg_bonus;
            dmg_mult *= d.dmg_mult;
            parry_window += d.parry_window_bonus;
            armor_def += d.armor_def;
            absorb += d.absorb;
            shield_max += d.shield_max_bonus;
            walkspd += d.speed_bonus - d.move_speed_penalty;
            dash_cost -= d.dash_cost_reduction;
            stamina_regen += d.stamina_regen_bonus;
            max_health += d.hp_bonus;
            crit_chance += d.crit_chance;
            if (d.crit_chance > 0) crit_mult = d.crit_mult;
            lifesteal += d.lifesteal;
            if (d.special == "lifesteal") lifesteal += d.lifesteal_pct;
            shield_start_pct += d.shield_start_pct;
            stamina_max += d.stamina_max_bonus;
            parry_damage_bonus += d.parry_damage_bonus * 5;
            if (_s == 0) attack_speed_mult *= d.speed_mult;

            switch (d.special) {
                case "burn": burn_damage = d.burn_damage; burn_time = d.burn_time; break;
                case "freeze": freeze_chance = d.freeze_chance; freeze_time = d.freeze_time; break;
                case "thorns": thorns_damage = d.thorns_damage * 5; break;
                case "reflect": reflect_chance = d.reflect_chance; break;
                case "heavy": knockback_resist += 0.5; break;
                case "regen": shield_regen += d.shield_regen * 3; break;
                case "phase": dash_iframes = true; break;
                case "perfect_parry": perfect_parry_enabled = true; break;
            }
        }

        // Cartas de upgrade escolhidas antes das fases
        for (var u = 0; u < array_length(upgrades); u++) card_apply_mod(id, upgrades[u]);
        artifact_mods(id);

        max_health = max(20, max_health);
        absorb = clamp(absorb, 0, 0.8);
        dash_cost = max(5, dash_cost);
        walkspd = max(1, walkspd);
        runspd = walkspd + 1;
        knockback_resist = clamp(knockback_resist, 0, 0.9);

        hp = clamp(round(_hp_pct * max_health), 1, max_health);
        shield = min(shield, shield_max);
        stamina = min(stamina, stamina_max);
    }
}

function player_weapon(_p) { return equip_get(_p.equipment[0]); }
function player_has_bow(_p) { var w = player_weapon(_p); return !is_undefined(w) && w.wtype == "bow"; }
function player_has_shield(_p) { return is_string(_p.equipment[1]) && _p.equipment[1] != ""; }

// AEGIS ARCANO: 5s ativo (gira em volta e rebate tudo sozinho) + 5s recarregando, em loop
#macro AEGIS_ON 300
#macro AEGIS_CD 300
function player_has_aegis(_p) {
    var _d = equip_get(_p.equipment[1]);
    return !is_undefined(_d) && _d.special == "aegis";
}
function player_aegis_on(_p) { return player_has_aegis(_p) && _p.aegis_t < AEGIS_ON; }

/// Dano do golpe de espada
function player_melee_damage(_p) {
    var _dmg = (6 + _p.attack_damage * 4) * ((_p.buff_str > 0) ? 1.5 : 1) * player_adren_mult(_p) * _p.dmg_mult;
    if (random(1) < _p.crit_chance) _dmg *= _p.crit_mult;
    return round(_dmg);
}

/// Dano da flecha (arco)
function player_arrow_damage(_p) {
    var _dmg = (4 + _p.attack_damage * 3) * ((_p.buff_str > 0) ? 1.5 : 1) * player_adren_mult(_p) * _p.dmg_mult;
    if (random(1) < _p.crit_chance) _dmg *= _p.crit_mult;
    return round(_dmg);
}

function player_stats_update() {
    if (!variable_instance_exists(id, "hp")) player_stats_init();

    if (self.shield < self.shield_max) {
        self.shield_regen_timer += 1/60;
        if (self.shield_regen_timer >= self.shield_regen_delay && self.shield_regen > 0) {
            self.shield = min(self.shield_max, self.shield + self.shield_regen/60);
        }
    } else {
        self.shield_regen_timer = 0;
    }

    if (self.stamina < self.stamina_max) {
        self.stamina_regen_timer += 1/60;
        if (self.stamina_regen_timer >= self.stamina_regen_delay) {
            self.stamina = min(self.stamina_max, self.stamina + self.stamina_regen/60);
        }
    } else {
        self.stamina_regen_timer = 0;
    }

    // Pocoes
    if (self.buff_sta > 0) { self.buff_sta--; self.stamina = self.stamina_max; }
    if (self.buff_str > 0) self.buff_str--;
    if (self.buff_spd > 0) self.buff_spd--;
    // Verdant Orb: 1 de vida por segundo
    if (self.art_regen && !self.dead) {
        self.art_regen_t++;
        if (self.art_regen_t >= 60) { self.art_regen_t = 0; if (self.hp < self.max_health) self.hp = min(self.max_health, self.hp + 1); }
    }
    if (self.buff_regen > 0) {
        self.buff_regen--;
        if (self.buff_regen mod 20 == 0 && self.hp < self.max_health) self.hp = min(self.max_health, self.hp + 1);
    }

    // DASH com colisao
    if (self.dash_timer > 0) {
        self.dash_timer -= 1/60;
        entity_move(lengthdir_x(self.dash_speed, self.dash_dir), lengthdir_y(self.dash_speed, self.dash_dir));
        if (self.dash_timer <= 0) {
            self.dashing = false;
            self.dash_timer = 0;
        }
    }

    if (self.dash_cooldown_timer > 0) self.dash_cooldown_timer -= 1/60;
    if (self.invincible_timer > 0) self.invincible_timer--;
    if (self.bow_cd > 0) self.bow_cd--;
    if (self.bow_kick > 0) self.bow_kick--;
    if (self.parry_timer > 0) self.parry_timer--;

    if (self.knockback_timer > 0) {
        entity_move(lengthdir_x(self.knockback_speed, self.knockback_direction), lengthdir_y(self.knockback_speed, self.knockback_direction));
        self.knockback_speed *= 0.8;
        self.knockback_timer--;
    }

    if (self.hit_flash_timer > 0) self.hit_flash_timer--;

    entity_clamp_to_room();
    entity_unstick();
}

function player_dash_input() {
    if (keyboard_check_pressed(vk_shift) && !self.dashing && self.dash_cooldown_timer <= 0 && self.stamina >= self.dash_cost) {
        self.stamina -= self.dash_cost;
        self.stamina_regen_timer = 0;

        var _h = keyboard_check(ord("D")) - keyboard_check(ord("A"));
        var _v = keyboard_check(ord("S")) - keyboard_check(ord("W"));

        self.dash_dir = (_h != 0 || _v != 0) ? point_direction(0, 0, _h, _v) : global.facing_dir;

        self.dashing = true;
        self.blocking = false;
        self.dash_timer = self.dash_duration;
        self.dash_cooldown_timer = self.dash_cooldown;
        self.knockback_timer = 0;

        self.invincible_timer = max(self.invincible_timer, self.dash_iframes ? ceil(self.dash_duration * 60) + 4 : 5);

        global.dash_uses += 1;
        if (global.dash_uses >= DASH_LEARN_USES) global.dash_learned = true;
    }
}

/// Dano no jogador. _attacker pode ser noone (ex.: projetil)
function player_take_damage(target, _amt, _sx, _sy, _kb_mult, _attacker = noone) {
    _kb_mult = _kb_mult ?? 1;

    if (!instance_exists(target)) return;
    if (!variable_instance_exists(target, "hp")) return;
    if (target.dead) return;
    if (global.game_state != "playing" && global.game_state != "cleared") return;

    // PARRY: estava atacando bem na hora do golpe
    if (target.parry_timer > 0) {
        player_parry_success(target, _attacker);
        return;
    }

    if (target.invincible_timer > 0) return;

    // AEGIS ativo: defende o golpe
    if (player_aegis_on(target) && _amt < 9999) {
        target.invincible_timer = 10;
        repeat (6) {
            var _fx = instance_create_layer(target.x + random_range(-10, 10), target.y + random_range(-4, 10), "instances", obj_parry_fx);
            _fx.image_blend = make_color_rgb(110, 255, 230);
        }
        return;
    }

    var dmg = max(1, _amt - target.armor_def);

    // ESCUDO levantado: so 10% do dano
    var _blocked = target.blocking && player_has_shield(target);
    if (_blocked) {
        dmg = max(1, round(dmg * BLOCK_DMG_MULT));
        _kb_mult *= 0.3;
        repeat (5) {
            var bfx = instance_create_layer(target.x + lengthdir_x(8, global.facing_dir), target.y + 6, "instances", obj_parry_fx);
            bfx.image_blend = c_white;
            bfx.speed = random_range(1, 3);
        }
        if (target.thorns_damage > 0 && instance_exists(_attacker) && _attacker.object_index == obj_monster) {
            monster_take_damage(_attacker, target.thorns_damage, target.x, target.y, 1, -1);
        }
    }

    // ARMADURA: absorve parte do dano e perde 1 de durabilidade por golpe (escudo levantado nao gasta)
    if (target.absorb > 0) dmg = max(1, round(dmg * (1 - target.absorb)));
    if (target.equipment[2] != "" && !_blocked) armor_wear(target);

    // Barra de armadura absorve primeiro
    if (target.shield > 0) {
        if (target.shield >= dmg) { target.shield -= dmg; dmg = 0; }
        else { dmg -= target.shield; target.shield = 0; }
    }
    target.shield_regen_timer = 0;

    target.hit_flash_timer = 12;
    target.invincible_timer = _blocked ? 12 : 30;

    target.knockback_direction = point_direction(_sx, _sy, target.x, target.y);
    target.knockback_speed = 4 * _kb_mult * (1 - target.knockback_resist);
    target.knockback_timer = 10;
    target.dashing = false;
    target.dash_timer = 0;

    if (dmg > 0) {
        target.hp -= round(dmg);
        global.screen_shake = 4;
    }

    // Spiked Skin: quem bate leva dano
    if (target.spite > 0 && instance_exists(_attacker) && _attacker.object_index == obj_monster) monster_take_damage(_attacker, target.spite, target.x, target.y, 0.5, -1);

    // Second Chance: 1 vez por fase sobrevive com 1 de vida
    // Rose Heart: 1 vez por fase revive com a vida cheia
    if (target.hp <= 0 && target.art_revive && !target.art_used) {
        target.hp = target.max_health;
        target.art_used = true;
        target.invincible_timer = 120;
        game_toast("Rose Heart: revived!", make_color_rgb(255, 107, 151));
    }
    if (target.hp <= 0 && target.second_chance && !target.sc_used && _amt < 9999) {
        target.hp = 1;
        target.sc_used = true;
        target.invincible_timer = 90;
        game_toast("Second Chance!", make_color_rgb(255, 107, 151));
    }

    if (target.hp <= 0) {
        target.hp = 0;
        target.dead = true;
        target.visible = false;
        repeat (5) {
            var fx = instance_create_layer(target.x + random_range(-4, 4), target.y + 7 + random_range(-4, 4), "instances", obj_death_fx);
            fx.speed = random_range(0.5, 1.6);
        }
        game_player_died();
    }
}

/// Efeito do parry (particulas verdes, anel, tela pisca)
function parry_burst(_x, _y, _col = c_lime) { // _col: tiro rebatido usa a cor dele
    repeat (14) {
        var p = instance_create_layer(_x, _y, "instances", obj_parry_fx);
        p.speed = random_range(2, 6);
        p.image_blend = _col;
    }
    global.parry_flash = 6;
    global.screen_shake = 5;
}

function player_parry_success(target, _attacker) {
    if (instance_exists(_attacker) && _attacker.object_index == obj_monster) {
        if (target.perfect_parry_enabled && !_attacker.is_boss) {
            // Amuleto do Parry: o inimigo e destruido
            _attacker.hp = 0;
        } else {
            var dmg = player_melee_damage(target) + target.parry_damage_bonus;
            if (target.perfect_parry_enabled) dmg *= 2;
            with (_attacker) {
                stun_timer = is_boss ? 40 : 90;
                state = "stunned";
            }
            monster_take_damage(_attacker, dmg, target.x, target.y, 1.5, -1);
        }
        parry_burst((target.x + _attacker.x) / 2, (target.y + _attacker.y) / 2);
    } else {
        parry_burst(target.x, target.y);
    }

    target.stamina = min(target.stamina_max, target.stamina + 15);
    target.stamina_regen_timer = 0;
    target.invincible_timer = 20;
    target.parry_timer = 0;
    game_toast("PARRY!", c_lime);
}

function player_heal(_p, _amt) {
    if (!instance_exists(_p)) return;
    _p.hp = min(_p.max_health, _p.hp + _amt);
}

// =====================================
// SALVAR / RESTAURAR (entre fases e no checkpoint)
// =====================================

function player_stats_save(_player) {
    if (!instance_exists(_player)) return;
    global.player_data = {
        hp: _player.hp,
        shield: _player.shield,
        stamina: _player.stamina,
        coins: _player.coins,
        equipment: data_clone(_player.equipment),
        bag: data_clone(_player.bag),
        upgrades: data_clone(_player.upgrades),
        artifacts: data_clone(_player.artifacts)
    };
}

function player_stats_load(_player) {
    if (!instance_exists(_player)) return;
    if (!variable_global_exists("player_data")) return;
    if (is_undefined(global.player_data)) {
        player_recalc_stats(_player);
        return;
    }

    var data = global.player_data;

    with (_player) {
        coins = data[$ "coins"] ?? 0;

        equipment = array_create(6, "");
        var _eq = data[$ "equipment"];
        if (is_array(_eq)) for (var i = 0; i < min(6, array_length(_eq)); i++) equipment[i] = is_string(_eq[i]) ? _eq[i] : "";

        bag = array_create(BAG_SIZE, "");
        var _bag = data[$ "bag"];
        if (is_array(_bag)) for (var j = 0; j < min(BAG_SIZE, array_length(_bag)); j++) bag[j] = is_string(_bag[j]) ? _bag[j] : "";

        var _up = data[$ "upgrades"];
        upgrades = is_array(_up) ? data_clone(_up) : [];
        // armadura so no corpo: tira da mochila se veio de um save antigo
        for (var _b = 0; _b < BAG_SIZE; _b++) { var _bd = equip_get(bag[_b]); if (!is_undefined(_bd) && _bd.slot == 2) bag[_b] = ""; }
        var _ar = data[$ "artifacts"];
        artifacts = is_array(_ar) ? data_clone(_ar) : [];

        hp = max_health;
        player_recalc_stats(id);

        var _hp = data[$ "hp"] ?? -1;
        var _sh = data[$ "shield"] ?? -1;
        var _st = data[$ "stamina"] ?? -1;
        hp = (_hp < 0) ? max_health : clamp(_hp, 1, max_health);
        shield = (_sh < 0) ? shield_max : clamp(_sh, 0, shield_max);
        stamina = (_st < 0) ? stamina_max : clamp(_st, 0, stamina_max);
    }
}


// ==========================================
// ARMADURA: desgaste e reparo
// ==========================================
function armor_wear(_p) {
    var _id = _p.equipment[2];
    if (_id == "") return;
    var n = armor_dur(_id) - 1;
    if (n <= 0) {
        var d = equip_get(_id);
        _p.equipment[2] = "";
        player_recalc_stats(_p);
        game_toast(d.name + " broke! Find another", c_red);
        repeat (14) {
            var fx = instance_create_layer(_p.x, _p.y + 6, "instances", obj_pickup_fx);
            fx.image_blend = make_color_rgb(170, 170, 190);
            fx.speed = random_range(1, 3.5);
        }
    } else {
        _p.equipment[2] = armor_with_dur(_id, n);
    }
}

function armor_repair(_p) {
    if (_p.equipment[2] == "") return;
    _p.equipment[2] = item_base(_p.equipment[2]);
    game_toast("Armor repaired!", c_aqua);
}

/// Adrenaline: abaixo de 30% de vida, +50% de dano
function player_adren_mult(_p) { return (_p.adrenaline && _p.hp < _p.max_health * 0.3) ? 1.5 : 1; }

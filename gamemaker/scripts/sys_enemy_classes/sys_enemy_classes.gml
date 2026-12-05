/// @description Classes de inimigos, chefe e dano
//
// Comportamento em maquina de estados (conceito comum em roguelikes do GameMaker,
// ex.: "patrol -> chase -> attack" de Labyrinth_of_the_Lightless / Sara's Action RPG):
//   idle     -> anda devagar pela propria sala ate o jogador entrar
//   chase    -> persegue (ou mantem distancia, no caso do atirador)
//   windup   -> prepara o golpe (pisca vermelho = aviso para o jogador)
//   attack   -> golpe ativo: causa dano uma vez se o jogador estiver no alcance
//   recover  -> pausa curta depois do golpe
//   stunned  -> atordoado (parry)
// Cada monstro "mora" na sua sala do labirinto (como em Binding of Isaac):
// so acorda quando o jogador entra nela e nao sai perseguindo pelo mapa todo.

/// Configura um monstro. _class: "normal" | "ranged" | "defender" | "boss"
function enemy_class_setup(_m, _class) {
    with (_m) {
        enemy_class = _class;
        is_boss = (_class == "boss");

        var f = variable_global_exists("fase_atual") ? global.fase_atual : 1;
        // +5% vida e +3% dano por fase (acumulado, fases 1-19)
        var _fs = clamp(f, 1, 19) - 1;
        var hp_mult = power(1.05, _fs);
        var dmg_mult = power(1.03, _fs);

        attack_range = 30;
        attack_cooldown_max = 50;
        attack_windup = 22;
        attack_active = 8;
        attack_recover = 18;
        shoot_range = 0;
        shoot_cooldown_max = 0;
        projectile_speed = 3;
        preferred_dist = 0;
        flee_dist = 0;
        can_block = false;
        block_reduction = 0;
        block_cooldown_max = 0;
        block_duration = 0;
        block_chance = 0;
        image_xscale = 1;
        image_yscale = 1;
        tint = c_white;

        switch (_class) {
            case "ranged":
                max_health = 22;
                move_speed = 1.1;
                attack_damage = 6;
                shoot_range = 170;
                shoot_cooldown_max = 110;
                preferred_dist = 110;
                flee_dist = 60;
                attack_windup = 25;
                tint = make_color_rgb(210, 255, 210); // cor de leve
                break;

            // EATER: anda devagar, guarda distancia, agacha e cospe itens (todos refletiveis com parry)
            case "eater":
                max_health = 40;
                move_speed = 0.7;
                attack_damage = 7;
                shoot_range = 170;
                shoot_cooldown_max = 120;
                preferred_dist = 95;
                flee_dist = 50;
                attack_windup = 32;
                attack_recover = 26;
                projectile_speed = 2.4;
                sprite_index = spr_eater;
                mask_index = spr_monster;
                break;

            case "defender":
                max_health = 45;
                move_speed = 0.9;
                attack_damage = 12;
                attack_range = 34;
                attack_cooldown_max = 70;
                attack_windup = 28;
                can_block = true;
                block_reduction = 0.85;
                block_cooldown_max = 60;
                block_duration = 40;
                block_chance = 0.5;
                tint = make_color_rgb(210, 220, 255); // cor de leve
                break;

            case "boss":
                var boss_n = max(1, f div FASE_BOSS_A_CADA); // 1..4
                max_health = (boss_n >= 4) ? 1500 : 260 + 160 * (boss_n - 1);
                move_speed = 0.9 + 0.1 * boss_n;
                attack_damage = 14 + 4 * boss_n;
                attack_range = 46;
                attack_cooldown_max = 45;
                attack_windup = 30;
                attack_active = 10;
                attack_recover = 25;
                shoot_cooldown_max = 150 - 15 * boss_n;
                projectile_speed = 2.6;
                image_xscale = 2;   // hitbox; o desenho usa spr_boss no tamanho real
                image_yscale = 2;
                fade = 1;
                hidden = false;
                volley_left = 0;
                hp_mult = 1;
                dmg_mult = 1;
                switch (boss_n) {
                    case 1: tint = make_color_rgb(255, 140, 140); break;
                    case 2: tint = make_color_rgb(140, 220, 255); break;
                    case 3: tint = make_color_rgb(200, 140, 255); break;
                    default: tint = make_color_rgb(255, 210, 90); break;
                }
                boss_pattern = 0;
                boss_charge_timer = 0;
                boss_charge_dir = 0;
                break;

            default: // normal
                enemy_class = "normal";
                max_health = 30;
                move_speed = 1.4;
                attack_damage = 8;
                attack_range = 30;
                attack_cooldown_max = 55;
                break;
        }

        max_health = round(max_health * hp_mult);
        attack_damage = round(attack_damage * dmg_mult);
        hp = max_health;
        image_blend = tint;
    }
}

/// Dano no monstro. _attack_id evita acertar o mesmo golpe varias vezes (-1 = sempre acerta)
/// _reflect = true quando o dano vem de um projetil rebatido (unica coisa que fere o eater)
function monster_take_damage(_m, _dmg, _sx, _sy, _kb_mult, _attack_id, _reflect = false) {
    if (!instance_exists(_m)) return false;
    var _res = false;
    with (_m) {
        _res = monster_take_damage_self(_dmg, _sx, _sy, _kb_mult, _attack_id, _reflect);
    }
    return _res;
}

/// Mesma coisa, mas executado dentro do monstro (self)
function monster_take_damage_self(_dmg, _sx, _sy, _kb_mult, _attack_id, _reflect = false) {
    if (hp <= 0) return false;
    if (is_boss && hidden) return false; // chefe sumido
    if (is_boss && _reflect) _dmg = max(1, round(_dmg * BOSS_REFLECT_MULT)); // chefe resiste aos tiros rebatidos
    if (_attack_id != -1 && last_attack_id == _attack_id) return false;
    if (_attack_id != -1) last_attack_id = _attack_id;

    // EATER: imune a espada, flecha e espinhos. So morre com os proprios itens rebatidos
    if (enemy_class == "eater" && !_reflect) { eater_immune_fx(id); return false; }

    var dmg = _dmg;

    // Defensor bloqueando de frente
    if (blocking) {
        var from_dir = point_direction(x, y, _sx, _sy);
        if (abs(angle_difference(from_dir, face_dir)) < 80) {
            dmg = max(1, round(dmg * (1 - block_reduction)));
            repeat (4) {
                var fx = instance_create_layer(x, y, layer, obj_parry_fx);
                fx.image_blend = c_white;
                fx.speed = random_range(2, 4);
            }
        }
    }

    hp -= dmg;
    hit_flash_timer = 8;
    sfx_play(snd_enemy_damage);
    // golpe de espada acertou algo (nao toca o som da espada no ar)
    if (_attack_id != -1 && instance_exists(obj_player) && _attack_id == obj_player.attack_id) obj_player.swing_hit = true;
    dmg_popup = dmg;
    dmg_popup_timer = 30;

    var kb = is_boss ? 0.25 : 1;
    knockback_direction = point_direction(_sx, _sy, x, y);
    knockback_speed = 3.5 * _kb_mult * kb;
    knockback_timer = 8;

    // Golpe interrompe o preparo do ataque dos monstros comuns
    if (!is_boss && state == "windup") {
        state = "recover";
        state_timer = 20;
    }
    // Acertado no ar: cai
    if (state == "fly") {
        state = "recover";
        state_timer = 20;
    }

    // Acorda ao ser atingido
    awake = true;
    return true;
}

/// Monstro tenta acertar o jogador num cone a frente
function monster_melee_hit(_range, _cone) {
    if (!instance_exists(obj_player)) return;
    var p = obj_player;
    var d = point_distance(x, y, p.x, p.y);
    if (d > _range) return;
    var a = point_direction(x, y, p.x, p.y);
    if (abs(angle_difference(a, face_dir)) > _cone) return;
    player_take_damage(p, attack_damage, x, y, is_boss ? 2 : 1, id);
}

/// Atira um projetil (pode ser rebatido com parry)
/// _kind: "shot" = tiro normal, "bounce" = bola que quica pela sala e fica te acertando
// CORES DE ENERGIA: 0 azul = fraca (x0.7), 1 amarela = media (x1), 2 vermelha = forte (x1.4)
// inimigo normal: 1 cor fixa (pcol). chefe: todas as cores (sorteia a cada tiro)
function proj_color_icon(_c) { return [36, 43, 44][_c]; }
function proj_color_mult(_c) { return [0.7, 1, 1.4][_c]; }
#macro PARRY_DIM make_color_rgb(170, 170, 170) // tiro rebatido: o orbe fica levemente escuro
function proj_color_glow(_c) { return [make_color_rgb(102, 255, 227), make_color_rgb(255, 228, 120), make_color_rgb(255, 107, 151)][_c]; }
#macro BOSS_REFLECT_MULT 0.25

/// SOMBRA PIXELADA: elipse feita de linhas de 1 pixel do mundo (sem borrar), mesma escala da arte
function pshadow(_x, _y, _rx, _ry, _a = 0.3) {
    if (variable_global_exists("darkpass") && global.darkpass) return;
    var _cx = round(_x), _cy = round(_y), _h = max(1, round(_ry * 2)), _top = _cy - floor(_h / 2);
    draw_set_alpha(_a); draw_set_color(c_black);
    for (var _j = 0; _j < _h; _j++) {
        var _t = ((_j + 0.5) / _h) * 2 - 1, _w = max(1, round(_rx * sqrt(1 - _t * _t)));
        draw_rectangle(_cx - _w, _top + _j, _cx + _w - 1, _top + _j, false);
    }
    draw_set_alpha(1); draw_set_color(c_white);
}

/// Esfera de carga pixelada: quadradinhos de 1 pixel do mundo (mesma escala da arte),
/// borda escura, miolo claro
function pixel_orb(_x, _y, _r, _col) {
    var _cx = round(_x), _cy = round(_y), _R = max(1, _r), _R2 = _R * _R, _ri = ceil(_R);
    var _dk = merge_color(_col, c_black, 0.45), _lt = merge_color(_col, c_white, 0.55);
    for (var _dy = -_ri; _dy <= _ri; _dy++) for (var _dx = -_ri; _dx <= _ri; _dx++) {
        var _d2 = sqr(_dx + 0.5) + sqr(_dy + 0.5);
        if (_d2 > _R2) continue;
        draw_set_color((_d2 > sqr(_R - 1)) ? _dk : ((_d2 < _R2 * 0.2) ? _lt : _col));
        draw_rectangle(_cx + _dx, _cy + _dy, _cx + _dx, _cy + _dy, false);
    }
    draw_set_color(c_white);
}

function monster_shoot(_dir, _spd, _dmg, _kind = "shot") {
    var _c = is_boss ? irandom(2) : pcol;
    _dmg = max(1, round(_dmg * proj_color_mult(_c)));
    // som de tiro (menos no chefe); varios tiros juntos tocam uma vez so
    if (!is_boss && current_time - shot_snd_t > 60) { shot_snd_t = current_time; sfx_play(snd_enemy_shot); }
    var p = instance_create_layer(x, y, layer, obj_proj_parryable);
    p.icon = proj_color_icon(_c);
    p.glow = proj_color_glow(_c);
    if (is_boss) { p.gray = _c; p.glow = make_color_rgb(200, 200, 200); } // chefe: orbes em preto e branco
    p.dir = _dir;
    p.spd = _spd;
    p.damage = _dmg;
    p.parryable = true;
    p.owner = id;
    p.kind = _kind;
    p.room_cell = [home_cell[0], home_cell[1]];
    if (_kind == "item") {
        // item cuspido pelo eater: sai da boca e pode ser rebatido
        // icone = cor do eater (definida acima)
        p.x = x + ((image_xscale < 0) ? -8 : 8);
        p.y = y + 8;
        p.lifetime = 200;
    }
    if (_kind == "bounce") {
        p.lifetime = 420;
        p.spd = 2.6;
        p.image_blend = make_color_rgb(255, 120, 255);
    }
    return p;
}

/// Escolhe o proximo ataque do inimigo ranged
function ranged_pick_attack() {
    var _me = id;
    var _has_bounce = false;
    with (obj_proj_parryable) if (owner == _me && kind == "bounce") _has_bounce = true;
    // [nome, peso]
    var opts = [["shot", 35], ["spread", 25], ["fly", 20]];
    if (!_has_bounce) array_push(opts, ["bounce", 25]);
    var tot = 0;
    for (var i = 0; i < array_length(opts); i++) tot += opts[i][1];
    var r = random(tot);
    for (var j = 0; j < array_length(opts); j++) {
        if (r < opts[j][1]) return opts[j][0];
        r -= opts[j][1];
    }
    return "shot";
}

/// Limites de uma sala do labirinto [x1, y1, x2, y2]
function room_bounds(_cell, _pad) {
    var _rw = obj_roomcreate.width, _rh = obj_roomcreate.height;
    return [_cell[0] * _rw + _pad + 8, _cell[1] * _rh + _pad, (_cell[0] + 1) * _rw - _pad - 8, (_cell[1] + 1) * _rh - _pad - 16];
}

/// Solta os itens do monstro ao morrer
function monster_drop_loot() {
    var coins = is_boss ? irandom_range(15, 25) : (random(1) < 0.7 ? irandom_range(1, 4) : 0);
    repeat (coins) {
        var c = instance_create_layer(x + random_range(-12, 12), y + random_range(-12, 12), "instances2", obj_pickup);
        c.pickup_type = "coin";
    }
    if (is_boss || random(1) < 0.12) {
        var h = instance_create_layer(x + random_range(-10, 10), y + random_range(-10, 10), "instances2", obj_pickup);
        h.pickup_type = "heart";
    }
    if (is_boss) {
        equip_create_pickup(x, y + 8, equip_roll(6, -1));
        equip_create_pickup(x + 20, y + 8, equip_roll(3, -1));
        equip_create_pickup(x - 20, y + 8, random_potion());
    } else if (random(1) < ((enemy_class == "eater") ? 0.25 : 0.06)) {
        equip_create_pickup(x, y, equip_roll(0, -1));
    } else if (random(1) < 0.05) {
        equip_create_pickup(x, y, random_potion());
    }
}


// =====================================================
// EATER
// =====================================================
// icone (spr_icons) que o eater cospe: unico projetil dele (frame 36)
function eater_junk() {
    return [36];
}

/// "spray" = leque de 5 itens, "glob" = 1 item grande e pesado, "burst" = 3 itens seguidos
function eater_pick_attack() {
    return choose("spray", "spray", "glob", "burst");
}

/// Cospe itens no jogador (chamado dentro do monstro)
function eater_spit(_dir) {
    var d = attack_damage;
    switch (next_atk) {
        case "spray":
            for (var j = -2; j <= 2; j++) monster_shoot(_dir + j * 14 + random_range(-3, 3), projectile_speed + random_range(-0.3, 0.3), d, "item");
            break;
        case "glob":
            var b = monster_shoot(_dir, projectile_speed * 0.8, round(d * 2.2), "item");
            b.big = true;
            break;
        default:
            monster_shoot(_dir + random_range(-6, 6), projectile_speed + 0.8, d, "item");
    }
    spit_anim = 14;
    repeat (4) {
        var fx = instance_create_layer(x + ((image_xscale < 0) ? -8 : 8), y + 8, layer, obj_pickup_fx);
        fx.image_blend = make_color_rgb(255, 120, 170);
        fx.speed = random_range(1, 2.5);
    }
}


/// Eater acertado por espada/flecha: mostra IMUNE e, na primeira vez, a dica
function eater_immune_fx(_m) {
    with (_m) {
        if (dmg_popup_timer > 10 && is_string(dmg_popup)) return;
        dmg_popup = "IMMUNE";
        dmg_popup_timer = 30;
        hit_flash_timer = 0;
        repeat (5) {
            var fx = instance_create_layer(x + random_range(-6, 6), y + 14, layer, obj_parry_fx);
            fx.image_blend = c_ltgray;
            fx.speed = random_range(1.5, 3);
        }
    }
    if (!variable_global_exists("eater_hint") || !global.eater_hint) {
        global.eater_hint = true;
        game_toast("The Eater is immune! Deflect its shots with your sword", c_yellow);
    }
}

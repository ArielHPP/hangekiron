// Pausado (inventario, cartas, aviso de PARRY)
if (game_paused()) { image_speed = 0; exit; }
image_speed = 1;

// ==========================================
// MORTO / VITORIA: o jogador para
// ==========================================
if (dead || global.game_state == "dead" || global.game_state == "victory") {
    xspd = 0;
    yspd = 0;
    attacking = false;
    exit;
}

// ==========================================
// STATS UPDATE (dash e knockback com colisao)
// ==========================================
player_stats_update();
player_dash_input();

// Inventario [TAB] / [I]
if (keyboard_check_pressed(vk_tab) || keyboard_check_pressed(ord("I"))) { inventory_open(); exit; }

// Pocao rapida [Q]
if (keyboard_check_pressed(ord("Q"))) quick_potion(id);

// ESCUDO: segurar botao direito (precisa de escudo equipado)
if (mouse_check_button_pressed(mb_right)) {
    if (!player_has_shield(id)) game_toast("Equip a shield to block", c_ltgray);
    else { var _sb = tora_break_range(equipment[1]); tora_break_near(x, y + 7, (_sb > 0) ? _sb : 16, global.facing_dir); } // empurrao do escudo quebra toras
}
blocking = mouse_check_button(mb_right) && player_has_shield(id) && !player_has_aegis(id) && !dashing && !attacking; // aegis nao precisa do botao direito
// AEGIS: ciclo 5s ativo / 5s recarga
if (player_has_aegis(id)) aegis_t = (aegis_t + 1) mod (AEGIS_ON + AEGIS_CD); else aegis_t = 0;

// ==========================================
// MOVIMENTO com move_and_collide (desliza nas paredes, nao prende)
// ==========================================
var _horizontal = keyboard_check(ord("D")) - keyboard_check(ord("A"));
var _vertical = keyboard_check(ord("S")) - keyboard_check(ord("W"));

if (!dashing && knockback_timer <= 0) {
    var _ws = walkspd * ((buff_spd > 0) ? 1.4 : 1); // pocao de rapidez
    spdset = _ws;
    if (attacking) spdset = _ws * 0.6;
    if (blocking) spdset = _ws * 0.45;
    spd += (spdset - spd) / accel;

    var _diagonal = 1;
    if (abs(_horizontal) + abs(_vertical) == 2) _diagonal = 1.3;

    var _target_xspd = _horizontal * spd / _diagonal;
    var _target_yspd = _vertical * spd / _diagonal;

    xspd += (_target_xspd - xspd) / accel;
    yspd += (_target_yspd - yspd) / accel;

    if (_horizontal == 0 && abs(xspd) < 0.1) xspd = 0;
    if (_vertical == 0 && abs(yspd) < 0.1) yspd = 0;

    if (xspd != 0 || yspd != 0) {
        var _ox = x;
        var _oy = y;
        entity_move(xspd, yspd);
        // bateu na parede: zera a velocidade naquele eixo
        if (abs(x - _ox) < abs(xspd) * 0.25) xspd = 0;
        if (abs(y - _oy) < abs(yspd) * 0.25) yspd = 0;
    }
} else {
    xspd = 0;
    yspd = 0;
}

// ==========================================
// DIRECAO (Mouse)
// ==========================================
global.facing_dir = point_direction(x, y, mouse_x, mouse_y);

if (global.facing_dir < 45 || global.facing_dir > 315) player_direction = DIR_RIGHT;
else if (global.facing_dir < 225 && global.facing_dir > 135) player_direction = DIR_LEFT;
else if (global.facing_dir < 135 && global.facing_dir > 45) player_direction = DIR_UP;
else player_direction = DIR_DOWN;

look_right = (player_direction == DIR_RIGHT);
look_up = (player_direction == DIR_UP);
look_left = (player_direction == DIR_LEFT);
look_down = (player_direction == DIR_DOWN);

if (look_right) facing_side = 1;
else if (look_left) facing_side = -1;
else facing_side = 0;

// ==========================================
// SPRITE UPDATE
// ==========================================
if (look_right) {
    if (anim == "idle") { sprite_index = spr_chara_side; image_xscale = 1; }
    if (anim == "atk") { sprite_index = spr_chara_sideatk; image_xscale = 1; }
}
else if (look_left) {
    if (anim == "idle") { sprite_index = spr_chara_side; image_xscale = -1; }
    if (anim == "atk") { sprite_index = spr_chara_sideatk; image_xscale = -1; }
}
else if (look_up) {
    if (anim == "idle") { sprite_index = spr_chara_up; image_xscale = 1; }
    if (anim == "atk") { sprite_index = spr_chara_upatk; image_xscale = 1; }
}
else if (look_down) {
    if (anim == "idle") { sprite_index = spr_chara_down; image_xscale = 1; }
    if (anim == "atk") { sprite_index = spr_chara_downatk; image_xscale = 1; }
}

// Andando: 0,5s intermediario 1 -> 0,5s normal -> 0,5s intermediario 2 -> 0,5s normal (120 frames)
// Lados: so 1 intermediario (o 2o e igual ao parado): 0,5s intermediario 1 <-> 0,5s normal (60 frames)
// O ataque ignora o andar: enquanto ataca, o ciclo para e recomeca depois
walk_up = false;
if (anim == "atk") walk_t = 0;
else {
    if ((xspd != 0 || yspd != 0) && !dead) {
        walk_t++;
        var _side = (sprite_index == spr_chara_side);
        var _wt = walk_t mod (_side ? 60 : 120);
        var _ws = (sprite_index == spr_chara_up) ? spr_chara_up_walk : ((sprite_index == spr_chara_down) ? spr_chara_down_walk : spr_chara_side_walk);
        if (_wt < 30) { sprite_index = _ws; image_index = 0; walk_up = true; }
        else if (!_side && _wt >= 60 && _wt < 90) { sprite_index = _ws; image_index = 1; walk_up = true; }
        else image_index = 0;
        image_speed = 0;
    } else walk_t = 0;
}

// ==========================================
// ATAQUE (Clique Esquerdo)
//  - Espada: golpe com animacao
//  - Arco: atira flecha (sem animacao, o arco segue o mouse)
//  - Atacar abre a janela de PARRY (rebate golpe ou tiro inimigo)
// ==========================================
var _w = player_weapon(id);
if (!is_undefined(_w) && _w.wtype == "bow") {
    var _want = mouse_check_button_pressed(mb_left) || mouse_check_button(mb_left);
    if (_want && bow_cd <= 0 && !dashing && !blocking) {
        var _n = _w.multishot;
        var _spread = (_n > 1) ? 12 : 0;
        for (var k = 0; k < _n; k++) {
            var _a = instance_create_layer(x + lengthdir_x(8, global.facing_dir), y + 7 + lengthdir_y(8, global.facing_dir), "instances", obj_arrow);
            _a.dir = global.facing_dir + (k - (_n - 1) / 2) * _spread;
            _a.spd = _w.arrow_spd;
            _a.damage = player_arrow_damage(id);
            _a.pierce = _w.pierce;
            _a.burn = (_w.special == "burn");
        }
        bow_cd = round(_w.fire_cd / attack_speed_mult);
        bow_kick = 4;
        parry_timer = parry_window;
    }
}
else if (mouse_check_button_pressed(mb_left) && !attacking && !dashing && !blocking) {
    parry_timer = parry_window;
    if (!is_undefined(_w)) {
        attacking = true;
        attack_progress = 0;
        attack_id++;
        swing_hit = false;     // som: acertou algo neste golpe?
        swing_checked = false;
        attack_start_angle = global.facing_dir + 115;
        attack_dir = global.facing_dir;
        image_index = 0;
        anim = "atk";
        walk_up = false;
        // troca ja para o sprite de ataque (nao herda o quadro do andar)
        if (sprite_index == spr_chara_side_walk || sprite_index == spr_chara_side) sprite_index = spr_chara_sideatk;
        else if (sprite_index == spr_chara_up_walk || sprite_index == spr_chara_up) sprite_index = spr_chara_upatk;
        else if (sprite_index == spr_chara_down_walk || sprite_index == spr_chara_down) sprite_index = spr_chara_downatk;
        hit_window_done = false;
    }
}

if (attacking) {
    attack_progress += (attack_duration + 0.1 - attack_progress) / (4 / attack_speed_mult);

    // Janela de acerto: do comeco ate 70% do golpe
    if (!hit_window_done && attack_progress >= attack_duration * 0.15) {
        var _range = 34;
        var _cone = 80;
        var _me = id;
        var _dmg_base = player_melee_damage(_me);
        var _aid = attack_id;
        var _dir_atk = attack_dir;

        with (obj_monster) {
            var _reach = _range + (is_boss ? 34 : 0);
            var _ty = y + 4 * image_yscale;
            if (point_distance(_me.x, _me.y, x, _ty) <= _reach) {
                var _ang = point_direction(_me.x, _me.y, x, _ty);
                if (abs(angle_difference(_ang, _dir_atk)) <= _cone || point_distance(_me.x, _me.y, x, _ty) < 14) {
                    if (monster_take_damage(id, _dmg_base, _me.x, _me.y, 1, _aid)) {
                        // efeitos das armas especiais
                        if (_me.burn_damage > 0) { burn_damage = _me.burn_damage * 3; burn_timer = _me.burn_time; }
                        if (_me.freeze_chance > 0 && random(1) < _me.freeze_chance) { stun_timer = _me.freeze_time; state = "stunned"; }
                        if (_me.lifesteal > 0) player_heal(_me, _dmg_base * _me.lifesteal);
                    }
                }
            }
        }

        // O golpe de espada tambem rebate projeteis
        with (obj_proj_parryable) {
            if (!parried && parryable && point_distance(_me.x, _me.y + 7, x, y) < 30) {
                parried = true;
                sfx_play(snd_eater_ricochet); // som de ricochete ao rebater qualquer tiro de inimigo
                if (kind != "item") kind = "shot";
                dir = instance_exists(owner) ? point_direction(x, y, owner.x, owner.y) : dir + 180;
                spd = max(spd, 3) * 1.6;
                damage = damage * 2 + _me.parry_damage_bonus;
                if (_me.perfect_parry_enabled && instance_exists(owner) && !owner.is_boss) damage = 9999;
                image_blend = PARRY_DIM;
                lifetime = min(lifetime, 140);
                if (kind == "item" && instance_exists(owner) && owner.enemy_class == "eater") { homing = true; lifetime = 300; spd = max(spd, 4.5); }
                parry_burst(x, y, glow);
            }
        }

        // Espada quebra toras (alcance depende da espada)
        if (tora_aid != _aid) {
            tora_aid = _aid;
            var _br = tora_break_range(equipment[0]); if (_br <= 0) _br = 30;
            if (tora_break_near(x, y + 7, _br, _dir_atk)) swing_hit = true;
        }
        // Mimicos (baus que mordem) tambem levam dano
        with (obj_chest) {
            if (mimic_awake && !gone && point_distance(_me.x, _me.y, x, y) <= _range) {
                if (last_attack_id != _aid) {
                    last_attack_id = _aid;
                    _me.swing_hit = true;
                    chest_hit(_dmg_base);
                }
            }
        }

        // primeira checagem do golpe sem acertar nada: som da espada no ar
        if (!swing_checked) { swing_checked = true; if (!swing_hit) sfx_play(snd_sword1); }
        if (attack_progress >= attack_duration * 0.7) hit_window_done = true;
    }

    if (attack_progress > attack_duration) {
        attacking = false;
        attack_progress = 0;
    }
}

// ==========================================
// SOMBRAS DAS SALAS / CAMERA
// ==========================================
with (obj_roomshadow) { myalpha = 1; }
var o = instance_place(x, y, obj_roomshadow);
if (o != noone) o.myalpha = 0;
if (instance_exists(obj_cam)) obj_cam.follow = id;   // sala dobrada: a camera segue o jogador (limitada a sala no obj_cam)

// ==========================================
// VISUAL DE DANO (pisca)
// ==========================================
if (invincible_timer > 0 && hit_flash_timer > 0) {
    image_alpha = ((hit_flash_timer div 2) mod 2 == 0) ? 0.4 : 1;
    image_blend = c_red;
} else if (dashing) {
    image_alpha = 0.7;
    image_blend = c_white;
} else {
    image_alpha = 1;
    image_blend = c_white;
}

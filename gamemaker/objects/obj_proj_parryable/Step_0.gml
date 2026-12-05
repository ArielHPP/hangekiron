// Para tudo quando o jogo nao esta rolando
if (game_paused()) { image_speed = 0; exit; }
image_speed = 0.3;
if (global.game_state == "dead" || global.game_state == "victory") exit;

// Item rebatido persegue o eater que cuspiu (atravessa paredes para sempre voltar)
if (homing) {
    if (instance_exists(owner) && owner.hp > 0) dir = point_direction(x, y, owner.x, owner.y + 12);
    else homing = false;
}

var _ox = x, _oy = y;
x += lengthdir_x(spd, dir);
y += lengthdir_y(spd, dir);
image_angle = dir;
if (hit_cd > 0) hit_cd--;

lifetime--;
if (lifetime <= 0) { instance_destroy(); exit; }

// Rastro
if (kind != "item") trail_timer++;
if (trail_timer >= 3) {
    trail_timer = 0;
    var t = instance_create_layer(x, y, layer, obj_proj_trail);
    t.image_angle = dir;
    t.image_xscale = image_xscale;
    t.image_yscale = image_yscale;
    t.image_blend = image_blend;
}

var _cols = game_colliders();
if (kind == "bounce") {
    // Quica nas paredes e nas bordas da sala
    var _b = room_bounds(room_cell, 18);
    var _hx = place_meeting(x, _oy, _cols) || x < _b[0] || x > _b[2];
    var _hy = place_meeting(_ox, y, _cols) || y < _b[1] || y > _b[3] + 16;
    if (_hx || _hy) {
        x = _ox; y = _oy;
        var _dx = lengthdir_x(1, dir), _dy = lengthdir_y(1, dir);
        if (_hx) _dx = -_dx;
        if (_hy) _dy = -_dy;
        dir = point_direction(0, 0, _dx, _dy) + random_range(-6, 6);
    }
} else if (!homing && place_meeting(x, y, _cols)) {
    instance_destroy();
    exit;
}

// ==========================================
// JOGADOR
// ==========================================
var _p = instance_exists(obj_player) ? obj_player : noone;
if (_p == noone || _p.dead) exit;
var _pd = point_distance(x, y, _p.x, _p.y + 4);

// AEGIS ativo: rebate tudo que chega perto, sem apertar nada
var _aeg = player_aegis_on(_p) && _pd < 22;
// ENERGIA: caixa do tamanho do sprite (meio lado 7,5; item grande 15) contra a caixa do jogador.
// Testa tambem o meio do caminho para nao atravessar
var _h = big ? 15 : 7.5;
var _mx = (x + _ox) / 2, _my = (y + _oy) / 2;
var _touch = (x + _h > _p.bbox_left && x - _h < _p.bbox_right && y + _h > _p.bbox_top && y - _h < _p.bbox_bottom)
          || (_mx + _h > _p.bbox_left && _mx - _h < _p.bbox_right && _my + _h > _p.bbox_top && _my - _h < _p.bbox_bottom);
if (!parried && (_aeg || (hit_cd <= 0 && _touch))) {
    // Primeira vez: pausa e mostra PARRY!
    if (parry_tutorial_try(noone, id)) exit;

    // PARRY (atacou na hora) ou escudo magico levantado
    if (_aeg || (_p.parry_timer > 0 && parryable) || (_p.blocking && random(1) < _p.reflect_chance)) {
        parried = true;
        sfx_play(snd_eater_ricochet); // som de ricochete ao rebater qualquer tiro de inimigo
        if (kind != "item") kind = "shot";
        if (instance_exists(owner)) dir = point_direction(x, y, owner.x, owner.y);
        else dir += 180;
        spd = max(spd, 3) * 1.6;
        damage = damage * 2 + _p.parry_damage_bonus;
        if (_p.perfect_parry_enabled && instance_exists(owner) && !owner.is_boss) damage = 9999;
        image_blend = PARRY_DIM;
        lifetime = min(lifetime, 140);
        // item do eater rebatido volta direto para ele
        if (kind == "item" && instance_exists(owner) && owner.enemy_class == "eater") { homing = true; lifetime = 300; spd = max(spd, 4.5); }
        parry_burst(x, y, glow);
        _p.stamina = min(_p.stamina_max, _p.stamina + 10);
        _p.parry_timer = 0;
        exit;
    }

    player_take_damage(_p, damage, x, y, 0.6, noone);
    if (kind == "bounce") { hit_cd = 40; exit; }   // continua quicando e te acertando
    instance_destroy();
    exit;
}

// Aviso de PARRY tambem quando o tiro esta chegando
if (!parried && kind != "bounce" && !global.parry_learned && _pd < 26
    && abs(angle_difference(dir, point_direction(x, y, _p.x, _p.y + 4))) < 40) {
    if (parry_tutorial_try(noone, id)) exit;
}

// ==========================================
// PROJETIL REBATIDO acerta monstros
// ==========================================
if (parried) {
    var _hit = noone;
    if (homing) {
        if (point_distance(x, y, owner.x, owner.y + 12) < 14) _hit = owner;
    } else {
        with (obj_monster) {
            var _r = is_boss ? 46 : 18;
            if (point_distance(x, y + 4 * image_yscale, other.x, other.y) < _r) { _hit = id; break; }
        }
    }
    if (_hit != noone) {
        // o proprio item derrota o eater que cuspiu
        var _d = (_hit == owner && _hit.enemy_class == "eater") ? _hit.hp : damage;
        monster_take_damage(_hit, _d, x, y, 1, -1, true);
        if (instance_exists(_hit) && _hit.enemy_class == "eater") global.screen_shake = 5;
        instance_destroy();
        exit;
    }
}

if (game_paused()) exit;

if (stuck) {
    stuck_timer--;
    image_alpha = clamp(stuck_timer / 30, 0, 1);
    if (stuck_timer <= 0) instance_destroy();
    exit;
}

lifetime--;
if (lifetime <= 0) { instance_destroy(); exit; }
// arco flamejante: rastro de fogo (particula do artista)
if (burn && (lifetime mod 3) == 0) {
    var _ff = instance_create_layer(x - lengthdir_x(8, dir), y - lengthdir_y(8, dir), layer, obj_pickup_fx);
    _ff.sprite_index = spr_part_fire; _ff.image_blend = c_white;
    _ff.speed = random_range(0.3, 0.8); _ff.direction = 90 + random_range(-30, 30); _ff.lifetime = 16;
}

var _cols = game_colliders();
var _steps = ceil(spd / 2);
var _sx = lengthdir_x(spd, dir) / _steps;
var _sy = lengthdir_y(spd, dir) / _steps;
var _p = instance_exists(obj_player) ? obj_player : noone;

repeat (_steps) {
    x += _sx;
    y += _sy;

    // Flecha quebra tora (fora da loja)
    if (!global.in_shop) {
        var _tr = collision_rectangle(x - 8, y - 8, x + 8, y + 8, obj_tora, false, true);
        if (_tr != noone) { tora_break(_tr); instance_destroy(); exit; }
    }
    // Parede: a flecha fica cravada
    if (place_meeting(x, y, _cols)) {
        x -= _sx;
        y -= _sy;
        stuck = true;
        stuck_timer = 40;
        exit;
    }

    // Monstro
    var _hit = noone;
    var _hits = hits;
    with (obj_monster) {
        var _r = is_boss ? 42 : 14;
        if (!array_contains(_hits, id) && point_distance(x, y + 4 * image_yscale, other.x, other.y) < _r) { _hit = id; break; }
    }
    if (_hit != noone && _hit.enemy_class == "eater") {
        // eater e imune: a flecha quebra nele
        eater_immune_fx(_hit);
        instance_destroy();
        exit;
    }
    if (_hit != noone) {
        if (monster_take_damage(_hit, damage, x - _sx * 4, y - _sy * 4, 0.6, -1)) sfx_play(snd_arrow);
        array_push(hits, _hit);
        if (burn && _p != noone && _p.burn_damage > 0) { _hit.burn_damage = _p.burn_damage * 3; _hit.burn_timer = _p.burn_time; }
        if (_p != noone && _p.lifesteal > 0) player_heal(_p, damage * _p.lifesteal * 0.5);
        if (!pierce) { instance_destroy(); exit; }
    }

    // Mimico
    var _chest = instance_place(x, y, obj_chest);
    if (_chest != noone && _chest.mimic_awake && !_chest.gone) {
        with (_chest) chest_hit(other.damage);
        instance_destroy();
        exit;
    }

    // Flecha rebate tiro inimigo
    var _pr = instance_place(x, y, obj_proj_parryable);
    if (_pr != noone && !_pr.parried) {
        parry_burst(_pr.x, _pr.y);
        instance_destroy(_pr);
        instance_destroy();
        exit;
    }
}

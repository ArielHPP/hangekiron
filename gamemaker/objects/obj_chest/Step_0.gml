if (game_paused()) exit;
if (hit_flash_timer > 0) hit_flash_timer--;
// ==========================================
// ANIMACAO (spr_chest: 0 fechado ... 4 aberto)
// tremida de antecipacao -> tampa abre quadro a quadro com estica/achata
// -> itens saltam -> balanco elastico
// ==========================================
if (glow > 0) glow--;
if (hop > 0) hop--;
if (anim == "opening") {
    anim_t++;
    var t = anim_t;
    if (t < 14) {
        var k = t / 14;
        image_index = 0;
        shake = ((t mod 4 < 2) ? 1 : -1) * ceil(k * 2);
        sx = 1 + 0.14 * k;
        sy = 1 - 0.14 * k;
        sv = 0;
    } else {
        shake = 0;
        if (t == 14) {
            image_index = 1;
            sx = 0.84; sy = 1.24;
            repeat (5) {
                var fx0 = instance_create_layer(x + random_range(-5, 5), y - 2, layer, obj_loot_particle);
                fx0.speed = random_range(0.5, 1.5);
            }
        }
        if (t == 17) image_index = 2;
        if (t == 20) { image_index = 3; glow = 50; chest_release(); global.screen_shake = max(global.screen_shake, 2); }
        if (t == 24) image_index = 4;
        // mola: volta para o tamanho normal balancando
        sv += (1 - sy) * 0.35;
        sv *= 0.72;
        sy += sv;
        sx = 2 - sy;
        if (t > 50) { anim = "open"; sx = 1; sy = 1; image_index = 4; }
    }
    exit;
}
if (anim == "open") { image_index = 4; exit; }

// Fechado: de vez em quando da um pulinho; com o jogador perto, a tampa espia (frame 1)
if (!mimic_awake) {
    var _pp = instance_exists(obj_player) ? obj_player : noone;
    var _near = (_pp != noone && !_pp.dead && point_distance(x, y, _pp.x, _pp.y) < 64);
    if (tease > 0) { tease--; image_index = (tease > 3) ? 1 : 0; } else image_index = 0;
    sv += (1 - sy) * 0.3;
    sv *= 0.75;
    sy += sv;
    sx = 2 - sy;
    idle_t--;
    if (idle_t <= 0) {
        idle_t = _near ? irandom_range(50, 90) : irandom_range(150, 280);
        hop = 10;
        sy = 0.85;
        if (_near) tease = 10;
    }
}

if (opened) exit;

var _p = instance_exists(obj_player) ? obj_player : noone;
if (_p != noone && _p.dead) _p = noone;

// ==========================================
// MIMICO acordado
// ==========================================
if (mimic_awake) {
    // revelando: tampa levanta (0 -> 1 -> 2) e da a mordida forte
    if (anim == "reveal") {
        anim_t++;
        var t = anim_t;
        shake = (t < 6) ? ((t mod 2 == 1) ? 1 : -1) : 0;
        if (t == 1) image_index = 0;
        if (t == 6) { image_index = 1; sx = 0.85; sy = 1.25; }
        if (t == 12) {
            image_index = 2;
            sx = 1.25; sy = 0.8;
            game_toast("It is a MIMIC! Attack it!", c_red);
            global.screen_shake = max(global.screen_shake, 5);
            if (_p != noone && point_distance(x, y, _p.x, _p.y) < 48) {
                _p.invincible_timer = 0;
                player_take_damage(_p, MIMIC_BITE, x, y, 1.2, noone);
            }
            bite_cd = 50;
        }
        sv += (1 - sy) * 0.3; sv *= 0.75; sy += sv; sx = 2 - sy;
        if (t > 24) anim = "mimic";
        exit;
    }

    // mastiga (2-3), persegue com pulinhos e da +1 de dano a cada mordida ate ser derrotado
    chomp++;
    image_index = 2 + ((chomp div 6) mod 2);
    sv += (1 - sy) * 0.3; sv *= 0.75; sy += sv; sx = 2 - sy;
    if (bite_cd > 0) bite_cd--;
    if (_p == noone) exit;
    var _d = point_direction(x, y, _p.x, _p.y);
    var _dist = point_distance(x, y, _p.x, _p.y + 7);
    mimic_jump--;
    if (mimic_jump <= 0) {
        mimic_jump = 22;
        sfx_play(snd_mimic_jump); // som do pulo do mimico
        hop = 14;
        sy = 0.78;
        if (_dist > 14) {
            var _st = min(16, _dist - 10);
            entity_move(lengthdir_x(_st, _d), lengthdir_y(_st, _d));
        }
    }
    if (_dist < 22 && bite_cd <= 0) {
        bite_cd = 40;
        _p.invincible_timer = 0;
        player_take_damage(_p, MIMIC_CHEW, x, y, 0.3, noone);
    }
    exit;
}

// ==========================================
// BAU NORMAL: abre com E ou J
// ==========================================
show_prompt = false;
if (_p != noone && point_distance(x, y, _p.x, _p.y) < 28) {
    show_prompt = true;
    if (keyboard_check_pressed(ord("E"))) {
        open_chest();
    }
}

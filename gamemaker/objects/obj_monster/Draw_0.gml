// ==========================================
// CHEFE: spr_boss no tamanho real, meio transparente e com distorcao
// (faixas de 2px deslocadas em onda)
// ==========================================
if (is_boss) {
    if (fade <= 0) exit;
    var _bs = spr_boss;
    // piscada branca: neblina branca por cima do desenho original (sem sprite extra)
    if (hit_flash_timer > 0) gpu_set_fog(true, make_color_rgb(255, 255, 235), 0, 0);
    var _bw = sprite_get_width(_bs), _bh = sprite_get_height(_bs);
    var _bxo = (state == "windup" || state == "boss_cast") ? random_range(-1, 1) : 0;
    var _x0 = round(x + _bxo - sprite_get_xoffset(_bs));
    var _y0 = round(y - sprite_get_yoffset(_bs) + sin(current_time / 500) * 3);
    var _amp = (state == "boss_vanish" || state == "boss_appear") ? 6 : 2;
    draw_set_alpha(0.25);
    draw_set_color(c_black);
    pshadow(x, _y0 + _bh - 6, 30, 6, 0.25);
    draw_set_alpha(1);
    var _flip = (image_xscale < 0);
    for (var _r = 0; _r < _bh; _r += 2) {
        var _off = round(sin(current_time / 160 + _r * 0.18) * _amp);
        if (_flip) draw_sprite_part_ext(_bs, 0, 0, _r, _bw, 2, _x0 + _bw + _off, _y0 + _r, -1, 1, c_white, 0.72 * fade);
        else draw_sprite_part_ext(_bs, 0, 0, _r, _bw, 2, _x0 + _off, _y0 + _r, 1, 1, c_white, 0.72 * fade);
    }
    gpu_set_fog(false, c_white, 0, 0);
    if (state == "windup" && (current_time div 80) mod 2 == 0) {
        draw_set_alpha(0.25); draw_set_color(c_red); draw_circle(x, y + 20, 40, false); draw_set_alpha(1);
    }
    if (state == "attack") {
        var _sf = (1 - state_timer / max(1, attack_active)) * 8;
        draw_sprite_ext(spr_slash, _sf, x, y + 24, 2.5, 2.5, face_dir, c_red, 0.9);
    }
    if (dmg_popup_timer > 0) wtext(string(dmg_popup), x, _y0 - 6 - (30 - dmg_popup_timer) * 0.5, c_yellow);
    draw_set_color(c_white);
    exit;
}

// ==========================================
// EATER: usa os proprios sprites
//  frame 0 = parado / andando, 1 = cuspindo, 2 = agachado (preparando)
// ==========================================
if (enemy_class == "eater") {
    var _f = 0, _exo = 0, _ecol = c_white;
    var _moving = abs(x - prev_x) + abs(y - prev_y) > 0.1;
    // preparando: treme parado e so abre a boca (frame 1) no fim, quando o poder sai
    if (state == "windup") {
        _f = (state_timer < 10) ? 1 : 0;
        _exo = random_range(-1, 1);
        if (state_timer < 10 && (current_time div 80) mod 2 == 0) _ecol = make_color_rgb(255, 150, 150);
    }
    else if (spit_anim > 0) _f = 1;
    else {
        // andando: sprite 1 (quadro 0) e sprite 2 (quadro 2), trocando a cada 0,5s (30 frames)
        move_hold = _moving ? 15 : max(0, move_hold - 1); // paradinhas curtas nao reiniciam o passo
        if (move_hold > 0) { walk_t++; _f = ((walk_t mod 60) < 30) ? 0 : 2; } else walk_t = 0;
    }
    if (state == "stunned") _ecol = merge_color(c_white, c_yellow, 0.5);
    if (burn_timer > 0) _ecol = ((current_time div 120) mod 2 == 0) ? make_color_rgb(255, 90, 70) : make_color_rgb(255, 130, 90);
    if (hit_flash_timer > 0) _ecol = make_color_rgb(255, 120, 120);
    prev_x = x;
    prev_y = y;

    draw_set_alpha(0.3);
    draw_set_color(c_black);
    pshadow(x, y + 22, 14, 3, 0.3);
    draw_set_alpha(1);
    // o sprite olha para a esquerda: vira quando o jogador esta a direita
    var _xs = (lengthdir_x(1, face_dir) > 0) ? -1 : 1;
    draw_sprite_ext(spr_eater, _f, round(x + _exo), round(y), _xs, 1, 0, _ecol, 1);

    if (hp < max_health) {
        var _ew = 22, _ey = round(y - 14);
        draw_set_color(c_black);
        draw_rectangle(x - _ew / 2 - 1, _ey - 1, x + _ew / 2 + 1, _ey + 2, false);
        draw_set_color(c_red);
        draw_rectangle(x - _ew / 2, _ey, x - _ew / 2 + _ew * clamp(hp / max_health, 0, 1), _ey + 1, false);
    }
    if (dmg_popup_timer > 0) wtext(string(dmg_popup), x, y - 20 - (30 - dmg_popup_timer) * 0.5, c_yellow);
    draw_set_color(c_white);
    exit;
}

// Corpo (branco quando leva dano)
// andando: alterna os 2 quadros de spr_monster_walk; parado/atacando: spr_monster
// walk_hold segura a animacao em paradinhas curtas (senao o passo reinicia e as pernas batem rapido)
var _moved = (abs(x - prev_x) + abs(y - prev_y) > 0.1) && (state == "chase" || state == "idle" || state == "reposition" || state == "flee");
if (_moved) walk_hold = 20; else if (walk_hold > 0) walk_hold--;
var _walking = (walk_hold > 0);
prev_x = x;
prev_y = y;
var _spr = (hit_flash_timer > 0) ? spr_monster_white : spr_monster;
var _wf = 0;
// ciclo andando: 0,5s passo 1 -> 0,5s normal -> 0,5s passo 2 -> 0,5s normal (4 x 30 frames)
var _wstep = false;
if (!_walking) walk_t = 0;
if (_walking) {
    walk_t++;
    var _t = walk_t mod 120;
    if (_t < 30) { _wf = 0; _wstep = true; }
    else if (_t >= 60 && _t < 90) { _wf = 1; _wstep = true; }
    if (_wstep) _spr = spr_monster_walk;
}
var _col = tint;
var _xo = 0;

// Aviso de ataque: pisca vermelho e treme
if (state == "windup" || state == "boss_cast" || state == "boss_charge_windup") {
    if ((current_time div 80) mod 2 == 0) _col = c_red;
    _xo = random_range(-1, 1);
}
if (state == "stunned") _col = merge_color(tint, c_yellow, 0.5);
// queimando: fica vermelho (pisca de leve entre dois vermelhos)
if (burn_timer > 0) _col = ((current_time div 120) mod 2 == 0) ? make_color_rgb(255, 90, 70) : make_color_rgb(255, 130, 90);
if (hit_flash_timer > 0) _col = c_white;

// Sombra pixelada (sempre; menor quando esta voando)
pshadow(x, y + 22 * image_yscale, (hover > 0) ? 9 - min(3, hover / 6) : 9, (hover > 0) ? 2 : 2.5, (hover > 0) ? 0.35 : 0.3);
// andando e levando dano: neblina branca no desenho de andar (spr_monster_white ja e o branco do parado)
var _wfog = (_wstep && hit_flash_timer > 0);
if (_wfog) gpu_set_fog(true, make_color_rgb(255, 255, 235), 0, 0);
draw_sprite_ext(_spr, _wstep ? _wf : 0, x + _xo, y - hover, image_xscale, image_yscale, 0, _col, image_alpha);
if (_wfog) gpu_set_fog(false, c_white, 0, 0);

// Carregando o tiro (ranged): esfera pixelada da cor da energia que vai sair
if (state == "windup" && enemy_class == "ranged") {
    pixel_orb(x + lengthdir_x(8, face_dir), y + 4 + lengthdir_y(8, face_dir), 1.5 + (attack_windup - state_timer) / 8, proj_color_glow(pcol));
}

// Escudo levantado (defensor)
if (blocking) {
    // arte do escudo (curva virada para baixo = 270): gira para a direcao da defesa
    var _bx = x + lengthdir_x(12, face_dir);
    var _by = y + 14 + lengthdir_y(12, face_dir);
    draw_sprite_ext(spr_enemy_shield, 0, round(_bx), round(_by), 1, 1, face_dir + 90, c_white, 1);
}

// Golpe (usa o sprite de corte)
if (state == "attack") {
    var _f = (1 - state_timer / max(1, attack_active)) * (sprite_get_number(spr_slash) - 1);
    var _s = is_boss ? 2 : 1.2;
    draw_sprite_ext(spr_slash, _f, x, y + 12 * image_yscale, _s, _s, face_dir, c_red, 0.9);
}

// Linha de aviso da investida do chefe
if (state == "boss_charge_windup") {
    draw_set_color(c_red);
    draw_set_alpha(0.4);
    draw_line_width(x, y + 16, x + lengthdir_x(140, boss_charge_dir), y + 16 + lengthdir_y(140, boss_charge_dir), 6);
    draw_set_alpha(1);
}

// Barra de vida pequena (monstros comuns, depois de levar dano)
if (!is_boss && hp < max_health) {
    var _w = 18;
    var _yy = y + 2;
    draw_set_color(c_black);
    draw_rectangle(x - _w / 2 - 1, _yy - 1, x + _w / 2 + 1, _yy + 2, false);
    draw_set_color(c_red);
    draw_rectangle(x - _w / 2, _yy, x - _w / 2 + _w * clamp(hp / max_health, 0, 1), _yy + 1, false);
}

// Numero de dano (desenhado nitido pela HUD)
if (dmg_popup_timer > 0) wtext(string(dmg_popup), x, y - 8 - (30 - dmg_popup_timer) * 0.5, c_yellow);
draw_set_color(c_white);

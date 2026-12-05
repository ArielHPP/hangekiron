// =====================================================
// HUD (GUI 832x480 = 2x a camera)
// Fonte pixel (born2bsporty) com escala inteira: nada fica borrado.
// =====================================================
if (room != Room1 || !instance_exists(obj_player)) {
    window_set_cursor(cr_default);
    global.world_texts = [];
    exit;
}
game_ensure_globals();
window_set_cursor(cr_none);

// SALA DO CHEFE: a tela toda ondula de leve e fica mais escura
if (fase_is_boss(global.fase_atual) && !global.in_shop && surface_exists(application_surface)) {
    var _sw = surface_get_width(application_surface), _sh = surface_get_height(application_surface);
    var _gw = display_get_gui_width(), _gh = display_get_gui_height();
    var _kx = _gw / _sw, _ky = _gh / _sh;
    var _st = 2;
    for (var _wy = 0; _wy < _sh; _wy += _st) {
        var _woff = round(sin(current_time / 400 + _wy / 20)) * _kx;
        draw_surface_part_ext(application_surface, 0, _wy, _sw, _st, _woff, _wy * _ky, _kx, _ky, c_white, 1);
    }
    draw_set_alpha(0.28);
    draw_set_color(make_color_rgb(20, 16, 30));
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

dark_draw_gui(display_get_gui_width(), display_get_gui_height()); // escuridao do chefe

var S = hud_scale;
display_set_gui_size(global.cam_width * S, global.cam_heigth * S);
var gw = display_get_gui_width();
var gh = display_get_gui_height();
var p = obj_player;
ui_set_font();
draw_set_halign(fa_left);
draw_set_valign(fa_top);

// ---------- Textos do mundo (baus, itens, loja, dano) ----------
var _vx = camera_get_view_x(view_camera[0]);
var _vy = camera_get_view_y(view_camera[0]);
for (var w = 0; w < array_length(global.world_texts); w++) {
    var t = global.world_texts[w];
    ui_text((t[1] - _vx) * S, (t[2] - _vy) * S, t[0], t[3], 1, fa_center);
}
global.world_texts = [];

// Daqui pra baixo (HUD) usa a fonte TerrabloX
global.ui_font_file = FONT_HUD;

// Flash do parry
if (global.parry_flash > 0) {
    draw_set_alpha(global.parry_flash / 20);
    draw_set_color(make_color_rgb(200, 255, 200));
    draw_rectangle(0, 0, gw, gh, false);
    draw_set_alpha(1);
}

// Barra generica
var _bar = function(_x, _y, _w, _h, _pct, _c1, _c2) {
    draw_set_color(c_black);
    draw_rectangle(_x - 2, _y - 2, _x + _w + 2, _y + _h + 2, false);
    draw_set_color(make_color_rgb(42, 40, 48));
    draw_rectangle(_x, _y, _x + _w, _y + _h, false);
    if (_pct > 0) {
        var _fw = round(_w * clamp(_pct, 0, 1));
        draw_set_color(merge_color(_c2, _c1, _pct));
        draw_rectangle(_x, _y, _x + _fw, _y + _h, false);
        draw_set_alpha(0.25);
        draw_set_color(c_white);
        draw_rectangle(_x, _y, _x + _fw, _y + 1, false);
        draw_set_alpha(1);
    }
};

// ---------- Painel de status (canto superior esquerdo) ----------
var bx = 14, by = 12;
ui_panel(bx - 6, by - 6, 322, 118);
var _ft = global.in_shop ? "SHOP" : "LEVEL " + string(global.fase_atual) + "/" + string(FASE_TOTAL);
ui_text(bx, by, _ft, c_white);
if (!global.in_shop) {
    if (fase_is_boss(global.fase_atual)) ui_text(bx + string_width(_ft) + 14, by, "BOSS", c_red);
    else ui_text(bx + string_width(_ft) + 14, by, "Monsters " + string(instance_number(obj_monster)), c_ltgray);
}
var bw = 150, bh = 10;
var ry = by + 24;
// Vida
draw_sprite_ext(spr_icons, 26, bx + 8, ry + 8, 1, 1, 0, c_white, 1);
_bar(bx + 24, ry + 3, bw, bh, p.hp / max(1, p.max_health), c_lime, c_red);
ui_text(bx + 34 + bw, ry, string(ceil(p.hp)) + "/" + string(p.max_health), c_white);
// ARMADURA: barra = durabilidade, texto = protecao.
// O boneco da armadura equipada aparece num quadro no canto do painel (nao no personagem)
ry += 20;
var _ad = equip_get(p.equipment[2]);
draw_sprite_ext(spr_icons, 37, bx + 8, ry + 8, 1, 1, 0, c_white, 1); // icone da armadura: sempre aparece
if (!is_undefined(_ad)) {
    var _du = armor_dur(p.equipment[2]);
    _bar(bx + 24, ry + 3, bw, bh, _du / _ad.dur, c_aqua, c_red);
    ui_text(bx + 34 + bw, ry, string(_du) + "/" + string(_ad.dur) + "  -" + string(round(p.absorb * 100)) + "%", (_du <= 3) ? c_red : c_white);
} else {
    _bar(bx + 24, ry + 3, bw, bh, 0, c_aqua, c_red);
    ui_text(bx + 34 + bw, ry, (p.absorb > 0) ? "no armor -" + string(round(p.absorb * 100)) + "%" : "no armor", c_gray);
}
// Quadro da armadura: embaixo do minimapa, boneco e durabilidade centralizados
var _ax = 6, _ay = by + 190, _aw = 86, _acx = _ax + _aw / 2;
ui_panel(_ax, _ay, _aw, 100);
if (!is_undefined(_ad)) {
    draw_sprite_ext(spr_armors, _ad.art, _acx, _ay + 38, 2, 2, 0, c_white, 1);
    var _du2 = armor_dur(p.equipment[2]);
    var _pc = _du2 / _ad.dur;
    var _bw2 = 60;
    draw_set_color(c_black);
    draw_rectangle(_acx - _bw2 / 2 - 2, _ay + 70, _acx + _bw2 / 2 + 2, _ay + 78, false);
    draw_set_color(make_color_rgb(42, 40, 48));
    draw_rectangle(_acx - _bw2 / 2, _ay + 72, _acx + _bw2 / 2, _ay + 76, false);
    draw_set_color(merge_color(c_red, c_aqua, _pc));
    draw_rectangle(_acx - _bw2 / 2, _ay + 72, _acx - _bw2 / 2 + round(_bw2 * _pc), _ay + 76, false);
    ui_text(_acx, _ay + 80, string(_du2) + "/" + string(_ad.dur), (_du2 <= 3) ? c_red : c_white, 1, fa_center);
} else {
    ui_text_plain(_acx, _ay + 80, "empty", c_gray, 1, fa_center);
}
// Stamina
ry += 20;
draw_sprite_ext(spr_icons, 38, bx + 8, ry + 8, 1, 1, 0, c_white, 1); // icone da stamina
_bar(bx + 24, ry + 3, bw, bh, p.stamina / max(1, p.stamina_max), c_yellow, c_orange);
if (!global.dash_learned) {
    var _ok = (p.stamina >= p.dash_cost && p.dash_cooldown_timer <= 0);
    ui_text(bx + 34 + bw, ry, "[SHIFT] dash", _ok ? c_lime : c_gray);
}
// Moedas e efeitos de pocao
ry += 22;
draw_sprite_ext(spr_icons, 27, bx + 8, ry + 8, 1, 1, 0, c_white, 1);
ui_text(bx + 22, ry, string(p.coins), c_lime);
var _bxx = bx + 90;
var _buffs = [[p.buff_str, 25, c_red], [p.buff_spd, 33, c_lime], [p.buff_regen, 34, make_color_rgb(255, 107, 151)]];
for (var _bi = 0; _bi < 3; _bi++) if (_buffs[_bi][0] > 0) {
    draw_sprite_ext(spr_icons, _buffs[_bi][1], _bxx, ry + 8, 1, 1, 0, c_white, 1);
    ui_text(_bxx + 10, ry, string(ceil(_buffs[_bi][0] / 60)) + "s", _buffs[_bi][2]);
    _bxx += 52;
}
if (p.buff_sta > 0) { draw_sprite_ext(spr_icons, 24, _bxx, ry + 8, 1, 1, 0, c_white, 1); ui_text(_bxx + 10, ry, string(ceil(p.buff_sta / 60)) + "s", c_yellow); }

// ---------- Minimapa (lado esquerdo, abaixo das barras) ----------
if (!global.in_shop && !fase_is_boss(global.fase_atual) && instance_exists(obj_roomcreate) && variable_global_exists("maze")) {
    var mx = 14;
    var my = by + 124;
    var cw = 7 * S;
    var ch = 5 * S;
    var mw = global.maze_width * cw;
    var mh = global.maze_height * ch;
    ui_panel(mx - 8, my - 8, mw + 16, mh + 16);

    var ppx = clamp(floor(p.x / obj_roomcreate.width), 0, global.maze_width - 1);
    var ppy = clamp(floor(p.y / obj_roomcreate.height), 0, global.maze_height - 1);
    global.known_map[ppy][ppx] = 1;

    for (var yy = 0; yy < global.maze_height; yy++) {
        for (var xx = 0; xx < global.maze_width; xx++) {
            var cx = mx + xx * cw;
            var cy = my + yy * ch;
            draw_sprite_ext(spr_roommarker, max(0, global.maze[yy][xx] - 1), cx, cy, S, S, 0, c_white, 1);
            if (global.known_map[yy][xx] == 0) draw_sprite_ext(spr_roommarker, 15, cx, cy, S, S, 0, c_white, 1);
            if (fase_is_boss(global.fase_atual) && xx == global.boss_room[0] && yy == global.boss_room[1] && instance_exists(obj_monster)) {
                draw_set_alpha(0.5 + 0.3 * sin(current_time / 200));
                draw_set_color(c_red);
                draw_rectangle(cx + 1, cy + 1, cx + cw - 2, cy + ch - 2, false);
                draw_set_alpha(1);
            }
        }
    }
    with (obj_portal) {
        var _pc = maze_cell_of(x, y);
        draw_set_color(make_color_rgb(190, 120, 255));
        draw_circle(mx + _pc[0] * cw + cw / 2, my + _pc[1] * ch + ch / 2, 3, false);
    }
    draw_sprite_ext(spr_roommarker, 16, mx + ppx * cw, my + ppy * ch, S, S, 0, c_white, 1);
}

// TerrabloX so no painel de status e no quadro da armadura; o resto usa a fonte padrao (branca com sombra)
global.ui_font_file = FONT_FILE;
// ---------- Itens equipados enfileirados (embaixo, esquerda) ----------
var ey = gh - 52;
var _hud_slots = [0, 1, 4]; // arma, escudo, anel (armadura fica no painel de cima)
ui_panel(8, ey - 8, 3 * 46 + 70, 60);
for (var _hi = 0; _hi < 3; _hi++) {
    var s = _hud_slots[_hi];
    var sx = 14 + _hi * 46;
    draw_set_alpha(0.55); draw_set_color(c_black); draw_rectangle(sx, ey, sx + 40, ey + 40, false); draw_set_alpha(1);
    var e = p.equipment[s];
    var d = equip_get(e);
    draw_set_color(is_undefined(d) ? make_color_rgb(58, 58, 68) : equip_rarity_color(d.rarity));
    draw_rectangle(sx + 1, ey + 1, sx + 39, ey + 39, true);
    draw_rectangle(sx + 2, ey + 2, sx + 38, ey + 38, true);
    if (!is_undefined(d)) equip_draw_icon(e, sx + 20, ey + 20, 2);
}
// Pocoes [Q]
var _px = 14 + 3 * 46 + 6;
var _pcnt = potion_count(p);
draw_set_alpha(0.55); draw_set_color(c_black); draw_rectangle(_px, ey, _px + 40, ey + 40, false); draw_set_alpha(1);
draw_set_color(_pcnt > 0 ? make_color_rgb(224, 48, 64) : make_color_rgb(58, 58, 68));
draw_rectangle(_px + 1, ey + 1, _px + 39, ey + 39, true);
if (_pcnt > 0) draw_sprite_ext(spr_icons, 22, _px + 20, ey + 20, 1, 1, 0, c_white, 1); // pocao 8x8: metade da escala da espada
if (_pcnt > 0) ui_text(_px + 38, ey + 24, "x" + string(_pcnt), c_white, 1, fa_right);
ui_text(_px + 4, ey + 2, "Q", c_white);
ui_text(14, ey - 30, "[TAB] inventory", c_white);

// Controles: so na primeira sala da primeira fase (somem de vez quando sai dela)
if (!variable_global_exists("guide_done")) global.guide_done = false;
if (!global.guide_done && variable_global_exists("maze_start")) {
    var _gc = maze_cell_of(p.x, p.y);
    if (_gc[0] != global.maze_start[0] || _gc[1] != global.maze_start[1]) global.guide_done = true;
}
if (global.fase_atual == 1 && !global.guide_done && !global.in_shop) {
    var _ctl = ["WASD move", "Left click attack", "Right click shield", "SHIFT dash", "E open / buy", "Q potion", "M music"];
    var _n = array_length(_ctl);
    ui_panel(gw - 226, gh - 22 - _n * 20, 218, _n * 20 + 14, 0.5);
    for (var c = 0; c < _n; c++) ui_text(gw - 214, gh - 16 - (_n - c) * 20, _ctl[c], c_white);
}

// ---------- Barra do chefe ----------
with (obj_monster) {
    if (is_boss && awake) {
        var _w = 320;
        var _x = gw / 2 - _w / 2;
        var _y = 16;
        ui_text(gw / 2, _y, "AZTRIO", tint, 1, fa_center);
        draw_set_color(c_black);
        draw_rectangle(_x - 2, _y + 22, _x + _w + 2, _y + 38, false);
        draw_set_color(make_color_rgb(70, 0, 0));
        draw_rectangle(_x, _y + 24, _x + _w, _y + 36, false);
        draw_set_color(c_red);
        draw_rectangle(_x, _y + 24, _x + round(_w * clamp(hp / max_health, 0, 1)), _y + 36, false);
    }
}

// ---------- Aviso grande no centro ---------- (fonte antiga)
global.ui_font_file = FONT_FILE;
if (global.banner_timer > 0 && !global.tut_active && !global.inv_open && global.game_state != "dead" && global.game_state != "victory" && global.game_state != "cards") {
    var _a = clamp(global.banner_timer / 30, 0, 1);
    if (global.banner_text != "") ui_text(gw / 2, gh * 0.28, global.banner_text, c_white, 3, fa_center, _a);
    ui_text(gw / 2, gh * 0.28 + 56, global.banner_sub, (fase_is_boss(global.fase_atual) && !global.in_shop) ? c_red : c_yellow, 1, fa_center, _a);
}

// ---------- Mensagem pequena ----------
if (global.toast_timer > 0) {
    if (!game_paused()) global.toast_timer--;
    if (string_pos("PARRY", global.toast_text) > 0) global.ui_font_file = FONT_HUD; // texto de parry com TerrabloX
    // faixa escura atras do aviso (fica legivel em cima da grama)
    var _tf = ui_font_get(1); if (_tf != -1) draw_set_font(_tf);
    var _tw = string_width(global.toast_text);
    draw_set_alpha(clamp(global.toast_timer / 20, 0, 1) * 0.65); draw_set_color(c_black);
    draw_rectangle(round(gw / 2 - _tw / 2 - 8), gh - 100, round(gw / 2 + _tw / 2 + 8), gh - 76, false);
    draw_set_alpha(1);
    ui_text(gw / 2, gh - 96, global.toast_text, global.toast_col, 1, fa_center, clamp(global.toast_timer / 20, 0, 1));
    global.ui_font_file = FONT_FILE;
}

// ---------- Telas por cima ----------
if (global.inv_open) inv_draw(p);
if (global.tut_active) parry_tutorial_draw();
if (global.game_state == "cards") cards_draw();

// ---------- Tela de morte ----------
if (global.game_state == "dead") {
    draw_set_alpha(min(0.75, global.state_timer / 40));
    draw_set_color(c_black);
    draw_rectangle(0, 0, gw, gh, false);
    draw_set_alpha(1);
    ui_text(gw / 2, gh * 0.3, "YOU FELL", c_red, 3, fa_center);
    ui_text(gw / 2, gh * 0.3 + 70, "Back to checkpoint: level " + string(global.checkpoint_fase), c_white, 1, fa_center);
    if (global.state_timer > 60) ui_text_plain(gw / 2, gh * 0.3 + 100, "Click or Enter to continue", c_ltgray, 1, fa_center);
}

// ---------- Tela de vitoria (fase 20) ----------
if (global.game_state == "victory") {
    draw_set_alpha(min(0.8, global.state_timer / 40));
    draw_set_color(c_black);
    draw_rectangle(0, 0, gw, gh, false);
    draw_set_alpha(1);
    var _t = global.state_timer;
    ui_text(gw / 2, gh * 0.2, "VICTORY!", merge_color(c_yellow, c_orange, 0.5 + 0.5 * sin(_t / 10)), 3, fa_center);
    ui_text(gw / 2, gh * 0.2 + 70, "You beat all " + string(FASE_TOTAL) + " levels!", c_white, 1, fa_center);
    var _secs = global.run_frames div 60;
    // "Moedas N" em verde no meio da linha
    var _l = "Time " + string(_secs div 60) + "m " + string(_secs mod 60) + "s    ";
    var _mo = "Emeralds " + string(p.coins);
    var _r = "    Deaths " + string(global.mortes);
    var _uf = ui_font_get(1);
    if (_uf != -1) draw_set_font(_uf);
    var _wl = string_width(_l), _wm = string_width(_mo), _wr = string_width(_r);
    var _x0 = gw / 2 - (_wl + _wm + _wr) / 2;
    ui_text_plain(_x0, gh * 0.2 + 104, _l, c_ltgray, 1, fa_left);
    ui_text_plain(_x0 + _wl, gh * 0.2 + 104, _mo, c_lime, 1, fa_left);
    ui_text_plain(_x0 + _wl + _wm, gh * 0.2 + 104, _r, c_ltgray, 1, fa_left);
    if (_t > 60) ui_text_plain(gw / 2, gh * 0.2 + 150, "Click or Enter to return to menu", c_white, 1, fa_center);
}

// ---------- Cursor ----------
draw_set_color(c_white);
draw_set_alpha(1);
draw_sprite_ext(spr_mouse, 0, round(device_mouse_x_to_gui(0)), round(device_mouse_y_to_gui(0)), S, S, 0, c_white, 1);

/// @description Inventario, pocoes, cartas de upgrade, loja, tutorial de parry e textos da HUD
//
// Fonte "born2bsporty-fs" (datafiles), 16px nativos.
// O texto NAO e pixelado de novo: cada tamanho (1x, 2x, 3x) tem sua propria fonte
// carregada no tamanho final, com suavizacao ligada, e e desenhado com filtro de textura.
#macro FONT_FILE "born2bsporty-fs.otf"
#macro FONT_SIZE 12          // GameMaker usa pontos: 12pt = 16px (tamanho nativo da fonte)
#macro FONT_HUD "TerrabloX.ttf" // fonte da HUD e do inventario
#macro LOJA_FASE 3          // loja antes das fases 3, 8, 13 e 18 (1 vez a cada 5 fases)

// =====================================================
// FONTE / TEXTO
// =====================================================
function ui_font_init() {
    if (variable_global_exists("fnt_hud") && font_exists(global.fnt_hud)) return;
    global.fnt_hud = -1;
    global.ui_font_file = FONT_FILE;
    global.fnt_hud = ui_font_get(1);
}

/// Fonte no tamanho certo (1 = normal, 2 = dobro, 3 = titulo). Carrega uma vez so.
function ui_font_get(_scale) {
    // fonte atual da interface: global.ui_font_file (FONT_FILE normal, FONT_HUD na HUD e inventario)
    if (!variable_global_exists("ui_font_file")) global.ui_font_file = FONT_FILE;
    if (!variable_global_exists("fnt_cache")) global.fnt_cache = {};
    var _i = max(1, round(_scale));
    var _key = global.ui_font_file + "_" + string(_i);
    if (variable_struct_exists(global.fnt_cache, _key)) {
        var _c = global.fnt_cache[$ _key];
        if (_c == -1 || font_exists(_c)) return _c;
    }
    var _f = -1;
    if (datafile_ok(global.ui_font_file)) {
        font_add_enable_aa(global.ui_font_file != FONT_HUD); // TerrabloX e pixel: sem suavizar
        _f = font_add(global.ui_font_file, FONT_SIZE * _i, false, false, 32, 255);
    }
    global.fnt_cache[$ _key] = _f;
    return _f;
}

function ui_set_font() {
    ui_font_init();
    draw_set_font(global.fnt_hud);
}

function _ui_draw_line(_x, _y, _s, _scale) {
    var _f = ui_font_get(_scale);
    if (_f != -1) draw_set_font(_f);
    gpu_set_texfilter(global.ui_font_file != FONT_HUD); // pixel font fica nitida
    draw_text(_x, _y, _s);
    gpu_set_texfilter(false);
    if (variable_global_exists("fnt_hud") && global.fnt_hud != -1) draw_set_font(global.fnt_hud);
}

/// Texto com sombra
function ui_text(_x, _y, _s, _col, _scale = 1, _halign = fa_left, _alpha = 1) {
    draw_set_halign(_halign);
    draw_set_valign(fa_top);
    if (variable_global_exists("ui_font_file") && global.ui_font_file == FONT_HUD) {
        // TerrabloX: sombra borra as letras, entao usa uma faixa escura atras
        var _f = ui_font_get(_scale); if (_f != -1) draw_set_font(_f);
        var _w = string_width(_s), _h = string_height(_s);
        var _x0 = (_halign == fa_center) ? _x - _w / 2 : ((_halign == fa_right) ? _x - _w : _x);
        draw_set_alpha(_alpha * 0.6); draw_set_color(c_black);
        draw_rectangle(round(_x0 - 4), round(_y - 2), round(_x0 + _w + 4), round(_y + _h + 2), false);
        draw_set_alpha(_alpha); draw_set_color(_col);
        _ui_draw_line(round(_x), round(_y), _s, _scale);
        draw_set_alpha(1); draw_set_halign(fa_left);
        return;
    }
    var o = _scale * 2;
    draw_set_alpha(_alpha * 0.8);
    draw_set_color(c_black);
    _ui_draw_line(round(_x) + o, round(_y) + o, _s, _scale);
    draw_set_alpha(_alpha);
    draw_set_color(_col);
    _ui_draw_line(round(_x), round(_y), _s, _scale);
    draw_set_alpha(1);
    draw_set_halign(fa_left);
}

/// Texto sem sombra
function ui_text_plain(_x, _y, _s, _col, _scale = 1, _halign = fa_left) {
    draw_set_halign(_halign);
    draw_set_valign(fa_top);
    draw_set_color(_col);
    _ui_draw_line(round(_x), round(_y), _s, _scale);
    draw_set_halign(fa_left);
}

/// Quebra o texto em linhas que cabem em _w pixels
function ui_wrap(_s, _w) {
    var words = string_split(_s, " ");
    var out = [];
    var cur = "";
    for (var i = 0; i < array_length(words); i++) {
        var t = (cur == "") ? words[i] : cur + " " + words[i];
        if (string_width(t) > _w && cur != "") { array_push(out, cur); cur = words[i]; }
        else cur = t;
    }
    if (cur != "") array_push(out, cur);
    return out;
}

/// Texto preso no mundo (avisos em cima de baus, itens, loja).
/// E desenhado pela HUD na resolucao da tela para ficar nitido.
function wtext(_s, _x, _y, _col) {
    if (variable_global_exists("darkpass") && global.darkpass) return;
    if (!variable_global_exists("world_texts")) global.world_texts = [];
    array_push(global.world_texts, [_s, _x, _y, _col]);
}

function ui_panel(_x, _y, _w, _h, _a = 0.6) {
    draw_set_alpha(_a);
    draw_set_color(make_color_rgb(8, 6, 14));
    draw_rectangle(_x, _y, _x + _w, _y + _h, false);
    draw_set_alpha(0.45);
    draw_set_color(make_color_rgb(140, 130, 180));
    draw_rectangle(_x + 1, _y + 1, _x + _w - 1, _y + _h - 1, true);
    draw_rectangle(_x + 2, _y + 2, _x + _w - 2, _y + _h - 2, true);
    draw_set_alpha(1);
}

function ui_mouse_in(_r) {
    var mx = device_mouse_x_to_gui(0), my = device_mouse_y_to_gui(0);
    return mx >= _r[0] && mx <= _r[0] + _r[2] && my >= _r[1] && my <= _r[1] + _r[3];
}

/// Jogo pausado (inventario aberto, cartas na tela ou aviso de PARRY)
function game_paused() {
    if (!variable_global_exists("inv_open")) return false;
    return global.inv_open || global.tut_active || global.game_state == "cards";
}

// =====================================================
// MOCHILA
// =====================================================
function bag_has_space(_p) {
    for (var i = 0; i < BAG_SIZE; i++) if (_p.bag[i] == "") return true;
    return false;
}

function bag_add(_p, _id) {
    for (var i = 0; i < BAG_SIZE; i++) {
        if (_p.bag[i] == "") { _p.bag[i] = _id; return true; }
    }
    return false;
}

/// Pode receber o item? (slot vazio ou espaco na mochila)
function player_can_take(_p, _id) {
    var d = equip_get(_id);
    if (is_undefined(d)) return false;
    if (d.slot == -2) return true; // artefato vai para a aba ARTIFACTS
    if (d.slot == 2) return true; // armadura troca com a vestida
    if (d.slot >= 0 && _p.equipment[d.slot] == "") return true;
    return bag_has_space(_p);
}

/// Item novo: equipa se o lugar estiver vazio, senao vai para a mochila
// =====================================================
// ARTEFATOS
// =====================================================
#macro ARTIFACT_COUNT 9
function artifact_list() { return ["art_rose", "art_frost", "art_verdant", "art_sun", "art_blood", "art_mirror", "art_phantom", "art_vigor", "art_life"]; }

/// Sorteia um artefato que o jogador ainda nao tem ("" se ja tem todos)
function artifact_roll(_p) {
    var _all = artifact_list(), _l = [];
    for (var i = 0; i < ARTIFACT_COUNT; i++) {
        var _a = _all[i], _ok = true;
        if (instance_exists(_p) && array_contains(_p.artifacts, _a)) _ok = false;
        with (obj_equip_pickup) if (equip_id == _a) _ok = false;
        if (_ok) array_push(_l, _a);
    }
    return (array_length(_l) > 0) ? _l[irandom(array_length(_l) - 1)] : "";
}

/// Efeitos dos artefatos (chamado no player_recalc_stats)
function artifact_mods(_p) {
    with (_p) {
        for (var i = 0; i < array_length(artifacts); i++) {
            switch (artifacts[i]) {
                case "art_rose": art_revive = true; break;
                case "art_frost": freeze_chance += 0.25; freeze_time = max(freeze_time, 120); break;
                case "art_verdant": art_regen = true; break;
                case "art_sun": attack_speed_mult *= 1.3; walkspd += 0.4; break;
                case "art_blood": dmg_mult *= 1.5; break;
                case "art_mirror": perfect_parry_enabled = true; break;
                case "art_phantom": dash_iframes = true; dash_cost = max(5, dash_cost - 10); break;
                case "art_vigor": stamina_regen += 25; dash_cost = max(5, dash_cost - 10); break;
                case "art_life": max_health += 60; break;
            }
        }
    }
}

/// Da o item e toca o som de pegar quando deu certo
function give_item(_p, _id) {
    var _ok = _give_item(_p, _id);
    if (_ok) sfx_play(snd_item_pickup);
    return _ok;
}

function _give_item(_p, _id) {
    var d = equip_get(_id);
    if (is_undefined(d)) return false;
    if (d.slot == -2) {
        if (!array_contains(_p.artifacts, _id)) array_push(_p.artifacts, _id);
        player_recalc_stats(_p);
        game_toast("ARTIFACT: " + d.name + "!", c_orange);
        global.screen_shake = 6;
        return true;
    }
    if (d.slot >= 0 && _p.equipment[d.slot] == "") {
        _p.equipment[d.slot] = _id;
        player_recalc_stats(_p);
        with (_p) player_sync_weapon_visual();
        game_toast("Equipped: " + d.name, equip_rarity_color(d.rarity));
        return true;
    }
    if (d.slot == 2) { // ARMADURA: so 1, no corpo. A nova troca com a vestida (a velha cai no chao)
        var _old = _p.equipment[2];
        _p.equipment[2] = _id;
        player_recalc_stats(_p);
        if (_old != "") equip_create_pickup(_p.x + lengthdir_x(14, global.facing_dir + 180), _p.y + 8, _old, true);
        game_toast("Equipped: " + d.name + ((_old != "") ? "  (old armor dropped)" : ""), equip_rarity_color(d.rarity));
        return true;
    }
    if (bag_add(_p, _id)) {
        game_toast("Bag: " + d.name + "  [TAB]", equip_rarity_color(d.rarity));
        return true;
    }
    game_toast("Bag full!", c_red);
    return false;
}

/// Equipa da mochila (troca com o que estava no slot). Pocao = bebe.
function inv_equip_from_bag(_p, _i) {
    var _id = _p.bag[_i];
    var d = equip_get(_id);
    if (is_undefined(d)) return;
    if (d.slot == SLOT_POTION) { potion_drink(_p, _i); return; }
    var old = _p.equipment[d.slot];
    _p.equipment[d.slot] = _id;
    _p.bag[_i] = old;
    player_recalc_stats(_p);
    with (_p) player_sync_weapon_visual();
    game_toast("Equipped: " + d.name, equip_rarity_color(d.rarity));
}

function inv_unequip(_p, _s) {
    var _id = _p.equipment[_s];
    if (_id == "") return;
    if (_s == 2) { game_toast("Armor can only be worn. Use Drop", c_ltgray); return; } // armadura nao vai para a mochila
    if (!bag_add(_p, _id)) { game_toast("Bag full!", c_red); return; }
    _p.equipment[_s] = "";
    player_recalc_stats(_p);
    with (_p) player_sync_weapon_visual();
}

/// Joga o item no chao
function inv_drop(_p, _where, _i) {
    var _id = (_where == "bag") ? _p.bag[_i] : _p.equipment[_i];
    if (_id == "") return;
    if (_where == "bag") _p.bag[_i] = "";
    else {
        _p.equipment[_i] = "";
        player_recalc_stats(_p);
        with (_p) player_sync_weapon_visual();
    }
    equip_create_pickup(_p.x + lengthdir_x(14, global.facing_dir), _p.y + 8 + lengthdir_y(10, global.facing_dir), _id, true);
    game_toast("Dropped: " + equip_get(_id).name, c_ltgray);
}

// =====================================================
// POCOES
// =====================================================
function potion_drink(_p, _i) {
    var d = equip_get(_p.bag[_i]);
    if (is_undefined(d) || d.slot != SLOT_POTION) return;
    var _col = c_red;
    switch (d.potion) {
        case "hp":
            if (_p.hp >= _p.max_health) { game_toast("Health is already full", c_ltgray); return; }
            player_heal(_p, 40);
            break;
        case "armor":
            if (_p.equipment[2] == "") { game_toast("No armor to repair", c_ltgray); return; }
            armor_repair(_p);
            _col = c_aqua;
            break;
        case "stamina": _p.stamina = _p.stamina_max; _p.buff_sta = 480; _col = c_yellow; break;
        case "strength": _p.buff_str = 900; _col = c_red; break;
        case "swift": _p.buff_spd = 900; _col = c_lime; break;
        case "regen": _p.buff_regen = 900; _col = make_color_rgb(255, 107, 151); break;
    }
    _p.bag[_i] = "";
    game_toast("Drank: " + d.name, equip_rarity_color(d.rarity));
    repeat (10) {
        var fx = instance_create_layer(_p.x, _p.y, "instances", obj_pickup_fx);
        fx.image_blend = _col;
        fx.speed = random_range(1, 3);
    }
}

/// [Q]: bebe uma pocao (prefere a de vida se estiver machucado)
function quick_potion(_p) {
    var best = -1;
    for (var i = 0; i < BAG_SIZE; i++) {
        var d = equip_get(_p.bag[i]);
        if (is_undefined(d) || d.slot != SLOT_POTION) continue;
        if (best < 0) best = i;
        if (d.potion == "hp" && _p.hp < _p.max_health * 0.7) { best = i; break; }
    }
    if (best < 0) { game_toast("No potions", c_white); return; }
    potion_drink(_p, best);
}

function potion_count(_p) {
    var n = 0;
    for (var i = 0; i < BAG_SIZE; i++) {
        var d = equip_get(_p.bag[i]);
        if (!is_undefined(d) && d.slot == SLOT_POTION) n++;
    }
    return n;
}

// =====================================================
// TELA DE INVENTARIO  (TAB / I)
// =====================================================
#macro INV_X 96
#macro INV_Y 46
#macro INV_W 640
#macro INV_H 388

/// Espacos do inventario: arma, escudo, armadura (quadradinho alto), anel. Sem botas.
function inv_eq_slots() { return [0, 1, 2, 4]; }
function inv_eq_rect(_s) {
    var _i = 0; switch (_s) { case 0: _i = 0; break; case 1: _i = 1; break; case 2: _i = 2; break; default: _i = 3; }
    return [INV_X + 24, INV_Y + 64 + _i * 50 + ((_i > 2) ? 16 : 0), 44, (_s == 2) ? 60 : 44];
}
function inv_bag_rect(_i) { return [INV_X + 300 + (_i mod 6) * 52, INV_Y + 64 + (_i div 6) * 52, 46, 46]; }
function inv_btn1() { return [INV_X + 300, INV_Y + 334, 150, 34]; }
function inv_btn2() { return [INV_X + 462, INV_Y + 334, 150, 34]; }

function inv_selected_id(_p) {
    if (global.inv_sel_where == "") return "";
    return (global.inv_sel_where == "bag") ? _p.bag[global.inv_sel_i] : _p.equipment[global.inv_sel_i];
}

function inventory_open() {
    global.inv_open = true;
    global.inv_just_opened = true;
    global.inv_sel_where = "";
    global.inv_sel_i = 0;
}

/// Botao principal: Equipar / Desequipar / Beber
function inv_action_primary(_p) {
    if (inv_selected_id(_p) == "") return;
    if (global.inv_sel_where == "eq") {
        inv_unequip(_p, global.inv_sel_i);
    } else {
        var d = equip_get(_p.bag[global.inv_sel_i]);
        inv_equip_from_bag(_p, global.inv_sel_i);
        if (!is_undefined(d) && d.slot >= 0) { global.inv_sel_where = "eq"; global.inv_sel_i = d.slot; }
    }
}

/// Entrada do inventario (chamado pelo obj_hud_manager no Step)
function inv_step(_p) {
    // o mesmo TAB que abriu nao pode fechar
    if (global.inv_just_opened) { global.inv_just_opened = false; return; }
    if (keyboard_check_pressed(vk_tab) || keyboard_check_pressed(ord("I")) || keyboard_check_pressed(vk_escape)) {
        global.inv_open = false;
        return;
    }
    var _click = mouse_check_button_pressed(mb_left);
    var _rclick = mouse_check_button_pressed(mb_right);
    // abas ITEMS / ARTIFACTS (R troca)
    if (!variable_global_exists("inv_tab")) global.inv_tab = "items";
    if (keyboard_check_pressed(ord("R"))) global.inv_tab = (global.inv_tab == "items") ? "artifacts" : "items";
    if (_click && ui_mouse_in(inv_tab_items())) { global.inv_tab = "items"; return; }
    if (_click && ui_mouse_in(inv_tab_art())) { global.inv_tab = "artifacts"; return; }
    if (global.inv_tab == "artifacts") {
        if (_click && !ui_mouse_in([INV_X, INV_Y, INV_W, INV_H])) global.inv_open = false;
        return;
    }
    if (_click || _rclick) {
        var hit = false;
        var _eqs = inv_eq_slots();
        for (var k = 0; k < 4; k++) { var s = _eqs[k]; if (ui_mouse_in(inv_eq_rect(s))) { global.inv_sel_where = "eq"; global.inv_sel_i = s; hit = true; } }
        for (var i = 0; i < BAG_SIZE; i++) if (ui_mouse_in(inv_bag_rect(i))) { global.inv_sel_where = "bag"; global.inv_sel_i = i; hit = true; }
        if (hit && _rclick) inv_action_primary(_p);   // botao direito = acao rapida
        else if (!hit && _click) {
            if (ui_mouse_in(inv_btn1())) inv_action_primary(_p);
            else if (ui_mouse_in(inv_btn2()) && global.inv_sel_where != "") inv_drop(_p, global.inv_sel_where, global.inv_sel_i);
            else if (!ui_mouse_in([INV_X, INV_Y, INV_W, INV_H])) global.inv_open = false;
        }
    }
    if (keyboard_check_pressed(ord("E")) || keyboard_check_pressed(vk_enter)) inv_action_primary(_p);
    if ((keyboard_check_pressed(ord("X")) || keyboard_check_pressed(vk_delete)) && global.inv_sel_where != "") inv_drop(_p, global.inv_sel_where, global.inv_sel_i);
}

function _inv_slot_box(_r, _sel, _col) {
    draw_set_color(_sel ? make_color_rgb(58, 51, 82) : make_color_rgb(21, 18, 30));
    draw_rectangle(_r[0], _r[1], _r[0] + _r[2], _r[1] + _r[3], false);
    draw_set_color(_sel ? c_white : _col);
    draw_rectangle(_r[0] + 1, _r[1] + 1, _r[0] + _r[2] - 1, _r[1] + _r[3] - 1, true);
    draw_rectangle(_r[0] + 2, _r[1] + 2, _r[0] + _r[2] - 2, _r[1] + _r[3] - 2, true);
}

function _inv_button(_r, _label, _enabled) {
    var hov = _enabled && ui_mouse_in(_r);
    draw_set_color(!_enabled ? make_color_rgb(26, 24, 34) : (hov ? make_color_rgb(74, 64, 112) : make_color_rgb(46, 40, 72)));
    draw_rectangle(_r[0], _r[1], _r[0] + _r[2], _r[1] + _r[3], false);
    draw_set_color(_enabled ? make_color_rgb(138, 128, 176) : make_color_rgb(51, 51, 51));
    draw_rectangle(_r[0] + 1, _r[1] + 1, _r[0] + _r[2] - 1, _r[1] + _r[3] - 1, true);
    ui_text_plain(_r[0] + _r[2] / 2, _r[1] + 9, _label, _enabled ? c_white : c_dkgray, 1, fa_center);
}

function inv_tab_items() { return [INV_X + 300, INV_Y + 12, 140, 26]; }
function inv_tab_art() { return [INV_X + 446, INV_Y + 12, 140, 26]; }
function inv_art_rect(_i) { return [INV_X + 50 + (_i mod 5) * 116, INV_Y + 68 + (_i div 5) * 162, 64, 64]; }

/// Aba de artefatos: 5 espacos, os que ainda nao tem aparecem escuros
function inv_draw_artifacts(_p) {
    var _all = artifact_list(), _n = 0;
    ui_text_plain(INV_X + 24, INV_Y + 50, "Always active. Mimics always carry one.", c_gray);
    for (var i = 0; i < ARTIFACT_COUNT; i++) {
        var _a = _all[i], d = equip_get(_a), r = inv_art_rect(i);
        var _has = array_contains(_p.artifacts, _a);
        if (_has) _n++;
        _inv_slot_box(r, false, _has ? c_orange : c_dkgray);
        draw_sprite_ext(spr_icons, d.icon, r[0] + r[2] / 2, r[1] + r[3] / 2, icon_sc(d.icon, 3), icon_sc(d.icon, 3), 0, _has ? c_white : make_color_rgb(20, 18, 30), 1);
        var _nl = ui_wrap(_has ? d.name : "???", 100);
        for (var k = 0; k < array_length(_nl); k++) ui_text_plain(r[0] + r[2] / 2, r[1] + r[3] + 6 + k * 16, _nl[k], _has ? c_orange : c_dkgray, 1, fa_center);
        var _lines = ui_wrap(_has ? d.description : "Not found yet", 108);
        for (var l = 0; l < min(3, array_length(_lines)); l++) ui_text_plain(r[0] + r[2] / 2, r[1] + r[3] + 10 + array_length(_nl) * 16 + l * 16, _lines[l], _has ? c_white : c_dkgray, 1, fa_center);
    }
    ui_text_plain(INV_X + INV_W - 20, INV_Y + 50, string(_n) + " / " + string(ARTIFACT_COUNT) + " found", c_ltgray, 1, fa_right);
}

function inv_draw(_p) {
    var gw = display_get_gui_width(), gh = display_get_gui_height();
    draw_set_alpha(0.6); draw_set_color(c_black); draw_rectangle(0, 0, gw, gh, false); draw_set_alpha(1);
    draw_set_color(make_color_rgb(14, 12, 22));
    draw_rectangle(INV_X, INV_Y, INV_X + INV_W, INV_Y + INV_H, false);
    draw_set_color(make_color_rgb(90, 80, 128));
    draw_rectangle(INV_X + 1, INV_Y + 1, INV_X + INV_W - 1, INV_Y + INV_H - 1, true);

    ui_text(INV_X + 24, INV_Y + 8, "INVENTORY", c_white, 2);
    ui_text_plain(INV_X + INV_W - 20, INV_Y + INV_H - 22, "[TAB] close", c_gray, 1, fa_right);
    if (!variable_global_exists("inv_tab")) global.inv_tab = "items";
    _inv_button(inv_tab_items(), "ITEMS", global.inv_tab == "items");
    _inv_button(inv_tab_art(), "ARTIFACTS [R]", global.inv_tab == "artifacts");
    if (global.inv_tab == "artifacts") { inv_draw_artifacts(_p); return; }
    ui_text_plain(INV_X + 24, INV_Y + 44, "EQUIPPED", c_ltgray);

    var _eqd = inv_eq_slots();
    for (var k = 0; k < 4; k++) {
        var s = _eqd[k];
        var r = inv_eq_rect(s);
        var _id = _p.equipment[s];
        var d = equip_get(_id);
        var sel = (global.inv_sel_where == "eq" && global.inv_sel_i == s);
        _inv_slot_box(r, sel, is_undefined(d) ? c_dkgray : equip_rarity_color(d.rarity));
        if (!is_undefined(d)) equip_draw_icon(_id, r[0] + 22, r[1] + r[3] / 2, 2);
        ui_text_plain(r[0] + 54, r[1] + 4, equip_slot_name(s), c_gray);
        ui_text_plain(r[0] + 54, r[1] + 22, is_undefined(d) ? "-" : d.name, is_undefined(d) ? c_dkgray : equip_rarity_color(d.rarity));
    }

    var _n = 0;
    for (var k = 0; k < BAG_SIZE; k++) if (_p.bag[k] != "") _n++;
    ui_text_plain(INV_X + 300, INV_Y + 44, "BAG  " + string(_n) + "/" + string(BAG_SIZE), c_ltgray);
    for (var i = 0; i < BAG_SIZE; i++) {
        var rb = inv_bag_rect(i);
        var bid = _p.bag[i];
        var bd = equip_get(bid);
        var bsel = (global.inv_sel_where == "bag" && global.inv_sel_i == i);
        _inv_slot_box(rb, bsel, is_undefined(bd) ? c_dkgray : equip_rarity_color(bd.rarity));
        if (!is_undefined(bd)) equip_draw_icon(bid, rb[0] + 23, rb[1] + 23, 2);
    }

    // Detalhes do item selecionado
    var sid = inv_selected_id(_p);
    var sd = equip_get(sid);
    var iy = INV_Y + 180;
    draw_set_color(make_color_rgb(21, 18, 30));
    draw_rectangle(INV_X + 300, iy, INV_X + 612, iy + 140, false);
    if (!is_undefined(sd)) {
        equip_draw_icon(sid, INV_X + 330, iy + 38, 2);
        ui_text(INV_X + 360, iy + 12, sd.name, equip_rarity_color(sd.rarity));
        var _tipo = (sd.wtype == "bow") ? " (bow)" : ((sd.wtype == "sword") ? " (sword)" : "");
        ui_text_plain(INV_X + 360, iy + 32, equip_rarity_name(sd.rarity) + " - " + equip_slot_name(sd.slot) + _tipo, c_gray);
        var lines = ui_wrap(sd.description, 290);
        for (var l = 0; l < array_length(lines); l++) ui_text_plain(INV_X + 312, iy + 66 + l * 18, lines[l], c_white);
        if (sd.dur > 0) ui_text_plain(INV_X + 312, iy + 112, "Durability " + string(armor_dur(sid)) + "/" + string(sd.dur), merge_color(c_red, c_aqua, armor_dur(sid) / sd.dur));
        if (sd.slot == 0) ui_text_plain(INV_X + 312, iy + 112, "1 weapon at a time (replaces current)", c_dkgray);
    } else {
        ui_text_plain(INV_X + 456, iy + 60, "Select an item", c_gray, 1, fa_center);
    }
    var prim = "Equip";
    if (!is_undefined(sd)) {
        if (global.inv_sel_where == "eq") prim = (sd.slot == 2) ? "Worn" : "Unequip";
        else if (sd.slot == SLOT_POTION) prim = "Drink";
    }
    _inv_button(inv_btn1(), prim + " [E]", !is_undefined(sd) && !(global.inv_sel_where == "eq" && sd.slot == 2));
    _inv_button(inv_btn2(), "Drop [X]", !is_undefined(sd));

    ui_text_plain(INV_X + 24, INV_Y + 366, "Damage " + string(_p.attack_damage) + "   Prot " + string(round(_p.absorb * 100)) + "%   Def " + string(_p.armor_def) + "   Spd " + string_format(_p.walkspd, 1, 1) + "   Crit " + string(round(_p.crit_chance * 100)) + "%", c_ltgray);
}

// =====================================================
// CARTAS DE UPGRADE (antes de cada fase)
// =====================================================
function cards_db() {
    // [id, nome, descricao, icone, raridade, imediata?]
    // icones sempre das pocoes: 22 vermelha (vida), 25 carmesim (forca), 24 amarela (stamina),
    // 23 ciano (defesa), 33 verde (agilidade), 34 rosa (especiais)
    return [
        ["vida",       "Strong Heart", "+20 max HP", 22, 0, false],
        ["vida2",      "Giant Heart", "+40 max HP", 22, 1, false],
        ["forca",      "Brute Force", "+1 damage", 25, 1, false],
        ["canhao",     "Glass Cannon", "+3 damage, -30 max HP", 25, 2, false],
        ["adrenalina", "Adrenaline", "Below 30% HP: +50% damage", 25, 1, false],
        ["critico",    "Keen Eye", "+10% crit", 25, 1, false],
        ["furia",      "Fury", "Attack 15% faster", 25, 1, false],
        ["folego",     "Second Wind", "+25 stamina, faster regen", 24, 0, false],
        ["folego2",    "Endless Breath", "+50 max stamina", 24, 1, false],
        ["couro",      "Breastplate", "+5% protection", 23, 0, false],
        ["ferro",      "Iron Skin", "+1 defense", 23, 1, false],
        ["espinhos",   "Spiked Skin", "Enemies that hit you take 10 damage", 23, 1, false],
        ["regen",      "Blacksmith", "Repairs your armor now", 23, 1, true],
        ["agil",       "Light Feet", "+speed", 33, 0, false],
        ["fantasma",   "Ghost Step", "Dash costs 10 less stamina", 33, 1, false],
        ["reflexo",    "Reflexes", "Bigger parry window", 33, 1, false],
        ["vampiro",    "Vampire", "5% lifesteal on hit", 34, 2, false],
        ["sede",       "Bloodlust", "Heal 5 HP per kill", 34, 1, false],
        ["espelho",    "Mirror Edge", "Deflected shots +10 damage", 34, 1, false],
        ["chance",     "Second Chance", "Once per level, survive a deadly hit", 34, 2, false],
        ["cura",       "Rest", "Fully heals you now", 22, 0, true],
        ["pocoes",     "Alchemist", "Get 2 random potions", 34, 1, true],
        ["ouro",       "Emerald Pouch", "+40 emeralds now", 24, 0, true]
    ];
}

function card_find(_id) {
    var db = cards_db();
    for (var i = 0; i < array_length(db); i++) if (db[i][0] == _id) return db[i];
    return undefined;
}

/// Bonus permanente da carta (chamado no player_recalc_stats)
function card_apply_mod(_p, _id) {
    with (_p) {
        switch (_id) {
            case "vida": max_health += 20; break;
            case "vida2": max_health += 40; break;
            case "forca": attack_damage += 1; break;
            case "canhao": attack_damage += 3; max_health -= 30; break;
            case "adrenalina": adrenaline = true; break;
            case "couro": absorb += 0.05; break;
            case "ferro": armor_def += 1; break;
            case "espinhos": spite += 10; break;
            case "agil": walkspd += 0.25; break;
            case "fantasma": dash_cost -= 10; break;
            case "folego": stamina_max += 25; stamina_regen += 5; break;
            case "folego2": stamina_max += 50; break;
            case "vampiro": lifesteal += 0.05; break;
            case "sede": kill_heal += 5; break;
            case "espelho": parry_damage_bonus += 10; break;
            case "chance": second_chance = true; break;
            case "critico": crit_chance += 0.1; break;
            case "reflexo": parry_window += 4; break;
            case "furia": attack_speed_mult *= 1.15; break;
        }
    }
}

/// Efeito imediato (cartas de uso unico): aplicado no player_data antes de carregar a fase
function card_apply_now(_id) {
    var d = global.player_data;
    switch (_id) {
        case "cura": d.hp = -1; break;
        case "regen": if (d.equipment[2] != "") d.equipment[2] = item_base(d.equipment[2]); break;
        case "ouro": d.coins += 40; break;
        case "pocoes":
            var n = 0;
            for (var i = 0; i < BAG_SIZE && n < 2; i++) if (d.bag[i] == "") { d.bag[i] = random_potion(); n++; }
            break;
    }
}

function cards_open() {
    global.game_state = "cards";
    global.state_timer = 0;
    var db = cards_db();
    var ids = [];
    for (var i = 0; i < array_length(db); i++) {
        if (db[i][0] == "cura" && global.fase_atual <= 1) continue; // Rest nao aparece na fase 1 (vida ja cheia)
        array_push(ids, db[i][0]);
    }
    // embaralha
    for (var j = array_length(ids) - 1; j > 0; j--) {
        var k = irandom(j);
        var t = ids[j]; ids[j] = ids[k]; ids[k] = t;
    }
    global.cards = [ids[0], ids[1], ids[2]];
    global.card_hover = -1;
}

#macro CARD_W 180
#macro CARD_H 240
#macro CARD_GAP 30
#macro CARD_Y 140
#macro CARD_RISE 26
#macro CARD_RISE_GAP 7
#macro CARD_RISE_END 40
/// Quanto a carta _i ainda esta abaixo do lugar (sobe e passa um pouco antes de parar)
function card_rise_off(_i) {
    var _k = clamp((global.state_timer - _i * CARD_RISE_GAP) / CARD_RISE, 0, 1), _c1 = 1.4;
    var _e = 1 + (_c1 + 1) * power(_k - 1, 3) + _c1 * power(_k - 1, 2);
    return (1 - _e) * (480 - CARD_Y + 20);
}

function card_x(_i) {
    return display_get_gui_width() / 2 - (CARD_W * 3 + CARD_GAP * 2) / 2 + _i * (CARD_W + CARD_GAP);
}

function cards_pick(_i) {
    var c = card_find(global.cards[_i]);
    if (is_undefined(c)) return;
    sfx_play(snd_card_pick); // som de escolher carta

    if (is_undefined(global.player_data)) {
        global.player_data = { hp: -1, shield: -1, stamina: -1, coins: 0, equipment: array_create(6, ""), bag: array_create(BAG_SIZE, ""), upgrades: [] };
    }
    if (c[5]) card_apply_now(c[0]);
    else array_push(global.player_data.upgrades, c[0]);

    // checkpoint inclui a carta escolhida
    if (fase_is_checkpoint(global.fase_atual)) {
        global.checkpoint_fase = global.fase_atual;
        global.checkpoint_data = data_clone(global.player_data);
    }

    global.cards = [];
    global.game_state = "playing";
    save_write(); // comeco da fase nova (com a carta)
    global.pending_toast = "Card: " + c[1];
    game_cleanup_level();
    global.in_shop = false;
    global.geracao_finalizada = false;
    room_restart();
}

function cards_step() {
    global.state_timer++;
    global.card_hover = -1;
    for (var i = 0; i < 3; i++) {
        if (ui_mouse_in([card_x(i), CARD_Y, CARD_W, CARD_H])) global.card_hover = i;
    }
    if (global.state_timer < CARD_RISE_END) return; // espera as cartas subirem
    for (var j = 0; j < 3; j++) if (keyboard_check_pressed(ord(string(j + 1)))) { cards_pick(j); return; }
    if (mouse_check_button_pressed(mb_left) && global.card_hover >= 0) cards_pick(global.card_hover);
}

function cards_draw() {
    var gw = display_get_gui_width(), gh = display_get_gui_height();
    draw_set_alpha(0.82); draw_set_color(c_black); draw_rectangle(0, 0, gw, gh, false); draw_set_alpha(1);
    ui_text(gw / 2, 50, "CHOOSE A CARD", c_yellow, 2, fa_center);
    var _boss = fase_is_boss(global.fase_atual);
    ui_text_plain(gw / 2, 96, "Next: level " + string(global.fase_atual) + (_boss ? "  (BOSS)" : ""), _boss ? c_red : c_ltgray, 1, fa_center);

    for (var i = 0; i < 3; i++) {
        var c = card_find(global.cards[i]);
        if (is_undefined(c)) continue;
        var hov = (global.card_hover == i);
        var x0 = card_x(i), y0 = CARD_Y - ((hov && global.state_timer >= CARD_RISE_END) ? 8 : 0) + card_rise_off(i);
        var col = equip_rarity_color(c[4]);
        draw_set_color(hov ? make_color_rgb(44, 36, 64) : make_color_rgb(28, 24, 40));
        draw_rectangle(x0, y0, x0 + CARD_W, y0 + CARD_H, false);
        draw_set_color(col);
        draw_rectangle(x0 + 1, y0 + 1, x0 + CARD_W - 1, y0 + CARD_H - 1, true);
        draw_rectangle(x0 + 2, y0 + 2, x0 + CARD_W - 2, y0 + CARD_H - 2, true);
        if (hov) draw_rectangle(x0 + 3, y0 + 3, x0 + CARD_W - 3, y0 + CARD_H - 3, true);
        draw_set_color(make_color_rgb(13, 11, 20));
        draw_rectangle(x0 + 40, y0 + 24, x0 + 140, y0 + 124, false);
        // armaduras: desenha o boneco inteiro (spr_armors), menor e centralizado no quadro
        var _art = (c[3] == 8) ? 0 : ((c[3] == 9) ? 2 : ((c[3] == 10) ? 1 : -1));
        if (_art >= 0) {
            var _acy = [17, 15.5, 17.5, 16];
            draw_sprite_ext(spr_armors, _art, x0 + CARD_W / 2, round(y0 + 74 - (_acy[_art] - 16) * 3), 3, 3, 0, c_white, 1);
        } else draw_sprite_ext(spr_icons, c[3], x0 + CARD_W / 2, y0 + 74, icon_sc(c[3], 3), icon_sc(c[3], 3), 0, c_white, 1); // mesma escala da armadura (3)
        var nl = ui_wrap(c[1], CARD_W - 16);
        for (var a = 0; a < array_length(nl); a++) ui_text(x0 + CARD_W / 2, y0 + 136 + a * 18, nl[a], col, 1, fa_center);
        var dl = ui_wrap(c[2], CARD_W - 20);
        for (var b = 0; b < array_length(dl); b++) ui_text_plain(x0 + CARD_W / 2, y0 + 148 + array_length(nl) * 18 + b * 18, dl[b], c_white, 1, fa_center);
        ui_text_plain(x0 + CARD_W / 2, y0 + CARD_H - 26, "[" + string(i + 1) + "]", c_gray, 1, fa_center);
    }
}

// =====================================================
// LOJA (sala vazia com vendedor e itens em toras)
// =====================================================
function fase_has_shop(_f) {
    return (_f mod FASE_BOSS_A_CADA) == LOJA_FASE;
}

function shop_price(_id) {
    var d = equip_get(_id);
    if (d.slot == SLOT_POTION) return 12;
    var p = [15, 30, 50, 80, 120];
    return p[d.rarity];
}

/// Monta a sala da loja no meio do mapa (chamado pelo obj_roomcreate)
function shop_build(_w, _h) {
    global.theme = (((global.fase_atual - 1) div FASE_BOSS_A_CADA) mod 2 == 0) ? "tilegrass" : "tilesnow";
    var coli_map = layer_tilemap_get_id("tilecoli");
    var floor_map = scr_layergettile(global.theme);
    var cx = 2, cy = 2;
    var sw = sprite_get_width(spr_r_1);
    var sh = sprite_get_height(spr_r_1);

    // mapa: so a sala do meio existe e ela nao tem portas
    for (var r = 0; r < global.maze_height; r++) for (var q = 0; q < global.maze_width; q++) global.maze[r][q] = 0;
    global.maze_start = [cx, cy];
    global.boss_room = [-1, -1];

    var _shd = instance_create_layer(cx * _w + _w / 2, cy * _h + _h / 2, "shadows", obj_roomshadow);
    _shd.image_xscale = ROOM_SCALE;
    _shd.image_yscale = ROOM_SCALE;

    // sala dobrada (sem extras)
    var codes = room_codes(surf, 0, -1);
    var RW = sw * ROOM_SCALE, RH = sh * ROOM_SCALE;
    for (var _y = 0; _y < RH; _y++) {
        for (var _x = 0; _x < RW; _x++) {
            var pc = codes[_y * RW + _x];
            // fecha a porta de cima
            if (_x >= 9 * ROOM_SCALE && _x <= 13 * ROOM_SCALE - 1 && _y <= 2 * ROOM_SCALE - 1) pc = (_y < ROOM_SCALE) ? 1 : 2;
            var wx = _x + cx * RW, wy = _y + cy * RH;
            if (pc == 1) tilemap_set(coli_map, 1, wx, wy);
            else if (pc == 2) tilemap_set(coli_map, 2, wx, wy);
            else tilemap_set(floor_map, choose(1,1,1,1,1,1,1,1,1,1,1,2,2,3), wx, wy);
        }
    }

    var ox = cx * _w, oy = cy * _h;
    instance_create_layer(ox + _w / 2, oy + 64 * ROOM_SCALE, "instances2", obj_vendor);

    // 4 toras com itens: espada, arco, equipamento, pocao
    var ids = [equip_roll(4, "sword"), equip_roll(4, "bow"), equip_roll(5, "gear"), random_potion()];
    var cols = [4, 8, 12, 16];
    for (var i = 0; i < 4; i++) {
        var tx = ox + cols[i] * 16 * ROOM_SCALE, ty = oy + 6 * 16 * ROOM_SCALE;
        instance_create_layer(tx, ty, "instances2", obj_tora);
        var it = instance_create_layer(tx + 16, ty + 4, "instances2", obj_shop_item);
        it.item_id = ids[i];
        it.price = shop_price(ids[i]);
    }

    // portal de saida ja aberto
    var po = instance_create_layer(ox + _w - 64 * ROOM_SCALE, oy + _h - 56 * ROOM_SCALE, "instances2", obj_portal);
    po.label = "LEAVE SHOP";
    po.active_delay = 60;

    with (obj_player) {
        x = ox + _w / 2;
        y = oy + _h - 72 * ROOM_SCALE;
        entity_unstick();
    }
}

// =====================================================
// TUTORIAL DO PARRY: na primeira vez que vao te acertar,
// a tela pausa e aparece PARRY!  Clicou -> inimigo destruido.
// =====================================================
function parry_tutorial_try(_monster, _proj) {
    if (global.parry_learned || global.tut_active) return false;
    if (global.game_state != "playing" && global.game_state != "cleared") return false;
    global.tut_active = true;
    global.tut_monster = _monster;
    global.tut_proj = _proj;
    global.tut_timer = 0;
    return true;
}

function parry_tutorial_step() {
    global.tut_timer++;
    if (global.tut_timer < 20) return;
    if (mouse_check_button_pressed(mb_left) || keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)) {
        var _m = global.tut_monster;
        if (instance_exists(global.tut_proj)) {
            if (!instance_exists(_m)) _m = global.tut_proj.owner;
            parry_burst(global.tut_proj.x, global.tut_proj.y);
            instance_destroy(global.tut_proj);
        }
        if (instance_exists(_m) && _m.object_index == obj_monster) {
            parry_burst(_m.x, _m.y + 4);
            if (_m.is_boss) { _m.stun_timer = 60; monster_take_damage(_m, 40, obj_player.x, obj_player.y, 1, -1); }
            else _m.hp = 0;
        }
        if (instance_exists(obj_player)) obj_player.invincible_timer = 30;
        global.parry_learned = true;
        global.tut_active = false;
        game_toast("Attack as the enemy strikes to PARRY!", c_lime);
    }
}

function parry_tutorial_draw() {
    var gw = display_get_gui_width(), gh = display_get_gui_height();
    var a = min(1, global.tut_timer / 10);
    draw_set_alpha(0.45 * a); draw_set_color(c_black); draw_rectangle(0, 0, gw, gh, false); draw_set_alpha(1);
    var pulse = ((current_time div 120) mod 2 == 0);
    global.ui_font_file = FONT_HUD; // PARRY! com TerrabloX
    ui_text(gw / 2, gh / 2 - 70, "PARRY!", pulse ? c_lime : c_white, 3, fa_center, a);
    global.ui_font_file = FONT_FILE;
    if (global.tut_timer >= 20) {
        // texto de baixo com a Porto Buena
        if (!variable_global_exists("fnt_pb_hint")) {
            font_add_enable_aa(true);
            global.fnt_pb_hint = datafile_ok("Porto_Buena.otf") ? font_add("Porto_Buena.otf", 17, false, false, 32, 255) : -1;
        }
        if (global.fnt_pb_hint != -1) {
            draw_set_font(global.fnt_pb_hint);
            draw_set_halign(fa_center); draw_set_valign(fa_top);
            draw_set_alpha(a * 0.8); draw_set_color(c_black);
            draw_text(gw / 2 + 2, gh / 2 + 2, "Click to deflect the attack!");
            draw_set_alpha(a); draw_set_color(c_white);
            draw_text(gw / 2, gh / 2, "Click to deflect the attack!");
            draw_set_alpha(1); draw_set_halign(fa_left);
            ui_set_font();
        } else ui_text(gw / 2, gh / 2, "Click to deflect the attack!", c_white, 1, fa_center, a);
    }
}


// =====================================================
// ARENA DO CHEFE: fase de chefe = 1 sala fechada,
// sem labirinto, so com o chefe
// =====================================================
function boss_arena_build(_w, _h) {
    global.theme = "tilesad";   // tileset triste da sala do chefe
    var coli_map = layer_tilemap_get_id("tilecoli");
    var floor_map = scr_layergettile("tilesad");
    var cx = 2, cy = 2;
    var sw = sprite_get_width(spr_r_1);
    var sh = sprite_get_height(spr_r_1);

    for (var r = 0; r < global.maze_height; r++) for (var q = 0; q < global.maze_width; q++) global.maze[r][q] = 0;
    global.maze_start = [cx, cy];
    global.boss_room = [cx, cy];

    var _shd = instance_create_layer(cx * _w + _w / 2, cy * _h + _h / 2, "shadows", obj_roomshadow);
    _shd.image_xscale = ROOM_SCALE;
    _shd.image_yscale = ROOM_SCALE;

    // sala dobrada, sem extras (sem troncos e sem baus)
    var codes = room_codes(surf, 0, -1);
    var RW = sw * ROOM_SCALE, RH = sh * ROOM_SCALE;
    for (var _y = 0; _y < RH; _y++) {
        for (var _x = 0; _x < RW; _x++) {
            var pc = codes[_y * RW + _x];
            // fecha a porta de cima
            if (_x >= 9 * ROOM_SCALE && _x <= 13 * ROOM_SCALE - 1 && _y <= 2 * ROOM_SCALE - 1) pc = (_y < ROOM_SCALE) ? 1 : 2;
            var wx = _x + cx * RW, wy = _y + cy * RH;
            // paredes: pedra em preto e branco (ts_wall_gray, desenhada pelo walls_autotile)
            // chao: tileset triste 20 = chao liso (com detalhe 17)
            if (pc == 1) { tilemap_set(coli_map, 1, wx, wy); tilemap_set(floor_map, 0, wx, wy); }
            else if (pc == 2) { tilemap_set(coli_map, 2, wx, wy); tilemap_set(floor_map, 0, wx, wy); }
            else tilemap_set(floor_map, choose(20,20,20,20,20,20,20,20,20,20,20,17), wx, wy); // sem os tiles 1 e 16
        }
    }

    var ox = cx * _w, oy = cy * _h;
    with (obj_player) {
        x = ox + _w / 2;
        y = oy + _h - 72 * ROOM_SCALE;
        xspd = 0;
        yspd = 0;
        entity_unstick();
    }

    with (obj_monster) instance_destroy();
    var boss = instance_create_layer(ox + _w / 2, oy + 72 * ROOM_SCALE, "instances2", obj_monster);
    enemy_class_setup(boss, "boss");
    with (boss) {
        entity_unstick();
        home_cell = [cx, cy];
    }
}

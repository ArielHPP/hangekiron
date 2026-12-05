/// @description Sistema de colisao centralizado
// Conceito usado em projetos de roguelike/action RPG do GameMaker
// (ex.: tutoriais de Action RPG da SaraJS / Shaun Spalding):
// toda entidade se move com move_and_collide contra UMA lista de colisores
// (tilemap + objetos solidos). Assim o dash, o knockback e a caminhada
// usam a mesma regra e ninguem atravessa / fica preso nas paredes.

/// Retorna a lista de colisores da fase atual: [tilemap de colisao, obj_tora]
function game_colliders() {
    var _map = layer_tilemap_get_id("tilecoli");
    if (_map == -1) return [obj_tora, obj_xmas_tree];
    return [_map, obj_tora, obj_xmas_tree];
}

/// Move a instancia atual (self) com colisao e deslizamento nas paredes.
/// Divide movimentos grandes em pedacos pequenos para nunca "pular" uma parede.
function entity_move(_dx, _dy) {
    var _cols = game_colliders();
    var _dist = point_distance(0, 0, _dx, _dy);
    if (_dist <= 0) return;

    var _steps = max(1, ceil(_dist / 2));
    var _sx = _dx / _steps;
    var _sy = _dy / _steps;

    repeat (_steps) {
        move_and_collide(_sx, _sy, _cols);
    }
}

/// Retorna true se a instancia atual esta dentro de algo solido
function entity_is_stuck() {
    return place_meeting(x, y, game_colliders());
}

/// Se a instancia atual estiver presa em algo solido, procura o ponto livre
/// mais proximo em espiral e a coloca la. Retorna true se ficou livre.
function entity_unstick() {
    var _cols = game_colliders();
    if (!place_meeting(x, y, _cols)) return true;

    var _found = false;
    var _nx = x;
    var _ny = y;

    for (var _r = 2; _r <= 96 && !_found; _r += 2) {
        for (var _a = 0; _a < 360; _a += 22.5) {
            var _tx = x + lengthdir_x(_r, _a);
            var _ty = y + lengthdir_y(_r, _a);
            if (!place_meeting(_tx, _ty, _cols)) {
                _nx = _tx;
                _ny = _ty;
                _found = true;
                break;
            }
        }
    }

    if (_found) {
        x = _nx;
        y = _ny;
    }
    return _found;
}

/// Mantem a instancia atual dentro dos limites da room
function entity_clamp_to_room() {
    x = clamp(x, 8, room_width - 8);
    y = clamp(y, 8, room_height - 8);
}

/// Retorna a celula do labirinto [cx, cy] de um ponto do mundo
function maze_cell_of(_x, _y) {
    if (!instance_exists(obj_roomcreate)) return [0, 0];
    var _w = obj_roomcreate.width;
    var _h = obj_roomcreate.height;
    var _cx = clamp(floor(_x / _w), 0, global.maze_width - 1);
    var _cy = clamp(floor(_y / _h), 0, global.maze_height - 1);
    return [_cx, _cy];
}

// ==========================================
// CAMINHO DOS INIMIGOS (flow field por sala)
// Cada sala vira uma grade de 8px. A partir da celula do jogador e feito um BFS;
// cada monstro so olha para o vizinho com menor distancia e contorna paredes e toras.
// ==========================================
#macro PF_CS 8
#macro ROOM_SCALE 2   // salas com o dobro do tamanho (o formato em spr_r_1 e ampliado 2x)

function pf_reset() {
    global.pf_block = {};
    global.pf_key = "";
    global.pf_dist = -1;
    global.pf_room = [-1, -1];
}

/// Grade de bloqueio da sala (rodar dentro de um monstro: usa a mascara dele)
function pf_blocked(_room) {
    if (!variable_global_exists("pf_block")) pf_reset();
    var _k = string(_room[0]) + "_" + string(_room[1]);
    if (variable_struct_exists(global.pf_block, _k)) return global.pf_block[$ _k];
    var _rw = obj_roomcreate.width, _rh = obj_roomcreate.height;
    var _gw = _rw div PF_CS, _gh = _rh div PF_CS;
    var _rx = _room[0] * _rw, _ry = _room[1] * _rh;
    var _cols = game_colliders();
    var _b = array_create(_gw * _gh, 0);
    for (var j = 0; j < _gh; j++) {
        for (var i = 0; i < _gw; i++) {
            var _x = _rx + i * PF_CS + 4, _y = _ry + j * PF_CS + 4;
            if (_x < _rx + 24 || _x > _rx + _rw - 24 || _y < _ry + 16 || _y > _ry + _rh - 32 || place_meeting(_x, _y, _cols)) _b[j * _gw + i] = 1;
        }
    }
    global.pf_block[$ _k] = _b;
    return _b;
}

/// BFS a partir do alvo (so refaz quando o jogador muda de celula)
function pf_update(_room, _tx, _ty) {
    var _b = pf_blocked(_room);
    var _rw = obj_roomcreate.width, _rh = obj_roomcreate.height;
    var _gw = _rw div PF_CS, _gh = _rh div PF_CS;
    var _rx = _room[0] * _rw, _ry = _room[1] * _rh;
    var ci = clamp(floor((_tx - _rx) / PF_CS), 0, _gw - 1);
    var cj = clamp(floor((_ty - _ry) / PF_CS), 0, _gh - 1);
    var _key = string(_room[0]) + "_" + string(_room[1]) + "_" + string(ci) + "_" + string(cj);
    if (global.pf_key == _key) return;
    global.pf_key = _key;

    // alvo dentro de algo solido: usa a celula livre mais proxima
    if (_b[cj * _gw + ci]) {
        var _best = -1, _bd = 1000000;
        for (var j = 0; j < _gh; j++) for (var i = 0; i < _gw; i++) {
            if (_b[j * _gw + i]) continue;
            var _d = sqr(i - ci) + sqr(j - cj);
            if (_d < _bd) { _bd = _d; _best = j * _gw + i; }
        }
        if (_best < 0) { global.pf_dist = -1; return; }
        ci = _best mod _gw;
        cj = _best div _gw;
    }

    var _n = _gw * _gh;
    var _dist = array_create(_n, -1);
    var _q = array_create(_n, 0);
    var _h = 0, _t = 0;
    _dist[cj * _gw + ci] = 0;
    _q[_t] = cj * _gw + ci;
    _t++;
    while (_h < _t) {
        var c = _q[_h];
        _h++;
        var i = c mod _gw, j = c div _gw;
        for (var dj = -1; dj <= 1; dj++) for (var di = -1; di <= 1; di++) {
            if (di == 0 && dj == 0) continue;
            var ni = i + di, nj = j + dj;
            if (ni < 0 || nj < 0 || ni >= _gw || nj >= _gh) continue;
            var nn = nj * _gw + ni;
            if (_b[nn] || _dist[nn] >= 0) continue;
            if (di != 0 && dj != 0 && (_b[j * _gw + ni] || _b[nj * _gw + i])) continue;  // nao corta quina
            _dist[nn] = _dist[c] + 1;
            _q[_t] = nn;
            _t++;
        }
    }
    global.pf_dist = _dist;
    global.pf_room = [_room[0], _room[1]];
}

/// Linha livre entre dois pontos (self = monstro)
function pf_line_free(_x1, _y1, _x2, _y2) {
    var _cols = game_colliders();
    var _n = ceil(point_distance(_x1, _y1, _x2, _y2) / 6);
    for (var k = 1; k < _n; k++) {
        if (place_meeting(_x1 + (_x2 - _x1) * k / _n, _y1 + (_y2 - _y1) * k / _n, _cols)) return false;
    }
    return true;
}

/// Direcao do proximo passo do caminho (self = monstro). -1 = sem caminho / ja chegou
function pf_dir() {
    if (!is_array(global.pf_dist)) return -1;
    if (global.pf_room[0] != home_cell[0] || global.pf_room[1] != home_cell[1]) return -1;
    var _rw = obj_roomcreate.width, _rh = obj_roomcreate.height;
    var _gw = _rw div PF_CS, _gh = _rh div PF_CS;
    var _rx = home_cell[0] * _rw, _ry = home_cell[1] * _rh;
    var i = clamp(floor((x - _rx) / PF_CS), 0, _gw - 1);
    var j = clamp(floor((y - _ry) / PF_CS), 0, _gh - 1);
    var _cur = global.pf_dist[j * _gw + i];
    if (_cur == 0) return -1;
    var bi = -1, bj = -1, bd = (_cur < 0) ? 1000000 : _cur;
    var _rmax = (_cur < 0) ? 3 : 1;   // celula ruim: procura em volta
    for (var r = 1; r <= _rmax && bi < 0; r++) {
        for (var dj = -r; dj <= r; dj++) for (var di = -r; di <= r; di++) {
            var ni = i + di, nj = j + dj;
            if (ni < 0 || nj < 0 || ni >= _gw || nj >= _gh) continue;
            var d = global.pf_dist[nj * _gw + ni];
            if (d >= 0 && d < bd) { bd = d; bi = ni; bj = nj; }
        }
    }
    if (bi < 0) return -1;
    return point_direction(x, y, _rx + bi * PF_CS + 4, _ry + bj * PF_CS + 4);
}

/// Direcao de perseguicao: reto se a linha esta livre, senao segue o caminho
function monster_chase_dir(_dir, _p) {
    los_t--;
    if (los_t <= 0) {
        los_t = 6;
        los = pf_line_free(x, y, _p.x, _p.y);
    }
    if (los || is_boss) return _dir;
    var _d = pf_dir();
    return (_d == -1) ? _dir : _d;
}


// =====================================================
// PAREDES DE PEDRA (spr_walltiles / ts_wall, 9x3): o tilecoli continua so para colisao (invisivel)
// e uma camada "tilewall" desenha o pedaco certo de cada tile pelos vizinhos.
// teto (coli 1): moldura 3x3 col 3-5; bloco solto col 6 lin 0; cantos internos col 6-7 lin 1-2
// parede (coli 2): tijolos col 0-2 (esquerda/meio/direita), col 8 = 1 tile; lin 1 = topo, lin 2 = resto
// =====================================================
#macro SALA_W_TILES 44 // sala dobrada: 22x16 pixels do mapa * 2
#macro SALA_H_TILES 32
function _wall_cv(_m, _x, _y, _w, _h) {
    if (_x < 0 || _y < 0 || _x >= _w || _y >= _h) return 1;
    if (variable_global_exists("wall_box") && global.wall_box[_y * _w + _x]) return 0; // caixa nao conta como parede
    return tile_get_index(tilemap_get(_m, _x, _y));
}
/// Valor cru do tilecoli (paredes e caixas), usado para as sombras
function _coli_raw(_m, _x, _y, _w, _h) {
    if (_x < 0 || _y < 0 || _x >= _w || _y >= _h) return 1;
    return tile_get_index(tilemap_get(_m, _x, _y));
}
/// CAIXAS: blocos soltos no meio da sala (nao encostam na borda da sala) usam o spr_coli original.
/// So as paredes dos cantos (ligadas a borda da sala) usam o tileset de pedra.
function walls_find_boxes(_m, _w, _h) {
    var _rw = SALA_W_TILES, _rh = SALA_H_TILES;
    var _wall = array_create(_w * _h, 0), _st = [];
    for (var _y = 0; _y < _h; _y++) for (var _x = 0; _x < _w; _x++) {
        var _lx = _x mod _rw, _ly = _y mod _rh;
        if (_coli_raw(_m, _x, _y, _w, _h) != 0 && (_lx == 0 || _ly == 0 || _lx == _rw - 1 || _ly == _rh - 1)) {
            _wall[_y * _w + _x] = 1; array_push(_st, _y * _w + _x);
        }
    }
    var _dx = [1, -1, 0, 0], _dy = [0, 0, 1, -1];
    while (array_length(_st) > 0) {
        var _k = array_pop(_st), _cx = _k mod _w, _cy = _k div _w;
        for (var d = 0; d < 4; d++) {
            var _nx = _cx + _dx[d], _ny = _cy + _dy[d];
            if (_nx < 0 || _ny < 0 || _nx >= _w || _ny >= _h) continue;
            if ((_nx div _rw) != (_cx div _rw) || (_ny div _rh) != (_cy div _rh)) continue; // mesma sala
            var _nk = _ny * _w + _nx;
            if (_wall[_nk] || _coli_raw(_m, _nx, _ny, _w, _h) == 0) continue;
            _wall[_nk] = 1; array_push(_st, _nk);
        }
    }
    var _box = array_create(_w * _h, 0);
    for (var i = 0; i < _w * _h; i++) if (!_wall[i] && _coli_raw(_m, i mod _w, i div _w, _w, _h) != 0) _box[i] = 1;
    return _box;
}
function walls_autotile() {
    var _cl = layer_get_id("tilecoli");
    if (_cl == -1) return;
    var _cm = layer_tilemap_get_id(_cl);
    var _w = tilemap_get_width(_cm), _h = tilemap_get_height(_cm);
    var _ly = layer_get_id("tilewall");
    if (_ly == -1) _ly = layer_create(layer_get_depth(_cl) - 1, "tilewall");
    var _tm = layer_tilemap_create(_ly, 0, 0, (global.theme == "tilesad") ? ts_wall_gray : ts_wall, _w, _h); // arena do chefe: pedra em preto e branco
    layer_set_visible(_cl, false);
    global.wall_box = walls_find_boxes(_cm, _w, _h);
    // camada das caixas (tileset original ts_coli: 1 = topo, 2 = frente)
    var _bl = layer_get_id("tilebox");
    if (_bl == -1) _bl = layer_create(layer_get_depth(_cl) - 2, "tilebox");
    var _bm = layer_tilemap_create(_bl, 0, 0, ts_coli, _w, _h);
    for (var _y = 0; _y < _h; _y++) for (var _x = 0; _x < _w; _x++) {
        if (global.wall_box[_y * _w + _x]) tilemap_set(_bm, _coli_raw(_cm, _x, _y, _w, _h), _x, _y);
        var _c = _wall_cv(_cm, _x, _y, _w, _h);
        if (_c == 0) continue;
        var _col = 4, _row = 1;
        if (_c == 2) {
            var _l = (_wall_cv(_cm, _x - 1, _y, _w, _h) == 2), _r = (_wall_cv(_cm, _x + 1, _y, _w, _h) == 2);
            _row = (_wall_cv(_cm, _x, _y - 1, _w, _h) == 2) ? 2 : 1;
            _col = (!_l && !_r) ? 8 : (!_l ? 0 : (!_r ? 2 : 1));
        } else {
            var _n = (_wall_cv(_cm, _x, _y - 1, _w, _h) == 1), _s = (_wall_cv(_cm, _x, _y + 1, _w, _h) == 1);
            var _we = (_wall_cv(_cm, _x - 1, _y, _w, _h) == 1), _e = (_wall_cv(_cm, _x + 1, _y, _w, _h) == 1);
            if ((!_we && !_e) || (!_n && !_s)) { _col = 6; _row = 0; }
            else {
                _col = !_we ? 3 : (!_e ? 5 : 4);
                _row = !_n ? 0 : (!_s ? 2 : 1);
                if (_col == 4 && _row == 1) {
                    if (_wall_cv(_cm, _x - 1, _y - 1, _w, _h) != 1) { _col = 6; _row = 1; }
                    else if (_wall_cv(_cm, _x + 1, _y - 1, _w, _h) != 1) { _col = 7; _row = 1; }
                    else if (_wall_cv(_cm, _x - 1, _y + 1, _w, _h) != 1) { _col = 6; _row = 2; }
                    else if (_wall_cv(_cm, _x + 1, _y + 1, _w, _h) != 1) { _col = 7; _row = 2; }
                }
            }
        }
        tilemap_set(_tm, _row * 9 + _col, _x, _y);
    }
    // sombras das paredes no chao (embaixo e a direita), guardadas como retangulos
    global.wall_shadows = [];
    for (var _y = 1; _y < _h; _y++) for (var _x = 0; _x < _w; _x++) {
        if (_coli_raw(_cm, _x, _y, _w, _h) != 0) continue;
        var _up = (_coli_raw(_cm, _x, _y - 1, _w, _h) != 0);
        if (_up) array_push(global.wall_shadows, [_x * 16, _y * 16, 16, 4]);
        if (_x > 0 && _coli_raw(_cm, _x - 1, _y, _w, _h) != 0) array_push(global.wall_shadows, [_x * 16, _y * 16 + (_up ? 4 : 0), 3, _up ? 12 : 16]);
    }
    // camada de sombras entre o chao e os personagens
    var _sl = layer_get_id("shadowlayer");
    if (_sl == -1) _sl = layer_create(250 - 1, "shadowlayer");
    layer_script_begin(_sl, shadows_layer_draw);
}

/// Desenha as sombras pixeladas das paredes (so as que estao na tela) e das toras
function shadows_layer_draw() {
    if (event_type != ev_draw || event_number != ev_draw_normal) return;
    var _vx = camera_get_view_x(view_camera[0]), _vy = camera_get_view_y(view_camera[0]);
    var _vw = camera_get_view_width(view_camera[0]), _vh = camera_get_view_height(view_camera[0]);
    if (variable_global_exists("wall_shadows")) {
        draw_set_alpha(0.28); draw_set_color(c_black);
        var _n = array_length(global.wall_shadows);
        for (var i = 0; i < _n; i++) {
            var _r = global.wall_shadows[i];
            if (_r[0] + _r[2] < _vx || _r[0] > _vx + _vw || _r[1] + _r[3] < _vy || _r[1] > _vy + _vh) continue;
            draw_rectangle(_r[0], _r[1], _r[0] + _r[2] - 1, _r[1] + _r[3] - 1, false);
        }
        draw_set_alpha(1); draw_set_color(c_white);
    }
    // toras nao tem sombra
}

// =====================================================
// TORAS QUEBRAVEIS: cada arma/escudo tem alcance de quebra diferente (flecha = voo inteiro)
// =====================================================
function tora_break_range(_id) {
    switch (_id) {
        case "eq_sword_start": return 26;
        case "eq_bloodsword": return 34;
        case "eq_bloodsword_plus": return 42;
        case "eq_sword_fire": case "eq_sword_ice": return 48;
        case "eq_shield_wood": return 14;
        case "eq_shield_iron": return 20;
        case "eq_shield_spiked": return 28;
        case "eq_shield_magic": return 36;
    }
    return 0;
}
function tora_break(_t) {
    with (_t) {
        repeat (16) {
            var _f = instance_create_layer(x + 16 + random_range(-10, 10), y + 16 + random_range(-10, 10), "instances2", obj_pickup_fx);
            _f.image_blend = choose(make_color_rgb(214, 140, 70), make_color_rgb(140, 80, 40), (global.theme == "tilesnow") ? c_white : make_color_rgb(90, 200, 90));
            _f.speed = random_range(1.5, 4);
            _f.direction = random(360);
        }
        instance_destroy();
    }
    global.screen_shake = max(global.screen_shake, 3);
    sfx_play(snd_enemy_damage);
    pf_reset(); // caminho dos inimigos muda
}
/// Quebra as toras ao alcance na frente de (_px,_py). _dir < 0 = qualquer direcao
function tora_break_near(_px, _py, _range, _dir) {
    if (global.in_shop || _range <= 0) return false;
    var _l = [], _any = false;
    with (obj_tora) {
        var _cx = x + 16, _cy = y + 16, _d = point_distance(_px, _py, _cx, _cy) - 16;
        if (_d <= _range && (_dir < 0 || _d < 6 || abs(angle_difference(point_direction(_px, _py, _cx, _cy), _dir)) <= 80)) array_push(_l, id);
    }
    for (var i = 0; i < array_length(_l); i++) { tora_break(_l[i]); _any = true; }
    return _any;
}

/// Gera o conteudo de todas as salas do labirinto (chamado pelo obj_roomcreate)
/// - Sala inicial: sem monstros e sem obstaculos extras
/// - Fase de chefe: NENHUM monstro comum (o chefe e criado depois na sala mais distante)
/// - Metade das salas: MONSTROS (3 ate a fase 10, 4 depois). Outra metade: RECOMPENSA (1 bau, sem monstro)
function scr_generatesalas(w, h) {
    var f = global.fase_atual;
    var boss_phase = fase_is_boss(f);

    // Bioma muda a cada bloco de 5 fases (grama / neve / grama / neve)
    global.theme = (((f - 1) div FASE_BOSS_A_CADA) mod 2 == 0) ? "tilegrass" : "tilesnow";

    var coli_map = layer_tilemap_get_id("tilecoli");
    var floor_map = scr_layergettile(global.theme);

    // Quantos monstros cada sala de monstros tem (fixo): 3 ate a fase 10, 4 depois
    var room_monsters_fixed = (f <= 10) ? 3 : 4;

    // Guarda os pontos de spawn para criar DEPOIS das paredes (evita nascer dentro delas)
    var spawn_monsters = [];
    var spawn_chests = [];

    // Divide as salas (menos a inicial) meio a meio:
    // salas de MONSTROS e salas de RECOMPENSA (bau, sem monstro)
    var _rooms = [];
    for (var ry = 0; ry < global.maze_height; ry++) {
        for (var rx = 0; rx < global.maze_width; rx++) {
            if (rx == global.maze_start[0] && ry == global.maze_start[1]) continue;
            array_push(_rooms, [rx, ry]);
        }
    }
    for (var si = array_length(_rooms) - 1; si > 0; si--) {
        var sj = irandom(si);
        var _tmp = _rooms[si];
        _rooms[si] = _rooms[sj];
        _rooms[sj] = _tmp;
    }
    var _n_monster_rooms = ceil(array_length(_rooms) / 2);
    var _is_monster_room = array_create(global.maze_height * global.maze_width, false);
    for (var mi = 0; mi < _n_monster_rooms; mi++) _is_monster_room[_rooms[mi][1] * global.maze_width + _rooms[mi][0]] = true;

    for (var yy = 0; yy < global.maze_height; yy++) {
        for (var xx = 0; xx < global.maze_width; xx++) {

            var sala = global.maze[yy][xx];
            var is_start = (xx == global.maze_start[0] && yy == global.maze_start[1]);
            var is_boss_room = boss_phase && (xx == global.boss_room[0] && yy == global.boss_room[1]);

            // Sombra da sala (dobrada junto com a sala)
            var _sh_inst = instance_create_layer(xx * w + w / 2, yy * h + h / 2, "shadows", obj_roomshadow);
            _sh_inst.image_xscale = ROOM_SCALE;
            _sh_inst.image_yscale = ROOM_SCALE;

            // Obstaculos extras: sala inicial e arena do chefe ficam abertas
            var extra = -1;
            if (!is_start && !is_boss_room) extra = irandom_range(1, sprite_get_number(spr_r_extras) - 1);

            // Monta os tiles da sala dobrada (formato 2x, extras do mesmo tamanho em posicao dobrada)
            var codes = room_codes(surf, max(0, sala - 1), extra);
            var RW = sprite_get_width(spr_r_1) * ROOM_SCALE;
            var RH = sprite_get_height(spr_r_1) * ROOM_SCALE;

            // Tipo da sala: inicial (vazia), chefe, monstros ou recompensa
            var room_kind = "reward";
            if (is_start) room_kind = "start";
            else if (boss_phase) room_kind = is_boss_room ? "boss" : "reward";
            else if (_is_monster_room[yy * global.maze_width + xx]) room_kind = "monster";
            var floor_pts = [];
            var blue_pts = [];

            for (var _y = 0; _y < RH; _y++) {
                for (var _x = 0; _x < RW; _x++) {
                    var pc = codes[_y * RW + _x];
                    var world_x = _x + xx * RW;
                    var world_y = _y + yy * RH;
                    var px = _x * tilesize + xx * w + tilesize / 2;
                    var py = _y * tilesize + yy * h + tilesize / 2;
                    var dist_center = point_distance(_x * tilesize, _y * tilesize, w / 2, h / 2);

                    // Colisao: vermelho = teto (1), roxo = parede (2)
                    if (pc == 1) tilemap_set(coli_map, 1, world_x, world_y);
                    else if (pc == 2) tilemap_set(coli_map, 2, world_x, world_y);
                    // Chao (0 = preto, 3 = azul/bau)
                    else if (pc == 0 || pc == 3) {
                        tilemap_set(floor_map, choose(1,1,1,1,1,1,1,1,1,1,1,2,2,3), world_x, world_y);
                        // Guarda os pontos livres (monstros longe do centro, bau no azul)
                        if (pc == 0 && dist_center > 50 * ROOM_SCALE) array_push(floor_pts, [px, py]);
                        if (pc == 3) array_push(blue_pts, [px, py]);
                    }
                    // Tora (obstaculo)
                    else if (pc == 4) {
                        tilemap_set(floor_map, 1, world_x, world_y);
                        instance_create_layer(_x * tilesize + xx * w, _y * tilesize + yy * h, "instances2", obj_tora);
                    }
                }
            }

            if (room_kind == "monster") {
                // Quantidade fixa, espalhados (pelo menos 32px entre eles)
                for (var fi = array_length(floor_pts) - 1; fi > 0; fi--) {
                    var fj = irandom(fi);
                    var _ft = floor_pts[fi];
                    floor_pts[fi] = floor_pts[fj];
                    floor_pts[fj] = _ft;
                }
                var _got = [];
                for (var pass = 0; pass < 2; pass++) {
                    for (var k = 0; k < array_length(floor_pts) && array_length(_got) < room_monsters_fixed; k++) {
                        var _pt = floor_pts[k];
                        var _ok = true;
                        for (var g = 0; g < array_length(_got); g++) {
                            if (_got[g] == _pt) { _ok = false; break; }
                            if (pass == 0 && point_distance(_got[g][0], _got[g][1], _pt[0], _pt[1]) < 32) { _ok = false; break; }
                        }
                        if (_ok) array_push(_got, _pt);
                    }
                }
                for (var g2 = 0; g2 < array_length(_got); g2++) array_push(spawn_monsters, _got[g2]);
            }
            else if (room_kind == "reward") {
                // 1 bau no lugar azul (ou no chao, se a sala nao tiver azul)
                var _pts = (array_length(blue_pts) > 0) ? blue_pts : floor_pts;
                if (array_length(_pts) > 0) array_push(spawn_chests, _pts[irandom(array_length(_pts) - 1)]);
            }
        }
    }

    // Agora que todas as paredes existem, cria monstros e baus em lugares livres
    for (var i = 0; i < array_length(spawn_monsters); i++) {
        var m = instance_create_layer(spawn_monsters[i][0], spawn_monsters[i][1], "instances2", obj_monster);
        with (m) {
            entity_unstick();
            home_cell = maze_cell_of(x, y);
        }
    }
    for (var j = 0; j < array_length(spawn_chests); j++) {
        var c = instance_create_layer(spawn_chests[j][0], spawn_chests[j][1], "instances2", obj_chest);
        with (c) entity_unstick();
    }
}


// Le um frame de sprite de sala em codigos: -1 vazio, 0 chao, 1 teto, 2 parede, 3 bau (azul), 4 tora (branco)
function room_read_codes(_surf, _spr, _frame) {
    var sw = sprite_get_width(spr_r_1), sh = sprite_get_height(spr_r_1);
    surface_set_target(_surf);
    draw_clear_alpha(c_black, 0);
    draw_sprite(_spr, _frame, 0, 0);
    surface_reset_target();
    var out = array_create(sw * sh, -1);
    for (var _y = 0; _y < sh; _y++) {
        for (var _x = 0; _x < sw; _x++) {
            var c = surface_getpixel(_surf, _x, _y);
            var v = -1;   // transparente/preto
            if (c == c_red) v = 1;
            else if (c == c_fuchsia) v = 2;
            else if (c == c_blue) v = 3;
            else if (c == c_white) v = 4;
            out[_y * sw + _x] = v;
        }
    }
    return out;
}

/// Sala DOBRADA: cada pixel do formato (portas/paredes) vira 2x2 tiles.
/// Cada grupo de extras mantem o tamanho e vai para a posicao dobrada
/// (o que estava perto do canto fica mais no canto, ex.: as toras).
function room_codes(_surf, _base_frame, _extra_frame) {
    var sw = sprite_get_width(spr_r_1), sh = sprite_get_height(spr_r_1);
    var RW = sw * ROOM_SCALE, RH = sh * ROOM_SCALE;
    var base = room_read_codes(_surf, spr_r_1, _base_frame);
    var out = array_create(RW * RH, 0);
    for (var ty = 0; ty < RH; ty++) {
        for (var tx = 0; tx < RW; tx++) {
            var c = base[(ty div ROOM_SCALE) * sw + (tx div ROOM_SCALE)];
            // tronco: 1 pixel vira UM tronco 32x32 (2x2 tiles) no canto do bloco; o resto do bloco e chao
            if (c == 4 && ((tx mod ROOM_SCALE) != 0 || (ty mod ROOM_SCALE) != 0)) c = 0;
            out[ty * RW + tx] = (c < 0) ? 0 : c;
        }
    }
    if (_extra_frame < 0) return out;

    var ex = room_read_codes(_surf, spr_r_extras, _extra_frame);
    var seen = array_create(sw * sh, false);
    for (var i = 0; i < sw * sh; i++) {
        if (ex[i] < 0 || seen[i]) continue;
        // junta o grupo (pixels encostados)
        var comp = [];
        var st = [i];
        seen[i] = true;
        while (array_length(st) > 0) {
            var cc = array_pop(st);
            array_push(comp, cc);
            var cx = cc mod sw, cy = cc div sw;
            for (var dy = -1; dy <= 1; dy++) for (var dx = -1; dx <= 1; dx++) {
                var nx = cx + dx, ny = cy + dy;
                if (nx < 0 || ny < 0 || nx >= sw || ny >= sh) continue;
                var nn = ny * sw + nx;
                if (!seen[nn] && ex[nn] >= 0) { seen[nn] = true; array_push(st, nn); }
            }
        }
        // desloca o grupo inteiro para a posicao dobrada
        var sx = 0, sy = 0;
        for (var k = 0; k < array_length(comp); k++) { sx += comp[k] mod sw; sy += comp[k] div sw; }
        var ox = round(sx / array_length(comp) + 0.5);
        var oy = round(sy / array_length(comp) + 0.5);
        for (var k2 = 0; k2 < array_length(comp); k2++) {
            var pcx = (comp[k2] mod sw) + ox, pcy = (comp[k2] div sw) + oy;
            if (pcx < 0 || pcy < 0 || pcx >= RW || pcy >= RH) continue;
            var kk = pcy * RW + pcx;
            if (out[kk] == 1 || out[kk] == 2) continue;   // nao mexe nas paredes da sala
            var v = ex[comp[k2]];
            if (v == 4) {
                // tora ocupa 2x2 tiles: so coloca se couber
                if (pcx + 1 >= RW || pcy + 1 >= RH) continue;
                var _a = out[kk + 1], _b = out[kk + RW], _c = out[kk + RW + 1];
                if (_a == 1 || _a == 2 || _b == 1 || _b == 2 || _c == 1 || _c == 2) continue;
            }
            out[kk] = v;
        }
    }
    return out;
}

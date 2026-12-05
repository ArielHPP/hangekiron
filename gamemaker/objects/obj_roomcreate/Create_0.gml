pf_reset(); // caminho dos inimigos: limpa a grade da fase anterior
tilesize=16
width=sprite_width*tilesize*ROOM_SCALE   // sala dobrada
height=sprite_height*tilesize*ROOM_SCALE
surf=surface_create(sprite_width,sprite_height)

rwidth=floor(room_width/width)
rheight=floor(room_height/height)

/////////labirinyo abaixoooooooo







// ===================================
// CONFIGURAÇÕES
// ===================================

randomize();
game_ensure_globals();

var maze_w = rwidth;
var maze_h = rheight;

var extra_connections = 3;

global.maze_width = maze_w;
global.maze_height = maze_h;


// ===================================
// DIREÇÕES
// ===================================

// [dx, dy, minha porta, porta oposta]

var dirs = [
    [0, -1, 1, 2],
    [0,  1, 2, 1],
    [-1, 0, 4, 8],
    [1,  0, 8, 4]
];


// ===================================
// CRIAR MATRIZ
// ===================================

global.maze = array_create(maze_h);
var visited = array_create(maze_h);

for (var row = 0; row < maze_h; row++) {
    global.maze[row] = array_create(maze_w, 0);
    visited[row] = array_create(maze_w, false);
}


// ===================================
// INÍCIO ALEATÓRIO
// ===================================

// primeira fase de neve (TREE_FASE): comeca no meio do mapa, sala vazia com a arvore de natal
var _tree_phase = (global.fase_atual == TREE_FASE && !global.in_shop);
var start_x = _tree_phase ? 2 : irandom(maze_w - 1);
var start_y = _tree_phase ? 2 : irandom(maze_h - 1);

global.maze_start = [start_x, start_y];

visited[start_y][start_x] = true;


// ===================================
// RANDOMIZED PRIM
// ===================================

// Fronteiras: [posição x, posição y, direção]

var frontier = [];


// Adiciona fronteiras iniciais

for (var d = 0; d < 4; d++) {

    var next_x = start_x + dirs[d][0];
    var next_y = start_y + dirs[d][1];

    if (next_x < 0 || next_x >= maze_w ||
        next_y < 0 || next_y >= maze_h) {
        continue;
    }

    if (!visited[next_y][next_x]) {
        array_push(frontier, [start_x, start_y, d]);
    }
}


// Expansão

while (array_length(frontier) > 0) {

    var index = irandom(array_length(frontier) - 1);
    var edge = frontier[index];

    array_delete(frontier, index, 1);

    var room_x = edge[0];
    var room_y = edge[1];
    var dir = edge[2];

    var next_x = room_x + dirs[dir][0];
    var next_y = room_y + dirs[dir][1];

    if (visited[next_y][next_x]) {
        continue;
    }

    // Conectar salas

    global.maze[room_y][room_x] |= dirs[dir][2];
    global.maze[next_y][next_x] |= dirs[dir][3];

    visited[next_y][next_x] = true;


    // Adicionar novas fronteiras

    for (var d = 0; d < 4; d++) {

        var frontier_x = next_x + dirs[d][0];
        var frontier_y = next_y + dirs[d][1];

        if (frontier_x < 0 || frontier_x >= maze_w ||
            frontier_y < 0 || frontier_y >= maze_h) {
            continue;
        }

        if (!visited[frontier_y][frontier_x]) {
            array_push(frontier, [next_x, next_y, d]);
        }
    }
}

// ===================================
// SALA DO CHEFE = sala mais distante do inicio (BFS pelas portas)
// ===================================
var dist_map = array_create(maze_h);
for (var row = 0; row < maze_h; row++) dist_map[row] = array_create(maze_w, -1);
dist_map[start_y][start_x] = 0;
var queue = [[start_x, start_y]];
var far_cell = [start_x, start_y];
var far_d = 0;
while (array_length(queue) > 0) {
    var cur = queue[0];
    array_delete(queue, 0, 1);
    var cd = dist_map[cur[1]][cur[0]];
    if (cd > far_d) { far_d = cd; far_cell = [cur[0], cur[1]]; }
    for (var d = 0; d < 4; d++) {
        if ((global.maze[cur[1]][cur[0]] & dirs[d][2]) == 0) continue;
        var nx = cur[0] + dirs[d][0];
        var ny = cur[1] + dirs[d][1];
        if (nx < 0 || nx >= maze_w || ny < 0 || ny >= maze_h) continue;
        if (dist_map[ny][nx] != -1) continue;
        dist_map[ny][nx] = cd + 1;
        array_push(queue, [nx, ny]);
    }
}
global.boss_room = far_cell;
global.maze_dist = dist_map;

global.known_map = array_create(global.maze_height);
for (var row = 0; row < global.maze_height; row++) {
    global.known_map[row] = array_create(global.maze_width, 0);
}

// ===================================
// LOJA: so a sala do vendedor (1 vez a cada 5 fases)
// ===================================
if (global.in_shop) {
    shop_build(width, height);
    sprite_index = spr_r_1;
    with (obj_weapon) { if (!picked_up) instance_destroy(); }
    with (obj_cam) { x = obj_player.x; y = obj_player.y; }
}
// ===================================
// FASE DE CHEFE: uma unica sala, sem labirinto, so o chefe
// ===================================
else if (fase_is_boss(global.fase_atual)) {
    boss_arena_build(width, height);
    sprite_index = spr_r_1;
    with (obj_weapon) { if (!picked_up) instance_destroy(); }
    with (obj_cam) { x = obj_player.x; y = obj_player.y; }
}
else {
    // ===================================
    // GERAR SALAS (paredes, chao, baus, monstros)
    // ===================================
    scr_generatesalas(width, height);
    sprite_index = spr_r_1;

    // ===================================
    // JOGADOR no centro da sala inicial
    // ===================================
    if (instance_exists(obj_player)) {
        with (obj_player) {
            x = global.maze_start[0] * other.width + other.width / 2;
            y = global.maze_start[1] * other.height + other.height / 2 + (_tree_phase ? 60 : 0);
            xspd = 0;
            yspd = 0;
            entity_unstick();
        }
        with (obj_cam) {
            x = obj_player.x;
            y = obj_player.y;
        }
    }
    if (_tree_phase) instance_create_layer(global.maze_start[0] * width + width / 2, global.maze_start[1] * height + height / 2 + 19, "instances2", obj_xmas_tree); // topo da base de neve na grade de 16

    // Espada inicial (so na fase 1 e se o jogador ainda estiver sem arma)
    with (obj_weapon) {
        if (!picked_up) {
            if (global.fase_atual == 1 && instance_exists(obj_player) && obj_player.equipment[0] == "" && obj_player.bag[0] == "") {
                x = obj_player.x + 28;
                y = obj_player.y + 4;
            } else {
                instance_destroy();
            }
        }
    }

    // ===================================
    // CHEFE (fases 5, 10, 15, 20)
    // ===================================
    if (fase_is_boss(global.fase_atual)) {
        with (obj_monster) instance_destroy(); // seguranca: nada de monstro comum em fase de chefe
        var bx = global.boss_room[0] * width + width / 2;
        var by = global.boss_room[1] * height + height / 2 - 24;
        var boss = instance_create_layer(bx, by, "instances2", obj_monster);
        enemy_class_setup(boss, "boss");
        with (boss) {
            entity_unstick();
            home_cell = [global.boss_room[0], global.boss_room[1]];
        }
    }
    // ===================================
    // VERIFICACAO: fase normal precisa ter monstros
    // ===================================
    else {
        var minimo = 4 + (global.fase_atual div 3);
        var tentativas = 0;
        while (instance_number(obj_monster) < minimo && tentativas < 200) {
            tentativas++;
            var cx = irandom(maze_w - 1);
            var cy = irandom(maze_h - 1);
            if (cx == start_x && cy == start_y) continue;
            var mx = cx * width + irandom_range(64, width - 64);
            var my = cy * height + irandom_range(48, height - 64);
            var m = instance_create_layer(mx, my, "instances2", obj_monster);
            with (m) {
                if (!entity_unstick()) instance_destroy();
                else home_cell = maze_cell_of(x, y);
            }
        }

        // EATER garantido: pelo menos 1 por fase (2 a partir da fase 6), fora da sala inicial
        var _quer = (global.fase_atual >= 6) ? 2 : 1;
        var _tem = 0;
        with (obj_monster) if (enemy_class == "eater") _tem++;
        var _sx = start_x, _sy = start_y, _rw = width, _rh = height;
        with (obj_monster) {
            if (_tem >= _quer) break;
            if (enemy_class == "eater" || enemy_class == "boss") continue;
            if (floor(x / _rw) == _sx && floor(y / _rh) == _sy) continue;
            enemy_class_setup(id, "eater");
            _tem++;
        }
    }
}

walls_autotile(); // paredes de pedra
global.coli_map = layer_tilemap_get_id("tilecoli");

// Registra quantos monstros foram criados nesta fase
global.inimigos_gerados = instance_number(obj_monster);

// Sinaliza que a geracao terminou
global.geracao_finalizada = true;
global.transicao_em_andamento = false;
global.fase_limpa = false;
if (global.game_state != "victory") global.game_state = "playing";

// Aviso de inicio de fase
var _sub = "Defeat all monsters";
if (fase_is_boss(global.fase_atual)) _sub = "BOSS! Defeat Aztrio";
else if (fase_is_checkpoint(global.fase_atual) && global.fase_atual > 1) _sub = "Checkpoint saved!";
if (global.in_shop) game_banner("SHOP", "Spend your emeralds!  Level " + string(global.fase_atual) + " next", 150);
else game_banner("LEVEL " + string(global.fase_atual) + "/" + string(FASE_TOTAL), _sub, 150);

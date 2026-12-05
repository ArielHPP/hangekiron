/// @description Progressao de fases, checkpoints, morte e vitoria
//
// Fluxo:
//  - 20 fases. Fases 5, 10, 15 e 20 sao de CHEFE (sem monstros comuns).
//  - Checkpoints nas fases 1, 6, 11 e 16 (logo depois de cada chefe).
//  - Matou todos os monstros -> aparece um portal -> entra -> proxima fase.
//  - A proxima fase e gerada com room_restart(): todos os objetos antigos
//    (monstros, baus, itens, efeitos, tiles) sao apagados e um labirinto novo e criado.
//  - Os atributos do jogador sao salvos em global.player_data antes da troca.
//  - Morreu -> volta para o ultimo checkpoint com os atributos daquele momento.
//  - Venceu o chefe da fase 20 -> tela de vitoria.

#macro FASE_TOTAL 20
#macro FASE_BOSS_A_CADA 5

/// Comeca uma partida nova do zero
#macro TREE_FASE 6

function game_new_run() {
    global.mimic_opened = 0;            // baus normais abertos desde o ultimo mimico
    global.guide_done = false;          // guia de controles some ao sair da primeira sala
    global.fase_atual = 1;
    global.total_fases = FASE_TOTAL;
    global.player_data = undefined;
    global.checkpoint_fase = 1;
    global.checkpoint_data = undefined;
    global.game_state = "playing";      // playing | cleared | dead | victory
    global.state_timer = 0;
    global.geracao_finalizada = false;
    global.transicao_em_andamento = false;
    global.fase_limpa = false;
    global.inimigos_gerados = 0;
    global.mortes = 0;
    global.run_frames = 0;
    global.banner_text = "";
    global.banner_sub = "";
    global.banner_timer = 0;
    global.toast_text = "";
    global.toast_col = c_white;
    global.toast_timer = 0;
    if (!variable_global_exists("dash_learned")) global.dash_learned = false;
    if (!variable_global_exists("dash_uses")) global.dash_uses = 0;
    if (!variable_global_exists("parry_learned")) global.parry_learned = false;
    global.inv_open = false;
    global.inv_sel_where = "";
    global.inv_sel_i = 0;
    global.tut_active = false;
    global.tut_monster = noone;
    global.tut_proj = noone;
    global.tut_timer = 0;
    global.cards = [];
    global.card_hover = -1;
    global.cards_pending = true;     // cartas antes da fase 1
    global.in_shop = false;
    global.pending_toast = "";
    global.screen_shake = 0;
    global.parry_flash = 0;
    global.world_texts = [];
}

/// Garante que todas as globais existem (caso o jogo comece direto na Room1)
function game_ensure_globals() {
    if (!variable_global_exists("cam_width")) { global.cam_width = 416; global.cam_heigth = 240; global.pixel_res = 2; }
    if (!variable_global_exists("facing_dir")) global.facing_dir = 270;
    if (!variable_global_exists("fase_atual")) game_new_run();
    if (!variable_global_exists("game_state")) global.game_state = "playing";
    if (!variable_global_exists("dash_learned")) global.dash_learned = false;
    if (!variable_global_exists("dash_uses")) global.dash_uses = 0;
    if (!variable_global_exists("banner_timer")) global.banner_timer = 0;
    if (!variable_global_exists("toast_timer")) { global.toast_timer = 0; global.toast_text = ""; global.toast_col = c_white; }
    if (!variable_global_exists("mortes")) global.mortes = 0;
    if (!variable_global_exists("run_frames")) global.run_frames = 0;
    if (!variable_global_exists("checkpoint_fase")) { global.checkpoint_fase = 1; global.checkpoint_data = undefined; }
    if (!variable_global_exists("player_data")) global.player_data = undefined;
    if (!variable_global_exists("fase_limpa")) global.fase_limpa = false;
    if (!variable_global_exists("transicao_em_andamento")) global.transicao_em_andamento = false;
    if (!variable_global_exists("geracao_finalizada")) global.geracao_finalizada = false;
    if (!variable_global_exists("parry_learned")) global.parry_learned = false;
    if (!variable_global_exists("inv_open")) { global.inv_open = false; global.inv_sel_where = ""; global.inv_sel_i = 0; }
    if (!variable_global_exists("tut_active")) { global.tut_active = false; global.tut_monster = noone; global.tut_proj = noone; global.tut_timer = 0; }
    if (!variable_global_exists("cards")) { global.cards = []; global.card_hover = -1; }
    if (!variable_global_exists("cards_pending")) global.cards_pending = false;
    if (!variable_global_exists("in_shop")) global.in_shop = false;
    if (!variable_global_exists("pending_toast")) global.pending_toast = "";
    if (!variable_global_exists("screen_shake")) { global.screen_shake = 0; global.parry_flash = 0; }
    if (!variable_global_exists("world_texts")) global.world_texts = [];
}

function fase_is_boss(_f) {
    return (_f == FASE_TOTAL); // unico chefe: fase 20
}

function fase_is_checkpoint(_f) {
    return ((_f - 1) % FASE_BOSS_A_CADA) == 0;
}

/// Copia profunda de struct/array (para o checkpoint nao ser alterado depois)
function data_clone(_data) {
    if (is_undefined(_data)) return undefined;
    return json_parse(json_stringify(_data));
}

/// Mostra um aviso grande no meio da tela
function game_banner(_text, _sub, _frames) {
    global.banner_text = _text;
    global.banner_sub = _sub;
    global.banner_timer = _frames;
}

/// Mensagem pequena (itens coletados etc.)
function game_toast(_text, _col) {
    global.toast_text = _text;
    global.toast_col = _col;
    global.toast_timer = 150;
}

/// Destroi tudo que pertence a fase atual (usado antes de trocar de fase)
function game_cleanup_level() {
    dark_reset();
    with (obj_monster) instance_destroy(id, false);
    with (obj_chest) instance_destroy(id, false);
    with (obj_pickup) instance_destroy(id, false);
    with (obj_equip_pickup) instance_destroy(id, false);
    with (obj_proj_parryable) instance_destroy(id, false);
    with (obj_arrow) instance_destroy(id, false);
    with (obj_portal) instance_destroy(id, false);
    with (obj_death_fx) instance_destroy(id, false);
    with (obj_parry_fx) instance_destroy(id, false);
    with (obj_pickup_fx) instance_destroy(id, false);
    with (obj_loot_particle) instance_destroy(id, false);
    with (obj_mimic_particle) instance_destroy(id, false);
    with (obj_proj_trail) instance_destroy(id, false);
    with (obj_tora) instance_destroy(id, false);
    with (obj_xmas_tree) instance_destroy(id, false);
    with (obj_roomshadow) instance_destroy(id, false);
    with (obj_shop_item) instance_destroy(id, false);
    with (obj_vendor) instance_destroy(id, false);
    global.inv_open = false;
    global.tut_active = false;
}

/// Chamado quando o jogador entra no portal
/// Fluxo: fase limpa -> portal -> (loja, 1 vez a cada 5 fases) -> 3 cartas -> proxima fase
function game_next_phase() {
    if (global.transicao_em_andamento) return;
    if (global.game_state == "cards") return;

    var _p = instance_find(obj_player, 0);

    // Saindo da loja: vai para as cartas
    if (global.in_shop) {
        if (_p != noone) player_stats_save(_p);
        global.fase_limpa = true;
        cards_open();
        return;
    }

    // Verificacao de progressao: so avanca se a fase foi realmente limpa
    if (!global.fase_limpa || instance_exists(obj_monster)) {
        show_debug_message("Blocked: there are still monsters.");
        return;
    }
    if (global.fase_atual >= FASE_TOTAL) {
        global.game_state = "victory";
        return;
    }

    if (_p != noone) player_stats_save(_p);

    global.fase_atual = clamp(global.fase_atual + 1, 1, FASE_TOTAL);

    // Novo checkpoint
    if (fase_is_checkpoint(global.fase_atual)) {
        global.checkpoint_fase = global.fase_atual;
        global.checkpoint_data = data_clone(global.player_data);
    }

    global.state_timer = 0;

    if (fase_has_shop(global.fase_atual)) {
        // Loja: recria a room so com a sala do vendedor
        global.transicao_em_andamento = true;
        global.in_shop = true;
        global.geracao_finalizada = false;
        global.fase_limpa = false;
        global.game_state = "playing";
        game_cleanup_level();
        room_restart();
    } else {
        // Cartas (a escolha recria a room com a fase nova)
        cards_open();
    }
}

/// Chamado quando o HP do jogador chega a zero
function game_player_died() {
    if (global.game_state == "dead") return;
    global.game_state = "dead";
    global.state_timer = 0;
    global.mortes += 1;
    global.inv_open = false;
    save_write(true); // continuar volta no checkpoint
}

/// Volta para o ultimo checkpoint
function game_respawn_checkpoint() {
    global.transicao_em_andamento = true;
    global.fase_atual = global.checkpoint_fase;

    global.player_data = data_clone(global.checkpoint_data);
    if (!is_undefined(global.player_data)) {
        // Volta com vida, armadura e stamina cheias
        global.player_data.hp = -1;
        global.player_data.shield = -1;
        global.player_data.stamina = -1;
    }

    global.geracao_finalizada = false;
    global.fase_limpa = false;
    global.game_state = "playing";
    global.state_timer = 0;
    global.in_shop = false;
    save_write();

    game_cleanup_level();
    room_restart();
}

/// Volta ao menu e zera a partida
function game_back_to_menu() {
    game_cleanup_level();
    game_new_run();
    room_goto(menu);
}


// ==========================================
// MIMICO: 5% na fase 1, +3% por fase, +3% a cada bau aberto.
// Achou o mimico: volta para o padrao da fase.
// ==========================================
#macro MIMIC_BASE 0.05
#macro MIMIC_FASE 0.03
#macro MIMIC_BAU 0.03
#macro MIMIC_BITE 10     // dano da primeira mordida
#macro MIMIC_CHEW 1      // dano de cada mastigada depois

function mimic_chance() {
    if (!variable_global_exists("mimic_opened")) global.mimic_opened = 0;
    return min(0.95, MIMIC_BASE + MIMIC_FASE * (global.fase_atual - 1) + MIMIC_BAU * global.mimic_opened);
}

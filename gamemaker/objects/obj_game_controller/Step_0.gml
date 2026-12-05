global.run_frames += 1;

// Musica (M liga/desliga)
music_init();
if (keyboard_check_pressed(ord("M"))) { global.mus_muted = !global.mus_muted; game_toast(global.mus_muted ? "Music off" : "Music on", c_ltgray); }
music_update(music_target());
if (global.banner_timer > 0) global.banner_timer--;

// Aviso guardado de antes do room_restart (ex.: carta escolhida)
if (global.pending_toast != "") { game_toast(global.pending_toast, c_lime); global.pending_toast = ""; }
if (global.screen_shake > 0) { global.screen_shake *= 0.8; if (global.screen_shake < 0.3) global.screen_shake = 0; }
if (global.parry_flash > 0) global.parry_flash--;

// Tela de cartas (pausa o jogo)
if (global.game_state == "cards") { cards_step(); exit; }

// Aviso de PARRY (pausa o jogo)
if (global.tut_active) { parry_tutorial_step(); exit; }

// Cartas antes da primeira fase
if (global.cards_pending && global.geracao_finalizada && !global.in_shop) {
    global.cards_pending = false;
    var _pp = instance_find(obj_player, 0);
    if (_pp != noone) player_stats_save(_pp);
    cards_open();
    exit;
}

switch (global.game_state) {

    // -----------------------------------
    case "dead":
        global.state_timer++;
        // espera um pouco e volta para o checkpoint (clique/Enter acelera)
        if (global.state_timer > 60 && (mouse_check_button_pressed(mb_left) || keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space))) {
            game_respawn_checkpoint();
        } else if (global.state_timer > 240) {
            game_respawn_checkpoint();
        }
        exit;

    // -----------------------------------
    case "victory":
        global.state_timer++;
        if (global.state_timer == 1) save_delete(); // run terminada
        if (global.state_timer > 60 && (mouse_check_button_pressed(mb_left) || keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space))) {
            game_back_to_menu();
        }
        exit;
}

// Evita executar durante uma transicao
if (global.transicao_em_andamento) exit;

// Aguarda a geracao do labirinto
if (!global.geracao_finalizada) exit;

// Fase ja concluida: so espera o jogador entrar no portal
if (global.fase_limpa) exit;

// Na loja nao tem monstros (o portal de saida ja existe)
if (global.in_shop) exit;

// =====================================
// VERIFICACAO DE PROGRESSAO
// =====================================
if (!instance_exists(obj_monster)) {
    var jogador = instance_find(obj_player, 0);
    if (jogador != noone) player_stats_save(jogador);

    global.fase_limpa = true;
    show_debug_message("Level " + string(global.fase_atual) + " complete!");

    if (global.fase_atual >= FASE_TOTAL) {
        // Chefe final derrotado
        global.game_state = "victory";
        global.state_timer = 0;
    } else {
        global.game_state = "cleared";
        // Portal aparece perto do jogador
        if (jogador != noone && !portal_spawned) {
            var cell = maze_cell_of(jogador.x, jogador.y);
            var px = cell[0] * obj_roomcreate.width + obj_roomcreate.width / 2;
            var py = cell[1] * obj_roomcreate.height + obj_roomcreate.height / 2;
            var portal = instance_create_layer(px, py, "instances2", obj_portal);
            with (portal) entity_unstick();
            portal_spawned = true;
        }
        game_banner("LEVEL CLEAR!", "Enter the portal to continue", 180);
    }
}

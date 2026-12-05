// =====================================================
// MUSICA
// 0 floresta (fases de grama), 1 neve (fases de neve, sem bateria),
// 2 remix (batalha final contra o Aztrio, fase 20), 3 batalha (sala com monstros),
// 4 neve com bateria (batalha nas fases de neve), 5 menu (menu e livro, ate as cartas)
// Cada faixa e PAUSADA quando sai e RETOMADA de onde parou,
// entao a musica de batalha continua do segundo em que estava.
// Arquivos .ogg ficam em sounds/ como recursos de som (compactados).
// =====================================================
#macro MUS_VOL 0.6
#macro MUS_FADE (1 / 40)

function music_init() {
    if (variable_global_exists("mus_ready")) return;
    global.mus_ready = true;
    global.mus_muted = false;
    global.mus_battle = false;  // musica de batalha ligada
    global.mus_calm = 0;        // frames sem luta
    global.mus_end_wait = false; // ja passou 1 loop sem luta: espera o loop acabar
    global.mus_last_pos = 0;
    // musicas sao recursos de som (sounds/mus_*): funciona tambem na exportacao HTML5 (sem audio_create_stream)
    global.mus_stream = [mus_forest, mus_snow, mus_remix, mus_battle, mus_snow_battle, mus_menu];
    global.mus_inst = array_create(6, -1);
    global.mus_gain = array_create(6, 0);
}

/// Qual faixa deve tocar agora no jogo (-1 = nenhuma)
function music_target() {
    if (global.game_state == "victory") return -1;
    if (!global.in_shop && fase_is_boss(global.fase_atual)) return 2;
    var _p = instance_find(obj_player, 0);
    if (_p != noone && !_p.dead && !global.in_shop) {
        var _c = maze_cell_of(_p.x, _p.y);
        var _fight = false;
        with (obj_monster) {
            if (hp > 0 && is_array(home_cell) && home_cell[0] == _c[0] && home_cell[1] == _c[1]) _fight = true;
        }
        // COMBATE: a musica de batalha toca ate o fim. So volta para a floresta depois de
        // ~1 loop inteiro da batalha sem luta, e mesmo assim espera o loop terminar.
        var _bk = (global.theme == "tilesnow") ? 4 : 3; // neve: versao com bateria
        var _bi = global.mus_inst[_bk];
        var _pos = (_bi != -1 && audio_exists(_bi)) ? audio_sound_get_track_position(_bi) : 0;
        var _loop = audio_sound_length(global.mus_stream[_bk]) * 60;
        if (_fight) { global.mus_battle = true; global.mus_calm = 0; global.mus_end_wait = false; }
        else if (global.mus_battle) {
            global.mus_calm++;
            if (global.mus_calm >= _loop) global.mus_end_wait = true;
            if (global.mus_end_wait && _pos < global.mus_last_pos - 1) { global.mus_battle = false; global.mus_end_wait = false; } // o loop acabou
        }
        global.mus_last_pos = _pos;
        if (global.mus_battle) return _bk;
    } else if (global.in_shop) { global.mus_battle = false; global.mus_end_wait = false; }
    return (global.theme == "tilesnow") ? 1 : 0;
}

/// Faz o fade entre as faixas. _t = indice da faixa (ou -1 para silencio)
function music_update(_t) {
    music_init();
    if (global.mus_muted) _t = -1;
    for (var i = 0; i < 6; i++) {
        var _want = (i == _t) ? 1 : 0;
        global.mus_gain[i] += clamp(_want - global.mus_gain[i], -MUS_FADE, MUS_FADE);
        var _inst = global.mus_inst[i];
        var _ok = (_inst != -1 && audio_exists(_inst));
        if (_want == 1) {
            // neve com e sem bateria tem o mesmo tamanho: troca no mesmo segundo (fica no ritmo)
            var _pair = (i == 1) ? 4 : ((i == 4) ? 1 : -1);
            var _ppos = -1;
            if (_pair >= 0) { var _pi = global.mus_inst[_pair]; if (_pi != -1 && audio_exists(_pi) && !audio_is_paused(_pi)) _ppos = audio_sound_get_track_position(_pi); }
            if (!_ok) {
                if (global.mus_stream[i] != -1) global.mus_inst[i] = audio_play_sound(global.mus_stream[i], 10, true, 0);
                if (_ppos >= 0) audio_sound_set_track_position(global.mus_inst[i], _ppos);
            } else if (audio_is_paused(_inst)) {
                if (_ppos >= 0) audio_sound_set_track_position(_inst, _ppos);
                audio_resume_sound(_inst); // volta do segundo onde parou
            }
        } else if (_ok && global.mus_gain[i] <= 0 && !audio_is_paused(_inst)) {
            audio_pause_sound(_inst); // guarda a posicao
        }
        _inst = global.mus_inst[i];
        if (_inst != -1 && audio_exists(_inst)) audio_sound_gain(_inst, clamp(global.mus_gain[i], 0, 1) * MUS_VOL, 0);
    }
}

// =====================================================
// EFEITOS SONOROS (wav 16 bits) com tom aleatorio entre 0.9 e 1.1
// O mesmo som nao toca 2 vezes no mesmo instante (50 ms)
// =====================================================
function sfx_play(_snd) {
    if (!variable_global_exists("sfx_last")) global.sfx_last = {};
    var _k = audio_get_name(_snd);
    if (variable_struct_exists(global.sfx_last, _k) && current_time - global.sfx_last[$ _k] < 50) return;
    global.sfx_last[$ _k] = current_time;
    audio_play_sound(_snd, 5, false, 1, 0, random_range(0.9, 1.1));
}

/// Arquivo incluido (datafiles) existe? Na web (HTML5) file_exists nao enxerga os
/// arquivos incluidos, entao no navegador considera que existem.
function datafile_ok(_f) {
    return (os_browser != browser_not_a_browser) || file_exists(_f);
}

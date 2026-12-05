// =====================================================
// SAVE: guarda o comeco da fase atual (ou o checkpoint, se o jogador morreu)
// para o botao CONTINUE do menu. No navegador (HTML5) o arquivo vai para o localStorage.
// =====================================================
#macro SAVE_FILE "hangekiron_save.json"

function save_write(_at_checkpoint = false) {
    var _d = {
        fase: global.fase_atual,
        player_data: is_undefined(global.player_data) ? -1 : data_clone(global.player_data),
        checkpoint_fase: global.checkpoint_fase,
        checkpoint_data: is_undefined(global.checkpoint_data) ? -1 : data_clone(global.checkpoint_data),
        mimic_opened: global.mimic_opened,
        guide_done: global.guide_done,
        mortes: global.mortes,
        run_frames: global.run_frames
    };
    if (_at_checkpoint) {
        _d.fase = global.checkpoint_fase;
        _d.player_data = is_undefined(global.checkpoint_data) ? -1 : data_clone(global.checkpoint_data);
        var _pd = _d.player_data;
        if (is_struct(_pd)) { _pd[$ "hp"] = -1; _pd[$ "shield"] = -1; _pd[$ "stamina"] = -1; }
    }
    var _f = file_text_open_write(SAVE_FILE);
    if (_f == -1) return;
    file_text_write_string(_f, json_stringify(_d));
    file_text_close(_f);
}

function save_read() {
    if (!file_exists(SAVE_FILE)) return undefined;
    var _f = file_text_open_read(SAVE_FILE);
    if (_f == -1) return undefined;
    var _s = "";
    while (!file_text_eof(_f)) { _s += file_text_read_string(_f); file_text_readln(_f); }
    file_text_close(_f);
    if (_s == "") return undefined;
    try { return json_parse(_s); } catch (_e) { return undefined; }
}

function save_exists() { return !is_undefined(save_read()); }

function save_delete() { if (file_exists(SAVE_FILE)) file_delete(SAVE_FILE); }

/// CONTINUE: carrega o save e entra direto na fase (sem cartas)
function save_continue() {
    var _d = save_read();
    if (is_undefined(_d)) return false;
    game_new_run();
    global.fase_atual = _d.fase;
    global.player_data = is_struct(_d.player_data) ? _d.player_data : undefined;
    global.checkpoint_fase = _d.checkpoint_fase;
    global.checkpoint_data = is_struct(_d.checkpoint_data) ? _d.checkpoint_data : undefined;
    global.mimic_opened = _d.mimic_opened;
    global.guide_done = _d.guide_done;
    global.mortes = _d.mortes;
    global.run_frames = _d.run_frames;
    global.cards_pending = false;
    room_goto(loading);
    return true;
}

/// PODER TOTAL (so pelo LEVELS na fase 20): melhores equipamentos, bolsa cheia, todos os artefatos
/// e as 20 cartas diferentes que ficam (19 permanentes + Alchemist ja aplicado nas pocoes)
function full_power_data() {
    var _bag = ["eq_sword_fire", "eq_sword_ice", "eq_bloodsword", "eq_bow_fire", "eq_bow_bone", "eq_shield_spiked", "eq_ring_crit", "eq_ring_lifesteal", "eq_ring_reflexo", "pot_hp", "pot_hp", "pot_strength"];
    var _b = array_create(BAG_SIZE, "");
    for (var i = 0; i < min(BAG_SIZE, array_length(_bag)); i++) _b[i] = _bag[i];
    return {
        hp: -1, shield: -1, stamina: -1, coins: 999,
        equipment: ["eq_bloodsword_plus", "eq_shield_magic", "eq_armor_knight", "", "eq_ring_ancestral", ""],
        bag: _b,
        upgrades: ["vida", "vida2", "forca", "canhao", "adrenalina", "critico", "furia", "folego", "folego2", "couro", "ferro", "espinhos", "agil", "fantasma", "reflexo", "vampiro", "sede", "espelho", "chance"],
        artifacts: artifact_list()
    };
}

/// Menu LEVELS: run nova comecando direto na fase _f (com a espada inicial)
function start_at_level(_f) {
    save_delete();
    game_new_run();
    global.fase_atual = _f;
    global.checkpoint_fase = 1 + ((_f - 1) div FASE_BOSS_A_CADA) * FASE_BOSS_A_CADA;
    global.guide_done = (_f > 1);
    var _eq = array_create(6, ""); _eq[0] = "eq_sword_start";
    global.player_data = { hp: -1, shield: -1, stamina: -1, coins: 0, equipment: _eq, bag: array_create(BAG_SIZE, ""), upgrades: [] };
    if (_f == FASE_TOTAL) global.player_data = full_power_data(); // teste da luta final: tudo equipado
    global.checkpoint_data = data_clone(global.player_data);
    global.cards_pending = false;
    save_write();
    room_goto(loading);
}

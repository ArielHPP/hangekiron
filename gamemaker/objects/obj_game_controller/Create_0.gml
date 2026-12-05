// =====================================
// CONTROLE DAS FASES
// (as regras ficam em scripts/sys_game_controller)
// =====================================

// Protecao contra duplicacao
if (instance_number(obj_game_controller) > 1) {
    instance_destroy();
    exit;
}

game_ensure_globals();

// OBS: este objeto e criado DEPOIS do obj_roomcreate na Room1.
// Antes ele zerava global.geracao_finalizada aqui e a fase nunca era concluida.
portal_spawned = false;

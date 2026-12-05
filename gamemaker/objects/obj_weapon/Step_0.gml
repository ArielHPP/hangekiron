// ==========================================
// ESPADA NO CHAO (espada inicial da fase 1)
// A posicao na mao e feita no End Step (Step_2), igual ao original
// ==========================================
if (picked_up) exit;
if (game_paused()) exit;

if (instance_exists(obj_player) && !obj_player.dead) {
    if (point_distance(x, y, obj_player.x, obj_player.y + 7) < 16) {
        // a propria espada vira a espada da mao (como era antes)
        picked_up = true;
        if (!give_item(obj_player, "eq_sword_start")) picked_up = false;
    }
}

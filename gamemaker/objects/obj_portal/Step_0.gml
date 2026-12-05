if (game_paused()) exit;
t++;
if (active_delay > 0) { active_delay--; exit; }

if (instance_exists(obj_player) && !obj_player.dead) {
    if (point_distance(x, y, obj_player.x, obj_player.y + 6) < 14) {
        game_next_phase();
    }
}

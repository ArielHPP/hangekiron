hand_offset_x = 5;
hand_side = 1;

if (side_walk) {
    hand_offset_x = 0;
}
else {
    hand_offset_x = 5;
}

if (player.attacking && hand_side == 1) {

    var _progress = player.attack_progress / player.attack_duration;

    // Giro de 180 graus
    var _angle = -90 + (180 * _progress * player.attack_direction);

    x = player.x + lengthdir_x(player.attack_radius, _angle);
    y = player.y + lengthdir_y(player.attack_radius, _angle);

}
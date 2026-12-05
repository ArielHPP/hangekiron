// Verifica se o jogador existe
if (instance_exists(player)) {

    visible = true;

    // Verifica movimento
    var walking = (
        keyboard_check(ord("W")) ||
        keyboard_check(ord("A")) ||
        keyboard_check(ord("S")) ||
        keyboard_check(ord("D"))
    );

    // Verifica direção lateral persistente
    var side_walk = (player.look_right || player.look_left);

    // Ataque
    if (player.attacking) {

        visible = true;

        // Progresso do ataque
        var _progress = clamp(
            player.attack_progress / player.attack_duration,
            0,
            1
        );

        // Giro de 180 graus no sentido horário
        var _angle = player.attack_start_angle - (180 * _progress);

        // Posição principal do golpe
        var _attack_x = player.x + lengthdir_x(player.attack_radius, _angle);
        var _attack_y = player.y + lengthdir_y(player.attack_radius, _angle);

        // Distância entre as mãos
        var _hand_spacing = 2;

        // Deslocamento perpendicular à trajetória
        var _offset_x = lengthdir_x(_hand_spacing * hand_side, _angle + 90);
        var _offset_y = lengthdir_y(_hand_spacing * hand_side, _angle + 90);

        // Posicionamento individual das mãos
        x = round(_attack_x + _offset_x);
        y = round(_attack_y + _offset_y);

        // Rotação das duas mãos
        image_angle = _angle - 90;

        // Mantém a escala original
        image_xscale = 1;
        image_yscale = 1;

        // Profundidade
        depth = player.depth - 2;

        hand_bob_timer = 0;
        hand_bob_offset = 0;
    }

    // Posicionamento normal
    else {

        image_angle = 0;

        // Posicionamento lateral
        if (side_walk) {
            visible = (hand_side == 1);
            x = player.x;
        }
        else {
            visible = true;
            x = player.x + hand_offset_x;
        }

        // Offset vertical personalizado
        y = player.y + hand_offset_y;

        // Animação de subir e descer
        if (walking) {

            // acompanha o ciclo do corpo (obj_player.walk_t): sobe nos quadros
            // intermediarios e volta nos normais, trocando a cada 0,5s
            hand_bob_offset = player.walk_up ? -1 : 0;
        }
        else {
            hand_bob_timer = 0;
            hand_bob_offset = 0;
        }

        // Aplica animação
        y += hand_bob_offset;
    }

    // Profundidade
    depth = player.depth - 2;
}
else {
    visible = false;
}
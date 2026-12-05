// Verifica se o jogador existe
if (instance_exists(player)) {

    // Verifica se o jogador não está segurando uma arma
    if (player.weapon == false) {

        // Calcula a posição exata da mão
        x = player.x + (hand_offset_x * hand_side);
        y = player.y + hand_offset_y;
    }
}
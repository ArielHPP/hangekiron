// Verifica se a espada foi coletada
if (picked_up && instance_exists(obj_player)) {

    // Sprite da arma equipada (espada ou arco)
    var _wd = equip_get(obj_player.equipment[0]);
    if (!is_undefined(_wd)) {
        sprite_index = _wd.held;
        image_index = held_frame_now(_wd);
        image_speed = 0;
    }
    visible = !obj_player.dead;

    // Procura a mão direita
    var right_hand = noone;

    for (var i = 0; i < instance_number(obj_hands); i++) {
        var _hand = instance_find(obj_hands, i);

        if (_hand.hand_side == 1) {
            right_hand = _hand;
            break;
        }
    }

    // Verifica se a mão existe
    if (right_hand != noone) {

        // Calcula a posição da espada
        var _hand_x = obj_player.x + right_hand.hand_offset_x;
        var _hand_y = obj_player.y + right_hand.hand_offset_y + right_hand.hand_bob_offset;

        // Ajusta a posição quando olhando para os lados
        if (obj_player.facing_side != 0) {
            _hand_x = obj_player.x;
        }

        // Atualiza a posição durante o ataque
        if (obj_player.attacking) {

            // Calcula o progresso do ataque
            var _progress = clamp(
                obj_player.attack_progress / obj_player.attack_duration,
                0,
                1
            );

            // Calcula a trajetória do golpe
            var _angle = obj_player.attack_start_angle - (180 * _progress);

            // Centro entre as duas mãos
            _hand_x = obj_player.x + lengthdir_x(obj_player.attack_radius, _angle);
            _hand_y = obj_player.y + lengthdir_y(obj_player.attack_radius, _angle);

            // Rotação da espada
            image_angle = _angle + weapon_angle_offset;
            image_xscale = 1;

            // Profundidade durante o ataque
            depth = obj_player.depth - 2;
        }

        // Atualiza a orientação fora do ataque
        else {

// Olhando para a esquerda (A) -270
if (obj_player.look_left) {
    image_angle = global.facing_dir + weapon_angle_offset;
    image_xscale = 1;
	_hand_x -= 2;
	_hand_y +=1
    depth = obj_player.depth - 3;
}

// Olhando para a direita (D) 270
else if (obj_player.look_right) {
    image_angle = global.facing_dir + weapon_angle_offset;
    image_xscale = 1;
	_hand_x += 2;
	_hand_y -=2
    depth = obj_player.depth +1;
}

// Olhando para baixo (S) -120
else if (obj_player.look_down) {
	image_angle = global.facing_dir + weapon_angle_offset;
	image_xscale = 1;
	_hand_x += 2;
	_hand_y += 1;
	depth = obj_player.depth - 3;
}

// Olhando para cima (W) 300
else if (obj_player.look_up) {
	image_angle = global.facing_dir + weapon_angle_offset;
	image_xscale = 1;
	_hand_x -= 12;
	_hand_y -= 1;
	depth = obj_player.depth + 1;
	}
}


        // Arco: recua um pouco ao atirar
        if (!is_undefined(_wd) && _wd.wtype == "bow" && obj_player.bow_kick > 0) {
            _hand_x -= lengthdir_x(obj_player.bow_kick * 0.5, global.facing_dir);
            _hand_y -= lengthdir_y(obj_player.bow_kick * 0.5, global.facing_dir);
        }

        // DEFENDENDO: a arma troca de lugar com o escudo (vai para o lado, sem animacao)
        if (obj_player.blocking && !obj_player.attacking) {
            var _sp = hand_shield_side_pos(obj_player);
            _hand_x = _sp[0];
            _hand_y = _sp[1];
            image_angle = 270 + weapon_angle_offset;
            depth = obj_player.depth - 3;
        }

        // Posiciona a espada
        x = round(_hand_x);
        y = round(_hand_y);
    }
}
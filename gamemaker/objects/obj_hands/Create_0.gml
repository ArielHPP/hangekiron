// Referência ao jogador
player = obj_player;

// Posição relativa ao centro do jogador
hand_offset_y = 7;
side_walk = false;

// Suavidade do movimento
follow_smoothness = 0.15;

// Sistema de armas
weapon = false;
current_weapon = noone;

// Ajuste da mão ao segurar a espada
weapon_hand_offset = 3;
weapon_vertical_offset = 0;

// Referência da posição da mão
hand_bob_timer = 0;
hand_bob_offset = 0;

// Checa se tá andando pro lado
side_walk = keyboard_check(ord("A")) || keyboard_check(ord("D"));

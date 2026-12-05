// ESCUDO (Draw End = desenhado por cima de tudo)
// Coletado: fica de lado. Defendendo (botao direito): troca de lugar com a espada.
var _sh = equip_get(equipment[1]);
if (is_undefined(_sh) || !visible || dead) exit;

// AEGIS: gira em volta do jogador enquanto ativo (pisca no ultimo segundo)
if (_sh.special == "aegis") {
    if (!player_aegis_on(id)) exit;
    if (AEGIS_ON - aegis_t < 60 && (current_time div 80) mod 2 == 1) exit;
    var _a = current_time / 5;
    draw_sprite_ext(spr_shield_magic, held_frame_now(_sh), round(x + lengthdir_x(18, _a)), round(y + 4 + lengthdir_y(14, _a)), 1, 1, 0, c_white, image_alpha);
    exit;
}

var _pos = blocking ? hand_weapon_pos(id) : hand_shield_side_pos(id);
var _flip = (look_left && !blocking) ? -1 : 1;
draw_sprite_ext(_sh.held, held_frame_now(_sh), round(_pos[0]), round(_pos[1]), _flip, 1, 0, c_white, image_alpha);

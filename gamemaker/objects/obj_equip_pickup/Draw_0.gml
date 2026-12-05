if (is_undefined(equip_data)) exit;
var _yy = round(y + dsin(bob_timer) * 2);
var _col = equip_rarity_color(equip_data.rarity);

pshadow(x, y + 9, 5, 1, 0.3); // sombra pixelada
// brilho da raridade
draw_set_alpha(0.22 + 0.08 * dsin(bob_timer * 2));
draw_set_color(_col);
draw_circle(x, _yy, 10, false);
draw_set_alpha(1);

// icone sem rotacao
equip_draw_icon(equip_id, x, _yy, 1);

if (show_prompt) wtext("Bag full (TAB)", x, _yy - 24, c_red);
draw_set_color(c_white);

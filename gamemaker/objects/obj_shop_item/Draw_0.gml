if (sold) exit;
var d = equip_get(item_id);
if (is_undefined(d)) exit;
var _yy = round(y - 6 + dsin(bob) * 1.5);
pshadow(x, y + 4, 5, 1, 0.3); // sombra pixelada
draw_set_alpha(0.25);
draw_set_color(equip_rarity_color(d.rarity));
draw_circle(x, _yy, 9, false);
draw_set_alpha(1);
equip_draw_icon(item_id, x, _yy, 1);

var _can = instance_exists(obj_player) && obj_player.coins >= price;
// preco com a esmeralda (moeda) do lado
var _pw = string_length(string(price)) * 4;
draw_sprite_ext(spr_icons, 27, round(x - _pw - 3), round(y + 34), 0.5, 0.5, 0, c_white, 1);
wtext(string(price), x + 4, y + 30, _can ? c_lime : c_red);
if (prompt) {
    wtext(d.name, x, _yy - 40, equip_rarity_color(d.rarity));
    wtext(d.description, x, _yy - 26, c_white);
    wtext("[E] buy", x, _yy - 12, c_yellow);
}

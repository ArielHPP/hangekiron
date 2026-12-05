// PORTAL: 9 quadros, 0,1s cada, em loop. Surge crescendo de baixo para cima
var _grow = min(1, t / 30);
if (_grow > 0) pshadow(x, y + 18, 12 * _grow, 2, 0.3);
if (_grow > 0) draw_sprite_ext(spr_portal, (current_time div 100) mod 9, round(x), round(y + 19 * (1 - _grow)), 1, _grow, 0, c_white, 1);

if (active_delay <= 0) wtext(label, x, y - 34, c_white);

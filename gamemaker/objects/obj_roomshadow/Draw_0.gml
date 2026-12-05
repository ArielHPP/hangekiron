// A sombra passa 2px da borda da sala para nao sobrar fio claro na emenda com a sala vizinha
var _sx = image_xscale * (1 + 4 / sprite_width * image_xscale);
var _sy = image_yscale * (1 + 4 / sprite_height * image_yscale);
draw_sprite_ext(sprite_index, 1, x, y, _sx, _sy, 0, c_black, 1);
draw_sprite_ext(sprite_index, image_index, x, y, _sx, _sy, 0, image_blend, image_alpha);

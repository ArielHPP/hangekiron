// Brilho saindo do bau aberto
if (glow > 0) {
    var a = glow / 50;
    gpu_set_blendmode(bm_add);
    draw_set_alpha(0.35 * a);
    draw_set_color(make_color_rgb(255, 210, 120));
    draw_triangle(x - 5, y - 2, x + 5, y - 2, x + 12, y - 30 * a - 8, false);
    draw_triangle(x - 5, y - 2, x + 12, y - 30 * a - 8, x - 12, y - 30 * a - 8, false);
    draw_set_alpha(0.3 * a);
    draw_set_color(make_color_rgb(255, 230, 160));
    draw_circle(x, y - 3, 9 * a + 3, false);
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
}

// Pulinho (o mimico pula mais alto)
var _hy = 0;
if (hop > 0) _hy = -sin(hop / (mimic_awake ? 14 : 10) * pi) * (mimic_awake ? 10 : 2);

// Sombra
draw_set_alpha(0.25);
draw_set_color(c_black);
pshadow(x, y + 8, 8 + _hy * 0.2, 2, 0.3);
draw_set_alpha(1);

// Estica/achata preso ao chao (a base do sprite fica parada)
var _col = (hit_flash_timer > 0) ? c_white : image_blend;
draw_sprite_ext(sprite_index, image_index, round(x + shake), round(y + 8 - 8 * sy + _hy), sx * image_xscale, sy * image_yscale, 0, _col, 1);

if (show_prompt && !opened && !mimic_awake) wtext("[E] open", x, y - 24, c_white);

var _yy = round(y + dsin(bob_timer) * 1.5);

// sombra
draw_set_alpha(0.3);
draw_set_color(c_black);
pshadow(x, y + 5, 3, 1, 0.3);
draw_set_alpha(1);

// icones pixel (spr_icons: 26 = coracao, 27 = moeda)
switch (pickup_type) {
    case "coin":  draw_sprite_ext(spr_icons, 27, round(x), _yy, 0.5, 0.5, 0, c_white, 1); // diamante 8x8 break;
    case "heart": draw_sprite_ext(spr_icons, 26, round(x), _yy, 0.5, 0.5, 0, c_white, 1); break; // coracao 8x8
}
draw_set_color(c_white);

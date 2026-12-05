// energia colorida: gira 90 graus a cada 0,2s (todos juntos, parece 1 sprite nas 4 direcoes)
var _rot = ((current_time div 200) mod 4) * 90;
pshadow(x, y + 9, (kind == "item" && big) ? 6 : 3, 1, 0.22); // sombra no chao
if (kind == "item") {
    // item cuspido pelo eater: com brilho da cor dele
    var _sc = big ? 2 : 1;
    draw_set_alpha(0.35);
    draw_set_color(parried ? merge_color(glow, c_black, 0.35) : glow);
    draw_circle(x, y, 7 * _sc, false);
    draw_set_alpha(1);
    draw_sprite_ext(spr_icons, icon, round(x), round(y + sin(current_time / 60)), icon_sc(icon, 1), icon_sc(icon, 1), _rot, // sem ampliar a arte (big = so o brilho maior)
    parried ? PARRY_DIM : c_white, 1);
    draw_set_color(c_white);
} else {
    // chefe: orbe em preto e branco; rebatido: levemente escuro
    if (gray >= 0) draw_sprite_ext(spr_orb_gray, gray, round(x), round(y + sin(current_time / 60)), 1, 1, _rot, parried ? PARRY_DIM : c_white, 1);
    else draw_sprite_ext(spr_icons, icon, round(x), round(y + sin(current_time / 60)), 1, 1, _rot, parried ? PARRY_DIM : c_white, 1);
}

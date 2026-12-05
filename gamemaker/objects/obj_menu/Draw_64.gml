var _gw = 832, _gh = 480;
draw_set_color(c_black);
draw_rectangle(0, 0, _gw, _gh, false);

if (estado == "menu") {
    // clipe borrado do chefe no fundo
    if (video_ok) {
        var _v = video_draw();
        if (_v[0] == 0 && surface_exists(_v[1])) draw_surface_stretched(_v[1], 0, 0, _gw, _gh);
    }
    draw_set_alpha(0.15); draw_set_color(make_color_rgb(8, 4, 16)); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1);
    // ruido distorcido atras do personagem (mesmo efeito da escuridao do chefe)
    dark_menu_bg(_gw, _gh, 0.3);
    // logo e heroi
    // heroi 2x (escala inteira, sem mixel), com os pes no chao do menu; titulo menor por cima
    gpu_set_texfilter(false);
    draw_sprite_ext(spr_menu_hero, 0, _gw / 2, _gh - sprite_get_height(spr_menu_hero) * 2, 2, 2, 0, c_white, 1);
    gpu_set_texfilter(true);
    draw_sprite_ext(spr_logo, 0, _gw / 2, 12 + sin(current_time / 700) * 2, 0.42, 0.42, 0, c_white, 1);
    gpu_set_texfilter(false);
    // sem botao: clique em qualquer lugar (TerrabloX, piscando de leve)
    if (fnt_play != -1) draw_set_font(fnt_play); else if (fnt_pb_big != -1) draw_set_font(fnt_pb_big);
    draw_set_halign(fa_center); draw_set_valign(fa_middle);
    var _al = 0.6 + 0.4 * sin(current_time / 300);
    var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
    if (has_save) {
        // CONTINUE / NEW GAME: caixas com a fonte padrao
        global.ui_font_file = FONT_FILE;
        var _opts = [[rc_cont, "CONTINUE"], [rc_new, "NEW GAME"]];
        for (var _o = 0; _o < 2; _o++) {
            var _r = _opts[_o][0], _hov = in_rect(_r, _mx, _my);
            draw_set_color(_hov ? make_color_rgb(74, 64, 112) : make_color_rgb(46, 40, 72)); draw_rectangle(_r[0], _r[1], _r[0] + _r[2], _r[1] + _r[3], false);
            draw_set_color(make_color_rgb(138, 128, 176)); draw_rectangle(_r[0] + 1, _r[1] + 1, _r[0] + _r[2] - 1, _r[1] + _r[3] - 1, true);
            ui_text_plain(_r[0] + _r[2] / 2, _r[1] + _r[3] / 2 - 15, _opts[_o][1], _hov ? make_color_rgb(255, 228, 120) : c_white, 2, fa_center);
        }
        if (fnt_play != -1) draw_set_font(fnt_play);
        draw_set_halign(fa_center); draw_set_valign(fa_middle);
    } else {
        draw_set_alpha(_al);
        draw_set_color(c_black);
        draw_text(_gw / 2 + 3, 426, "CLICK ANYWHERE TO PLAY");
        draw_set_color(c_white);
        draw_text(_gw / 2, 423, "CLICK ANYWHERE TO PLAY");
    }
    draw_set_alpha(1);
} else {
    // LIVRO na tela preta: livro e texto desenhados juntos com a mesma matriz (texto preso na pagina,
    // na resolucao real da tela, sem pixelar)
    draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false);
    var _st = book_steps[step], _k = 6, _c = 384;
    // mexe um pouco ao virar; no fim gira e cai
    var _rot = 0, _sc = 1, _dy = 0;
    if (wig > 0) { var _w = wig / 14; _rot = sin(wig * 0.9) * 3 * _w; _sc = 1 + 0.03 * _w; }
    if (estado == "spin") { var _q = t / 56; _rot = -_q * _q * 540; _dy = _q * _q * (_gh + 260); _sc = 1 - 0.35 * _q; }
    var _old = matrix_get(matrix_world);
    matrix_set(matrix_world, matrix_multiply(matrix_multiply(matrix_build(-_c, -_c, 0, 0, 0, 0, 1, 1, 1), matrix_build(0, 0, 0, 0, 0, _rot, _sc, _sc, 1)), matrix_multiply(matrix_build(_gw / 2, _gh / 2 - 6 + _dy, 0, 0, 0, 0, 1, 1, 1), _old)));
    gpu_set_texfilter(false);
    draw_sprite_ext(spr_book, _st[0], _c - (64 - sprite_get_xoffset(spr_book)) * _k, _c - (64 - sprite_get_yoffset(spr_book)) * _k, _k, _k, 0, c_white, 1);
    draw_set_color(make_color_rgb(70, 30, 45));
    // paginas do sprite: esquerda x 32-62, direita x 65-93, y 33-92 (pixels do livro)
    if (_st[1] >= 0) {
        book_page_text(story[_st[1]], _c + (32 - 64) * _k, _c + (63 - 64) * _k, _c + (32 - 64) * _k, _c + (88 - 64) * _k);
        if (fnt_pb_small != -1) draw_set_font(fnt_pb_small);
        draw_set_halign(fa_left); draw_text(_c + (34 - 64) * _k, _c + (87 - 64) * _k, string(_st[1] + 1));
    }
    if (_st[2] >= 0) {
        book_page_text(story[_st[2]], _c + (65 - 64) * _k, _c + (94 - 64) * _k, _c + (32 - 64) * _k, _c + (88 - 64) * _k);
        if (fnt_pb_small != -1) draw_set_font(fnt_pb_small);
        draw_set_halign(fa_right); draw_text(_c + (91 - 64) * _k, _c + (87 - 64) * _k, string(_st[2] + 1));
    }
    matrix_set(matrix_world, _old);
    if (estado == "read" && step < 5) {
        if (fnt_hint != -1) draw_set_font(fnt_hint); else if (fnt_pb_small != -1) draw_set_font(fnt_pb_small);
        draw_set_color(make_color_rgb(150, 140, 160));
        draw_set_halign(fa_center); draw_set_valign(fa_top);
        draw_text(_gw / 2, _gh - 28, "click to continue");
    }
}
draw_set_halign(fa_left); draw_set_valign(fa_top);
draw_set_color(c_white);
draw_set_alpha(1);

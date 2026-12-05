// ==========================================
// MENU: logo em cima, heroi embaixo, clipe borrado do chefe atras e botao PLAY
// Depois do PLAY: tela preta com o LIVRO (5 quadros) contando a historia
// ==========================================
display_set_gui_size(832, 480);
estado = "menu";      // menu -> read (passos 0-5) -> spin (gira e cai) -> cartas
t = 0;
page = 0;

// clipe de fundo (datafiles/menu_bg.mp4, ja vem borrado)
video_ok = datafile_ok("menu_bg.mp4");
if (video_ok) {
    video_open("menu_bg.mp4");
    video_enable_loop(true);
    video_set_volume(0);
}

// fonte da historia (datafiles/Porto_Buena.otf)
fnt_pb = -1;
fnt_pb_small = -1;
// botao PLAY com TerrabloX (24pt = 32px, 2x o tamanho nativo, sem suavizar)
font_add_enable_aa(false);
fnt_play = datafile_ok("TerrabloX.ttf") ? font_add("TerrabloX.ttf", 24, false, false, 32, 255) : -1;
font_add_enable_aa(true);
fnt_hint = datafile_ok("TerrabloX.ttf") ? font_add("TerrabloX.ttf", 12, false, false, 32, 255) : -1; // "click to continue"
fnt_pb_big = -1;
if (datafile_ok("Porto_Buena.otf")) {
    font_add_enable_aa(true);
    fnt_pb = font_add("Porto_Buena.otf", 19, false, false, 32, 255);
    fnt_pb_small = font_add("Porto_Buena.otf", 14, false, false, 32, 255);
    fnt_pb_big = font_add("Porto_Buena.otf", 26, false, false, 32, 255);
}
// tamanhos para o texto do livro (escolhe o maior que cabe na pagina)
fnt_pb_sizes = [];
if (datafile_ok("Porto_Buena.otf")) {
    for (var _s = 22; _s >= 10; _s -= 2) array_push(fnt_pb_sizes, font_add("Porto_Buena.otf", _s, false, false, 32, 255));
}

/// Escreve o texto centralizado dentro da pagina, encolhendo a fonte ate caber
book_page_text = function(_s, _x1, _x2, _y1, _y2) {
    var _pad = 16, _w = _x2 - _x1 - _pad * 2, _hmax = _y2 - _y1 - _pad * 2;
    var _n = array_length(fnt_pb_sizes);
    var _sz = 22, _lh = 30;
    for (var i = 0; i < _n; i++) {
        draw_set_font(fnt_pb_sizes[i]);
        _sz = 22 - i * 2;
        _lh = round(_sz * 1.35);
        if (string_height_ext(_s, _lh, _w) <= _hmax && string_width_ext(_s, _lh, _w) <= _w) break;
    }
    var _h = string_height_ext(_s, _lh, _w);
    draw_set_halign(fa_center); draw_set_valign(fa_top);
    draw_text_ext((_x1 + _x2) / 2, _y1 + _pad + (_hmax - _h) / 2, _s, _lh, _w);
};

// historia em 6 paginas: capa aberta (direita), 2 abertas, 2 abertas, ultima (esquerda)
story = [
    "Long ago, the Outbreakers crossed the door between worlds.",
    "They burned our village and carried away everything we had.",
    "Homes, harvests, memories... only ash and silence remained. Now they march toward another village, hungry for more.",
    "But one survivor still holds his sword.",
    "Blow for blow, attack for attack, he will strike back.",
    "He will take back all that was stolen and seal the souls of the monsters. Only then will peace return to his village."
];
// passo do livro: [quadro do sprite, pagina esquerda, pagina direita] (-1 = sem texto)
book_steps = [[0, -1, -1], [1, -1, 0], [2, 1, 2], [3, 3, 4], [4, 5, -1], [0, -1, -1]];
step = 0;
wig = 0;          // livro mexe um pouco ao virar a pagina

// CONTINUE / NEW GAME (so quando tem save)
has_save = save_exists();
levels_open = false;
rc_cont = [832 / 2 - 110, 376, 220, 40];
rc_new = [832 / 2 - 110, 424, 220, 40];
rc_lv = [832 - 104, 480 - 34, 92, 24];
lv_rect = function(_i) { return [832 / 2 - 5 * 58 / 2 + (_i mod 5) * 58 + 4, 150 + (_i div 5) * 58, 50, 50]; };
in_rect = function(_r, _x, _y) { return point_in_rectangle(_x, _y, _r[0], _r[1], _r[0] + _r[2], _r[1] + _r[3]); };

btn_x = 832 / 2 - 90;
btn_y = 400;
btn_w = 180;
btn_h = 46;

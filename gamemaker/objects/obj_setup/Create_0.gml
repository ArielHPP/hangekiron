// Inicializa database de itens e a fonte pixel
equip_db_init();
ui_font_init();

// Configurações globais
global.cam_width = 416;
global.cam_heigth = 240;
global.pixel_res = 2;
global.facing_dir = 270;
global.theme = 0;
global.known_map = [[0]];

// Janela
window_set_size(global.cam_width * global.pixel_res, global.cam_heigth * global.pixel_res);
window_center();
gpu_set_texfilter(false);
display_set_gui_size(global.cam_width * 2, global.cam_heigth * 2);

// Partida nova (fase 1, sem checkpoint)
game_new_run();
global.dash_learned = false;
global.dash_uses = 0;
global.parry_learned = false;   // o aviso PARRY! aparece no primeiro ataque

// Próxima room
room_goto_next();
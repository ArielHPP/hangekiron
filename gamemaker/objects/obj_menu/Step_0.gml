t++;
music_update(5); // musica do menu (menu e livro, ate as cartas)
var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
var _click = mouse_check_button_pressed(mb_left) || keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space);

switch (estado) {
    case "menu":
        var _mp = mouse_check_button_pressed(mb_left);
        var _key = keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space);
        // grade de fases aberta
        if (levels_open) {
            if (keyboard_check_pressed(vk_escape)) { levels_open = false; break; }
            if (!_mp) break;
            for (var _i = 0; _i < FASE_TOTAL; _i++) if (in_rect(lv_rect(_i), _mx, _my)) {
                levels_open = false; sfx_play(snd_start);
                if (video_ok) video_close();
                start_at_level(_i + 1);
                exit;
            }
            levels_open = false;
            break;
        }
        if (has_save) {
            if ((_mp && in_rect(rc_cont, _mx, _my)) || _key) {
                sfx_play(snd_start);
                if (video_ok) video_close();
                save_continue();
                exit;
            }
            if (_mp && in_rect(rc_new, _mx, _my)) { save_delete(); has_save = false; sfx_play(snd_start); estado = "read"; t = 0; step = 0; wig = 0; }
            break;
        }
        if (_mp || _key) {
            sfx_play(snd_start);
            estado = "read"; t = 0; step = 0; wig = 0;
        }
        break;
    case "read":
        if (wig > 0) wig--;
        if (step < 5 && _click && t > 6) { step++; t = 0; wig = 14; sfx_play(snd_pageflip); }
        else if (step == 5 && t > 30) { estado = "spin"; t = 0; } // fechado: espera um pouco e gira
        break;
    case "spin":
        if (t > 56) {
            if (video_ok) video_close();
            game_new_run();
            room_goto(loading);
        }
        break;
}

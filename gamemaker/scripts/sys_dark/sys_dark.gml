// =====================================================
// ESCURIDAO DO CHEFE: de vez em quando o AZTRIO apaga a sala.
// Tudo fica escuro, o ruido distorcido (spr_dark_noise) toma a tela e
// so o contorno dos personagens aparece (shader sh_dark).
// =====================================================
#macro DARK_DUR 360
#macro DARK_FADE 15
#macro DARK_TOL 70

function dark_reset() {
    global.dark_t = 0; global.dark_k = 0; global.dark_cd = 420; global.darkpass = false;
}

/// Roda no Step (obj_hud_manager)
function dark_update() {
    if (!variable_global_exists("dark_t")) dark_reset();
    var _boss = noone;
    with (obj_monster) if (is_boss && hp > 0 && fade > 0.5) _boss = id;
    if (_boss != noone && !global.in_shop) {
        if (global.dark_t > 0) global.dark_t--;
        else {
            global.dark_cd--;
            if (global.dark_cd <= 0) { global.dark_t = DARK_DUR; global.dark_cd = irandom_range(900, 1400); global.screen_shake = max(global.screen_shake, 4); }
        }
    } else global.dark_t = 0;
    global.dark_k += (((global.dark_t > 0) ? 1 : 0) - global.dark_k) / DARK_FADE;
    if (global.dark_k < 0.005) global.dark_k = 0;
}

function _dark_set_uniforms(_w, _h, _ox, _oy, _menu) {
    var _ts = sprite_get_texture(spr_dark_noise, 0);
    texture_set_stage(shader_get_sampler_index(sh_dark, "noise_texture"), _ts);
    gpu_set_tex_repeat_ext(shader_get_sampler_index(sh_dark, "noise_texture"), true);
    shader_set_uniform_f(shader_get_uniform(sh_dark, "mask_texel_size"), 1 / _w, 1 / _h);
    shader_set_uniform_f(shader_get_uniform(sh_dark, "noise_repeat"), _w / 16, _h / 16);
    shader_set_uniform_f(shader_get_uniform(sh_dark, "noise_offset"), _ox / 16, _oy / 16);
    shader_set_uniform_f(shader_get_uniform(sh_dark, "time"), current_time / 1000);
    shader_set_uniform_f(shader_get_uniform(sh_dark, "tolerance"), DARK_TOL / 255);
    shader_set_uniform_f(shader_get_uniform(sh_dark, "menu_mode"), _menu);
}

/// Desenha no Draw GUI (por cima do mundo, antes da HUD)
function dark_draw_gui(_gw, _gh) {
    if (!variable_global_exists("dark_k") || global.dark_k <= 0.01) return;
    var _cam = view_camera[0];
    var _vx = round(camera_get_view_x(_cam)), _vy = round(camera_get_view_y(_cam));
    var _w = camera_get_view_width(_cam), _h = camera_get_view_height(_cam);
    if (!variable_global_exists("dark_surf") || !surface_exists(global.dark_surf)) global.dark_surf = surface_create(_w, _h);
    // 1) mascara: so os personagens, no tamanho da camera
    surface_set_target(global.dark_surf);
    draw_clear_alpha(c_black, 0);
    matrix_set(matrix_world, matrix_build(-_vx, -_vy, 0, 0, 0, 0, 1, 1, 1));
    global.darkpass = true;
    with (obj_chest) event_perform(ev_draw, 0);
    with (obj_pickup) event_perform(ev_draw, 0);
    with (obj_equip_pickup) event_perform(ev_draw, 0);
    with (obj_monster) event_perform(ev_draw, 0);
    with (obj_xmas_tree) draw_self();
    with (obj_proj_parryable) event_perform(ev_draw, 0);
    with (obj_hands) if (visible && sprite_index != -1) draw_self();
    with (obj_weapon) if (visible && sprite_index != -1) draw_self();
    with (obj_player) { event_perform(ev_draw, 0); event_perform(ev_draw, ev_draw_end); }
    with (obj_arrow) event_perform(ev_draw, 0);
    global.darkpass = false;
    matrix_set(matrix_world, matrix_build_identity());
    surface_reset_target();
    // 2) escuridao com o shader, ampliada para a tela sem borrar
    gpu_set_texfilter(false);
    shader_set(sh_dark);
    _dark_set_uniforms(_w, _h, _vx, _vy, 0);
    draw_surface_ext(global.dark_surf, 0, 0, _gw / _w, _gh / _h, 0, c_white, global.dark_k);
    shader_reset();
}

/// Fundo do menu: o mesmo ruido distorcido em tela cheia (1 pixel do ruido = 1 pixel da tela)
function dark_menu_bg(_gw, _gh, _alpha) {
    gpu_set_texfilter(false);
    shader_set(sh_dark);
    _dark_set_uniforms(_gw, _gh, 0, 0, 1);
    draw_sprite_stretched_ext(spr_dark_noise, 0, 0, 0, _gw, _gh, c_white, _alpha);
    shader_reset();
}

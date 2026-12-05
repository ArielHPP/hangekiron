var xx = global.cam_width / 2;
var yy = global.cam_heigth / 2;

if (instance_exists(follow)) {
    var dir = point_direction(follow.x, follow.y, mouse_x, mouse_y);
    var dd = clamp(point_distance(follow.x, follow.y, mouse_x, mouse_y) / 4, 0, 16);
    dist += (dd - dist) / accel;
    offx = lengthdir_x(dist, dir);
    offy = lengthdir_y(dist, dir);

    // A sala nao cabe inteira na tela: segue o alvo, mas sem mostrar alem da sala atual
    var _fx = follow.x, _fy = follow.y;
    if (instance_exists(obj_roomcreate)) {
        var _cell = maze_cell_of(follow.x, follow.y);
        var _rw = obj_roomcreate.width, _rh = obj_roomcreate.height;
        _fx = clamp(_fx, _cell[0] * _rw + xx, (_cell[0] + 1) * _rw - xx);
        _fy = clamp(_fy, _cell[1] * _rh + yy, (_cell[1] + 1) * _rh - yy);
    }
    x += (_fx + offx - x) / accel;
    y += (_fy + offy - y) / accel;
} else {
    // Fallback: tenta centralizar na sala se perder o target
    x += (room_width / 2 - x) / accel;
    y += (room_height / 2 - y) / accel;
}

// Tremida de tela (dano / parry)
var _sk = variable_global_exists("screen_shake") ? global.screen_shake : 0;
var _shx = (_sk > 0) ? round(random_range(-_sk, _sk)) : 0;
var _shy = (_sk > 0) ? round(random_range(-_sk, _sk)) : 0;
camera_set_view_pos(view_camera[0], round(x - xx) + _shx, round(y - yy) + _shy);
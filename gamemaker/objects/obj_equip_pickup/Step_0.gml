// Item no chao: anda ate o jogador e vai para o slot vazio ou para a mochila
if (game_paused()) exit;

bob_timer += 3;
if (no_pickup_timer > 0) no_pickup_timer--;

if (is_undefined(equip_data)) {
    if (equip_id != "") equip_data = equip_get(equip_id);
    if (is_undefined(equip_data)) { instance_destroy(); exit; }
}

var _p = instance_exists(obj_player) ? obj_player : noone;
show_prompt = false;
if (_p == noone || _p.dead) exit;

var _d = point_distance(x, y, _p.x, _p.y + 7);

if (wait_leave) {
    if (_d > 30) wait_leave = false;
    else exit;
}

// Sem espaco: mostra aviso
if (!player_can_take(_p, equip_id)) {
    if (_d < 24) show_prompt = true;
    exit;
}

if (no_pickup_timer <= 0 && _d < 40) {
    var dir = point_direction(x, y, _p.x, _p.y + 7);
    x += lengthdir_x(2, dir);
    y += lengthdir_y(2, dir);
}
if (no_pickup_timer <= 0 && _d < 12) {
    if (give_item(_p, equip_id)) {
        repeat (6) {
            var fx = instance_create_layer(x, y, layer, obj_pickup_fx);
            fx.image_blend = equip_rarity_color(equip_data.rarity);
            fx.speed = random_range(1, 3);
        }
        instance_destroy();
    }
}

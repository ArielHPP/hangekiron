if (game_paused()) exit;
bob += 3;
prompt = false;
if (sold || !instance_exists(obj_player) || obj_player.dead) exit;

var _p = obj_player;
prompt = point_distance(_p.x, _p.y + 6, x, y + 16) < 34;
if (prompt && keyboard_check_pressed(ord("E"))) {
    if (_p.coins < price) { game_toast("Not enough emeralds!", c_red); exit; }
    if (!player_can_take(_p, item_id)) { game_toast("Bag full!", c_red); exit; }
    _p.coins -= price;
    sold = true;
    give_item(_p, item_id);
    repeat (10) {
        var fx = instance_create_layer(x, y, "instances", obj_loot_particle);
        fx.speed = random_range(1, 4);
        fx.image_blend = make_color_rgb(102, 255, 160); // esmeralda
    }
}

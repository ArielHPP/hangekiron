if (game_paused()) exit;
bob_timer += 6;
if (spawn_timer > 0) spawn_timer--;

var _p = instance_exists(obj_player) ? obj_player : noone;
if (_p == noone || _p.dead) exit;

var _d = point_distance(x, y, _p.x, _p.y);

// So puxa se der para pegar (antes o coracao ficava te seguindo com a vida cheia)
if (pickup_type == "heart" && _p.hp >= _p.max_health) exit;

// Ima: puxa para o jogador
if (spawn_timer <= 0 && _d < 48) {
    var dir = point_direction(x, y, _p.x, _p.y);
    x += lengthdir_x(2.5, dir);
    y += lengthdir_y(2.5, dir);
}

// Coleta
if (spawn_timer <= 0 && _d < 10 && !collected) {
    // coracao so e pego se precisar de vida; flecha so se tiver espaco

    collected = true;
    sfx_play(snd_item_pickup); // som de pegar item
    var _col = make_color_rgb(102, 255, 160); // brilho verde da esmeralda

    switch (pickup_type) {
        case "coin":
            _p.coins += 1;
            break;
        case "heart":
            player_heal(_p, 20);
            _col = c_red;
            game_toast("+20 HP", c_red);
            break;
    }

    repeat (5) {
        var fx = instance_create_layer(x, y, layer, obj_pickup_fx);
        fx.image_blend = _col;
        fx.speed = random_range(1, 3);
    }

    instance_destroy();
}

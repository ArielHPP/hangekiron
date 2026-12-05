// So roda durante o jogo
if (!instance_exists(obj_player)) exit;
if (global.game_state == "dead" || global.game_state == "victory") exit;
if (game_paused()) exit;

var _p = obj_player;

// ==========================================
// TIMERS
// ==========================================
if (attack_cooldown > 0) attack_cooldown--;
if (shoot_cooldown > 0) shoot_cooldown--;
if (block_cooldown > 0) block_cooldown--;
if (dmg_popup_timer > 0) dmg_popup_timer--;
if (spit_anim > 0) spit_anim--;
if (hit_flash_timer > 0) hit_flash_timer--;

if (blocking) {
    block_timer--;
    if (block_timer <= 0) blocking = false;
}

// Queimadura (Lamina Ignea)
if (burn_timer > 0) {
    // queimando: particulas de fogo (arte do artista) subindo em volta do corpo
    if ((burn_timer mod 5) == 0) {
        var _bf = instance_create_layer(x + random_range(-10, 10), y + random_range(-2, 20) * abs(image_yscale) - hover, layer, obj_pickup_fx);
        _bf.sprite_index = spr_part_fire;
        _bf.image_blend = c_white;
        _bf.speed = random_range(0.8, 1.6);
        _bf.direction = 90 + random_range(-25, 25);
        _bf.lifetime = 24;
    }
    burn_timer--;
    burn_tick++;
    if (burn_tick >= 30) {
        burn_tick = 0;
        hp -= burn_damage;
        hit_flash_timer = 4;
        dmg_popup = burn_damage;
        dmg_popup_timer = 20;
    }
}

// ==========================================
// ACORDAR: jogador entrou na mesma sala
// ==========================================
var _pc = maze_cell_of(_p.x, _p.y);
var _same_room = (_pc[0] == home_cell[0] && _pc[1] == home_cell[1]);
var _dist = point_distance(x, y, _p.x, _p.y);
var _dir = point_direction(x, y, _p.x, _p.y);

// Persegue enquanto o jogador estiver na mesma sala e vivo; saiu da sala = desiste
awake = _same_room && !_p.dead;
if (awake && !is_boss) pf_update(home_cell, _p.x, _p.y);
var _cdir = (awake && state == "chase") ? monster_chase_dir(_dir, _p) : _dir;   // direcao de andar (contorna paredes)
var _sees = awake && los;                                                       // linha livre ate o jogador

// ==========================================
// MOVIMENTO / COMPORTAMENTO
// ==========================================
var _mx = 0;
var _my = 0;
var _flying = false;
if (hover > 0 && state != "fly") hover = max(0, hover - 1);

if (knockback_timer > 0) {
    _mx = lengthdir_x(knockback_speed, knockback_direction);
    _my = lengthdir_y(knockback_speed, knockback_direction);
    knockback_speed *= 0.75;
    knockback_timer--;
}
else if (stun_timer > 0) {
    stun_timer--;
    state = "stunned";
    if (stun_timer <= 0) { state = "chase"; state_timer = 0; }
}
else if (!awake || _p.dead) {
    // Passeia devagar
    state = "idle";
    wander_timer--;
    if (wander_timer <= 0) {
        wander_timer = irandom_range(60, 140);
        wander_dir = (random(1) < 0.4) ? -1 : random(360);
    }
    if (wander_dir != -1) {
        _mx = lengthdir_x(0.35, wander_dir);
        _my = lengthdir_y(0.35, wander_dir);
        face_dir = wander_dir;
    }
}
else {
    if (state == "idle" || state == "stunned") state = "chase";

    switch (state) {
        // ------------------------------
        case "chase":
            face_dir = _dir;

            if (enemy_class == "eater") {
                // Guarda distancia e cospe itens
                if (_dist < flee_dist) {
                    _mx = lengthdir_x(move_speed * 1.2, _dir + 180);
                    _my = lengthdir_y(move_speed * 1.2, _dir + 180);
                } else if (_dist > preferred_dist + 30 || !_sees) {
                    _mx = lengthdir_x(move_speed, _cdir);
                    _my = lengthdir_y(move_speed, _cdir);
                }
                if (_dist <= shoot_range && _sees && shoot_cooldown <= 0) {
                    next_atk = eater_pick_attack();
                    burst_left = (next_atk == "burst") ? 3 : 1;
                    state = "windup";
                    state_timer = attack_windup;
                }
            }
            else if (enemy_class == "ranged") {
                // Mantem distancia e atira
                if (_dist < flee_dist) {
                    _mx = lengthdir_x(move_speed * 1.2, _dir + 180);
                    _my = lengthdir_y(move_speed * 1.2, _dir + 180);
                } else if (_dist > preferred_dist + 30 || !_sees) {
                    _mx = lengthdir_x(move_speed, _cdir);
                    _my = lengthdir_y(move_speed, _cdir);
                } else {
                    // anda de lado (strafe)
                    var _side = strafe_side;
                    _mx = lengthdir_x(move_speed * 0.5, _dir + _side);
                    _my = lengthdir_y(move_speed * 0.5, _dir + _side);
                }
                if (_dist <= shoot_range && _sees && shoot_cooldown <= 0) {
                    next_atk = ranged_pick_attack();
                    if (next_atk == "fly") {
                        // Voa para o outro lado da sala
                        var _b = room_bounds(home_cell, 32);
                        var _cx = (_b[0] + _b[2]) / 2, _cy = (_b[1] + _b[3]) / 2;
                        fly_x = clamp(_cx + (_cx - _p.x) * 0.9 + random_range(-30, 30), _b[0], _b[2]);
                        fly_y = clamp(_cy + (_cy - _p.y) * 0.9 + random_range(-20, 20), _b[1], _b[3] - 14);
                        state = "fly";
                        state_timer = 90;
                        shoot_cooldown = 40;
                    } else {
                        state = "windup";
                        state_timer = attack_windup;
                    }
                }
            }
            else {
                // Defensor levanta o escudo quando o jogador ataca perto
                if (can_block && !blocking && block_cooldown <= 0 && _p.attacking && _dist < 70) {
                    if (random(1) < block_chance) {
                        blocking = true;
                        block_timer = block_duration;
                    }
                    block_cooldown = block_cooldown_max;
                }

                var _spd = blocking ? move_speed * 0.4 : move_speed;
                if (_dist > attack_range * 0.8) {
                    _mx = lengthdir_x(_spd, _cdir);
                    _my = lengthdir_y(_spd, _cdir);
                }

                // Chefe: investida e rajada de projeteis
                if (is_boss) {
                    shoot_cooldown = max(0, shoot_cooldown);
                    if (shoot_cooldown <= 0) {
                        state = "boss_cast";
                        state_timer = 40;
                        break;
                    }
                    // some e reaparece do seu lado com o ataque de perto
                    if (_dist > 60 && attack_cooldown <= 0 && random(1) < 0.012) {
                        state = "boss_vanish";
                        state_timer = 24;
                        hidden = true;
                        break;
                    }
                }

                if (_dist < attack_range + 6 && attack_cooldown <= 0 && !blocking) {
                    state = "windup";
                    state_timer = attack_windup;
                }
            }
            break;

        // ------------------------------ RANGED: voando
        case "fly":
            _flying = true;
            hover = min(8, hover + 1);
            state_timer--;
            var _fdx = fly_x - x, _fdy = fly_y - y;
            var _fl = point_distance(0, 0, _fdx, _fdy);
            if (_fl > 3) {
                x += _fdx / _fl * 3.2;
                y += _fdy / _fl * 3.2;
                face_dir = point_direction(0, 0, _fdx, _fdy);
            }
            if (_fl <= 3 || state_timer <= 0) {
                state = "recover";
                state_timer = 16;
                shoot_cooldown = 30;
                entity_unstick();
            }
            break;

        // ------------------------------
        case "windup":
            // Aviso: para e pisca antes de atacar
            face_dir = _dir;
            state_timer--;
            // Primeira vez que um golpe vai te acertar: pausa e mostra PARRY!
            if (state_timer == 5 && enemy_class != "ranged" && enemy_class != "eater" && _dist < attack_range + 14) {
                if (parry_tutorial_try(id, noone)) exit;
            }
            if (state_timer <= 0) {
                if (enemy_class == "eater") {
                    eater_spit(_dir);
                    burst_left--;
                    if (burst_left > 0) state_timer = 12;   // burst: cospe de novo logo em seguida
                    else {
                        shoot_cooldown = shoot_cooldown_max + irandom(30);
                        state = "recover";
                        state_timer = attack_recover;
                    }
                }
                else if (enemy_class == "ranged") {
                    switch (next_atk) {
                        case "spread":
                            for (var k = -1; k <= 1; k++) monster_shoot(_dir + k * 18, projectile_speed, attack_damage);
                            break;
                        case "bounce":
                            monster_shoot(_dir + random_range(-30, 30), 2.6, round(attack_damage * 0.8), "bounce");
                            break;
                        default:
                            monster_shoot(_dir, projectile_speed + 1, attack_damage);
                    }
                    shoot_cooldown = (next_atk == "bounce") ? shoot_cooldown_max * 0.6 : shoot_cooldown_max;
                    state = "recover";
                    state_timer = attack_recover;
                } else {
                    state = "attack";
                    state_timer = attack_active;
                    // pequeno avanco no golpe
                    _mx = lengthdir_x(3, face_dir);
                    _my = lengthdir_y(3, face_dir);
                    monster_melee_hit(attack_range + (is_boss ? 20 : 10), is_boss ? 100 : 75);
                }
            }
            break;

        // ------------------------------
        case "attack":
            state_timer--;
            if (state_timer <= 0) {
                state = "recover";
                state_timer = attack_recover;
                attack_cooldown = attack_cooldown_max;
            }
            break;

        // ------------------------------
        case "recover":
            state_timer--;
            if (state_timer <= 0) state = "chase";
            break;

        // ------------------------------ CHEFE
        case "boss_cast":
            state_timer--;
            if (state_timer <= 0) {
                // varios projeteis por vez: 3 rajadas seguidas (anel de 16 + leque de 5 no jogador)
                if (volley_left <= 0) volley_left = 3;
                var _n = 16;
                var _off = random(360);
                var _dm = round(attack_damage * 0.6);
                for (var i = 0; i < _n; i++) monster_shoot(_off + i * (360 / _n), projectile_speed, _dm);
                for (var j = -2; j <= 2; j++) monster_shoot(_dir + j * 12, projectile_speed + 1, _dm);
                // Abaixo de 50% de vida: tambem solta a bola quicante
                if (hp < max_health * 0.5) monster_shoot(_dir + random_range(-40, 40), 2.4, round(attack_damage * 0.5), "bounce");
                volley_left--;
                if (volley_left > 0) { state_timer = 18; break; }
                shoot_cooldown = (hp < max_health * 0.5) ? shoot_cooldown_max * 0.6 : shoot_cooldown_max;
                state = "recover";
                state_timer = attack_recover;
            }
            break;

        case "boss_vanish":   // some (nao leva dano)
            fade = max(0, state_timer / 24);
            state_timer--;
            if (state_timer <= 0) {
                var _a = random(360);
                var _vb = room_bounds(home_cell, 40);
                x = clamp(_p.x + lengthdir_x(44, _a), _vb[0], _vb[2]);
                y = clamp(_p.y + lengthdir_y(44, _a) - 20, _vb[1], _vb[3]);
                entity_unstick();
                state = "boss_appear";
                state_timer = 16;
            }
            break;

        case "boss_appear":   // reaparece do lado do jogador e ja ataca de perto
            fade = 1 - state_timer / 16;
            state_timer--;
            if (state_timer <= 0) {
                fade = 1;
                hidden = false;
                face_dir = _dir;
                state = "windup";
                state_timer = 16;
            }
            break;

        case "boss_charge_windup":
            face_dir = boss_charge_dir;
            state_timer--;
            if (state_timer <= 0) {
                state = "boss_charge";
                state_timer = 28;
            }
            break;

        case "boss_charge":
            _mx = lengthdir_x(5, boss_charge_dir);
            _my = lengthdir_y(5, boss_charge_dir);
            if (_dist < 40) { if (!parry_tutorial_try(id, noone)) monster_melee_hit(48, 180); }
            state_timer--;
            if (state_timer <= 0) {
                state = "recover";
                state_timer = 40;
                attack_cooldown = attack_cooldown_max;
            }
            break;

        default:
            state = "chase";
            break;
    }
}

// Separacao: monstros nao ficam empilhados
if (!_flying) with (obj_monster) {
    if (id != other.id && !is_boss) {
        var _d = point_distance(x, y, other.x, other.y);
        if (_d < 14 && _d > 0) {
            var _a = point_direction(other.x, other.y, x, y);
            _mx -= lengthdir_x(0.4, _a);
            _my -= lengthdir_y(0.4, _a);
        }
    }
}

// Move com colisao (paredes do tilemap + toras)
if (!_flying && (_mx != 0 || _my != 0)) {
    entity_move(_mx, _my);
}

// Nao sai da propria sala (exceto o chefe parado na arena, que tambem fica)
if (instance_exists(obj_roomcreate)) {
    var _rw = obj_roomcreate.width;
    var _rh = obj_roomcreate.height;
    x = clamp(x, home_cell[0] * _rw + 24, (home_cell[0] + 1) * _rw - 24);
    y = clamp(y, home_cell[1] * _rh + 16, (home_cell[1] + 1) * _rh - 32);
}
if (!_flying) entity_unstick();

// Vira o sprite para o lado do jogador
if (lengthdir_x(1, face_dir) < -0.1) image_xscale = -abs(image_xscale);
else if (lengthdir_x(1, face_dir) > 0.1) image_xscale = abs(image_xscale);

// ==========================================
// MORTE
// ==========================================
if (hp <= 0) {
    repeat (is_boss ? 14 : 5) {
        var fx = instance_create_layer(x + random_range(-4, 4), y + random_range(-4, 4), layer, obj_death_fx);
        var _s = is_boss ? 3 : 1.6;
        fx.speed = random_range(_s * 0.3, _s);
    }
    monster_drop_loot();
    // Bloodlust: cura por abate
    if (instance_exists(obj_player) && !obj_player.dead && obj_player.kill_heal > 0) player_heal(obj_player, obj_player.kill_heal);
    instance_destroy();
}

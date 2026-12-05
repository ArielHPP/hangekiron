// ==========================================
// MONSTRO - variaveis base
// (a classe e escolhida por enemy_class_setup)
// ==========================================
hp = 1;
max_health = 1;
is_boss = false;
enemy_class = "normal";

// Estado do comportamento
state = "idle";
state_timer = 0;
awake = false;
face_dir = 270;
wander_dir = random(360);
wander_timer = 0;
strafe_side = choose(90, -90);

// Sala do labirinto onde ele "mora"
home_cell = maze_cell_of(x, y);

// Timers
attack_cooldown = irandom(40);
shoot_cooldown = irandom(60) + 40;
stun_timer = 0;
block_timer = 0;
block_cooldown = 0;
blocking = false;

// Knockback
knockback_speed = 0;
knockback_direction = 0;
knockback_timer = 0;

// Status (armas especiais)
burn_timer = 0;
burn_damage = 0;
burn_tick = 0;

// Visual
hit_flash_timer = 0;
dmg_popup = 0;
dmg_popup_timer = 0;
sprite_index = spr_monster;
image_speed = 0; // quadros controlados no Draw (passo a cada 0,5s)
tint = c_white;

// Controle de golpes recebidos (um golpe = um acerto)
last_attack_id = -1;
last_arrow_id = -1;

// Ataques do ranged: "shot" (tiro), "spread" (leque), "bounce" (bola quicante), "fly" (voa pro outro lado)
next_atk = "shot";
// Eater
spit_anim = 0;
burst_left = 0;
walk_t = 0;
walk_hold = 0; // segura a animacao de andar em paradinhas
prev_x = x;
prev_y = y;
fly_x = x;
fly_y = y;
hover = 0;
los = true;      // linha livre ate o jogador
los_t = 0;

// Classe aleatoria (o chefe e configurado depois por quem cria)
// Eater aparece desde a fase 1 (alem disso o obj_roomcreate garante pelo menos 1 por fase)
enemy_class_setup(id, choose("normal", "normal", "ranged", "defender", "eater", "eater"));

// chefe: sumir e aparecer, rajadas
fade = 1;
hidden = false;
volley_left = 0;

pcol = irandom(2); // cor da energia deste inimigo
shot_snd_t = 0; // ultimo som de tiro (evita somar varios tiros juntos)
move_hold = 0; // eater: segura a animacao de andar

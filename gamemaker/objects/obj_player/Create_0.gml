
// Arma
weapon = false;
facing_side = 0;

// Direção para a qual está olhando
global.facing_dir = 270;

// Sistema de ataque
attacking = false;
attack_progress = 0;
attack_duration = max(1, round(game_get_speed(gamespeed_fps) * 0.25));

attack_start_angle = 0;
attack_dir = 270;
attack_radius = 12;

// Movimento
walkspd = 2;
runspd = 3;
spd = 0;
spdset = walkspd;

accel = 4;

xspd = 0;
yspd = 0;

// Animação
anim = "idle";

// Sistema de direção
DIR_RIGHT = 0;
DIR_UP = 1;
DIR_LEFT = 2;
DIR_DOWN = 3;

// Direção atual
player_direction = DIR_DOWN;

// Estados de orientação
look_right = false;
look_up = false;
look_left = false;
look_down = true;

// Sistema de surgimento do monstro
monster_spawn_timer = -1;
monster_spawned = false;

// Identificador de cada ataque
attack_id = 0;

coli = layer_tilemap_get_id("tilecoli");

// Mascara fixa (os sprites de lado/cima/baixo tem caixas diferentes e isso prendia o boneco)
mask_index = spr_chara_down;
game_ensure_globals();

// ==========================================
// STATS SYSTEM - HP, Shield, Stamina, Dash
// ==========================================
player_stats_init();
player_stats_load(id);   // recupera vida, moedas, flechas e equipamentos da fase anterior

// Amuleto da Barreira: comeca a fase com parte da armadura garantida
shield = max(shield, shield_max * shield_start_pct);

// Recria a espada na mao se o jogador ja tinha uma arma
player_sync_weapon_visual();

// Golpe: acerta cada monstro uma vez por ataque
hit_window_done = false;
swing_hit = false;
swing_checked = false;



// contador da animacao de andar
walk_t = 0;
walk_up = false;  // true nos quadros intermediarios (as maos sobem junto)

aegis_t = 0; // ciclo do Aegis Arcano

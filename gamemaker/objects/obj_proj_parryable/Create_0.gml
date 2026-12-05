// Projetil dos monstros. Pode ser rebatido com PARRY (atacar na hora certa).
// Movimento manual (dir/spd) para poder pausar o jogo.
damage = 1;
spd = 3;
dir = 0;
parryable = true;
parried = false;
owner = noone;
lifetime = 240;
mask_index = spr_hands;
kind = "shot";          // "shot" ou "bounce" (quica pela sala)
room_cell = [0, 0];
hit_cd = 0;
homing = false;         // item rebatido perseguindo o eater que cuspiu
icon = 28;              // item cuspido pelo eater (spr_icons)
big = false;            // item grande (mais dano, maior)             // bola quicante: tempo entre um acerto e outro

sprite_index = spr_slash;
image_speed = 0.3;
image_xscale = 0.6;
image_yscale = 0.6;
trail_timer = 0;

glow = c_white; // cor do brilho
gray = -1; // >= 0: orbe do chefe em preto e branco (quadro do spr_orb_gray)

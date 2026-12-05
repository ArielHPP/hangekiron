// Flecha do jogador (arco equipado, botao esquerdo)
mask_index = spr_hands;
dir = 0;
spd = 7;
damage = 10;
lifetime = 70;
stuck = false;
stuck_timer = 0;
pierce = false;     // Arco Longo: atravessa inimigos
burn = false;       // Arco Flamejante
hits = [];          // monstros ja acertados por esta flecha

// Entrada do inventario (o jogo fica pausado enquanto ele esta aberto)
if (room != Room1 || !instance_exists(obj_player)) exit;
game_ensure_globals();
if (!game_paused()) dark_update(); // escuridao do chefe
if (global.inv_open) inv_step(obj_player);

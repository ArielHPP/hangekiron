// fica atras do jogador quando ele esta na frente, e na frente quando ele passa atras
if (instance_exists(obj_player)) depth = (obj_player.y + 12 >= y) ? 150 : 50;

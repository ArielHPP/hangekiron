// "speed" e embutido: o GameMaker ja move a particula
// fogo (queimando) some mais devagar
speed *= (sprite_index == spr_part_fire) ? 0.97 : 0.88;
image_alpha *= (sprite_index == spr_part_fire) ? 0.95 : 0.9;
lifetime--;
if (lifetime <= 0) instance_destroy();

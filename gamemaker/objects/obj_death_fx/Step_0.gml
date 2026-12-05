// "speed" e embutido: o GameMaker ja move a particula
speed *= 0.92;
lifetime--;
image_alpha = min(1, lifetime / 14);
if (lifetime <= 0) instance_destroy();

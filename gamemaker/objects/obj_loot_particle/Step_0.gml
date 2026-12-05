// "speed" e embutido: o GameMaker ja move a particula
speed *= 0.88;
image_alpha *= 0.9;
lifetime--;
if (lifetime <= 0) instance_destroy();

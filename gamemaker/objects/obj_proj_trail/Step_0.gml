lifetime--;
image_alpha *= 0.8;
image_xscale *= 0.92;
image_yscale *= 0.92;
if (lifetime <= 0) instance_destroy();

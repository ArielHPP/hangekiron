function scr_layergettile(layername)
{
	var layer_id = layer_get_id(layername);
	return layer_tilemap_get_id(layer_id);
}
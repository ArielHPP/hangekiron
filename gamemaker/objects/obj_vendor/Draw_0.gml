bob++;
var _todos = true;
with (obj_shop_item) if (!sold) _todos = false;
wtext(_todos ? "Come back soon!" : "Welcome! Pick something.", x, y - 36, make_color_rgb(190, 120, 255));

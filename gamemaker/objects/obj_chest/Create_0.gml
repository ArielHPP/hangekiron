sprite_index = spr_chest;   // 0 fechado ... 4 aberto
image_speed = 0;
image_index = 0;
opened = false;
hit_flash_timer = 0;
show_prompt = false;
last_attack_id = -1;

// Animacao
anim = "idle";       // idle | opening | open
anim_t = 0;
sx = 1; sy = 1;      // estica/achata
sv = 0;              // velocidade da mola
shake = 0;
hop = 0;
glow = 0;
idle_t = irandom_range(60, 200);
tease = 0;
chomp = 0;

// Tipo do bau: quanto mais raro, melhor o item
// (o mimico nao e sorteado aqui: e decidido na hora de abrir, por mimic_chance)
chest_type = choose("normal", "normal", "normal", "rare", "rare", "epic");
is_mimic = false;
mimic_awake = false;
mimic_jump = 30;
bite_cd = 0;
gone = false;

// Item sorteado: 35% armadura, 20% arma, resto qualquer equipamento
var _bonus = 0;
switch (chest_type) {
    case "normal": _bonus = 0; tint = c_white; break;
    case "rare":   _bonus = 4; tint = make_color_rgb(170, 200, 255); break;
    case "epic":   _bonus = 9; tint = make_color_rgb(230, 170, 255); break;
}
var _r = random(1);
// 30% armadura, 25% arco, 15% qualquer arma, 30% qualquer item
if (_r < 0.30) Loot = equip_roll(_bonus, equip_slot.armor);
else if (_r < 0.55) Loot = equip_roll(_bonus, "bow");
else if (_r < 0.70) Loot = equip_roll(_bonus, equip_slot.weapon);
else Loot = equip_roll(_bonus, -1);

// Pocao extra (55% dos baus)
potion_loot = (random(1) < 0.55) ? random_potion() : "";
image_blend = tint;

/// Abre o bau: comeca a animacao (os itens saem no meio dela, em chest_release)
open_chest = function() {
    if (anim == "opening" || opened || mimic_awake) return;
    show_prompt = false;
    // som do bau abrindo (normal e mimico), tom variando entre 0.9 e 1.1
    sfx_play(snd_chest_open);
    // MIMICO!
    if (random(1) < mimic_chance()) {
        global.mimic_opened = 0;
        is_mimic = true;
        mimic_awake = true;
        sprite_index = spr_mimic;
        image_blend = c_white;
        anim = "reveal";
        sfx_play(snd_mimic_reveal); // som do mimico se revelando (o do bau abrindo continua)
        anim_t = 0;
        image_index = 0;
        return;
    }
    global.mimic_opened++;
    opened = true;
    anim = "opening";
    anim_t = 0;
    image_index = 0;
}

/// Solta os itens (chamado quando a tampa abre)
chest_release = function() {
    // artefato: mimico sempre larga um, bau normal 8%
    var _art = (is_mimic || random(1) < 0.12) ? artifact_roll(instance_find(obj_player, 0)) : "";
    if (_art != "") equip_create_pickup(x, y + 4, _art);
    if (is_string(Loot) && Loot != "") equip_create_pickup(x - ((potion_loot != "") ? 10 : 0), y + 16, Loot);
    if (potion_loot != "") equip_create_pickup(x + 12, y + 16, potion_loot);

    // Moedas e flechas extras
    repeat (irandom_range(2, 5)) {
        var c = instance_create_layer(x + random_range(-12, 12), y + 12 + random_range(-4, 8), "instances2", obj_pickup);
        c.pickup_type = "coin";
    }

    repeat (14) {
        var p = instance_create_layer(x, y - 4, layer, obj_loot_particle);
        p.speed = random_range(2, 4.5);
    }
}

/// Qualquer ataque derrota o mimico: ele some e larga o premio que guardava
chest_hit = function(_dmg) {
    if (!mimic_awake || gone || (anim == "reveal" && anim_t < 12)) return;
    gone = true;
    global.screen_shake = max(global.screen_shake, 4);
    repeat (18) {
        var p = instance_create_layer(x, y, layer, obj_mimic_particle);
        p.speed = random_range(1.5, 4);
    }
    chest_release();
    game_toast("Mimic defeated!", c_lime);
    instance_destroy();
}

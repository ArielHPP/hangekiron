// =====================================================================
// "quebrei tudo" - versao web para TESTE (porta do codigo GML)
// =====================================================================
'use strict';

const CAM_W = 416, CAM_H = 240, S = 2, GW = 832, GH = 480;
// salas com o DOBRO do tamanho: cada pixel do formato vira 2x2 tiles (os extras continuam 1 pixel = 1 tile)
const TILE = 16, SRC_W = 22, SRC_H = 16, ROOM_SCALE = 2, RW_T = SRC_W * ROOM_SCALE, RH_T = SRC_H * ROOM_SCALE;
const ROOM_W = RW_T * TILE, ROOM_H = RH_T * TILE;
const MAZE_W = 5, MAZE_H = 5;
const WORLD_W = ROOM_W * MAZE_W, WORLD_H = ROOM_H * MAZE_H;
const FASE_TOTAL = 20, FASE_BOSS_A_CADA = 5, LOJA_FASE = 3, TREE_FASE = 6; // TREE_FASE: primeira fase de neve (arvore no meio)
 // loja antes das fases 3, 8, 13, 18
const PLAYER_BASE_HP = 100, PLAYER_BASE_SHIELD = 0, PLAYER_BASE_STAMINA = 100;
const PLAYER_BASE_WALK = 2, PLAYER_BASE_DASH_COST = 25, DASH_LEARN_USES = 3, BAG_SIZE = 12;
const BLOCK_DMG_MULT = 0.1; // escudo levantado: leva so 10% do dano

const canvas = document.getElementById('c');
let ctx = canvas.getContext('2d'); // let: o efeito de escuridao troca o alvo de desenho por um instante
ctx.imageSmoothingEnabled = false;

// ---------------------------------------------------------------- GML helpers
const rad = d => d * Math.PI / 180;
const lengthdir_x = (l, d) => l * Math.cos(rad(d));
const lengthdir_y = (l, d) => -l * Math.sin(rad(d));
const point_direction = (x1, y1, x2, y2) => { let a = Math.atan2(-(y2 - y1), x2 - x1) * 180 / Math.PI; return a < 0 ? a + 360 : a; };
const point_distance = (x1, y1, x2, y2) => Math.hypot(x2 - x1, y2 - y1);
const angle_difference = (a, b) => ((((a - b) % 360) + 540) % 360) - 180;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const random = n => Math.random() * n;
const random_range = (a, b) => a + Math.random() * (b - a);
const irandom = n => Math.floor(Math.random() * (n + 1));
const irandom_range = (a, b) => a + Math.floor(Math.random() * (b - a + 1));
const choose = (...a) => a[Math.floor(Math.random() * a.length)];
const shuffle = a => { for (let i = a.length - 1; i > 0; i--) { const j = irandom(i);[a[i], a[j]] = [a[j], a[i]]; } return a; };
const dsin = d => Math.sin(rad(d));
const dcos = d => Math.cos(rad(d));
const rgb = (r, g, b) => [r, g, b];
const C = {
  white: rgb(255, 255, 255), black: rgb(0, 0, 0), red: rgb(255, 60, 60), lime: rgb(80, 255, 80), aqua: rgb(0, 255, 255),
  blue: rgb(40, 80, 255), yellow: rgb(255, 230, 60), orange: rgb(255, 160, 64), gray: rgb(128, 128, 128), ltgray: rgb(200, 200, 200),
  dkgray: rgb(64, 64, 64), green: rgb(0, 128, 0), purple: rgb(190, 120, 255)
};
const merge_color = (a, b, t) => [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];
const css = (c, a = 1) => `rgba(${c[0] | 0},${c[1] | 0},${c[2] | 0},${a})`;

// ---------------------------------------------------------------- sprites
let SPR = {};
const IMG = {};
const tintCache = new Map();
function loadImage(src) { return new Promise((res, rej) => { const i = new Image(); i.onload = () => res(i); i.onerror = rej; i.src = src; }); }
async function loadSprites() {
  SPR = await (await fetch('sprites.json', { cache: 'no-cache' })).json();
  const jobs = [];
  const ASSET_VER = Date.now(); // evita o navegador mostrar desenhos antigos
  for (const k in SPR) { IMG[k] = []; for (let i = 0; i < SPR[k].n; i++) jobs.push(loadImage(`assets/${k}_${i}.png?v=${ASSET_VER}`).then(im => IMG[k][i] = im)); }
  await Promise.all(jobs);
  // piscada branca ao levar dano: feita no codigo a partir do desenho original (sem sprite extra)
  for (const k of ['spr_boss', 'spr_monster_walk']) {
    SPR[k + '_white'] = SPR[k];
    IMG[k + '_white'] = IMG[k].map(im => { const c = document.createElement('canvas'); c.width = im.width; c.height = im.height; const x = c.getContext('2d'); x.drawImage(im, 0, 0); x.globalCompositeOperation = 'source-in'; x.fillStyle = 'rgb(255,255,235)'; x.fillRect(0, 0, c.width, c.height); return c; });
  }
}
function tinted(name, f, col) {
  const key = name + '|' + f + '|' + col.map(v => v | 0).join(',');
  let c = tintCache.get(key);
  if (c) return c;
  const im = IMG[name][f];
  c = document.createElement('canvas'); c.width = im.width; c.height = im.height;
  const x = c.getContext('2d'); x.drawImage(im, 0, 0);
  const d = x.getImageData(0, 0, c.width, c.height);
  for (let i = 0; i < d.data.length; i += 4) { d.data[i] = d.data[i] * col[0] / 255; d.data[i + 1] = d.data[i + 1] * col[1] / 255; d.data[i + 2] = d.data[i + 2] * col[2] / 255; }
  x.putImageData(d, 0, 0); tintCache.set(key, c); return c;
}
function draw_sprite_ext(name, frame, x, y, xs = 1, ys = 1, rot = 0, col = C.white, alpha = 1) {
  const s = SPR[name]; if (!s) return;
  const f = ((Math.floor(frame) % s.n) + s.n) % s.n;
  const isWhite = col[0] >= 255 && col[1] >= 255 && col[2] >= 255;
  const im = isWhite ? IMG[name][f] : tinted(name, f, col);
  ctx.save(); ctx.globalAlpha *= alpha; ctx.translate(x, y); if (rot) ctx.rotate(-rad(rot)); ctx.scale(xs, ys);
  ctx.drawImage(im, -s.ox, -s.oy); ctx.restore();
}
const draw_sprite = (n, f, x, y) => draw_sprite_ext(n, f, x, y);

// ---------------------------------------------------------------- input
const keys = {}, pressed = {};
const mouse = { x: 0, y: 0, gx: 0, gy: 0, l: false, r: false, lp: false, rp: false };
let usingTouch = false;
addEventListener('keydown', e => { const k = e.key.toLowerCase(); if (!keys[k]) pressed[k] = true; keys[k] = true; if ([' ', 'shift', 'arrowup', 'arrowdown', 'tab'].includes(k)) e.preventDefault(); });
addEventListener('keyup', e => { keys[e.key.toLowerCase()] = false; });
const kc = k => !!keys[k], kp = k => !!pressed[k];
function canvasPos(e) { const r = canvas.getBoundingClientRect(); return [(e.clientX - r.left) / r.width * GW, (e.clientY - r.top) / r.height * GH]; }
canvas.addEventListener('pointermove', e => { [mouse.gx, mouse.gy] = canvasPos(e); if (e.pointerType !== 'touch') setTouch(false); });
canvas.addEventListener('pointerdown', e => {
  [mouse.gx, mouse.gy] = canvasPos(e);
  if (e.pointerType === 'touch') { setTouch(true); pressed['tap'] = true; return; }
  setTouch(false);
  if (e.button === 0) { mouse.l = true; mouse.lp = true; } if (e.button === 2) { mouse.r = true; mouse.rp = true; }
});
addEventListener('pointerup', e => { if (e.button === 0) mouse.l = false; if (e.button === 2) mouse.r = false; });
addEventListener('blur', () => { mouse.l = mouse.r = false; for (const k in keys) keys[k] = false; });
canvas.addEventListener('contextmenu', e => e.preventDefault());
const uiClick = () => mouse.lp || kp('tap');

const touchUI = document.getElementById('touch');
const tstate = { mx: 0, my: 0, block: false };
function setTouch(on) { if (usingTouch === on) return; usingTouch = on; touchUI.classList.toggle('on', on); canvas.style.cursor = on ? 'default' : 'none'; }
if (matchMedia('(pointer: coarse)').matches) setTouch(true);
(function setupStick() {
  const st = document.getElementById('stick'), kn = document.getElementById('knob'); let id = null;
  const upd = e => { const r = st.getBoundingClientRect(); let dx = e.clientX - (r.left + r.width / 2), dy = e.clientY - (r.top + r.height / 2); const L = Math.hypot(dx, dy), M = 45; if (L > M) { dx *= M / L; dy *= M / L; } kn.style.left = 40 + dx + 'px'; kn.style.top = 40 + dy + 'px'; tstate.mx = Math.abs(dx) > 12 ? Math.sign(dx) : 0; tstate.my = Math.abs(dy) > 12 ? Math.sign(dy) : 0; };
  st.addEventListener('pointerdown', e => { id = e.pointerId; st.setPointerCapture(id); upd(e); });
  st.addEventListener('pointermove', e => { if (e.pointerId === id) upd(e); });
  const end = e => { if (e.pointerId !== id) return; id = null; kn.style.left = '40px'; kn.style.top = '40px'; tstate.mx = tstate.my = 0; };
  st.addEventListener('pointerup', end); st.addEventListener('pointercancel', end);
  for (const [bid, k] of [['bAtk', 'atk'], ['bBlock', 'block'], ['bDash', 'dash'], ['bPot', 'pot'], ['bUse', 'use'], ['bInv', 'inv']]) {
    const b = document.getElementById(bid);
    b.addEventListener('pointerdown', e => { e.preventDefault(); pressed['t_' + k] = true; if (k === 'block') tstate.block = true; b.classList.add('down'); });
    const up = () => { b.classList.remove('down'); if (k === 'block') tstate.block = false; };
    b.addEventListener('pointerup', up); b.addEventListener('pointercancel', up); b.addEventListener('pointerleave', up);
  }
})();
// O canvas usa a resolucao real da tela: a arte continua pixel (vizinho mais proximo),
// mas o texto e desenhado direto no tamanho final, sem ser pixelado de novo.
let K = 1;
function fitCanvas() {
  const s = Math.min(innerWidth / GW, innerHeight / GH);
  const cw = Math.floor(GW * s), ch = Math.floor(GH * s), dpr = window.devicePixelRatio || 1;
  canvas.style.width = cw + 'px'; canvas.style.height = ch + 'px';
  canvas.width = Math.max(1, Math.round(cw * dpr)); canvas.height = Math.max(1, Math.round(ch * dpr));
  K = canvas.width / GW;
  ctx.imageSmoothingEnabled = false;
}
addEventListener('resize', fitCanvas); fitCanvas();

// ---------------------------------------------------------------- sys_equipment
// slot: 0 arma, 1 escudo, 2 armadura, 3 botas, 4 anel, 5 amuleto, -1 pocao (consumivel)
// icon = frame em spr_icons. held = sprite na mao (arma/escudo)
const DEF = (o) => Object.assign({ dmg_mult: 1, wtype: '', icon: 0, held: null, held_frame: 0, damage: 0, speed_mult: 1, fire_cd: 24, arrow_spd: 7, multishot: 1, pierce: false, special: '', lifesteal_pct: 0, burn_damage: 0, burn_time: 0, freeze_chance: 0, freeze_time: 0, parry_window_bonus: 0, thorns_damage: 0, reflect_chance: 0, shield_max_bonus: 0, move_speed_penalty: 0, knockback_resist: 0, shield_regen: 0, speed_bonus: 0, dash_cost_reduction: 0, stamina_regen_bonus: 0, dash_iframes: false, hp_bonus: 0, dmg_bonus: 0, crit_chance: 0, crit_mult: 2, lifesteal: 0, shield_start_pct: 0, stamina_max_bonus: 0, parry_damage_bonus: 0, perfect_parry: false, armor_def: 0, absorb: 0, dur: 0, art: -1, potion: '', description: '' }, o);
const EQ = {
  eq_sword_start: DEF({ name: 'Hero Sword', slot: 0, rarity: 1, wtype: 'sword', icon: 35, held: 'spr_swords', held_frame: 5, damage: 3, description: 'The starting sword. Damage 3' }),
  eq_bloodsword_plus: DEF({ name: 'Crimson Bloodsword', slot: 0, rarity: 3, wtype: 'sword', icon: 30, held: 'spr_swords', held_frame: 2, damage: 3, dmg_mult: 1.1, speed_mult: 1.1, special: 'lifesteal', lifesteal_pct: 0.15, description: 'Damage 3 +10%. 15% lifesteal' }),
  eq_bloodsword: DEF({ name: 'Bloodsword', slot: 0, rarity: 3, wtype: 'sword', icon: 30, held: 'spr_swords', held_frame: 2, damage: 3, speed_mult: 1.1, special: 'lifesteal', lifesteal_pct: 0.15, description: 'Damage 3. 15% lifesteal' }),
  eq_sword_fire: DEF({ name: 'Flame Blade', slot: 0, rarity: 2, wtype: 'sword', icon: 31, held: 'spr_sword_fire', held_frame: 0, held_anim: 3, damage: 2, special: 'burn', burn_damage: 1, burn_time: 120, description: 'Damage 2. Burns enemies' }),
  eq_sword_ice: DEF({ name: 'Frostbite', slot: 0, rarity: 2, wtype: 'sword', icon: 32, held: 'spr_sword_ice', held_frame: 0, damage: 2, speed_mult: 0.9, special: 'freeze', freeze_chance: 0.2, freeze_time: 60, description: 'Damage 2. 20% to freeze' }),
  eq_bow_short: DEF({ name: 'Short Bow', slot: 0, rarity: 0, wtype: 'bow', icon: 0, held: 'spr_bows', held_frame: 0, damage: 1, fire_cd: 22, arrow_spd: 7, description: 'Shoots arrows. Damage 1' }),
  eq_bow_long: DEF({ name: 'Longbow', slot: 0, rarity: 1, wtype: 'bow', icon: 1, held: 'spr_bows', held_frame: 1, damage: 2, fire_cd: 30, arrow_spd: 9, pierce: true, description: 'Damage 2. Arrows pierce' }),
  eq_bow_bone: DEF({ name: 'Bone Bow', slot: 0, rarity: 2, wtype: 'bow', icon: 2, held: 'spr_bow_bone', held_frame: 0, damage: 1, fire_cd: 24, arrow_spd: 7, multishot: 3, description: 'Shoots 3 arrows' }),
  eq_bow_fire: DEF({ name: 'Flaming Bow', slot: 0, rarity: 3, wtype: 'bow', icon: 3, held: 'spr_bows', held_frame: 3, damage: 2, fire_cd: 20, arrow_spd: 8, special: 'burn', burn_damage: 1, burn_time: 120, description: 'Damage 2. Arrows burn' }),
  eq_shield_wood: DEF({ name: 'Wooden Shield', slot: 1, rarity: 0, icon: 4, held: 'spr_shields', held_frame: 0, description: 'Right click: block' }),
  eq_shield_iron: DEF({ name: 'Iron Shield', slot: 1, rarity: 1, icon: 5, held: 'spr_shields', held_frame: 1, parry_window_bonus: 4, armor_def: 1, description: 'Blocks. +1 def, bigger parry' }),
  eq_shield_spiked: DEF({ name: 'Spiked Shield', slot: 1, rarity: 2, icon: 6, held: 'spr_shields', held_frame: 2, special: 'thorns', thorns_damage: 2, description: 'Blocks and hurts attackers' }),
  eq_shield_magic: DEF({ name: 'Arcane Aegis', slot: 1, rarity: 3, icon: 7, held: 'spr_shield_magic', held_frame: 0, held_anim: 3, special: 'aegis', description: 'Orbits you and deflects everything for 5s. Recharges 5s' }),
  // ARMADURAS (hierarquia): marrom < branca < cavaleiro. Absorvem parte do dano e gastam a cada golpe
  eq_armor_brown_alt: DEF({ name: 'Brown Armor', slot: 2, rarity: 0, icon: 8, art: 3, absorb: 0.10, dur: 12, variant: true, description: 'Absorbs 10% damage. Lasts 12 hits' }), // variacao rara (1 em 10)
  eq_armor_brown: DEF({ name: 'Brown Armor', slot: 2, rarity: 0, icon: 8, art: 0, absorb: 0.10, dur: 12, description: 'Absorbs 10% damage. Lasts 12 hits' }),
  eq_armor_white: DEF({ name: 'White Armor', slot: 2, rarity: 1, icon: 9, art: 2, absorb: 0.20, dur: 20, description: 'Absorbs 20% damage. Lasts 20 hits' }),
  eq_armor_knight: DEF({ name: 'Knight Armor', slot: 2, rarity: 2, icon: 10, art: 1, absorb: 0.35, dur: 30, description: 'Absorbs 35% damage. Lasts 30 hits' }),
  eq_ring_hp: DEF({ name: 'Ring of Vitality', slot: 4, rarity: 1, icon: 15, hp_bonus: 20, description: '+20 max HP' }),
  eq_ring_damage: DEF({ name: 'Ring of Strength', slot: 4, rarity: 1, icon: 16, dmg_bonus: 1, description: '+1 damage' }),
  eq_ring_crit: DEF({ name: 'Ring of Crits', slot: 4, rarity: 2, icon: 17, crit_chance: 0.15, crit_mult: 2, description: '15% crit chance' }),
  eq_ring_lifesteal: DEF({ name: 'Vampire Ring', slot: 4, rarity: 2, icon: 18, lifesteal: 0.1, description: '10% lifesteal' }),
  eq_ring_folego: DEF({ name: 'Ring of Breath', slot: 4, rarity: 0, icon: 39, stamina_max_bonus: 25, description: '+25 max stamina' }),
  eq_ring_vento: DEF({ name: 'Ring of Wind', slot: 4, rarity: 1, icon: 40, speed_bonus: 0.3, description: 'Move faster' }),
  eq_ring_reflexo: DEF({ name: 'Ring of Reflexes', slot: 4, rarity: 2, icon: 41, parry_window_bonus: 4, description: 'Easier parry' }),
  eq_ring_ancestral: DEF({ name: 'Ancestral Ring', slot: 4, rarity: 3, icon: 42, hp_bonus: 20, dmg_bonus: 1, description: '+20 HP and +1 damage' }),
  // ARTEFATOS (slot -2): ficam na aba ARTIFACTS, sempre ativos
  art_rose: DEF({ name: 'Rose Heart', slot: -2, rarity: 4, icon: 46, description: 'Revive once per level' }),
  art_frost: DEF({ name: 'Frost Orb', slot: -2, rarity: 4, icon: 47, description: '25% hits freeze 2s' }),
  art_verdant: DEF({ name: 'Verdant Orb', slot: -2, rarity: 4, icon: 48, description: '+1 HP every second' }),
  art_sun: DEF({ name: 'Sun Orb', slot: -2, rarity: 4, icon: 49, description: 'Faster attack and speed' }),
  art_blood: DEF({ name: 'Blood Orb', slot: -2, rarity: 4, icon: 50, description: 'All damage x1.5' }),
  // antigos amuletos (mesma arte) viraram artefatos
  art_mirror: DEF({ name: 'Mirror Relic', slot: -2, rarity: 4, icon: 19, description: 'Deflected shots kill enemies' }),
  art_phantom: DEF({ name: 'Phantom Relic', slot: -2, rarity: 4, icon: 20, description: 'Invincible dash, costs -10' }),
  art_vigor: DEF({ name: 'Vigor Relic', slot: -2, rarity: 4, icon: 21, description: 'Stamina regen +25, dash -10' }),
  art_life: DEF({ name: 'Life Relic', slot: -2, rarity: 4, icon: 45, description: '+60 max HP' }),
  pot_hp: DEF({ name: 'Health Potion', slot: -1, rarity: 0, icon: 22, potion: 'hp', description: 'Heals 40 HP' }),
  pot_armor: DEF({ name: 'Repair Potion', slot: -1, rarity: 1, icon: 23, potion: 'armor', description: 'Repairs your equipped armor' }),
  pot_stamina: DEF({ name: 'Vigor Potion', slot: -1, rarity: 1, icon: 24, potion: 'stamina', description: 'Infinite stamina for 8s' }),
  pot_strength: DEF({ name: 'Strength Potion', slot: -1, rarity: 2, icon: 25, potion: 'strength', description: 'Damage x1.5 for 15s' }),
  pot_swift: DEF({ name: 'Swift Potion', slot: -1, rarity: 1, icon: 33, potion: 'swift', description: 'Move 40% faster for 15s' }),
  pot_regen: DEF({ name: 'Regen Potion', slot: -1, rarity: 1, icon: 34, potion: 'regen', description: 'Heals 3 HP per second for 15s' }),
};
for (const k in EQ) EQ[k].item_id = k;
const held_frame_now = d => d.held_anim ? Math.floor(now / 200) % d.held_anim : d.held_frame; // armas animadas: 0,2s por quadro
const item_base = id => (typeof id === 'string' ? id.split('@')[0] : id);
const equip_get = id => EQ[item_base(id)];
// durabilidade fica guardada no proprio id do item: "eq_armor_white@7"
function armor_dur(id) { const d = equip_get(id); if (!d || !d.dur) return 0; const k = String(id).indexOf('@'); return k < 0 ? d.dur : Number(id.slice(k + 1)); }
const armor_with_dur = (id, n) => item_base(id) + '@' + n;
const eqByR = [[], [], [], [], []]; for (const k in EQ) if (EQ[k].slot >= 0 && !EQ[k].variant) eqByR[EQ[k].rarity].push(k);
const POTIONS = ['pot_hp', 'pot_hp', 'pot_hp', 'pot_armor', 'pot_stamina', 'pot_strength', 'pot_swift', 'pot_regen'];
const random_potion = () => choose(...POTIONS);
function rarity_weights(bonus) {
  const t = clamp((G.fase + bonus - 1) / 19, 0, 1);
  const w = [lerp(0.6, 0.1, t), lerp(0.3, 0.3, t), lerp(0.08, 0.35, t), lerp(0.02, 0.25, t), 0];
  const s = w.reduce((a, b) => a + b); return w.map(v => v / s);
}
function roll_rarity(bonus) { const w = rarity_weights(bonus), r = random(1); let c = 0; for (let i = 0; i < 5; i++) { c += w[i]; if (r < c) return i; } return 0; }
function equip_roll(bonus, filter) {
  let r = roll_rarity(bonus);
  for (; r >= 0; r--) { const l = eqByR[r].filter(k => !filter || filter(EQ[k])); if (l.length) { const k = choose(...l); return k === 'eq_armor_brown' && random(1) < 0.1 ? 'eq_armor_brown_alt' : k; } }
  const l = Object.keys(EQ).filter(k => EQ[k].slot >= 0 && (!filter || filter(EQ[k]))); return choose(...l);
}
const equip_roll_for_phase = b => equip_roll(b);
function equip_rarity_color(r) { return [C.ltgray, C.lime, rgb(90, 160, 255), rgb(210, 110, 255), C.orange][r] || C.white; }
const RARITY_NAME = ['Common', 'Uncommon', 'Rare', 'Epic', 'Legendary'];
const equip_slot_name = s => s === -1 ? 'Potion' : (['Weapon', 'Shield', 'Armor', 'Boots', 'Ring', 'Amulet'][s] || '?');
// icone sempre sem rotacao e com escala inteira (nao pixela)
// icones do spr_icons que sao arte 8x8 (guardada ampliada 2x): desenhados com METADE da escala dos 16x16
// (sem mixel: um pixel da arte 8x8 tem o mesmo tamanho de um pixel da arte 16x16)
const ICON8 = new Set([19, 20, 21, 22, 23, 24, 25, 26, 27, 33, 34, 37, 38, 45]);
const icon_sc = (f, sc) => ICON8.has(f) ? sc / 2 : sc;
// centro do desenho de verdade (pixels visiveis) de um quadro: para centralizar armas no quadradinho
const _cbox = {};
function content_center(name, f) {
  const k = name + '#' + f; if (_cbox[k]) return _cbox[k];
  const im = IMG[name] && IMG[name][f]; if (!im || !im.width) return [SPR[name].w / 2, SPR[name].h / 2];
  const c = document.createElement('canvas'); c.width = im.width; c.height = im.height; const x = c.getContext('2d'); x.drawImage(im, 0, 0);
  const d = x.getImageData(0, 0, c.width, c.height).data; let b = [1e9, 1e9, -1, -1];
  for (let y = 0; y < c.height; y++) for (let xx = 0; xx < c.width; xx++) if (d[(y * c.width + xx) * 4 + 3]) { b[0] = Math.min(b[0], xx); b[1] = Math.min(b[1], y); b[2] = Math.max(b[2], xx); b[3] = Math.max(b[3], y); }
  return (_cbox[k] = b[2] < 0 ? [c.width / 2, c.height / 2] : [(b[0] + b[2] + 1) / 2, (b[1] + b[3] + 1) / 2]);
}
function icon_draw(id, cx, cy, sc = 2, alpha = 1) {
  const d = equip_get(id); if (!d) return;
  if (d.art >= 0) { // armaduras: sprite proprio (16x32) na MESMA escala dos outros icones
    const s2 = sc, cc = content_center('spr_armors', d.art), S_ = SPR.spr_armors; draw_sprite_ext('spr_armors', d.art, Math.round(cx - (cc[0] - S_.ox) * s2), Math.round(cy - (cc[1] - S_.oy) * s2), s2, s2, 0, C.white, alpha);
    if (sc >= 2 && d.dur) { const w = 30, x0 = Math.round(cx - w / 2), y0 = Math.round(cy + 12 * s2); ctx.fillStyle = '#000'; ctx.fillRect(x0 - 1, y0 - 1, w + 2, 5); ctx.fillStyle = css(merge_color(C.red, C.aqua, armor_dur(id) / d.dur)); ctx.fillRect(x0, y0, Math.round(w * armor_dur(id) / d.dur), 3); }
    return;
  }
  if (d.held) { held_icon_draw(d, cx, cy, sc, alpha); return; }
  const k = icon_sc(d.icon, sc); draw_sprite_ext('spr_icons', d.icon, Math.round(cx), Math.round(cy), k, k, 0, C.white, alpha);
}
// Armas e escudos aparecem com o MESMO sprite da mao, centralizado. Espadas ficam na diagonal (como na mao)
function held_icon_draw(d, cx, cy, sc, alpha = 1) {
  const s = SPR[d.held]; if (!s) return; const k = Math.max(1, Math.round(sc));
  const rot = d.wtype === 'sword' ? 45 : 0, cc = content_center(d.held, held_frame_now(d)); // centraliza pelo desenho visivel
  const ox = (cc[0] - s.ox) * k, oy = (cc[1] - s.oy) * k, r = rad(rot);
  const dx = ox * Math.cos(r) + oy * Math.sin(r), dy = -ox * Math.sin(r) + oy * Math.cos(r);
  draw_sprite_ext(d.held, held_frame_now(d), Math.round(cx - dx), Math.round(cy - dy), k, k, rot, C.white, alpha);
}
function equip_create_pickup(x, y, id, dropped = false) { const d = equip_get(id); if (!d) return null; const p = { x, y, equip_id: id, equip_data: d, bob: random(360), no_pickup_timer: 25, wait_leave: dropped, show_prompt: false, dead: false }; W.equips.push(p); return p; }

// ---------------------------------------------------------------- texto (fonte pixel born2bsporty: 16px nativo)
// desenhado na resolucao real da tela (suave, sem pixelar de novo)
let UIF = 'B'; // fonte da interface: B (born2bsporty) ou T (TerrabloX, usada na HUD e no inventario)
function text(s, x, y, col, scale = 1, align = 'left', alpha = 1) {
  ctx.save(); ctx.globalAlpha *= alpha; ctx.font = `${16 * scale}px ${UIF}`; ctx.imageSmoothingEnabled = true; ctx.textAlign = align; ctx.textBaseline = 'top';
  ctx.fillStyle = css(col); ctx.fillText(s, Math.round(x), Math.round(y)); ctx.restore();
}
function stext(s, x, y, col, scale = 1, align = 'left', alpha = 1) {
  if (UIF === 'T') { // TerrabloX: sombra borra as letras, entao usa uma faixa escura atras
    const w = tw(s, scale), x0 = align === 'center' ? x - w / 2 : align === 'right' ? x - w : x;
    ctx.save(); ctx.globalAlpha *= alpha * 0.6; ctx.fillStyle = '#000'; ctx.fillRect(Math.round(x0 - 4), Math.round(y - 2), Math.round(w + 8), 16 * scale + 4); ctx.restore();
    text(s, x, y, col, scale, align, alpha); return;
  }
  const o = scale * 2; text(s, x + o, y + o, C.black, scale, align, alpha * 0.8); text(s, x, y, col, scale, align, alpha); }
function tw(s, scale = 1) { ctx.font = `${16 * scale}px ${UIF}`; return ctx.measureText(s).width; }
function wrap(s, maxw, scale = 1) { const out = []; let line = ''; for (const w of s.split(' ')) { const t = line ? line + ' ' + w : w; if (tw(t, scale) > maxw && line) { out.push(line); line = w; } else line = t; } if (line) out.push(line); return out; }
// texto do mundo e desenhado depois, na camada da HUD (fica nitido)
let worldTexts = [];
function wtext(s, wx, wy, col) { if (DARKPASS) return; worldTexts.push([s, wx, wy, col]); }
function circle(x, y, r, outline) { ctx.beginPath(); ctx.arc(x, y, Math.max(0, r), 0, Math.PI * 2); outline ? ctx.stroke() : ctx.fill(); }
function line(x1, y1, x2, y2) { ctx.beginPath(); ctx.moveTo(x1, y1); ctx.lineTo(x2, y2); ctx.stroke(); }

// ---------------------------------------------------------------- estado global (sys_game_controller)
const G = { dash_learned: false, dash_uses: 0, parry_learned: false };
function game_new_run() {
  Object.assign(G, { guide_done: false, mimic_opened: 0, fase: 1, player_data: null, checkpoint_fase: 1, checkpoint_data: null, state: 'playing', state_timer: 0, transicao: false, fase_limpa: false, mortes: 0, run_frames: 0, banner_text: '', banner_sub: '', banner_timer: 0, toast_text: '', toast_col: C.white, toast_timer: 0, inv_open: false, tut: null, cards: null, in_shop: false });
}
const fase_is_boss = f => f === FASE_TOTAL; // unico chefe: fase 20
const fase_is_checkpoint = f => (f - 1) % FASE_BOSS_A_CADA === 0;
const fase_has_shop = f => f % FASE_BOSS_A_CADA === LOJA_FASE;
const clone = d => d == null ? null : JSON.parse(JSON.stringify(d));
function game_banner(t, s, fr) { G.banner_text = t; G.banner_sub = s; G.banner_timer = fr; }
function game_toast(t, c) { G.toast_text = t; G.toast_col = c; G.toast_timer = 150; }
const game_paused = () => G.inv_open || !!G.tut || G.state === 'cards';
// portal da fase -> (loja?) -> cartas -> proxima fase
function game_next_phase(force) {
  if (G.transicao) return;
  if (G.in_shop) { G.in_shop = false; G.fase_limpa = true; player_stats_save(W.player); cards_open(); return; }
  if (!force && (!G.fase_limpa || W.monsters.length)) return;
  if (G.fase >= FASE_TOTAL) { G.state = 'victory'; return; }
  player_stats_save(W.player);
  G.fase = clamp(G.fase + 1, 1, FASE_TOTAL);
  if (fase_is_checkpoint(G.fase)) { G.checkpoint_fase = G.fase; G.checkpoint_data = clone(G.player_data); }
  G.fase_limpa = false; G.state_timer = 0;
  if (fase_has_shop(G.fase)) shop_enter(); else cards_open();
}
function game_player_died() { if (G.state === 'dead') return; G.state = 'dead'; G.state_timer = 0; G.mortes++; G.inv_open = false; save_write(true); }
// ---------------------------------------------------------------- SAVE (continuar a run)
// Guarda o comeco da fase atual (ou o checkpoint, se o jogador morreu). Navegador: localStorage.
const SAVE_KEY = 'hangekiron_save_v1';
function save_write(at_checkpoint = false) {
  try {
    const d = { fase: G.fase, player_data: clone(G.player_data), checkpoint_fase: G.checkpoint_fase, checkpoint_data: clone(G.checkpoint_data), mimic_opened: G.mimic_opened || 0, guide_done: !!G.guide_done, mortes: G.mortes || 0, run_frames: G.run_frames || 0 };
    if (at_checkpoint) { d.fase = G.checkpoint_fase; d.player_data = clone(G.checkpoint_data); if (d.player_data) { d.player_data.hp = -1; d.player_data.shield = -1; d.player_data.stamina = -1; } }
    localStorage.setItem(SAVE_KEY, JSON.stringify(d));
  } catch (e) { }
}
function save_read() { try { const t = localStorage.getItem(SAVE_KEY); return t ? JSON.parse(t) : null; } catch (e) { return null; } }
function save_delete() { try { localStorage.removeItem(SAVE_KEY); } catch (e) { } }
function save_continue() {
  const d = save_read(); if (!d) return false;
  game_new_run(); Object.assign(G, { fase: d.fase, player_data: d.player_data, checkpoint_fase: d.checkpoint_fase, checkpoint_data: d.checkpoint_data, mimic_opened: d.mimic_opened, guide_done: d.guide_done, mortes: d.mortes, run_frames: d.run_frames });
  scene = 'game'; G.state = 'playing'; G.in_shop = false; room_restart(); return true;
}
// pular direto para uma fase (menu LEVELS): run nova com a espada inicial
// PODER TOTAL (so pelo LEVELS na fase 20): melhores equipamentos, bolsa cheia, todos os artefatos
// e as 20 cartas diferentes que ficam (19 permanentes + Alchemist ja aplicado nas pocoes)
const FULL_UPGRADES = ['vida', 'vida2', 'forca', 'canhao', 'adrenalina', 'critico', 'furia', 'folego', 'folego2', 'couro', 'ferro', 'espinhos', 'agil', 'fantasma', 'reflexo', 'vampiro', 'sede', 'espelho', 'chance'];
function full_power_data() {
  return { hp: -1, shield: -1, stamina: -1, coins: 999,
    equipment: ['eq_bloodsword_plus', 'eq_shield_magic', 'eq_armor_knight', '', 'eq_ring_ancestral', ''],
    bag: ['eq_sword_fire', 'eq_sword_ice', 'eq_bloodsword', 'eq_bow_fire', 'eq_bow_bone', 'eq_shield_spiked', 'eq_ring_crit', 'eq_ring_lifesteal', 'eq_ring_reflexo', 'pot_hp', 'pot_hp', 'pot_strength'],
    upgrades: [...FULL_UPGRADES], artifacts: [...ARTIFACTS] };
}
function start_at_level(f) {
  save_delete(); game_new_run();
  G.fase = f; G.checkpoint_fase = 1 + Math.floor((f - 1) / FASE_BOSS_A_CADA) * FASE_BOSS_A_CADA; G.guide_done = f > 1;
  G.player_data = { hp: -1, shield: -1, stamina: -1, coins: 0, equipment: ['eq_sword_start', '', '', '', '', ''], bag: [], upgrades: [] };
  if (f === FASE_TOTAL) G.player_data = full_power_data(); // teste da luta final: tudo equipado
  G.checkpoint_data = clone(G.player_data);
  scene = 'game'; G.state = 'playing'; G.in_shop = false; room_restart(); save_write();
}
function game_respawn_checkpoint() {
  G.fase = G.checkpoint_fase; G.player_data = clone(G.checkpoint_data);
  if (G.player_data) { G.player_data.hp = -1; G.player_data.shield = -1; G.player_data.stamina = -1; }
  G.fase_limpa = false; G.state = 'playing'; G.state_timer = 0; G.in_shop = false; room_restart(); save_write();
}

// ---------------------------------------------------------------- cartas de upgrade (antes de cada fase)
// CARTAS DE MELHORIA: icones sempre das pocoes (vermelha vida, carmesim forca, amarela stamina, ciano defesa, verde agilidade, rosa especiais)
const CARDS = {
  vida: { name: 'Strong Heart', desc: '+20 max HP', icon: 22, r: 0, mod: p => p.max_health += 20 },
  vida2: { name: 'Giant Heart', desc: '+40 max HP', icon: 22, r: 1, mod: p => p.max_health += 40 },
  forca: { name: 'Brute Force', desc: '+1 damage', icon: 25, r: 1, mod: p => p.attack_damage += 1 },
  canhao: { name: 'Glass Cannon', desc: '+3 damage, -30 max HP', icon: 25, r: 2, mod: p => { p.attack_damage += 3; p.max_health -= 30; } },
  adrenalina: { name: 'Adrenaline', desc: 'Below 30% HP: +50% damage', icon: 25, r: 1, mod: p => p.adrenaline = true },
  critico: { name: 'Keen Eye', desc: '+10% crit', icon: 25, r: 1, mod: p => p.crit_chance += 0.1 },
  furia: { name: 'Fury', desc: 'Attack 15% faster', icon: 25, r: 1, mod: p => p.attack_speed_mult *= 1.15 },
  folego: { name: 'Second Wind', desc: '+25 stamina, faster regen', icon: 24, r: 0, mod: p => { p.stamina_max += 25; p.stamina_regen += 5; } },
  folego2: { name: 'Endless Breath', desc: '+50 max stamina', icon: 24, r: 1, mod: p => p.stamina_max += 50 },
  couro: { name: 'Breastplate', desc: '+5% protection', icon: 23, r: 0, mod: p => p.absorb += 0.05 },
  ferro: { name: 'Iron Skin', desc: '+1 defense', icon: 23, r: 1, mod: p => p.armor_def += 1 },
  espinhos: { name: 'Spiked Skin', desc: 'Enemies that hit you take 10 damage', icon: 23, r: 1, mod: p => p.spite += 10 },
  regen: { name: 'Blacksmith', desc: 'Repairs your armor now', icon: 23, r: 1, now: p => armor_repair(p) },
  agil: { name: 'Light Feet', desc: '+speed', icon: 33, r: 0, mod: p => p.walkspd += 0.25 },
  fantasma: { name: 'Ghost Step', desc: 'Dash costs 10 less stamina', icon: 33, r: 1, mod: p => p.dash_cost -= 10 },
  reflexo: { name: 'Reflexes', desc: 'Bigger parry window', icon: 33, r: 1, mod: p => p.parry_window += 4 },
  vampiro: { name: 'Vampire', desc: '5% lifesteal on hit', icon: 34, r: 2, mod: p => p.lifesteal += 0.05 },
  sede: { name: 'Bloodlust', desc: 'Heal 5 HP per kill', icon: 34, r: 1, mod: p => p.kill_heal += 5 },
  espelho: { name: 'Mirror Edge', desc: 'Deflected shots +10 damage', icon: 34, r: 1, mod: p => p.parry_damage_bonus += 10 },
  chance: { name: 'Second Chance', desc: 'Once per level, survive a deadly hit', icon: 34, r: 2, mod: p => p.second_chance = true },
  cura: { name: 'Rest', desc: 'Fully heals you now', icon: 22, r: 0, now: p => p.hp = p.max_health },
  pocoes: { name: 'Alchemist', desc: 'Get 2 random potions', icon: 34, r: 1, now: p => { bag_add(p, random_potion()); bag_add(p, random_potion()); } },
  ouro: { name: 'Emerald Pouch', desc: '+40 emeralds now', icon: 24, r: 0, now: p => p.coins += 40 },
};
function cards_open() {
  G.state = 'cards'; G.state_timer = 0;
  G.cards = shuffle(Object.keys(CARDS).filter(k => !(k === 'cura' && G.fase <= 1))).slice(0, 3); // Rest nao aparece na fase 1 (vida ja cheia)
  G.card_hover = -1;
}
function cards_pick(i) {
  const id = G.cards[i]; if (!id) return; const c = CARDS[id];
  sfx('card_pick'); // som de escolher carta
  // aplica no player_data (o jogador da proxima fase carrega dele)
  const d = G.player_data || (G.player_data = { hp: -1, shield: -1, stamina: -1, coins: 0, equipment: ['', '', '', '', '', ''], bag: [], upgrades: [] });
  d.upgrades = d.upgrades || []; if (c.mod) d.upgrades.push(id);
  G.card_now = c.now ? id : null;
  G.cards = null; G.state = 'playing'; room_restart();
  if (G.card_now) { CARDS[G.card_now].now(W.player); player_recalc_stats(W.player); }
  if (fase_is_checkpoint(G.fase)) { player_stats_save(W.player); G.checkpoint_data = clone(G.player_data); }
  player_stats_save(W.player); save_write();
  game_toast('Card: ' + c.name, equip_rarity_color(c.r));
}
const CARD_W = 180, CARD_H = 240, CARD_GAP = 30;
const card_x = i => GW / 2 - (CARD_W * 3 + CARD_GAP * 2) / 2 + i * (CARD_W + CARD_GAP);
const CARD_Y = 140;
const CARD_RISE = 26, CARD_RISE_GAP = 7, CARD_RISE_END = CARD_RISE + CARD_RISE_GAP * 2;
// quanto a carta i ainda esta abaixo do lugar (sobe com um pequeno passo alem e volta)
function card_rise_off(i) { const k = clamp((G.state_timer - i * CARD_RISE_GAP) / CARD_RISE, 0, 1), c1 = 1.4, e = 1 + (c1 + 1) * Math.pow(k - 1, 3) + c1 * Math.pow(k - 1, 2); return (1 - e) * (GH - CARD_Y + 20); }
function cards_step() {
  G.state_timer++;
  G.card_hover = -1;
  for (let i = 0; i < 3; i++) if (mouse.gx >= card_x(i) && mouse.gx <= card_x(i) + CARD_W && mouse.gy >= CARD_Y && mouse.gy <= CARD_Y + CARD_H) G.card_hover = i;
  if (G.state_timer < CARD_RISE_END) return; // espera as cartas subirem
  for (let i = 0; i < 3; i++) if (kp(String(i + 1))) { cards_pick(i); return; }
  if (uiClick() && G.card_hover >= 0) cards_pick(G.card_hover);
}
function cards_draw() {
  ctx.fillStyle = 'rgba(0,0,0,.82)'; ctx.fillRect(0, 0, GW, GH);
  stext('CHOOSE A CARD', GW / 2, 50, C.yellow, 2, 'center');
  text('Next: level ' + G.fase + (fase_is_boss(G.fase) ? '  (BOSS)' : ''), GW / 2, 96, fase_is_boss(G.fase) ? C.red : C.ltgray, 1, 'center');
  for (let i = 0; i < 3; i++) {
    const c = CARDS[G.cards[i]], x = card_x(i), hov = G.card_hover === i, y = CARD_Y - (hov && G.state_timer >= CARD_RISE_END ? 8 : 0) + card_rise_off(i), col = equip_rarity_color(c.r);
    ctx.fillStyle = hov ? '#2c2440' : '#1c1828'; ctx.fillRect(x, y, CARD_W, CARD_H);
    ctx.strokeStyle = css(col); ctx.lineWidth = hov ? 4 : 2; ctx.strokeRect(x + 1, y + 1, CARD_W - 2, CARD_H - 2);
    ctx.fillStyle = '#0d0b14'; ctx.fillRect(x + 40, y + 24, 100, 100);
    // armaduras: desenha o boneco inteiro (spr_armors), menor e centralizado no quadro
    const ART = { 8: 0, 9: 2, 10: 1 }[c.icon], ACY = [17, 15.5, 17.5, 16];
    if (ART !== undefined) draw_sprite_ext('spr_armors', ART, x + CARD_W / 2, Math.round(y + 74 - (ACY[ART] - 16) * 3), 3, 3);
    else { const k = icon_sc(c.icon, 3); draw_sprite_ext('spr_icons', c.icon, x + CARD_W / 2, y + 74, k, k); } // mesma escala da armadura (3)
    const nl = wrap(c.name, CARD_W - 16); nl.forEach((l, k) => stext(l, x + CARD_W / 2, y + 136 + k * 18, col, 1, 'center'));
    wrap(c.desc, CARD_W - 20).forEach((l, k) => text(l, x + CARD_W / 2, y + 140 + nl.length * 18 + 8 + k * 18, C.white, 1, 'center'));
    text(usingTouch ? 'toque' : '[' + (i + 1) + ']', x + CARD_W / 2, y + CARD_H - 26, C.gray, 1, 'center');
  }
}

// ---------------------------------------------------------------- mundo / colisao (sys_collision)
let W = null;
const MASK = { player: [-5, 3, 5, 13], monster: [-8, 10, 8, 23], chest: [-8, -8, 8, 8], small: [-2, -2, 3, 3] };
function bbox(e, x = e.x, y = e.y) {
  const m = e.mask, xs = e.xs || 1, ys = e.ys || 1;
  let x1 = m[0] * Math.abs(xs), x2 = m[2] * Math.abs(xs); if (xs < 0) [x1, x2] = [-x2, -x1];
  return [x + x1, y + m[1] * ys, x + x2, y + m[3] * ys];
}
function place_meeting(e, x, y) {
  const [x1, y1, x2, y2] = bbox(e, x, y);
  if (x1 < 0 || y1 < 0 || x2 > WORLD_W || y2 > WORLD_H) return true;
  const tx1 = Math.floor(x1 / TILE), tx2 = Math.floor((x2 - 0.001) / TILE), ty1 = Math.floor(y1 / TILE), ty2 = Math.floor((y2 - 0.001) / TILE);
  for (let ty = ty1; ty <= ty2; ty++) for (let tx = tx1; tx <= tx2; tx++) if (W.coli[ty] && W.coli[ty][tx]) return true;
  for (const t of W.toras) if (x1 < t.x + 32 && x2 > t.x && y1 < t.y + 32 && y2 > t.y) return true;
  if (W.tree) { const t = W.tree; if (x1 < t.x + 15 && x2 > t.x - 15 && y1 < t.y + 1 && y2 > t.y - 12) return true; } // vaso da arvore de natal
  return false;
}
function move_and_collide(e, dx, dy) {
  if (!place_meeting(e, e.x + dx, e.y + dy)) { e.x += dx; e.y += dy; return; }
  const L = Math.hypot(dx, dy);
  if (dx && !place_meeting(e, e.x + dx, e.y)) { e.x += dx; return; }
  if (dy && !place_meeting(e, e.x, e.y + dy)) { e.y += dy; return; }
  const a = Math.atan2(dy, dx);
  for (const s of [1, -1]) {
    const px = Math.cos(a + s * Math.PI / 2) * L, py = Math.sin(a + s * Math.PI / 2) * L;
    if (!place_meeting(e, e.x + px + dx * 0.5, e.y + py + dy * 0.5) && !place_meeting(e, e.x + px, e.y + py)) { e.x += px * 0.5; e.y += py * 0.5; return; }
  }
}
function entity_move(e, dx, dy) {
  const d = Math.hypot(dx, dy); if (d <= 0) return;
  const st = Math.max(1, Math.ceil(d / 2)); for (let i = 0; i < st; i++) move_and_collide(e, dx / st, dy / st);
}
function entity_unstick(e) {
  if (!place_meeting(e, e.x, e.y)) return true;
  for (let r = 2; r <= 96; r += 2) for (let a = 0; a < 360; a += 22.5) {
    const tx = e.x + lengthdir_x(r, a), ty = e.y + lengthdir_y(r, a);
    if (!place_meeting(e, tx, ty)) { e.x = tx; e.y = ty; return true; }
  }
  return false;
}
const maze_cell_of = (x, y) => [clamp(Math.floor(x / ROOM_W), 0, MAZE_W - 1), clamp(Math.floor(y / ROOM_H), 0, MAZE_H - 1)];

let ROOMPIX = null, EXTRAPIX = null;
function readPixels(name) {
  const out = [];
  for (let f = 0; f < SPR[name].n; f++) {
    const c = document.createElement('canvas'); c.width = SRC_W; c.height = SRC_H; const x = c.getContext('2d'); x.drawImage(IMG[name][f], 0, 0);
    const d = x.getImageData(0, 0, SRC_W, SRC_H).data, codes = new Uint8Array(SRC_W * SRC_H);
    for (let i = 0; i < codes.length; i++) {
      const r = d[i * 4], g = d[i * 4 + 1], b = d[i * 4 + 2], a = d[i * 4 + 3];
      codes[i] = a < 128 ? 255 : (r === 255 && g === 0 && b === 0) ? 1 : (r === 255 && g === 0 && b === 255) ? 2 : (r === 0 && g === 0 && b === 255) ? 3 : (r === 255 && g === 255 && b === 255) ? 4 : (r === 0 && g === 0 && b === 0) ? 0 : 5;
    }
    out.push(codes);
  }
  return out;
}

// ---------------------------------------------------------------- obj_roomcreate + scr_generatesalas
function world_new() {
  W = { coli: [], floor: [], toras: [], shadows: [], monsters: [], chests: [], pickups: [], equips: [], projs: [], arrows: [], fx: [], shop: [], vendor: null, portal: null, ground_sword: null, player: null, cam: { x: 0, y: 0, dist: 0 }, known: [], portal_spawned: false, shake: 0, flash: 0 };
  for (let y = 0; y < MAZE_H * RH_T; y++) { W.coli.push(new Uint8Array(MAZE_W * RW_T)); W.floor.push(new Uint8Array(MAZE_W * RW_T)); }
  W.player = make_player();
}
// ARENA DO CHEFE: fase de chefe = 1 sala fechada, sem labirinto, so com o chefe
function boss_arena_build() {
  W.theme = 'sad'; // tileset triste da sala do chefe
  W.maze = [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]; W.start = [2, 2]; W.boss_room = [2, 2]; W.arena = true;
  W.known = W.maze.map(r => r.map(() => 0)); W.known[2][2] = 1;
  const cx = 2, cy = 2, base = room_codes(ROOMPIX[0], null);
  for (let y = 0; y < MAZE_H * RH_T; y++) for (let x = 0; x < MAZE_W * RW_T; x++) W.coli[y][x] = 1;
  for (let _y = 0; _y < RH_T; _y++) for (let _x = 0; _x < RW_T; _x++) {
    let pc = base[_y * RW_T + _x];
    if (_x >= 9 * ROOM_SCALE && _x <= 13 * ROOM_SCALE - 1 && _y <= 2 * ROOM_SCALE - 1) pc = _y < ROOM_SCALE ? 1 : 2; // fecha a porta de cima
    if (pc === 4 || pc === 3) pc = 0; // sem troncos e sem baus: arena limpa
    W.coli[_y + cy * RH_T][_x + cx * RW_T] = 0;
    place_pixel(pc, _x + cx * RW_T, _y + cy * RH_T);
  }
  const ox = cx * ROOM_W, oy = cy * ROOM_H;
  W.shadows.push({ x: ox + ROOM_W / 2, y: oy + ROOM_H / 2, alpha: 0, myalpha: 0 });
  const p = W.player; p.x = ox + ROOM_W / 2; p.y = oy + ROOM_H - 72 * ROOM_SCALE; entity_unstick(p);
  W.cam.x = p.x; W.cam.y = p.y;
  const b = make_monster(ox + ROOM_W / 2, oy + 72 * ROOM_SCALE);
  enemy_class_setup(b, 'boss'); entity_unstick(b); b.home_cell = [cx, cy]; W.monsters.push(b);
}
function room_restart() {
  G.transicao = true;
  world_new();
  if (fase_is_boss(G.fase)) {
    boss_arena_build(); prerender_world();
    G.transicao = false; G.fase_limpa = false; if (G.state !== 'victory') G.state = 'playing';
    game_banner('LEVEL ' + G.fase + '/' + FASE_TOTAL, 'BOSS! Defeat Aztrio', 150);
    return;
  }
  const dirs = [[0, -1, 1, 2], [0, 1, 2, 1], [-1, 0, 4, 8], [1, 0, 8, 4]];
  const maze = [], vis = [];
  for (let r = 0; r < MAZE_H; r++) { maze.push(new Array(MAZE_W).fill(0)); vis.push(new Array(MAZE_W).fill(false)); }
  const tree_phase = G.fase === TREE_FASE; // primeira fase de neve: comeca no meio do mapa, com a arvore
  const sx = tree_phase ? 2 : irandom(MAZE_W - 1), sy = tree_phase ? 2 : irandom(MAZE_H - 1); vis[sy][sx] = true;
  const fr = [];
  for (let d = 0; d < 4; d++) { const nx = sx + dirs[d][0], ny = sy + dirs[d][1]; if (nx >= 0 && nx < MAZE_W && ny >= 0 && ny < MAZE_H) fr.push([sx, sy, d]); }
  while (fr.length) {
    const [rx, ry, d] = fr.splice(irandom(fr.length - 1), 1)[0];
    const nx = rx + dirs[d][0], ny = ry + dirs[d][1];
    if (vis[ny][nx]) continue;
    maze[ry][rx] |= dirs[d][2]; maze[ny][nx] |= dirs[d][3]; vis[ny][nx] = true;
    for (let k = 0; k < 4; k++) { const fx = nx + dirs[k][0], fy = ny + dirs[k][1]; if (fx >= 0 && fx < MAZE_W && fy >= 0 && fy < MAZE_H && !vis[fy][fx]) fr.push([nx, ny, k]); }
  }
  W.maze = maze; W.start = [sx, sy];
  const dist = maze.map(r => r.map(() => -1)); dist[sy][sx] = 0; const q = [[sx, sy]]; let far = [sx, sy], fd = 0;
  while (q.length) {
    const [cx, cy] = q.shift(); const cd = dist[cy][cx]; if (cd > fd) { fd = cd; far = [cx, cy]; }
    for (let d = 0; d < 4; d++) { if (!(maze[cy][cx] & dirs[d][2])) continue; const nx = cx + dirs[d][0], ny = cy + dirs[d][1]; if (nx < 0 || nx >= MAZE_W || ny < 0 || ny >= MAZE_H || dist[ny][nx] !== -1) continue; dist[ny][nx] = cd + 1; q.push([nx, ny]); }
  }
  W.boss_room = far;
  W.known = maze.map(r => r.map(() => 0));
  generate_rooms();
  if (tree_phase) W.tree = { x: sx * ROOM_W + ROOM_W / 2, y: sy * ROOM_H + ROOM_H / 2 + 19 }; // sem sombra; o topo da base de neve cai na linha da grade de 16
  const p = W.player; p.x = sx * ROOM_W + ROOM_W / 2; p.y = sy * ROOM_H + ROOM_H / 2 + (tree_phase ? 60 : 0); entity_unstick(p);
  W.cam.x = p.x; W.cam.y = p.y;
  if (G.fase === 1 && !p.equipment[0] && !p.bag.some(Boolean)) W.ground_sword = { x: p.x + 28, y: p.y + 4 };
  if (fase_is_boss(G.fase)) {
    const b = make_monster(W.boss_room[0] * ROOM_W + ROOM_W / 2, W.boss_room[1] * ROOM_H + ROOM_H / 2 - 24);
    enemy_class_setup(b, 'boss'); entity_unstick(b); b.home_cell = [...W.boss_room]; W.monsters.push(b);
  } else {
    const minimo = 4 + Math.floor(G.fase / 3); let t = 0;
    while (W.monsters.length < minimo && t++ < 200) {
      const cx = irandom(MAZE_W - 1), cy = irandom(MAZE_H - 1); if (cx === sx && cy === sy) continue;
      const m = make_monster(cx * ROOM_W + irandom_range(64, ROOM_W - 64), cy * ROOM_H + irandom_range(48, ROOM_H - 64));
      if (entity_unstick(m)) { m.home_cell = maze_cell_of(m.x, m.y); W.monsters.push(m); }
    }
    // EATER garantido: pelo menos 1 por fase (2 a partir da fase 6), fora da sala inicial
    const quer = G.fase >= 6 ? 2 : 1; let tem = W.monsters.filter(m => m.enemy_class === 'eater').length;
    for (const m of W.monsters) {
      if (tem >= quer) break; if (m.enemy_class === 'eater' || m.enemy_class === 'boss') continue;
      if (Math.floor(m.x / ROOM_W) === sx && Math.floor(m.y / ROOM_H) === sy) continue;
      enemy_class_setup(m, 'eater'); tem++;
    }
  }
  prerender_world();
  G.transicao = false; G.fase_limpa = false; if (G.state !== 'victory') G.state = 'playing';
  let sub = 'Defeat all monsters';
  if (fase_is_boss(G.fase)) sub = 'BOSS! Find Aztrio in the red room';
  else if (fase_is_checkpoint(G.fase) && G.fase > 1) sub = 'Checkpoint saved!';
  game_banner('LEVEL ' + G.fase + '/' + FASE_TOTAL, sub, 150);
}
// Quantos monstros cada sala de monstros tem (fixo): 3 ate a fase 10, 4 depois
const ROOM_MONSTERS = f => (f <= 10 ? 3 : 4);
function generate_rooms() {
  const f = G.fase, boss_phase = fase_is_boss(f);
  W.theme = (Math.floor((f - 1) / FASE_BOSS_A_CADA) % 2 === 0) ? 'tilegrass' : 'tilesnow';
  const spawnM = [], spawnC = [];
  // Divide as salas (menos a inicial) meio a meio: salas de MONSTROS e salas de RECOMPENSA (bau, sem monstro)
  const rooms = []; for (let yy = 0; yy < MAZE_H; yy++) for (let xx = 0; xx < MAZE_W; xx++) if (xx !== W.start[0] || yy !== W.start[1]) rooms.push(xx + '_' + yy);
  for (let i = rooms.length - 1; i > 0; i--) { const j = irandom(i); [rooms[i], rooms[j]] = [rooms[j], rooms[i]]; }
  const monsterRooms = new Set(rooms.slice(0, Math.ceil(rooms.length / 2)));
  for (let yy = 0; yy < MAZE_H; yy++) for (let xx = 0; xx < MAZE_W; xx++) {
    const sala = W.maze[yy][xx];
    const is_start = xx === W.start[0] && yy === W.start[1];
    const is_boss_room = boss_phase && xx === W.boss_room[0] && yy === W.boss_room[1];
    const kind = is_start ? 'start' : boss_phase ? (is_boss_room ? 'boss' : 'reward') : (monsterRooms.has(xx + '_' + yy) ? 'monster' : 'reward');
    W.shadows.push({ x: xx * ROOM_W + ROOM_W / 2, y: yy * ROOM_H + ROOM_H / 2, alpha: 1, myalpha: 1 });
    const base = ROOMPIX[Math.max(0, sala - 1)];
    let extra = null;
    if (!is_start && !is_boss_room) extra = EXTRAPIX[irandom_range(1, EXTRAPIX.length - 1)];
    const floorPts = [], bluePts = [], codes = room_codes(base, extra);
    for (let _y = 0; _y < RH_T; _y++) for (let _x = 0; _x < RW_T; _x++) {
      const pc = codes[_y * RW_T + _x];
      const px = _x * TILE + xx * ROOM_W + TILE / 2, py = _y * TILE + yy * ROOM_H + TILE / 2;
      const dc = point_distance(_x * TILE, _y * TILE, ROOM_W / 2, ROOM_H / 2);
      place_pixel(pc, _x + xx * RW_T, _y + yy * RH_T);
      if (pc === 0 && dc > 50 * ROOM_SCALE) floorPts.push([px, py]);
      if (pc === 3) bluePts.push([px, py]);
    }
    if (kind === 'monster') { // quantidade fixa, espalhados (pelo menos 32px entre eles)
      const want = ROOM_MONSTERS(f), got = [];
      for (let i = floorPts.length - 1; i > 0; i--) { const j = irandom(i); [floorPts[i], floorPts[j]] = [floorPts[j], floorPts[i]]; }
      for (const pt of floorPts) { if (got.length >= want) break; if (got.every(g => point_distance(g[0], g[1], pt[0], pt[1]) >= 32)) got.push(pt); }
      for (const pt of floorPts) { if (got.length >= want) break; if (!got.includes(pt)) got.push(pt); }
      spawnM.push(...got);
    } else if (kind === 'reward') { // 1 bau no lugar azul (ou no chao, se a sala nao tiver azul)
      const pts = bluePts.length ? bluePts : floorPts; if (pts.length) spawnC.push(choose(...pts));
    }
  }
  for (const [x, y] of spawnM) { const m = make_monster(x, y); entity_unstick(m); m.home_cell = maze_cell_of(m.x, m.y); W.monsters.push(m); }
  for (const [x, y] of spawnC) { const c = make_chest(x, y); entity_unstick(c); W.chests.push(c); }
}
// Monta os tiles da sala dobrada: formato (portas/paredes) 2x maior; cada grupo de extras mantem o
// tamanho e vai para a posicao dobrada (o que estava perto do canto fica mais no canto)
function room_codes(base, extra) {
  const out = new Uint8Array(RW_T * RH_T);
  for (let ty = 0; ty < RH_T; ty++) for (let tx = 0; tx < RW_T; tx++) {
    const c = base[(ty >> 1) * SRC_W + (tx >> 1)];
    // tronco: 1 pixel vira UM tronco 32x32 (2x2 tiles) no canto do bloco; o resto do bloco e chao
    out[ty * RW_T + tx] = c === 255 ? 0 : (c === 4 && (tx % ROOM_SCALE || ty % ROOM_SCALE)) ? 0 : c;
  }
  if (!extra) return out;
  const seen = new Uint8Array(SRC_W * SRC_H);
  for (let i = 0; i < extra.length; i++) {
    if (extra[i] === 255 || extra[i] === 0 || seen[i]) continue;
    const comp = [], st = [i]; seen[i] = 1;
    while (st.length) { const c = st.pop(); comp.push(c); const cx = c % SRC_W, cy = (c - cx) / SRC_W;
      for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) { const nx = cx + dx, ny = cy + dy; if (nx < 0 || ny < 0 || nx >= SRC_W || ny >= SRC_H) continue; const n = ny * SRC_W + nx; if (!seen[n] && extra[n] !== 255 && extra[n] !== 0) { seen[n] = 1; st.push(n); } } }
    let sx = 0, sy = 0; for (const c of comp) { sx += c % SRC_W; sy += Math.floor(c / SRC_W); }
    const ox = Math.round(sx / comp.length + 0.5), oy = Math.round(sy / comp.length + 0.5);
    for (const c of comp) {
      const nx = c % SRC_W + ox, ny = Math.floor(c / SRC_W) + oy; if (nx < 0 || ny < 0 || nx >= RW_T || ny >= RH_T) continue;
      const k = ny * RW_T + nx, under = out[k]; if (under === 1 || under === 2) continue; // nao mexe nas paredes da sala
      if (extra[c] === 4 && (nx + 1 >= RW_T || ny + 1 >= RH_T || [out[k + 1], out[k + RW_T], out[k + RW_T + 1]].some(v => v === 1 || v === 2))) continue; // tora 2x2 cabe?
      out[k] = extra[c];
    }
  }
  return out;
}
function place_pixel(pc, wx, wy) {
  if (pc === 1) W.coli[wy][wx] = 1;
  else if (pc === 2) W.coli[wy][wx] = 2;
  else if (pc === 0 || pc === 3) W.floor[wy][wx] = W.theme === 'sad' ? choose(20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 17) /* sem os tiles 1 e 16 */ : choose(1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 3);
  else if (pc === 4) { W.floor[wy][wx] = 1; W.toras.push({ x: wx * TILE, y: wy * TILE }); }
}

// ---------------------------------------------------------------- LOJA: sala vazia com vendedor e itens em toras
function shop_enter() {
  G.in_shop = true; G.state = 'shop'; G.transicao = true;
  world_new();
  W.theme = (Math.floor((G.fase - 1) / FASE_BOSS_A_CADA) % 2 === 0) ? 'tilegrass' : 'tilesnow';
  W.maze = [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]; W.start = [2, 2]; W.boss_room = [-1, -1];
  W.known = W.maze.map(r => r.map(() => 0)); W.known[2][2] = 1;
  const cx = 2, cy = 2, base = room_codes(ROOMPIX[0], null);
  for (let y = 0; y < MAZE_H * RH_T; y++) for (let x = 0; x < MAZE_W * RW_T; x++) W.coli[y][x] = 1;
  for (let _y = 0; _y < RH_T; _y++) for (let _x = 0; _x < RW_T; _x++) {
    let pc = base[_y * RW_T + _x];
    if (_x >= 9 * ROOM_SCALE && _x <= 13 * ROOM_SCALE - 1 && _y <= 2 * ROOM_SCALE - 1) pc = _y < ROOM_SCALE ? 1 : 2; // fecha a porta de cima
    if (pc === 4) pc = 0;
    W.coli[_y + cy * RH_T][_x + cx * RW_T] = 0;
    place_pixel(pc, _x + cx * RW_T, _y + cy * RH_T);
  }
  const ox = cx * ROOM_W, oy = cy * ROOM_H;
  W.vendor = { x: ox + ROOM_W / 2, y: oy + 64 * ROOM_SCALE, bob: 0 };
  // 4 toras com itens: 2 armas, 1 equipamento, 1 pocao
  const ids = [equip_roll(4, d => d.slot === 0 && d.wtype === 'sword'), equip_roll(4, d => d.slot === 0 && d.wtype === 'bow'), equip_roll(5, d => d.slot > 0), random_potion()];
  const cols = [4, 8, 12, 16];
  ids.forEach((id, i) => {
    const t = { x: ox + cols[i] * TILE * ROOM_SCALE, y: oy + 6 * TILE * ROOM_SCALE }; W.toras.push(t);
    const d = equip_get(id);
    W.shop.push({ id, x: t.x + 16, y: t.y + 4, price: d.slot === -1 ? 12 : [15, 30, 50, 80, 120][d.rarity], sold: false, prompt: false });
  });
  W.shadows.push({ x: ox + ROOM_W / 2, y: oy + ROOM_H / 2, alpha: 0, myalpha: 0 });
  const p = W.player; p.x = ox + ROOM_W / 2; p.y = oy + ROOM_H - 72 * ROOM_SCALE; entity_unstick(p);
  W.cam.x = p.x; W.cam.y = p.y;
  W.portal = { x: ox + ROOM_W - 64 * ROOM_SCALE, y: oy + ROOM_H - 56 * ROOM_SCALE, mask: MASK.chest, t: 0, active_delay: 60, label: 'LEAVE SHOP' }; W.portal_spawned = true;
  prerender_world();
  G.transicao = false;
  game_banner('SHOP', 'Spend your emeralds!  Level ' + G.fase + ' next', 150);
}
function shop_step() {
  const p = W.player; if (!W.shop.length || p.dead) return;
  if (W.vendor) W.vendor.bob++;
  for (const s of W.shop) {
    s.prompt = !s.sold && point_distance(p.x, p.y + 6, s.x, s.y + 16) < 34;
    if (s.prompt && (kp('e') || kp('t_use'))) {
      if (p.coins < s.price) { game_toast('Not enough emeralds!', C.red); continue; }
      if (!bag_has_space(p) && equip_get(s.id).slot !== 2 && !(equip_get(s.id).slot >= 0 && !p.equipment[equip_get(s.id).slot])) { game_toast('Bag full!', C.red); continue; }
      p.coins -= s.price; s.sold = true; give_item(p, s.id);
      for (let i = 0; i < 10; i++) fx(s.x, s.y, rgb(102, 255, 160), random_range(1, 4), 18, 1);
    }
  }
}
let worldCanvas = null;
// TILESET DE PEDRA (spr_walltiles 9x3): escolhe o pedaco certo pelos vizinhos
// teto (coli 1): moldura 3x3 em col 3-5; bloco solto col 6 lin 0; cantos internos col 6-7 lin 1-2
// parede (coli 2): tijolos col 0-2 (esquerda/meio/direita), col 8 = parede de 1 tile; lin 1 = topo, lin 2 = resto
// CAIXAS: blocos de colisao soltos no meio da sala (nao encostam na borda da sala) usam o spr_coli
// original; so as paredes dos cantos (ligadas a borda da sala) usam o tileset de pedra
function find_boxes() {
  const H = W.coli.length, Wd = W.coli[0].length, wall = [];
  for (let y = 0; y < H; y++) wall.push(new Uint8Array(Wd));
  const st = [];
  for (let y = 0; y < H; y++) for (let x = 0; x < Wd; x++) {
    const lx = x % RW_T, ly = y % RH_T;
    if (W.coli[y][x] && (lx === 0 || ly === 0 || lx === RW_T - 1 || ly === RH_T - 1)) { wall[y][x] = 1; st.push(x, y); }
  }
  while (st.length) {
    const y = st.pop(), x = st.pop(), rx = Math.floor(x / RW_T), ry = Math.floor(y / RH_T);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = x + dx, ny = y + dy;
      if (nx < 0 || ny < 0 || nx >= Wd || ny >= H || wall[ny][nx] || !W.coli[ny][nx]) continue;
      if (Math.floor(nx / RW_T) !== rx || Math.floor(ny / RH_T) !== ry) continue; // fica na mesma sala
      wall[ny][nx] = 1; st.push(nx, ny);
    }
  }
  W.box = wall.map((r, y) => Array.from(r, (v, x) => !v && W.coli[y][x] ? 1 : 0));
}
function wall_autotile(tx, ty) {
  const cv = (x, y) => (y < 0 || x < 0 || y >= W.coli.length || x >= W.coli[0].length) ? 1 : (W.box && W.box[y][x]) ? 0 : W.coli[y][x];
  const c = cv(tx, ty);
  if (c === 2) {
    const l = cv(tx - 1, ty) === 2, r = cv(tx + 1, ty) === 2, row = cv(tx, ty - 1) === 2 ? 2 : 1;
    return [!l && !r ? 8 : !l ? 0 : !r ? 2 : 1, row];
  }
  const C1 = (x, y) => cv(x, y) === 1, n = C1(tx, ty - 1), so = C1(tx, ty + 1), w = C1(tx - 1, ty), e = C1(tx + 1, ty);
  if ((!w && !e) || (!n && !so)) return [6, 0];
  const col = !w ? 3 : !e ? 5 : 4, row = !n ? 0 : !so ? 2 : 1;
  if (col === 4 && row === 1) {
    if (!C1(tx - 1, ty - 1)) return [6, 1]; if (!C1(tx + 1, ty - 1)) return [7, 1];
    if (!C1(tx - 1, ty + 1)) return [6, 2]; if (!C1(tx + 1, ty + 1)) return [7, 2];
  }
  return [col, row];
}
// TORAS QUEBRAVEIS: cada arma/escudo tem um alcance de quebra diferente
const BREAK_RANGE = { eq_sword_start: 26, eq_bloodsword: 34, eq_bloodsword_plus: 42, eq_sword_fire: 48, eq_sword_ice: 48, eq_shield_wood: 14, eq_shield_iron: 20, eq_shield_spiked: 28, eq_shield_magic: 36 };
function tora_break(t) {
  W.toras = W.toras.filter(o => o !== t);
  const tf = W.theme === 'tilesnow' ? 1 : 0;
  for (let i = 0; i < 16; i++) fx(t.x + 16 + random_range(-10, 10), t.y + 16 + random_range(-10, 10), choose(rgb(214, 140, 70), rgb(140, 80, 40), tf ? C.white : rgb(90, 200, 90)), random_range(1.5, 4), 22, 1);
  W.shake = Math.max(W.shake, 3); sfx('enemy_damage');
  // repinta so o chao embaixo dela
  if (worldCanvas) {
    const x = worldCanvas.getContext('2d'), ts = IMG[W.theme === 'tilegrass' ? 'spr_groundtileset' : 'spr_snowtileset'][0];
    for (let yy = 0; yy < 2; yy++) for (let xx = 0; xx < 2; xx++) { const tx = t.x / 16 + xx, ty = t.y / 16 + yy, f = W.floor[ty][tx] || 1; x.drawImage(ts, (f % 16) * 16, Math.floor(f / 16) * 16, 16, 16, tx * 16, ty * 16, 16, 16); wall_shadow_tile(x, tx, ty); } // sombra da parede volta junto
  }
  if (W.pf) { W.pf.block = {}; W.pf.key = ''; } // caminho dos inimigos muda
}
// quebra as toras ao alcance, na frente do jogador (dir = -1: qualquer direcao)
function tora_break_near(p, range, dir) {
  if (G.in_shop || range <= 0) return false; let any = false;
  for (const t of [...W.toras]) {
    const cx = t.x + 16, cy = t.y + 16, d = point_distance(p.x, p.y + 7, cx, cy) - 16;
    if (d <= range && (dir < 0 || d < 6 || Math.abs(angle_difference(point_direction(p.x, p.y + 7, cx, cy), dir)) <= 80)) { tora_break(t); any = true; }
  }
  return any;
}
// sombra das paredes num tile de chao (embaixo e a direita da parede), em pixels
function wall_shadow_tile(x, tx, ty) {
  if (ty < 1 || W.coli[ty][tx] || !W.floor[ty][tx]) return;
  x.fillStyle = 'rgba(0,0,0,.28)';
  if (W.coli[ty - 1][tx]) x.fillRect(tx * 16, ty * 16, 16, 4);
  if (tx > 0 && W.coli[ty][tx - 1]) x.fillRect(tx * 16, ty * 16 + (W.coli[ty - 1][tx] ? 4 : 0), 3, W.coli[ty - 1][tx] ? 12 : 16);
}
function prerender_world() {
  if (!worldCanvas) { worldCanvas = document.createElement('canvas'); worldCanvas.width = WORLD_W; worldCanvas.height = WORLD_H; }
  const x = worldCanvas.getContext('2d'); x.imageSmoothingEnabled = false; x.fillStyle = '#000'; x.fillRect(0, 0, WORLD_W, WORLD_H);
  const ts = IMG[W.theme === 'sad' ? 'spr_tileset_sad' : W.theme === 'tilegrass' ? 'spr_groundtileset' : 'spr_snowtileset'][0], cs = IMG.spr_coli[0];
  find_boxes();
  for (let ty = 0; ty < W.coli.length; ty++) for (let tx = 0; tx < W.coli[0].length; tx++) {
    const f = W.floor[ty][tx]; if (f) x.drawImage(ts, (f % 16) * 16, Math.floor(f / 16) * 16, 16, 16, tx * 16, ty * 16, 16, 16);
    const c = W.coli[ty][tx]; if (c && ((G.in_shop || W.arena) ? (tx >= 2 * RW_T && tx < 3 * RW_T && ty >= 2 * RH_T && ty < 3 * RH_T) : true)) {
      if (W.theme === 'sad') { const t = wall_autotile(tx, ty); x.drawImage(IMG.spr_walltiles_gray[0], t[0] * 16, t[1] * 16, 16, 16, tx * 16, ty * 16, 16, 16); } // arena do chefe: pedra em preto e branco
      else if (W.box[ty][tx]) x.drawImage(cs, c * 16, 0, 16, 16, tx * 16, ty * 16, 16, 16); // caixa
      else { const t = wall_autotile(tx, ty); x.drawImage(IMG.spr_walltiles[0], t[0] * 16, t[1] * 16, 16, 16, tx * 16, ty * 16, 16, 16); }
    }
  }
  // sombra das paredes no chao (embaixo e a direita da parede), em pixels
  for (let ty = 1; ty < W.coli.length; ty++) for (let tx = 0; tx < W.coli[0].length; tx++) wall_shadow_tile(x, tx, ty);
  const tf = W.theme === 'tilesnow' ? 1 : 0;
  for (const t of W.toras) { x.drawImage(IMG.spr_tora[tf], t.x, t.y); }
}

// ---------------------------------------------------------------- jogador (obj_player + sys_player_stats)
function make_player() {
  const p = {
    mask: MASK.player, x: 0, y: 0, xspd: 0, yspd: 0, spd: 0, accel: 4, anim: 'idle', sprite: 'spr_chara_down', frame: 0, xs: 1,
    attacking: false, attack_progress: 0, attack_duration: 15, attack_start_angle: 0, attack_radius: 12, attack_id: 0, attack_dir: 270, hit_window_done: false,
    look_left: false, look_right: false, look_up: false, look_down: true, facing_dir: 270, alpha: 1, blend: C.white, visible: true, blocking: false, bow_cd: 0, bow_kick: 0,
  };
  player_stats_init(p); player_stats_load(p);
  p.shield = Math.max(p.shield, p.shield_max * p.shield_start_pct);
  return p;
}
function player_stats_init(p) {
  Object.assign(p, {
    max_health: PLAYER_BASE_HP, hp: PLAYER_BASE_HP, shield_max: PLAYER_BASE_SHIELD, shield: PLAYER_BASE_SHIELD, shield_regen: 3, shield_regen_delay: 3, shield_regen_timer: 0, armor_def: 0,
    stamina_max: PLAYER_BASE_STAMINA, stamina: PLAYER_BASE_STAMINA, stamina_regen: 20, stamina_regen_delay: 0.5, stamina_regen_timer: 0,
    dash_cost: PLAYER_BASE_DASH_COST, dash_speed: 4.5, dash_duration: 0.18, dash_cooldown: 0.3, dash_iframes: false, dash_timer: 0, dash_cooldown_timer: 0, dashing: false, dash_dir: 0,
    knockback_timer: 0, knockback_speed: 0, knockback_direction: 0, knockback_resist: 0, invincible_timer: 0, hit_flash_timer: 0,
    coins: 0, attack_damage: 1, attack_speed_mult: 1, lifesteal: 0, crit_chance: 0, crit_mult: 2,
    parry_damage_bonus: 0, perfect_parry_enabled: false, thorns_damage: 0, reflect_chance: 0, burn_damage: 0, burn_time: 0, freeze_chance: 0, freeze_time: 0, shield_start_pct: 0,
    walkspd: PLAYER_BASE_WALK, runspd: PLAYER_BASE_WALK + 1, equipment: ['', '', '', '', '', ''], bag: new Array(BAG_SIZE).fill(''), upgrades: [], artifacts: [], art_used: false, art_regen_t: 0,
    parry_window: 8, parry_timer: 0, dead: false, buff_str: 0, buff_sta: 0, buff_spd: 0, buff_regen: 0, sc_used: false,
  });
}
// AEGIS ARCANO: 5s ativo (rebate tudo sozinho) + 5s recarregando, em loop
const AEGIS_ON = 300, AEGIS_CD = 300;
const has_aegis = p => equip_get(p.equipment[1])?.special === 'aegis';
const aegis_on = p => has_aegis(p) && (p.aegis_t || 0) < AEGIS_ON;
function aegis_step(p) { if (!has_aegis(p)) { p.aegis_t = 0; return; } p.aegis_t = ((p.aegis_t || 0) + 1) % (AEGIS_ON + AEGIS_CD); }
function player_recalc_stats(p) {
  const hp_pct = p.max_health > 0 ? p.hp / p.max_health : 1;
  Object.assign(p, { max_health: PLAYER_BASE_HP, shield_max: PLAYER_BASE_SHIELD, shield_regen: 3, armor_def: 0, stamina_max: PLAYER_BASE_STAMINA, stamina_regen: 20, dash_cost: PLAYER_BASE_DASH_COST, dash_iframes: false, knockback_resist: 0, attack_damage: 1, attack_speed_mult: 1, lifesteal: 0, crit_chance: 0, crit_mult: 2, parry_damage_bonus: 0, perfect_parry_enabled: false, thorns_damage: 0, reflect_chance: 0, burn_damage: 0, burn_time: 0, freeze_chance: 0, freeze_time: 0, shield_start_pct: 0, absorb: 0, walkspd: PLAYER_BASE_WALK, parry_window: 8 });
  p.dmg_mult = 1; p.adrenaline = false; p.spite = 0; p.kill_heal = 0; p.second_chance = false; p.art_revive = false; p.art_regen = false;
  for (let s = 0; s < 6; s++) {
    const d = equip_get(p.equipment[s]); if (!d || d.slot !== s) { p.equipment[s] = ''; continue; }
    p.attack_damage += d.damage + d.dmg_bonus; p.dmg_mult *= d.dmg_mult || 1; p.parry_window += d.parry_window_bonus; p.armor_def += d.armor_def; p.shield_max += d.shield_max_bonus; p.absorb += d.absorb;
    p.walkspd += d.speed_bonus - d.move_speed_penalty; p.dash_cost -= d.dash_cost_reduction; p.stamina_regen += d.stamina_regen_bonus; p.max_health += d.hp_bonus;
    p.crit_chance += d.crit_chance; if (d.crit_chance > 0) p.crit_mult = d.crit_mult; p.lifesteal += d.lifesteal + (d.special === 'lifesteal' ? d.lifesteal_pct : 0);
    p.shield_start_pct += d.shield_start_pct; p.stamina_max += d.stamina_max_bonus; p.parry_damage_bonus += d.parry_damage_bonus * 5;
    if (s === 0) p.attack_speed_mult *= d.speed_mult;
    if (d.special === 'burn') { p.burn_damage = d.burn_damage; p.burn_time = d.burn_time; }
    if (d.special === 'freeze') { p.freeze_chance = d.freeze_chance; p.freeze_time = d.freeze_time; }
    if (d.special === 'thorns') p.thorns_damage = d.thorns_damage * 5;
    if (d.special === 'reflect') p.reflect_chance = d.reflect_chance;
    if (d.special === 'heavy') p.knockback_resist += 0.5;
    if (d.special === 'regen') p.shield_regen += d.shield_regen * 3;
    if (d.special === 'phase') p.dash_iframes = true;
    if (d.special === 'perfect_parry') p.perfect_parry_enabled = true;
  }
  for (const u of p.upgrades) if (CARDS[u] && CARDS[u].mod) CARDS[u].mod(p);
  artifact_mods(p);
  p.max_health = Math.max(20, p.max_health); p.absorb = clamp(p.absorb, 0, 0.8); p.dash_cost = Math.max(5, p.dash_cost); p.walkspd = Math.max(1, p.walkspd); p.runspd = p.walkspd + 1; p.knockback_resist = clamp(p.knockback_resist, 0, 0.9);
  p.hp = clamp(Math.round(hp_pct * p.max_health), 1, p.max_health); p.shield = Math.min(p.shield, p.shield_max); p.stamina = Math.min(p.stamina, p.stamina_max);
}
const weapon_of = p => equip_get(p.equipment[0]);
const has_bow = p => weapon_of(p)?.wtype === 'bow';
const has_shield = p => !!p.equipment[1];
const str_mult = p => p.buff_str > 0 ? 1.5 : 1;
const adren_mult = p => (p.adrenaline && p.hp < p.max_health * 0.3) ? 1.5 : 1;
const player_melee_damage = p => { let d = (6 + p.attack_damage * 4) * str_mult(p) * adren_mult(p) * (p.dmg_mult || 1); if (random(1) < p.crit_chance) d *= p.crit_mult; return Math.round(d); };
const player_arrow_damage = p => { let d = (4 + p.attack_damage * 3) * str_mult(p) * adren_mult(p) * (p.dmg_mult || 1); if (random(1) < p.crit_chance) d *= p.crit_mult; return Math.round(d); };
function player_stats_save(p) { if (!p) return; G.player_data = { hp: p.hp, shield: p.shield, stamina: p.stamina, coins: p.coins, equipment: [...p.equipment], bag: [...p.bag], upgrades: [...p.upgrades], artifacts: [...(p.artifacts || [])] }; }
function player_stats_load(p) {
  const d = G.player_data; if (!d) { player_recalc_stats(p); return; }
  p.coins = d.coins ?? 0; p.equipment = ['', '', '', '', '', '']; (d.equipment || []).slice(0, 6).forEach((e, i) => p.equipment[i] = e || '');
  p.bag = new Array(BAG_SIZE).fill(''); (d.bag || []).slice(0, BAG_SIZE).forEach((e, i) => p.bag[i] = e || '');
  p.upgrades = [...(d.upgrades || [])]; p.artifacts = [...(d.artifacts || [])];
  p.bag = p.bag.map(b => { const e = equip_get(b); return e && e.slot === 2 ? '' : b; }); // armadura so no corpo
  p.hp = p.max_health; player_recalc_stats(p);
  p.hp = d.hp < 0 ? p.max_health : clamp(d.hp, 1, p.max_health);
  p.shield = d.shield < 0 ? p.shield_max : clamp(d.shield, 0, p.shield_max);
  p.stamina = d.stamina < 0 ? p.stamina_max : clamp(d.stamina, 0, p.stamina_max);
}
function player_heal(p, a) { p.hp = Math.min(p.max_health, p.hp + a); }

// ---------------------------------------------------------------- INVENTARIO
const bag_has_space = p => p.bag.includes('');
function bag_add(p, id) { const i = p.bag.indexOf(''); if (i < 0) return false; p.bag[i] = id; return true; }
// item novo: equipa se o lugar estiver vazio, senao vai pra mochila
const ARTIFACTS = ['art_rose', 'art_frost', 'art_verdant', 'art_sun', 'art_blood', 'art_mirror', 'art_phantom', 'art_vigor', 'art_life'];
// artefato que o jogador ainda nao tem (ou '' se ja tem todos)
function artifact_roll(p) { const own = (p && p.artifacts) || []; const l = ARTIFACTS.filter(a => !own.includes(a) && !W.equips.some(e => e.equip_id === a)); return l.length ? choose(...l) : ''; }
function artifact_mods(p) {
  for (const a of p.artifacts || []) {
    if (a === 'art_rose') p.art_revive = true;
    if (a === 'art_frost') { p.freeze_chance += 0.25; p.freeze_time = Math.max(p.freeze_time, 120); }
    if (a === 'art_verdant') p.art_regen = true;
    if (a === 'art_sun') { p.attack_speed_mult *= 1.3; p.walkspd += 0.4; }
    if (a === 'art_blood') p.dmg_mult *= 1.5;
    if (a === 'art_mirror') p.perfect_parry_enabled = true;
    if (a === 'art_phantom') { p.dash_iframes = true; p.dash_cost = Math.max(5, p.dash_cost - 10); }
    if (a === 'art_vigor') { p.stamina_regen += 25; p.dash_cost = Math.max(5, p.dash_cost - 10); }
    if (a === 'art_life') { p.max_health += 60; }
  }
}
function give_item(p, id) { const ok = _give_item(p, id); if (ok) sfx('item_pickup'); return ok; } // som de pegar item
function _give_item(p, id) {
  const d = equip_get(id); if (!d) return false;
  if (d.slot === -2) { p.artifacts = p.artifacts || []; if (!p.artifacts.includes(id)) p.artifacts.push(id); player_recalc_stats(p); game_toast('ARTIFACT: ' + d.name + '!', C.orange); W.shake = 6; return true; }
  if (d.slot >= 0 && !p.equipment[d.slot]) { p.equipment[d.slot] = id; player_recalc_stats(p); game_toast('Equipped: ' + d.name, equip_rarity_color(d.rarity)); return true; }
  if (d.slot === 2) { // ARMADURA: so 1, no corpo. A nova troca com a vestida (a velha cai no chao)
    const old = p.equipment[2]; p.equipment[2] = id; player_recalc_stats(p);
    if (old) equip_create_pickup(p.x + lengthdir_x(14, p.facing_dir + 180), p.y + 8, old, true);
    game_toast('Equipped: ' + d.name + (old ? '  (old armor dropped)' : ''), equip_rarity_color(d.rarity)); return true;
  }
  if (bag_add(p, id)) { game_toast('Bag: ' + d.name + (usingTouch ? '' : '  [TAB]'), equip_rarity_color(d.rarity)); return true; }
  game_toast('Bag full!', C.red); return false;
}
function inv_equip_from_bag(p, i) {
  const id = p.bag[i], d = equip_get(id); if (!d) return;
  if (d.slot === -1) { potion_drink(p, i); return; }
  const old = p.equipment[d.slot]; p.equipment[d.slot] = id; p.bag[i] = old || '';
  player_recalc_stats(p); game_toast('Equipped: ' + d.name, equip_rarity_color(d.rarity));
}
function inv_unequip(p, s) {
  const id = p.equipment[s]; if (!id) return;
  if (s === 2) { game_toast('Armor can only be worn. Use Drop', C.ltgray); return; } // armadura nao vai para a mochila
  if (!bag_add(p, id)) { game_toast('Bag full!', C.red); return; }
  p.equipment[s] = ''; player_recalc_stats(p);
}
function inv_drop(p, where, i) {
  const id = where === 'bag' ? p.bag[i] : p.equipment[i]; if (!id) return;
  if (where === 'bag') p.bag[i] = ''; else { p.equipment[i] = ''; player_recalc_stats(p); }
  equip_create_pickup(p.x + lengthdir_x(14, p.facing_dir), p.y + 8 + lengthdir_y(10, p.facing_dir), id, true);
  game_toast('Dropped: ' + equip_get(id).name, C.ltgray);
}
function potion_drink(p, i) {
  const d = equip_get(p.bag[i]); if (!d || d.slot !== -1) return;
  if (d.potion === 'hp') { if (p.hp >= p.max_health) { game_toast('Health is already full', C.ltgray); return; } player_heal(p, 40); }
  if (d.potion === 'armor') { if (!p.equipment[2]) { game_toast('No armor to repair', C.ltgray); return; } armor_repair(p); }
  if (d.potion === 'stamina') { p.stamina = p.stamina_max; p.buff_sta = 480; }
  if (d.potion === 'strength') p.buff_str = 900;
  if (d.potion === 'swift') p.buff_spd = 900;
  if (d.potion === 'regen') p.buff_regen = 900;
  p.bag[i] = ''; game_toast('Drank: ' + d.name, equip_rarity_color(d.rarity));
  for (let k = 0; k < 10; k++) fx(p.x, p.y, d.potion === 'hp' ? C.red : d.potion === 'armor' ? C.aqua : d.potion === 'stamina' ? C.yellow : d.potion === 'swift' ? C.lime : d.potion === 'regen' ? rgb(255, 107, 151) : C.red, random_range(1, 3), 18, 0.8);
}
function quick_potion(p) {
  let best = -1;
  for (let i = 0; i < BAG_SIZE; i++) { const d = equip_get(p.bag[i]); if (!d || d.slot !== -1) continue; if (best < 0) best = i; if (d.potion === 'hp' && p.hp < p.max_health * 0.7) { best = i; break; } }
  if (best < 0) { game_toast('No potions', C.white); return; }
  potion_drink(p, best);
}
const potion_count = p => p.bag.filter(id => equip_get(id)?.slot === -1).length;
// layout
const INV = { x: 96, y: 46, w: 640, h: 388 };
const INV_EQ = [0, 1, 2, 4]; // arma, escudo, armadura, anel (sem botas)
const inv_eq_rect = s => { const i = INV_EQ.indexOf(s), y = INV.y + 64 + i * 50 + (i > 2 ? 16 : 0); return [INV.x + 24, y, 44, s === 2 ? 60 : 44]; };
const inv_bag_rect = i => [INV.x + 300 + (i % 6) * 52, INV.y + 64 + Math.floor(i / 6) * 52, 46, 46];
const INV_BTN1 = [INV.x + 300, INV.y + 334, 150, 34], INV_BTN2 = [INV.x + 462, INV.y + 334, 150, 34];
const inside = (r, x, y) => x >= r[0] && x <= r[0] + r[2] && y >= r[1] && y <= r[1] + r[3];
let invSel = null; // {where:'bag'|'eq', i}
let invTab = 'items'; // 'items' ou 'artifacts'
const INV_TAB_ITEMS = [INV.x + 300, INV.y + 12, 140, 26], INV_TAB_ART = [INV.x + 446, INV.y + 12, 140, 26];
const inv_art_rect = i => [INV.x + 50 + (i % 5) * 116, INV.y + 68 + Math.floor(i / 5) * 162, 64, 64];
function inv_selected_id(p) { if (!invSel) return ''; return invSel.where === 'bag' ? p.bag[invSel.i] : p.equipment[invSel.i]; }
function inv_action_primary(p) {
  if (!invSel || !inv_selected_id(p)) return;
  if (invSel.where === 'eq') inv_unequip(p, invSel.i);
  else { const d = equip_get(p.bag[invSel.i]); inv_equip_from_bag(p, invSel.i); if (d && d.slot >= 0) invSel = { where: 'eq', i: d.slot }; }
}
function inv_step() {
  const p = W.player;
  if (kp('tab') || kp('i') || kp('escape') || kp('t_inv')) { G.inv_open = false; return; }
  if (kp('r')) invTab = invTab === 'items' ? 'artifacts' : 'items';
  if (uiClick() && inside(INV_TAB_ITEMS, mouse.gx, mouse.gy)) { invTab = 'items'; return; }
  if (uiClick() && inside(INV_TAB_ART, mouse.gx, mouse.gy)) { invTab = 'artifacts'; return; }
  if (invTab === 'artifacts') { if (uiClick() && !inside([INV.x, INV.y, INV.w, INV.h], mouse.gx, mouse.gy)) G.inv_open = false; return; }
  if (uiClick()) {
    const x = mouse.gx, y = mouse.gy; let hit = false;
    for (const s of INV_EQ) if (inside(inv_eq_rect(s), x, y)) { invSel = { where: 'eq', i: s }; hit = true; }
    for (let i = 0; i < BAG_SIZE; i++) if (inside(inv_bag_rect(i), x, y)) { invSel = { where: 'bag', i }; hit = true; }
    if (!hit && inside(INV_BTN1, x, y)) inv_action_primary(p);
    else if (!hit && inside(INV_BTN2, x, y) && invSel) inv_drop(p, invSel.where, invSel.i);
    else if (!hit && !inside([INV.x, INV.y, INV.w, INV.h], x, y)) G.inv_open = false;
  }
  if (mouse.rp) { // botao direito: acao rapida
    for (const s of INV_EQ) if (inside(inv_eq_rect(s), mouse.gx, mouse.gy)) { invSel = { where: 'eq', i: s }; inv_action_primary(p); }
    for (let i = 0; i < BAG_SIZE; i++) if (inside(inv_bag_rect(i), mouse.gx, mouse.gy)) { invSel = { where: 'bag', i }; inv_action_primary(p); }
  }
  if (kp('e') || kp('enter')) inv_action_primary(p);
  if ((kp('x') || kp('delete')) && invSel) inv_drop(p, invSel.where, invSel.i);
}
function slot_box(r, sel, col) {
  ctx.fillStyle = sel ? '#3a3352' : '#15121e'; ctx.fillRect(r[0], r[1], r[2], r[3]);
  ctx.strokeStyle = sel ? '#fff' : css(col || C.dkgray); ctx.lineWidth = 2; ctx.strokeRect(r[0] + 1, r[1] + 1, r[2] - 2, r[3] - 2);
}
function button(r, label, enabled) {
  const hov = enabled && inside(r, mouse.gx, mouse.gy);
  ctx.fillStyle = !enabled ? '#1a1822' : hov ? '#4a4070' : '#2e2848'; ctx.fillRect(r[0], r[1], r[2], r[3]);
  ctx.strokeStyle = enabled ? '#8a80b0' : '#333'; ctx.lineWidth = 2; ctx.strokeRect(r[0] + 1, r[1] + 1, r[2] - 2, r[3] - 2);
  text(label, r[0] + r[2] / 2, r[1] + 9, enabled ? C.white : C.dkgray, 1, 'center');
}
// ABA DE ARTEFATOS: 5 espacos; os que ainda nao tem aparecem escuros
function inv_draw_artifacts(p) {
  const own = p.artifacts || [];
  text('Always active. Mimics always carry one.', INV.x + 24, INV.y + 50, C.gray);
  ARTIFACTS.forEach((a, i) => {
    const r = inv_art_rect(i), d = EQ[a], has = own.includes(a);
    slot_box(r, false, has ? C.orange : null);
    if (has) draw_sprite_ext('spr_icons', d.icon, r[0] + r[2] / 2, r[1] + r[3] / 2, icon_sc(d.icon, 3), icon_sc(d.icon, 3), 0, C.white, 1);
    else draw_sprite_ext('spr_icons', d.icon, r[0] + r[2] / 2, r[1] + r[3] / 2, icon_sc(d.icon, 3), icon_sc(d.icon, 3), 0, rgb(20, 18, 30), 1);
    const nl = wrap(has ? d.name : '???', 100); nl.forEach((l, k) => text(l, r[0] + r[2] / 2, r[1] + r[3] + 6 + k * 16, has ? C.orange : C.dkgray, 1, 'center'));
    wrap(has ? d.description : 'Not found yet', 108).slice(0, 3).forEach((l, k) => text(l, r[0] + r[2] / 2, r[1] + r[3] + 10 + nl.length * 16 + k * 16, has ? C.white : C.dkgray, 1, 'center'));
  });
  text(own.length + ' / ' + ARTIFACTS.length + ' found', INV.x + INV.w - 20, INV.y + 50, C.ltgray, 1, 'right');
}
function inv_draw() {
  const p = W.player;
  ctx.fillStyle = 'rgba(0,0,0,.6)'; ctx.fillRect(0, 0, GW, GH);
  ctx.fillStyle = '#0e0c16'; ctx.fillRect(INV.x, INV.y, INV.w, INV.h); ctx.strokeStyle = '#5a5080'; ctx.lineWidth = 2; ctx.strokeRect(INV.x + 1, INV.y + 1, INV.w - 2, INV.h - 2);
  stext('INVENTORY', INV.x + 24, INV.y + 8, C.white, 2);
  text(usingTouch ? 'tap outside to close' : '[TAB] close', INV.x + INV.w - 20, INV.y + INV.h - 22, C.gray, 1, 'right');
  button(INV_TAB_ITEMS, 'ITEMS', invTab === 'items'); button(INV_TAB_ART, 'ARTIFACTS' + (usingTouch ? '' : ' [R]'), invTab === 'artifacts');
  if (invTab === 'artifacts') return inv_draw_artifacts(p);
  text('EQUIPPED', INV.x + 24, INV.y + 44, C.ltgray);
  for (const s of INV_EQ) {
    const r = inv_eq_rect(s), id = p.equipment[s], d = equip_get(id), sel = invSel && invSel.where === 'eq' && invSel.i === s;
    slot_box(r, sel, d ? equip_rarity_color(d.rarity) : null);
    if (d) icon_draw(id, r[0] + 22, r[1] + r[3] / 2, 2);
    text(equip_slot_name(s), r[0] + 54, r[1] + 4, C.gray);
    text(d ? d.name : '-', r[0] + 54, r[1] + 22, d ? equip_rarity_color(d.rarity) : C.dkgray);
  }
  text('BAG  ' + p.bag.filter(Boolean).length + '/' + BAG_SIZE, INV.x + 300, INV.y + 44, C.ltgray);
  for (let i = 0; i < BAG_SIZE; i++) {
    const r = inv_bag_rect(i), id = p.bag[i], d = equip_get(id), sel = invSel && invSel.where === 'bag' && invSel.i === i;
    slot_box(r, sel, d ? equip_rarity_color(d.rarity) : null); if (d) icon_draw(id, r[0] + 23, r[1] + 23, 2);
  }
  // detalhes
  const id = inv_selected_id(p), d = equip_get(id), iy = INV.y + 180;
  ctx.fillStyle = '#15121e'; ctx.fillRect(INV.x + 300, iy, 312, 140);
  if (d) {
    icon_draw(id, INV.x + 300 + 30, iy + 38, 2);
    stext(d.name, INV.x + 360, iy + 12, equip_rarity_color(d.rarity));
    text(RARITY_NAME[d.rarity] + ' - ' + equip_slot_name(d.slot) + (d.wtype === 'bow' ? ' (bow)' : d.wtype === 'sword' ? ' (sword)' : ''), INV.x + 360, iy + 32, C.gray);
    wrap(d.description, 290).forEach((l, k) => text(l, INV.x + 312, iy + 66 + k * 18, C.white));
    if (d.dur) text('Durability ' + armor_dur(id) + '/' + d.dur, INV.x + 312, iy + 112, merge_color(C.red, C.aqua, armor_dur(id) / d.dur));
    if (d.slot === 0) text('Replaces your weapon (1 weapon only)', INV.x + 312, iy + 112, C.dkgray);
  } else text('Select an item', INV.x + 456, iy + 60, C.gray, 1, 'center');
  const primary = !d ? 'Equip' : invSel.where === 'eq' ? (d.slot === 2 ? 'Worn' : 'Unequip') : d.slot === -1 ? 'Drink' : 'Equip';
  button(INV_BTN1, primary + (usingTouch ? '' : ' [E]'), !!d && !(invSel.where === 'eq' && d.slot === 2)); button(INV_BTN2, 'Drop' + (usingTouch ? '' : ' [X]'), !!d);
  // atributos
  const sy = INV.y + 64 + 6 * 50 + 2;
  text('Damage ' + p.attack_damage + '   Prot ' + Math.round(p.absorb * 100) + '%   Def ' + p.armor_def + '   Spd ' + p.walkspd.toFixed(1) + '   Crit ' + Math.round(p.crit_chance * 100) + '%', INV.x + 24, sy, C.ltgray);
}

// ---------------------------------------------------------------- dano no jogador / parry
let GOD = false;
function armor_wear(p) {
  const id = p.equipment[2]; if (!id) return; const n = armor_dur(id) - 1;
  if (n <= 0) {
    const d = equip_get(id); p.equipment[2] = ''; player_recalc_stats(p);
    game_toast(d.name + ' broke! Find another', C.red);
    for (let i = 0; i < 14; i++) fx(p.x, p.y + 6, rgb(170, 170, 190), random_range(1, 3.5), 20, 1);
  } else p.equipment[2] = armor_with_dur(id, n);
}
function armor_repair(p) {
  if (!p.equipment[2]) return; p.equipment[2] = item_base(p.equipment[2]);
  game_toast('Armor repaired!', C.aqua); for (let i = 0; i < 10; i++) fx(p.x, p.y + 6, C.aqua, random_range(1, 3), 18, 0.8);
}
function player_take_damage(t, amt, sx, sy, kb_mult = 1, attacker = null) {
  if (!t || t.dead) return; if (G.state !== 'playing' && G.state !== 'cleared') return;
  if (t.parry_timer > 0) { player_parry_success(t, attacker); return; }
  if (t.invincible_timer > 0 || GOD) return;
  if (aegis_on(t) && amt < 9999) { for (let i = 0; i < 6; i++) fx(t.x + random_range(-10, 10), t.y + random_range(-4, 10), rgb(110, 255, 230), random_range(1, 3), 12, 0.8); t.invincible_timer = 10; return; } // aegis defende golpes
  let dmg = Math.max(1, amt - t.armor_def);
  const blocked = t.blocking && has_shield(t);
  if (blocked) {
    dmg = Math.max(1, Math.round(dmg * BLOCK_DMG_MULT)); kb_mult *= 0.3;
    for (let i = 0; i < 5; i++) fx(t.x + lengthdir_x(8, t.facing_dir), t.y + 6, C.white, random_range(1, 3), 12, 0.7);
    if (t.thorns_damage > 0 && attacker && attacker.isMonster) monster_take_damage(attacker, t.thorns_damage, t.x, t.y, 1, -1);
  }
  // ARMADURA: absorve parte do dano e perde 1 de durabilidade por golpe (escudo levantado nao gasta)
  if (t.absorb > 0) dmg = Math.max(1, Math.round(dmg * (1 - t.absorb)));
  if (t.equipment[2] && !blocked) armor_wear(t);
  if (t.shield > 0) { if (t.shield >= dmg) { t.shield -= dmg; dmg = 0; } else { dmg -= t.shield; t.shield = 0; } }
  t.shield_regen_timer = 0; t.hit_flash_timer = 12; t.invincible_timer = blocked ? 12 : 30;
  t.knockback_direction = point_direction(sx, sy, t.x, t.y); t.knockback_speed = 4 * kb_mult * (1 - t.knockback_resist); t.knockback_timer = 10; t.dashing = false; t.dash_timer = 0;
  if (dmg > 0) { t.hp -= Math.round(dmg); W.shake = 4; }
  if (t.spite > 0 && attacker && attacker.isMonster && !attacker.dead) monster_take_damage(attacker, t.spite, t.x, t.y, 0.5, -1); // Spiked Skin
  if (t.hp <= 0 && t.art_revive && !t.art_used) { t.hp = t.max_health; t.art_used = true; t.invincible_timer = 120; game_toast('Rose Heart: revived!', rgb(255, 107, 151)); for (let i = 0; i < 24; i++) fx(t.x, t.y, rgb(255, 107, 151), random_range(1, 5), 24, 1); }
  if (t.hp <= 0 && t.second_chance && !t.sc_used && amt < 9999) { t.hp = 1; t.sc_used = true; t.invincible_timer = 90; game_toast('Second Chance!', rgb(255, 107, 151)); for (let i = 0; i < 16; i++) fx(t.x, t.y, rgb(255, 107, 151), random_range(1, 4), 20, 1); }
  if (t.hp <= 0) { t.hp = 0; t.dead = true; t.visible = false; death_puff(t.x, t.y + 7, 5, 1.6); game_player_died(); }
}
function parry_burst(x, y, col = C.lime) { // col: tiro rebatido usa a cor dele
  for (let i = 0; i < 14; i++) fx(x, y, col, random_range(2, 6), 18, 1);
  W.fx.push({ ring: true, x, y, r: 4, life: 14, alpha: 1, col }); W.flash = 6; W.shake = 5;
}
function player_parry_success(t, a) {
  if (a && a.isMonster) {
    if (t.perfect_parry_enabled && !a.is_boss) { a.hp = 0; } // amuleto do parry: destroi o inimigo
    else { let d = player_melee_damage(t) + t.parry_damage_bonus; if (t.perfect_parry_enabled) d *= 2; a.stun_timer = a.is_boss ? 40 : 90; a.state = 'stunned'; monster_take_damage(a, d, t.x, t.y, 1.5, -1); }
  }
  parry_burst(a ? (t.x + a.x) / 2 : t.x, a ? (t.y + a.y) / 2 + 6 : t.y);
  t.stamina = Math.min(t.stamina_max, t.stamina + 15); t.stamina_regen_timer = 0; t.invincible_timer = 20; t.parry_timer = 0;
  game_toast('PARRY!', C.lime);
}
// primeira vez que um inimigo vai te acertar: pausa e mostra PARRY!
function parry_tutorial_try(m, b) {
  if (G.parry_learned || G.tut || G.state !== 'playing' && G.state !== 'cleared' || GOD) return false;
  G.tut = { m, b, t: 0 }; return true;
}
function parry_tutorial_step() {
  const T = G.tut; T.t++;
  if (T.t < 20) return;
  const p = W.player;
  if (mouse.lp || kp('tap') || kp('t_atk') || kp('enter') || kp(' ') || kp('j')) {
    const m = T.m || (T.b && T.b.owner);
    if (T.b) { T.b.dead = true; parry_burst(T.b.x, T.b.y); }
    if (m && !m.dead) { parry_burst(m.x, m.y + 8 * m.ys); if (m.is_boss) { m.stun_timer = 60; monster_take_damage(m, 40, p.x, p.y, 1, -1); } else m.hp = 0; }
    p.invincible_timer = 30; G.parry_learned = true; G.tut = null;
    game_toast('Attack as the enemy strikes to PARRY!', C.lime);
  }
}
function tutorial_draw() {
  const T = G.tut, a = Math.min(1, T.t / 10);
  ctx.fillStyle = `rgba(0,0,0,${0.45 * a})`; ctx.fillRect(0, 0, GW, GH);
  const pulse = Math.floor(now / 120) % 2 === 0;
  UIF = 'T'; stext('PARRY!', GW / 2, GH / 2 - 70, pulse ? C.lime : C.white, 3, 'center', a); UIF = 'B';
  if (T.t >= 20) { // texto de baixo com a Porto Buena
    const msg = usingTouch ? 'Tap to deflect the attack!' : 'Click to deflect the attack!';
    ctx.save(); ctx.globalAlpha *= a; pbtext(msg, GW / 2 + 2, GH / 2 + 2, C.black, 22, 'center'); pbtext(msg, GW / 2, GH / 2, C.white, 22, 'center'); ctx.restore();
  }
}

// ---------------------------------------------------------------- update do jogador
function input_axes() {
  let h = (kc('d') || kc('arrowright') ? 1 : 0) - (kc('a') || kc('arrowleft') ? 1 : 0);
  let v = (kc('s') || kc('arrowdown') ? 1 : 0) - (kc('w') || kc('arrowup') ? 1 : 0);
  if (usingTouch) { h = h || tstate.mx; v = v || tstate.my; }
  return [h, v];
}
let touchAim = 270;
function player_shoot(p) {
  const w = weapon_of(p), n = w.multishot, spread = n > 1 ? 12 : 0;
  for (let k = 0; k < n; k++) {
    const dir = p.facing_dir + (k - (n - 1) / 2) * spread;
    W.arrows.push({ x: p.x + lengthdir_x(8, p.facing_dir), y: p.y + 7 + lengthdir_y(8, p.facing_dir), dir, spd: w.arrow_spd, damage: player_arrow_damage(p), lifetime: 70, stuck: false, stuck_timer: 0, alpha: 1, mask: MASK.small, pierce: w.pierce, hits: [], burn: w.special === 'burn' });
  }
  p.bow_cd = Math.round(w.fire_cd / p.attack_speed_mult); p.bow_kick = 4;
}
function player_step(p) {
  if (p.dead || G.state === 'dead' || G.state === 'victory') { p.xspd = p.yspd = 0; p.attacking = false; return; }
  const [h, v] = input_axes();
  if (p.shield < p.shield_max) { p.shield_regen_timer += 1 / 60; if (p.shield_regen_timer >= p.shield_regen_delay && p.shield_regen > 0) p.shield = Math.min(p.shield_max, p.shield + p.shield_regen / 60); } else p.shield_regen_timer = 0;
  if (p.stamina < p.stamina_max) { p.stamina_regen_timer += 1 / 60; if (p.stamina_regen_timer >= p.stamina_regen_delay) p.stamina = Math.min(p.stamina_max, p.stamina + p.stamina_regen / 60); } else p.stamina_regen_timer = 0;
  if (p.buff_sta > 0) { p.buff_sta--; p.stamina = p.stamina_max; } if (p.buff_str > 0) p.buff_str--;
  if (p.buff_spd > 0) p.buff_spd--;
  if (p.art_regen && !p.dead && ++p.art_regen_t >= 60) { p.art_regen_t = 0; if (p.hp < p.max_health) p.hp = Math.min(p.max_health, p.hp + 1); }
  if (p.buff_regen > 0) { p.buff_regen--; if (p.buff_regen % 20 === 0 && p.hp < p.max_health) p.hp = Math.min(p.max_health, p.hp + 1); }
  if (p.dash_timer > 0) { p.dash_timer -= 1 / 60; entity_move(p, lengthdir_x(p.dash_speed, p.dash_dir), lengthdir_y(p.dash_speed, p.dash_dir)); if (p.dash_timer <= 0) { p.dashing = false; p.dash_timer = 0; } }
  if (p.dash_cooldown_timer > 0) p.dash_cooldown_timer -= 1 / 60;
  if (p.invincible_timer > 0) p.invincible_timer--;
  if (p.bow_cd > 0) p.bow_cd--; if (p.bow_kick > 0) p.bow_kick--;
  if (p.parry_timer > 0) p.parry_timer--;
  if (p.knockback_timer > 0) { entity_move(p, lengthdir_x(p.knockback_speed, p.knockback_direction), lengthdir_y(p.knockback_speed, p.knockback_direction)); p.knockback_speed *= 0.8; p.knockback_timer--; }
  if (p.hit_flash_timer > 0) p.hit_flash_timer--;
  p.x = clamp(p.x, 8, WORLD_W - 8); p.y = clamp(p.y, 8, WORLD_H - 8); entity_unstick(p);
  // mira
  if (usingTouch) {
    let tgt = null, best = 170; for (const m of W.monsters) { const d = point_distance(p.x, p.y, m.x, m.y); if (d < best && m.awake) { best = d; tgt = m; } }
    if (tgt) touchAim = point_direction(p.x, p.y + 7, tgt.x, tgt.y + 14 * tgt.ys); else if (h || v) touchAim = point_direction(0, 0, h, v);
    p.facing_dir = touchAim;
  } else p.facing_dir = point_direction(p.x, p.y, mouse.x, mouse.y);
  // escudo (segurar botao direito)
  const wantBlock = mouse.r || tstate.block;
  if (mouse.rp || kp('t_block')) { if (!has_shield(p)) game_toast('Equip a shield to block', C.ltgray); else tora_break_near(p, BREAK_RANGE[p.equipment[1]] || 16, p.facing_dir); } // empurrao do escudo quebra toras
  p.blocking = wantBlock && has_shield(p) && !has_aegis(p) && !p.dashing && !p.attacking; // aegis nao precisa do botao direito
  aegis_step(p);
  // dash
  if ((kp('shift') || kp(' ') || kp('t_dash')) && !p.dashing && p.dash_cooldown_timer <= 0 && p.stamina >= p.dash_cost) {
    p.stamina -= p.dash_cost; p.stamina_regen_timer = 0; p.dash_dir = (h || v) ? point_direction(0, 0, h, v) : p.facing_dir;
    p.dashing = true; p.dash_timer = p.dash_duration; p.dash_cooldown_timer = p.dash_cooldown; p.knockback_timer = 0; p.blocking = false;
    p.invincible_timer = Math.max(p.invincible_timer, p.dash_iframes ? Math.ceil(p.dash_duration * 60) + 4 : 5);
    G.dash_uses++; if (G.dash_uses >= DASH_LEARN_USES) G.dash_learned = true;
  }
  // pocao rapida / inventario
  if (kp('q') || kp('t_pot')) quick_potion(p);
  // movimento
  if (!p.dashing && p.knockback_timer <= 0) {
    const ws = p.walkspd * (p.buff_spd > 0 ? 1.4 : 1), spdset = p.blocking ? ws * 0.45 : p.attacking ? ws * 0.6 : ws; p.spd += (spdset - p.spd) / p.accel;
    const diag = (Math.abs(h) + Math.abs(v) === 2) ? 1.3 : 1;
    p.xspd += (h * p.spd / diag - p.xspd) / p.accel; p.yspd += (v * p.spd / diag - p.yspd) / p.accel;
    if (!h && Math.abs(p.xspd) < 0.1) p.xspd = 0; if (!v && Math.abs(p.yspd) < 0.1) p.yspd = 0;
    if (p.xspd || p.yspd) { const ox = p.x, oy = p.y; entity_move(p, p.xspd, p.yspd); if (Math.abs(p.x - ox) < Math.abs(p.xspd) * 0.25) p.xspd = 0; if (Math.abs(p.y - oy) < Math.abs(p.yspd) * 0.25) p.yspd = 0; }
  } else { p.xspd = p.yspd = 0; }
  const fd = p.facing_dir;
  p.look_right = fd < 45 || fd > 315; p.look_left = fd < 225 && fd > 135; p.look_up = fd < 135 && fd > 45; p.look_down = !(p.look_right || p.look_left || p.look_up); p.facing_side = p.look_right ? 1 : p.look_left ? -1 : 0;
  const base = p.look_up ? 'spr_chara_up' : p.look_down ? 'spr_chara_down' : 'spr_chara_side';
  const ns = p.anim === 'atk' ? base + 'atk' : base; if (ns !== p.sprite) { p.sprite = ns; if (p.anim !== 'atk') p.frame = 0; }
  // andando: 0,5s intermediario 1 -> 0,5s normal -> 0,5s intermediario 2 -> 0,5s normal (120 frames)
  // lados: so 1 intermediario (o 2o e igual ao parado): 0,5s intermediario 1 <-> 0,5s normal
  // ataque ignora o andar: enquanto ataca, o ciclo para e recomeca depois
  p.walk_up = false;
  if (p.anim === 'atk') p.walk_t = 0;
  else if ((p.xspd || p.yspd) && !p.dead) {
    p.walk_t = (p.walk_t || 0) + 1;
    const side = base === 'spr_chara_side', t = p.walk_t % (side ? 60 : 120);
    if (t < 30) { p.sprite = base + '_walk'; p.frame = 0; p.walk_up = true; }
    else if (!side && t >= 60 && t < 90) { p.sprite = base + '_walk'; p.frame = 1; p.walk_up = true; }
    else { p.sprite = base; p.frame = 0; }
  } else { p.walk_t = 0; if (p.sprite !== base) { p.sprite = base; p.frame = 0; } }
  p.xs = p.look_left ? -1 : 1;
  if (p.anim === 'atk') { p.frame += SPR[p.sprite].fps / 60; if (p.frame >= SPR[p.sprite].n) { p.anim = 'idle'; p.frame = 0; } }
  // ataque: espada = golpe; arco = flecha (sem animacao de ataque)
  const atkPressed = mouse.lp || kp('j') || kp('t_atk'), atkHeld = mouse.l || kc('j');
  const w = weapon_of(p);
  if (w && w.wtype === 'bow') {
    if ((atkPressed || (atkHeld && p.bow_cd <= 0)) && p.bow_cd <= 0 && !p.dashing && !p.blocking) { player_shoot(p); p.parry_timer = p.parry_window; }
  } else if (atkPressed && !p.attacking && !p.dashing && !p.blocking) {
    p.parry_timer = p.parry_window; // atacar junto com o golpe inimigo = parry
    if (w) { p.attacking = true; p.attack_progress = 0; p.attack_id++; p.swing_hit = false; p.swing_checked = false; p.attack_start_angle = p.facing_dir + 115; p.attack_dir = p.facing_dir; p.frame = 0; p.anim = 'atk'; p.walk_up = false; if (p.sprite.endsWith('_walk')) p.sprite = p.sprite.replace('_walk', 'atk'); p.hit_window_done = false; }
  }
  if (p.attacking) {
    p.attack_progress += (p.attack_duration + 0.1 - p.attack_progress) / (4 / p.attack_speed_mult);
    if (!p.hit_window_done && p.attack_progress >= p.attack_duration * 0.15) {
      const dmg = player_melee_damage(p);
      for (const m of W.monsters) {
        const reach = 34 + (m.is_boss ? 34 : 0), ty = m.y + 14 * m.ys, d = point_distance(p.x, p.y + 7, m.x, ty);
        if (d <= reach && (Math.abs(angle_difference(point_direction(p.x, p.y + 7, m.x, ty), p.attack_dir)) <= 80 || d < 14)) {
          if (monster_take_damage(m, dmg, p.x, p.y, 1, p.attack_id)) {
            if (p.burn_damage > 0) { m.burn_damage = p.burn_damage * 3; m.burn_timer = p.burn_time; }
            if (p.freeze_chance > 0 && random(1) < p.freeze_chance) { m.stun_timer = p.freeze_time; m.state = 'stunned'; }
            if (p.lifesteal > 0) player_heal(p, dmg * p.lifesteal);
          }
        }
      }
      // golpe de espada tambem rebate projeteis
      for (const b of W.projs) if (!b.parried && b.parryable && point_distance(p.x, p.y + 7, b.x, b.y) < 30) proj_reflect(b, p);
      if (p.tora_aid !== p.attack_id) { p.tora_aid = p.attack_id; if (tora_break_near(p, BREAK_RANGE[p.equipment[0]] || 30, p.attack_dir)) p.swing_hit = true; }
      for (const c of W.chests) if (c.mimic_awake && !c.gone && point_distance(p.x, p.y, c.x, c.y) <= 34 && c.last_attack_id !== p.attack_id) { c.last_attack_id = p.attack_id; p.swing_hit = true; chest_hit(c, dmg); }
      // primeira checagem do golpe sem acertar nada: som da espada no ar
      if (!p.swing_checked) { p.swing_checked = true; if (!p.swing_hit) sfx('sword1'); }
      if (p.attack_progress >= p.attack_duration * 0.7) p.hit_window_done = true;
    }
    if (p.attack_progress > p.attack_duration) { p.attacking = false; p.attack_progress = 0; }
  }
  for (const s of W.shadows) s.myalpha = 1;
  const cell = maze_cell_of(p.x, p.y); const sh = W.shadows.length === 1 ? W.shadows[0] : W.shadows[cell[1] * MAZE_W + cell[0]]; sh.myalpha = 0; W.cam.follow = sh;
  if (p.invincible_timer > 0 && p.hit_flash_timer > 0) { p.alpha = (Math.floor(p.hit_flash_timer / 2) % 2 === 0) ? 0.4 : 1; p.blend = C.red; }
  else if (p.dashing) { p.alpha = 0.7; p.blend = C.white; } else { p.alpha = 1; p.blend = C.white; }
}

// ---------------------------------------------------------------- monstros (obj_monster + sys_enemy_classes)
function make_monster(x, y) {
  const m = {
    isMonster: true, x, y, mask: MASK.monster, los: true, los_t: 0, xs: 1, ys: 1, hp: 1, max_health: 1, is_boss: false, enemy_class: 'normal', state: 'idle', state_timer: 0, awake: false, face_dir: 270, wander_dir: random(360), wander_timer: 0, strafe_side: choose(90, -90),
    home_cell: maze_cell_of(x, y), attack_cooldown: irandom(40), shoot_cooldown: irandom(60) + 40, stun_timer: 0, block_timer: 0, block_cooldown: 0, blocking: false, knockback_speed: 0, knockback_direction: 0, knockback_timer: 0,
    burn_timer: 0, burn_damage: 0, burn_tick: 0, hit_flash_timer: 0, dmg_popup: 0, dmg_popup_timer: 0, tint: C.white, last_attack_id: -1, dead: false, frame: 0, next_atk: 'shot', fly_x: 0, fly_y: 0, hover: 0
  };
  enemy_class_setup(m, choose('normal', 'normal', 'ranged', 'defender', 'eater', 'eater'));
  return m;
}
function enemy_class_setup(m, cls) {
  m.enemy_class = cls; m.is_boss = cls === 'boss';
  const f = G.fase, fs = Math.min(19, Math.max(1, f)) - 1; let hpm = Math.pow(1.05, fs), dmm = Math.pow(1.03, fs); // +5% vida e +3% dano por fase (acumulado, fases 1-19)
  Object.assign(m, { attack_range: 30, attack_cooldown_max: 50, attack_windup: 22, attack_active: 8, attack_recover: 18, shoot_range: 0, shoot_cooldown_max: 0, projectile_speed: 3, preferred_dist: 0, flee_dist: 0, can_block: false, block_reduction: 0, block_cooldown_max: 0, block_duration: 0, block_chance: 0, xs: 1, ys: 1, tint: C.white });
  switch (cls) {
    case 'ranged': Object.assign(m, { max_health: 22, move_speed: 1.1, attack_damage: 6, shoot_range: 190, shoot_cooldown_max: 100, preferred_dist: 110, flee_dist: 60, attack_windup: 25, tint: rgb(210, 255, 210) }); break;
    // EATER: anda devagar, guarda distancia, agacha e cospe itens (todos podem ser rebatidos com parry)
    case 'eater': Object.assign(m, { max_health: 40, move_speed: 0.7, attack_damage: 7, shoot_range: 170, shoot_cooldown_max: 120, preferred_dist: 95, flee_dist: 50, attack_windup: 32, attack_recover: 26, projectile_speed: 2.4, spit_anim: 0 }); break;
    case 'defender': Object.assign(m, { max_health: 45, move_speed: 0.9, attack_damage: 12, attack_range: 34, attack_cooldown_max: 70, attack_windup: 28, can_block: true, block_reduction: 0.85, block_cooldown_max: 60, block_duration: 40, block_chance: 0.5, tint: rgb(210, 220, 255) }); break;
    case 'boss': {
      const n = Math.max(1, Math.floor(f / FASE_BOSS_A_CADA));
      Object.assign(m, { max_health: n >= 4 ? 1500 : 260 + 160 * (n - 1), move_speed: 0.9 + 0.1 * n, attack_damage: 14 + 4 * n, attack_range: 46, attack_cooldown_max: 45, attack_windup: 30, attack_active: 10, attack_recover: 25, shoot_cooldown_max: 150 - 15 * n, projectile_speed: 2.6, xs: 2, ys: 2, fade: 1, hidden: false, volley_left: 0 });
      hpm = 1; dmm = 1; m.tint = [rgb(255, 140, 140), rgb(140, 220, 255), rgb(200, 140, 255), rgb(255, 210, 90)][Math.min(3, n - 1)]; m.boss_charge_dir = 0; break;
    }
    default: m.enemy_class = 'normal'; Object.assign(m, { max_health: 30, move_speed: 1.4, attack_damage: 8, attack_range: 30, attack_cooldown_max: 55 });
  }
  m.max_health = Math.round(m.max_health * hpm); m.attack_damage = Math.round(m.attack_damage * dmm); m.hp = m.max_health;
}
function eater_immune_fx(m, sx, sy) {
  if (m.dmg_popup_timer > 10 && m.dmg_popup === 'IMMUNE') return;
  m.dmg_popup = 'IMMUNE'; m.dmg_popup_timer = 30; m.hit_flash_timer = 0;
  for (let i = 0; i < 5; i++) fx(m.x + random_range(-6, 6), m.y + 14, C.ltgray, random_range(1.5, 3), 12, 0.8);
  if (!G.eater_hint) { G.eater_hint = true; game_toast('The Eater is immune! Deflect its shots with your sword', C.yellow); }
}
function monster_take_damage(m, dmg, sx, sy, kb, aid, reflect = false) {
  if (!m || m.dead || m.hp <= 0) return false;
  if (m.hidden) return false; // chefe sumido
  if (aid !== -1 && m.last_attack_id === aid) return false; if (aid !== -1) m.last_attack_id = aid;
  // EATER: imune a espada, flecha e espinhos. So morre com os proprios itens rebatidos
  if (m.enemy_class === 'eater' && !reflect) { eater_immune_fx(m, sx, sy); return false; }
  let d = dmg;
  if (m.is_boss && reflect) d = Math.max(1, Math.round(d * BOSS_REFLECT_MULT)); // chefe resiste aos tiros rebatidos
  if (m.blocking && Math.abs(angle_difference(point_direction(m.x, m.y, sx, sy), m.face_dir)) < 80) { d = Math.max(1, Math.round(d * (1 - m.block_reduction))); for (let i = 0; i < 4; i++) fx(m.x, m.y + 14, C.white, random_range(2, 4), 14, 0.8); }
  m.hp -= d; m.hit_flash_timer = 8; m.dmg_popup = d; m.dmg_popup_timer = 30;
  sfx('enemy_damage'); if (W.player && aid !== -1 && aid === W.player.attack_id) W.player.swing_hit = true;
  m.knockback_direction = point_direction(sx, sy, m.x, m.y); m.knockback_speed = 3.5 * kb * (m.is_boss ? 0.25 : 1); m.knockback_timer = 8;
  if (!m.is_boss && m.state === 'windup') { m.state = 'recover'; m.state_timer = 20; }
  if (m.state === 'fly') { m.state = 'recover'; m.state_timer = 20; m.hover = 0; }
  m.awake = true; return true;
}
function monster_melee_hit(m, range, cone) {
  const p = W.player; if (point_distance(m.x, m.y + 14 * m.ys, p.x, p.y + 7) > range) return;
  if (Math.abs(angle_difference(point_direction(m.x, m.y, p.x, p.y), m.face_dir)) > cone) return;
  player_take_damage(p, m.attack_damage, m.x, m.y, m.is_boss ? 2 : 1, m);
}
// CORES DE ENERGIA: azul = fraca, amarela = media, vermelha = forte
// inimigo normal: 1 cor fixa. chefe: todas as cores (sorteia a cada tiro)
const PCOL = [{ icon: 36, mult: 0.7, glow: rgb(102, 255, 227) }, { icon: 43, mult: 1, glow: rgb(255, 228, 120) }, { icon: 44, mult: 1.4, glow: rgb(255, 107, 151) }];
// SOMBRA PIXELADA: elipse feita de linhas de 1 pixel do mundo (sem borrar), mesma escala da arte
function pshadow(x, y, rx, ry, a = 0.3, c = ctx) { if (DARKPASS) return;
  const cx = Math.round(x), cy = Math.round(y), h = Math.max(1, Math.round(ry * 2)), top = cy - Math.floor(h / 2);
  c.fillStyle = `rgba(0,0,0,${a})`;
  for (let j = 0; j < h; j++) { const t = ((j + 0.5) / h) * 2 - 1, w = Math.max(1, Math.round(rx * Math.sqrt(1 - t * t))); c.fillRect(cx - w, top + j, w * 2, 1); }
}
// ESFERA DE CARGA pixelada: quadradinhos de 1 pixel do mundo (mesma escala da arte), borda escura, miolo claro
function pixel_orb(x, y, r, col) {
  const cx = Math.round(x), cy = Math.round(y), R = Math.max(1, r), R2 = R * R, dk = merge_color(col, C.black, 0.45), lt = merge_color(col, C.white, 0.55), ri = Math.ceil(R);
  for (let dy = -ri; dy <= ri; dy++) for (let dx = -ri; dx <= ri; dx++) {
    const d2 = (dx + 0.5) * (dx + 0.5) + (dy + 0.5) * (dy + 0.5); if (d2 > R2) continue;
    ctx.fillStyle = css(d2 > (R - 1) * (R - 1) ? dk : d2 < R2 * 0.2 ? lt : col); ctx.fillRect(cx + dx, cy + dy, 1, 1);
  }
}
const PARRY_DIM = rgb(170, 170, 170); // tiro rebatido: o orbe fica levemente escuro
const BOSS_REFLECT_MULT = 0.25; // tiros rebatidos tiram so 25% no chefe
function monster_shoot(m, dir, spd, dmg, kind = 'shot') {
  if (m.pcol === undefined) m.pcol = irandom(2);
  const pci = m.is_boss ? irandom(2) : m.pcol, pc = PCOL[pci]; dmg = Math.max(1, Math.round(dmg * pc.mult));
  if (!m.is_boss && now - (m.shot_snd_t || 0) > 60) { m.shot_snd_t = now; sfx('enemy_shot'); } // som de tiro (menos no chefe); varios tiros juntos tocam uma vez so
  const b = { x: m.x, y: m.y + 14 * m.ys, dir, spd, damage: dmg, parryable: true, parried: false, owner: m, lifetime: 240, trail: 0, blend: C.white, frame: 0, mask: MASK.small, kind, hit_cd: 0, room: [...m.home_cell] };
  b.icon = pc.icon; b.glow = pc.glow;
  if (m.is_boss) { b.gray = pci; b.glow = rgb(200, 200, 200); } // chefe: orbes em preto e branco
  if (kind === 'bounce') { b.lifetime = 420; b.spd = 2.6; b.blend = rgb(255, 120, 255); }
  if (kind === 'item') { b.y = m.y + 8; b.x = m.x + (m.xs > 0 ? 8 : -8); b.lifetime = 200; }
  W.projs.push(b); return b;
}
// icones que o eater cospe (espadas, pocoes, aneis, botas, moedas)
const EATER_JUNK = [36]; // unico projetil do eater (spr_icons 36)
// ataques do eater: "spray" = leque de 5 itens, "glob" = 1 item grande e pesado, "burst" = 3 itens em sequencia
function eater_pick_attack() { return choose('spray', 'spray', 'glob', 'burst'); }
function eater_spit(m, dir) {
  const d = m.attack_damage;
  if (m.next_atk === 'spray') for (let j = -2; j <= 2; j++) monster_shoot(m, dir + j * 14 + random_range(-3, 3), m.projectile_speed + random_range(-0.3, 0.3), d, 'item');
  else if (m.next_atk === 'glob') { const b = monster_shoot(m, dir, m.projectile_speed * 0.8, Math.round(d * 2.2), 'item'); b.big = true; }
  else monster_shoot(m, dir + random_range(-6, 6), m.projectile_speed + 0.8, d, 'item');
  m.spit_anim = 14;
  for (let i = 0; i < 4; i++) fx(m.x + (m.xs > 0 ? 8 : -8), m.y + 8, rgb(255, 120, 170), random_range(1, 2.5), 12, 0.8);
}
function monster_drop_loot(m) {
  const coins = m.is_boss ? irandom_range(15, 25) : (random(1) < 0.7 ? irandom_range(1, 4) : 0);
  for (let i = 0; i < coins; i++) pickup(m.x + random_range(-12, 12), m.y + 14 + random_range(-12, 12), 'coin');
  if (m.is_boss || random(1) < 0.12) pickup(m.x + random_range(-10, 10), m.y + 14 + random_range(-10, 10), 'heart');
  if (m.is_boss) { equip_create_pickup(m.x, m.y + 22, equip_roll_for_phase(6)); equip_create_pickup(m.x + 20, m.y + 22, equip_roll_for_phase(3)); equip_create_pickup(m.x - 20, m.y + 22, random_potion()); }
  else if (random(1) < (m.enemy_class === 'eater' ? 0.25 : 0.06)) equip_create_pickup(m.x, m.y + 14, equip_roll_for_phase(0));
  else if (random(1) < 0.05) equip_create_pickup(m.x, m.y + 14, random_potion());
}
// ataques do inimigo ranged: tiro, leque, bola quicante, voo
function ranged_pick_attack(m) {
  const myBounce = W.projs.some(b => b.kind === 'bounce' && b.owner === m && !b.dead);
  const opts = [['shot', 35], ['spread', 25], ['fly', 20]]; if (!myBounce) opts.push(['bounce', 25]);
  let tot = opts.reduce((a, o) => a + o[1], 0), r = random(tot);
  for (const [k, w] of opts) { if (r < w) return k; r -= w; } return 'shot';
}
function room_bounds(cell, pad = 32) { return [cell[0] * ROOM_W + pad + 8, cell[1] * ROOM_H + pad, (cell[0] + 1) * ROOM_W - pad - 8, (cell[1] + 1) * ROOM_H - pad - 16]; }

// ---------------------------------------------------------------- caminho dos inimigos (flow field por sala)
// Cada sala vira uma grade de 8px. A partir da celula do jogador e feito um BFS; cada monstro so
// precisa olhar para o vizinho com menor distancia para contornar paredes e toras.
const PF_CS = 8, PF_W = ROOM_W / PF_CS, PF_H = ROOM_H / PF_CS;
const PF_PROBE = { mask: MASK.monster, xs: 1, ys: 1 };
function pf_blocked(room) {
  W.pf = W.pf || { block: {}, key: '', dist: null };
  const k = room[0] + '_' + room[1]; if (W.pf.block[k]) return W.pf.block[k];
  const b = new Uint8Array(PF_W * PF_H), rx = room[0] * ROOM_W, ry = room[1] * ROOM_H;
  for (let j = 0; j < PF_H; j++) for (let i = 0; i < PF_W; i++) {
    const x = rx + i * PF_CS + 4, y = ry + j * PF_CS + 4;
    b[j * PF_W + i] = (x < rx + 24 || x > rx + ROOM_W - 24 || y < ry + 16 || y > ry + ROOM_H - 32 || place_meeting(PF_PROBE, x, y)) ? 1 : 0;
  }
  return (W.pf.block[k] = b);
}
// BFS a partir do ponto alvo (posicao de origem que o monstro deveria ocupar)
function pf_update(room, tx, ty) {
  const b = pf_blocked(room), rx = room[0] * ROOM_W, ry = room[1] * ROOM_H;
  let ci = clamp(Math.floor((tx - rx) / PF_CS), 0, PF_W - 1), cj = clamp(Math.floor((ty - ry) / PF_CS), 0, PF_H - 1);
  const key = room[0] + '_' + room[1] + '_' + ci + '_' + cj; if (W.pf.key === key) return; W.pf.key = key;
  if (b[cj * PF_W + ci]) { // alvo dentro de algo: usa a celula livre mais proxima
    let best = -1, bd = 1e9; for (let j = 0; j < PF_H; j++) for (let i = 0; i < PF_W; i++) if (!b[j * PF_W + i]) { const d = (i - ci) ** 2 + (j - cj) ** 2; if (d < bd) { bd = d; best = j * PF_W + i; } }
    if (best < 0) { W.pf.dist = null; return; } ci = best % PF_W; cj = Math.floor(best / PF_W);
  }
  const dist = new Int16Array(PF_W * PF_H).fill(-1), q = new Int32Array(PF_W * PF_H); let h = 0, t = 0;
  dist[cj * PF_W + ci] = 0; q[t++] = cj * PF_W + ci;
  while (h < t) {
    const c = q[h++], i = c % PF_W, j = (c - i) / PF_W;
    for (let dj = -1; dj <= 1; dj++) for (let di = -1; di <= 1; di++) {
      if (!di && !dj) continue; const ni = i + di, nj = j + dj; if (ni < 0 || nj < 0 || ni >= PF_W || nj >= PF_H) continue;
      const n = nj * PF_W + ni; if (b[n] || dist[n] >= 0) continue;
      if (di && dj && (b[j * PF_W + ni] || b[nj * PF_W + i])) continue; // nao corta quina
      dist[n] = dist[c] + 1; q[t++] = n;
    }
  }
  W.pf.dist = dist; W.pf.room = room;
}
// linha livre entre dois pontos (para andar reto quando da)
function pf_line_free(x1, y1, x2, y2) {
  const d = point_distance(x1, y1, x2, y2), n = Math.ceil(d / 6);
  for (let k = 1; k < n; k++) if (place_meeting(PF_PROBE, x1 + (x2 - x1) * k / n, y1 + (y2 - y1) * k / n)) return false;
  return true;
}
// direcao para seguir ate o jogador (ou null se ja esta na mesma celula / sem caminho)
function pf_dir(m) {
  const f = W.pf; if (!f || !f.dist || f.room !== m.home_cell && (f.room[0] !== m.home_cell[0] || f.room[1] !== m.home_cell[1])) return null;
  const rx = m.home_cell[0] * ROOM_W, ry = m.home_cell[1] * ROOM_H;
  const i = clamp(Math.floor((m.x - rx) / PF_CS), 0, PF_W - 1), j = clamp(Math.floor((m.y - ry) / PF_CS), 0, PF_H - 1);
  let cur = f.dist[j * PF_W + i]; if (cur === 0) return null;
  let bi = -1, bj = -1, bd = cur < 0 ? 1e9 : cur;
  for (let r = 1; r <= (cur < 0 ? 3 : 1); r++) { // se estiver numa celula ruim, procura em volta
    for (let dj = -r; dj <= r; dj++) for (let di = -r; di <= r; di++) {
      const ni = i + di, nj = j + dj; if (ni < 0 || nj < 0 || ni >= PF_W || nj >= PF_H) continue;
      const d = f.dist[nj * PF_W + ni]; if (d >= 0 && d < bd) { bd = d; bi = ni; bj = nj; }
    }
    if (bi >= 0) break;
  }
  if (bi < 0) return null;
  return point_direction(m.x, m.y, rx + bi * PF_CS + 4, ry + bj * PF_CS + 4);
}
// direcao de perseguicao: reto se a linha esta livre, senao segue o caminho
function monster_chase_dir(m, dir) {
  if (--m.los_t <= 0) { m.los_t = 6; const p = W.player; m.los = pf_line_free(m.x, m.y, p.x, p.y + 7 - 14 * m.ys); }
  if (m.los || m.is_boss) return dir;
  const d = pf_dir(m); return d === null ? dir : d;
}
function monster_step(m) {
  const p = W.player;
  if (m.attack_cooldown > 0) m.attack_cooldown--; if (m.shoot_cooldown > 0) m.shoot_cooldown--; if (m.block_cooldown > 0) m.block_cooldown--;
  if (m.dmg_popup_timer > 0) m.dmg_popup_timer--; if (m.hit_flash_timer > 0) m.hit_flash_timer--;
  if (m.spit_anim > 0) m.spit_anim--;
  if (m.blocking) { m.block_timer--; if (m.block_timer <= 0) m.blocking = false; }
  if (m.burn_timer > 0) { if (m.burn_timer % 5 === 0) W.fx.push({ x: m.x + random_range(-10, 10), y: m.y + random_range(-2, 20) * Math.abs(m.ys) - (m.hover || 0), fire: true, col: C.white, spd: random_range(0.8, 1.6), dir: 90 + random_range(-25, 25), life: 24, alpha: 0.9, sc: 1 }); // fogo do artista subindo
    m.burn_timer--; m.burn_tick++; if (m.burn_tick >= 30) { m.burn_tick = 0; m.hp -= m.burn_damage; m.hit_flash_timer = 4; m.dmg_popup = m.burn_damage; m.dmg_popup_timer = 20; } }
  const pc = maze_cell_of(p.x, p.y), same = pc[0] === m.home_cell[0] && pc[1] === m.home_cell[1];
  const dist = point_distance(m.x, m.y + 14 * m.ys, p.x, p.y + 7), dir = point_direction(m.x, m.y + 14 * m.ys, p.x, p.y + 7);
  // persegue enquanto o jogador estiver na mesma sala e vivo; saiu da sala = desiste
  m.awake = same && !p.dead;
  if (m.awake) pf_update(m.home_cell, p.x, p.y + 7 - 14 * m.ys);
  const cdir = m.awake && m.state === 'chase' ? monster_chase_dir(m, dir) : dir;
  const sees = m.awake ? m.los !== false : false;
  let mx = 0, my = 0, flying = false;
  if (m.hover > 0 && m.state !== 'fly') m.hover = Math.max(0, m.hover - 1);
  if (m.knockback_timer > 0) { mx = lengthdir_x(m.knockback_speed, m.knockback_direction); my = lengthdir_y(m.knockback_speed, m.knockback_direction); m.knockback_speed *= 0.75; m.knockback_timer--; }
  else if (m.stun_timer > 0) { m.stun_timer--; m.state = 'stunned'; if (m.stun_timer <= 0) { m.state = 'chase'; m.state_timer = 0; } }
  else if (!m.awake || p.dead) {
    m.state = 'idle'; m.wander_timer--;
    if (m.wander_timer <= 0) { m.wander_timer = irandom_range(60, 140); m.wander_dir = random(1) < 0.4 ? -1 : random(360); }
    if (m.wander_dir !== -1) { mx = lengthdir_x(0.35, m.wander_dir); my = lengthdir_y(0.35, m.wander_dir); m.face_dir = m.wander_dir; }
  } else {
    if (m.state === 'idle' || m.state === 'stunned') m.state = 'chase';
    switch (m.state) {
      case 'chase':
        m.face_dir = dir;
        if (m.enemy_class === 'eater') {
          if (dist < m.flee_dist) { mx = lengthdir_x(m.move_speed * 1.2, dir + 180); my = lengthdir_y(m.move_speed * 1.2, dir + 180); }
          else if (dist > m.preferred_dist + 30 || !sees) { mx = lengthdir_x(m.move_speed, cdir); my = lengthdir_y(m.move_speed, cdir); }
          if (dist <= m.shoot_range && sees && m.shoot_cooldown <= 0) { m.next_atk = eater_pick_attack(); m.burst_left = m.next_atk === 'burst' ? 3 : 1; m.state = 'windup'; m.state_timer = m.attack_windup; }
        } else if (m.enemy_class === 'ranged') {
          if (dist < m.flee_dist) { mx = lengthdir_x(m.move_speed * 1.2, dir + 180); my = lengthdir_y(m.move_speed * 1.2, dir + 180); }
          else if (dist > m.preferred_dist + 30 || !sees) { mx = lengthdir_x(m.move_speed, cdir); my = lengthdir_y(m.move_speed, cdir); }
          else { mx = lengthdir_x(m.move_speed * 0.5, dir + m.strafe_side); my = lengthdir_y(m.move_speed * 0.5, dir + m.strafe_side); }
          if (dist <= m.shoot_range && sees && m.shoot_cooldown <= 0) {
            m.next_atk = ranged_pick_attack(m);
            if (m.next_atk === 'fly') { // voa para o outro lado da sala
              const [x1, y1, x2, y2] = room_bounds(m.home_cell); const cx = (x1 + x2) / 2, cy = (y1 + y2) / 2;
              m.fly_x = clamp(cx + (cx - p.x) * 0.9 + random_range(-30, 30), x1, x2); m.fly_y = clamp(cy + (cy - p.y) * 0.9 + random_range(-20, 20), y1, y2 - 14);
              m.state = 'fly'; m.state_timer = 90; m.shoot_cooldown = 40;
            } else { m.state = 'windup'; m.state_timer = m.attack_windup; }
          }
        } else {
          if (m.can_block && !m.blocking && m.block_cooldown <= 0 && p.attacking && dist < 70) { if (random(1) < m.block_chance) { m.blocking = true; m.block_timer = m.block_duration; } m.block_cooldown = m.block_cooldown_max; }
          const spd = m.blocking ? m.move_speed * 0.4 : m.move_speed;
          if (dist > m.attack_range * 0.8) { mx = lengthdir_x(spd, cdir); my = lengthdir_y(spd, cdir); }
          if (m.is_boss) {
            if (m.shoot_cooldown <= 0) { m.state = 'boss_cast'; m.state_timer = 40; break; }
            // some e reaparece do seu lado com o ataque de perto
            if (dist > 60 && m.attack_cooldown <= 0 && random(1) < 0.012) { m.state = 'boss_vanish'; m.state_timer = 24; m.hidden = true; break; }
          }
          if (dist < m.attack_range + 6 && m.attack_cooldown <= 0 && !m.blocking) { m.state = 'windup'; m.state_timer = m.attack_windup; }
        }
        break;
      case 'fly': {
        flying = true; m.hover = Math.min(8, m.hover + 1); m.state_timer--;
        const fdx = m.fly_x - m.x, fdy = m.fly_y - m.y, fl = Math.hypot(fdx, fdy);
        if (fl > 3) { m.x += fdx / fl * 3.2; m.y += fdy / fl * 3.2; m.face_dir = point_direction(0, 0, fdx, fdy); }
        if (fl <= 3 || m.state_timer <= 0) { m.state = 'recover'; m.state_timer = 16; m.shoot_cooldown = 30; entity_unstick(m); }
        break;
      }
      case 'windup':
        m.face_dir = dir; m.state_timer--;
        if (m.state_timer === 5 && m.enemy_class !== 'ranged' && m.enemy_class !== 'eater' && dist < m.attack_range + 14) parry_tutorial_try(m, null);
        if (m.state_timer <= 0) {
          if (m.enemy_class === 'eater') {
            eater_spit(m, dir); m.burst_left--;
            if (m.burst_left > 0) m.state_timer = 12; // burst: cospe de novo logo em seguida
            else { m.shoot_cooldown = m.shoot_cooldown_max + irandom(30); m.state = 'recover'; m.state_timer = m.attack_recover; }
          } else if (m.enemy_class === 'ranged') {
            const dmg = m.attack_damage;
            if (m.next_atk === 'spread') for (let j = -1; j <= 1; j++) monster_shoot(m, dir + j * 18, m.projectile_speed, dmg);
            else if (m.next_atk === 'bounce') monster_shoot(m, dir + random_range(-30, 30), 2.6, Math.round(dmg * 0.8), 'bounce');
            else monster_shoot(m, dir, m.projectile_speed + 1, dmg);
            m.shoot_cooldown = m.next_atk === 'bounce' ? m.shoot_cooldown_max * 0.6 : m.shoot_cooldown_max; m.state = 'recover'; m.state_timer = m.attack_recover;
          } else { m.state = 'attack'; m.state_timer = m.attack_active; mx = lengthdir_x(3, m.face_dir); my = lengthdir_y(3, m.face_dir); monster_melee_hit(m, m.attack_range + (m.is_boss ? 20 : 10), m.is_boss ? 100 : 75); }
        }
        break;
      case 'attack': m.state_timer--; if (m.state_timer <= 0) { m.state = 'recover'; m.state_timer = m.attack_recover; m.attack_cooldown = m.attack_cooldown_max; } break;
      case 'recover': m.state_timer--; if (m.state_timer <= 0) m.state = 'chase'; break;
      case 'boss_cast':
        m.state_timer--;
        if (m.state_timer <= 0) {
          // varios projeteis por vez: 3 rajadas seguidas (anel + leque no jogador)
          if (!m.volley_left) m.volley_left = 3;
          const n = 16, off = random(360), dm = Math.round(m.attack_damage * 0.6);
          for (let i = 0; i < n; i++) monster_shoot(m, off + i * (360 / n), m.projectile_speed, dm);
          for (let j = -2; j <= 2; j++) monster_shoot(m, dir + j * 12, m.projectile_speed + 1, dm);
          if (m.hp < m.max_health * 0.5) monster_shoot(m, dir + random_range(-40, 40), 2.4, Math.round(m.attack_damage * 0.5), 'bounce');
          if (--m.volley_left > 0) { m.state_timer = 18; break; }
          m.shoot_cooldown = m.hp < m.max_health * 0.5 ? m.shoot_cooldown_max * 0.6 : m.shoot_cooldown_max; m.state = 'recover'; m.state_timer = m.attack_recover;
        }
        break;
      case 'boss_vanish': // some (nao leva dano)
        m.fade = Math.max(0, m.state_timer / 24); m.state_timer--;
        if (m.state_timer <= 0) {
          const [x1, y1, x2, y2] = room_bounds(m.home_cell), a = random(360);
          m.x = clamp(p.x + lengthdir_x(44, a), x1 + 20, x2 - 20); m.y = clamp(p.y + lengthdir_y(44, a) - 20, y1 + 20, y2 - 30); entity_unstick(m);
          m.state = 'boss_appear'; m.state_timer = 16;
        }
        break;
      case 'boss_appear': // reaparece do lado do jogador e ja ataca de perto
        m.fade = 1 - m.state_timer / 16; m.state_timer--;
        if (m.state_timer <= 0) { m.fade = 1; m.hidden = false; m.face_dir = dir; m.state = 'windup'; m.state_timer = 16; }
        break;
      case 'boss_charge_windup': m.face_dir = m.boss_charge_dir; m.state_timer--; if (m.state_timer <= 0) { m.state = 'boss_charge'; m.state_timer = 28; } break;
      case 'boss_charge':
        mx = lengthdir_x(5, m.boss_charge_dir); my = lengthdir_y(5, m.boss_charge_dir);
        if (dist < 40) { if (!parry_tutorial_try(m, null)) monster_melee_hit(m, 48, 180); }
        m.state_timer--; if (m.state_timer <= 0) { m.state = 'recover'; m.state_timer = 40; m.attack_cooldown = m.attack_cooldown_max; }
        break;
      default: m.state = 'chase';
    }
  }
  if (!flying) {
    for (const o of W.monsters) if (o !== m && !o.is_boss) { const d = point_distance(o.x, o.y, m.x, m.y); if (d < 14 && d > 0) { const a = point_direction(m.x, m.y, o.x, o.y); mx -= lengthdir_x(0.4, a); my -= lengthdir_y(0.4, a); } }
    if (mx || my) entity_move(m, mx, my);
  }
  m.x = clamp(m.x, m.home_cell[0] * ROOM_W + 24, (m.home_cell[0] + 1) * ROOM_W - 24);
  m.y = clamp(m.y, m.home_cell[1] * ROOM_H + 16, (m.home_cell[1] + 1) * ROOM_H - 32);
  if (!flying) entity_unstick(m);
  const fx_ = lengthdir_x(1, m.face_dir); if (fx_ < -0.1) m.xs = -Math.abs(m.xs); else if (fx_ > 0.1) m.xs = Math.abs(m.xs);
  if (m.hp <= 0) { death_puff(m.x, m.y + 14 * m.ys, m.is_boss ? 14 : 5, m.is_boss ? 3 : 1.6); monster_drop_loot(m); m.dead = true; const pl = W.player; if (pl && !pl.dead && pl.kill_heal > 0) player_heal(pl, pl.kill_heal); }
}
function eater_draw(m) {
  // frames: 0 = parado/andando, 1 = boca aberta (cuspindo), 2 = andando
  let f = 0, xo = 0, yo = 0, col = C.white;
  // preparando: treme parado e so abre a boca (frame 1) no fim, quando o poder sai
  if (m.state === 'windup') { f = m.state_timer < 10 ? 1 : 0; xo = random_range(-1, 1); if (m.state_timer < 10 && Math.floor(now / 80) % 2 === 0) col = rgb(255, 150, 150); }
  else if (m.spit_anim > 0) f = 1;
  else {
    // andando: sprite 1 (quadro 0) e sprite 2 (quadro 2), trocando a cada 0,5s (30 frames)
    const moving = Math.abs(m.x - (m._px ?? m.x)) + Math.abs(m.y - (m._py ?? m.y)) > 0.1;
    m.move_hold = moving ? 15 : Math.max(0, (m.move_hold || 0) - 1); // paradinhas curtas nao reiniciam o passo
    if (m.move_hold > 0) { m.walk_t = (m.walk_t || 0) + 1; f = (m.walk_t % 60) < 30 ? 0 : 2; } else m.walk_t = 0;
  }
  if (m.state === 'stunned') col = merge_color(C.white, C.yellow, 0.5);
  if (m.burn_timer > 0) col = Math.floor(now / 120) % 2 === 0 ? rgb(255, 90, 70) : rgb(255, 130, 90);
  if (m.hit_flash_timer > 0) col = rgb(255, 120, 120);
  m._px = m.x; m._py = m.y;
  pshadow(m.x, m.y + 22, 14, 3, 0.3);
  // o sprite olha para a esquerda: inverte quando o jogador esta a direita
  draw_sprite_ext('spr_eater', f, Math.round(m.x + xo), Math.round(m.y + yo), m.xs > 0 ? -1 : 1, 1, 0, col, 1);
  if (m.hp < m.max_health) { const w = 22, yy = Math.round(m.y - 14); ctx.fillStyle = '#000'; ctx.fillRect(Math.round(m.x - w / 2 - 1), yy - 1, w + 2, 4); ctx.fillStyle = css(C.red); ctx.fillRect(Math.round(m.x - w / 2), yy, Math.round(w * clamp(m.hp / m.max_health, 0, 1)), 2); }
  if (m.dmg_popup_timer > 0) wtext(String(m.dmg_popup), m.x, m.y - 20 - (30 - m.dmg_popup_timer) * 0.5, C.yellow);
}
// CHEFE: sprite no tamanho real, meio transparente e com distorcao (ondas horizontais)
function boss_draw(m) {
  if (m.fade <= 0) return;
  const name = m.hit_flash_timer > 0 ? 'spr_boss_white' : 'spr_boss', s = SPR[name], im = IMG[name][0];
  let xo = 0; if (m.state === 'windup' || m.state === 'boss_cast') xo = random_range(-1, 1);
  const x0 = Math.round(m.x + xo - s.ox), y0 = Math.round(m.y - s.oy + Math.sin(now / 500) * 3), flip = m.xs < 0;
  pshadow(m.x, y0 + s.h - 6, 30, 6, 0.25);
  ctx.save(); ctx.globalAlpha *= 0.72 * m.fade;
  for (let r = 0; r < s.h; r += 2) {
    const off = Math.round(Math.sin(now / 160 + r * 0.18) * (m.state === 'boss_vanish' || m.state === 'boss_appear' ? 6 : 2));
    if (flip) { ctx.save(); ctx.translate(x0 + s.w + off, 0); ctx.scale(-1, 1); ctx.drawImage(im, 0, r, s.w, 2, 0, y0 + r, s.w, 2); ctx.restore(); }
    else ctx.drawImage(im, 0, r, s.w, 2, x0 + off, y0 + r, s.w, 2);
  }
  ctx.restore();
  if (m.state === 'windup' && Math.floor(now / 80) % 2 === 0) { ctx.fillStyle = css(C.red, 0.25); circle(m.x, m.y + 20, 40); }
  if (m.state === 'attack') { const f = (1 - m.state_timer / Math.max(1, m.attack_active)) * 8; draw_sprite_ext('spr_slash', f, m.x, m.y + 24, 2.5, 2.5, m.face_dir, C.red, 0.9); }
  if (m.dmg_popup_timer > 0) wtext(String(m.dmg_popup), m.x, y0 - 6 - (30 - m.dmg_popup_timer) * 0.5, C.yellow);
}
function monster_draw(m) {
  if (m.enemy_class === 'eater') return eater_draw(m);
  if (m.is_boss) return boss_draw(m);
  // andando: alterna os 2 quadros de spr_monster_walk; parado/atacando: spr_monster
  // walk_hold segura a animacao em paradinhas curtas (senao o passo reinicia e as pernas batem rapido)
  const moved = Math.abs(m.x - (m._px ?? m.x)) + Math.abs(m.y - (m._py ?? m.y)) > 0.1 && ['chase', 'idle', 'reposition', 'flee'].includes(m.state);
  if (moved) m.walk_hold = 20; else if (m.walk_hold > 0) m.walk_hold--;
  const walking = m.walk_hold > 0;
  // ciclo andando: 0,5s passo 1 -> 0,5s normal -> 0,5s passo 2 -> 0,5s normal (4 x 30 frames)
  m._px = m.x; m._py = m.y; let wf = 0, wstep = false;
  if (walking) { m.walk_t = (m.walk_t || 0) + 1; const t = m.walk_t % 120; if (t < 30) { wf = 0; wstep = true; } else if (t >= 60 && t < 90) { wf = 1; wstep = true; } } else m.walk_t = 0;
  const spr = wstep ? (m.hit_flash_timer > 0 ? 'spr_monster_walk_white' : 'spr_monster_walk') : (m.hit_flash_timer > 0 ? 'spr_monster_white' : 'spr_monster');
  let col = m.tint, xo = 0;
  if (m.state === 'windup' || m.state === 'boss_cast' || m.state === 'boss_charge_windup') { if (Math.floor(now / 80) % 2 === 0) col = C.red; xo = random_range(-1, 1); }
  if (m.state === 'stunned') col = merge_color(m.tint, C.yellow, 0.5);
  if (m.burn_timer > 0) col = Math.floor(now / 120) % 2 === 0 ? rgb(255, 90, 70) : rgb(255, 130, 90); // queimando: vermelho
  if (m.hit_flash_timer > 0) col = C.white;
  pshadow(m.x, m.y + 22 * m.ys, m.hover > 0 ? 9 - Math.min(3, m.hover / 6) : 9, m.hover > 0 ? 2 : 2.5, m.hover > 0 ? 0.35 : 0.3); // sombra sempre (menor quando voa)
  draw_sprite_ext(spr, wf, m.x + xo, m.y - m.hover, m.xs, m.ys, 0, col, 1);
  if (m.blocking) { const bx = m.x + lengthdir_x(12, m.face_dir), by = m.y + 14 + lengthdir_y(12, m.face_dir); draw_sprite_ext('spr_enemy_shield', 0, Math.round(bx), Math.round(by), 1, 1, m.face_dir + 90, C.white, 1); } // arte do escudo (curva para baixo = 270) girada para a defesa
  if (m.state === 'attack') { const f = (1 - m.state_timer / Math.max(1, m.attack_active)) * 8, s = m.is_boss ? 2 : 1.2; draw_sprite_ext('spr_slash', f, m.x, m.y + 12 * m.ys, s, s, m.face_dir, C.red, 0.9); }
  if (m.state === 'boss_charge_windup') { ctx.strokeStyle = css(C.red, 0.4); ctx.lineWidth = 6; line(m.x, m.y + 16, m.x + lengthdir_x(140, m.boss_charge_dir), m.y + 16 + lengthdir_y(140, m.boss_charge_dir)); }
  if (m.state === 'windup' && m.enemy_class === 'ranged') { if (m.pcol === undefined) m.pcol = irandom(2); pixel_orb(m.x + lengthdir_x(8, m.face_dir), m.y + 14 + lengthdir_y(8, m.face_dir), 1.5 + (m.attack_windup - m.state_timer) / 8, PCOL[m.pcol].glow); } // carga da cor do tiro, em pixels do jogo
  if (!m.is_boss && m.hp < m.max_health) { const w = 18, yy = Math.round(m.y + 2 - m.hover); ctx.fillStyle = '#000'; ctx.fillRect(Math.round(m.x - w / 2 - 1), yy - 1, w + 2, 4); ctx.fillStyle = css(C.red); ctx.fillRect(Math.round(m.x - w / 2), yy, Math.round(w * clamp(m.hp / m.max_health, 0, 1)), 2); }
  if (m.dmg_popup_timer > 0) wtext(String(m.dmg_popup), m.x, m.y - 8 - (30 - m.dmg_popup_timer) * 0.5, C.yellow);
}

// ---------------------------------------------------------------- baus: armas, armaduras, pocoes
function make_chest(x, y) {
  // o mimico nao e sorteado aqui: ele e decidido na hora de abrir (mimic_chance)
  const type = choose('normal', 'normal', 'normal', 'rare', 'rare', 'epic'), is_mimic = false;
  const bonus = { normal: 0, rare: 4, epic: 9 }[type];
  // 30% armadura, 25% arco, 15% qualquer arma, 30% qualquer item
  const r = random(1), loot = r < 0.30 ? equip_roll(bonus, d => d.slot === 2) : r < 0.55 ? equip_roll(bonus, d => d.wtype === 'bow') : r < 0.70 ? equip_roll(bonus, d => d.slot === 0) : equip_roll(bonus);
  return {
    x, y, mask: MASK.chest, type, is_mimic, opened: false, frame: 0, anim: 'idle', at: 0, xs: 1, ys: 1, sv: 0, shake: 0, hop: 0, glow: 0, idle_t: irandom_range(60, 200), tease: 0, chomp: 0, hit_flash_timer: 0, show_prompt: false, last_attack_id: -1, mimic_awake: false, mimic_jump: 30, bite_cd: 0, gone: false, Loot: loot, potion: random(1) < 0.55 ? random_potion() : '',
    tint: { normal: C.white, rare: rgb(170, 200, 255), epic: rgb(230, 170, 255) }[type]
  };
}
// ANIMACAO DO BAU (spr_chest: 0 fechado ... 4 aberto)
// tremida de antecipacao -> tampa abre quadro a quadro com estica/achata -> itens saltam -> balanco elastico
// MIMICO: chance de 5% na fase 1, +3% por fase, +3% a cada bau aberto. Achou o mimico: volta para o padrao da fase
const MIMIC_BASE = 0.05, MIMIC_FASE = 0.03, MIMIC_BAU = 0.03, MIMIC_BITE = 10, MIMIC_CHEW = 1;
const mimic_chance = () => Math.min(0.95, MIMIC_BASE + MIMIC_FASE * (G.fase - 1) + MIMIC_BAU * (G.mimic_opened || 0));
function open_chest(c) {
  if (c.anim === 'opening' || c.opened) return; c.show_prompt = false;
  sfx_chest(); // som do bau abrindo (normal e mimico)
  if (random(1) < mimic_chance()) { G.mimic_opened = 0; c.is_mimic = true; c.mimic_awake = true; c.anim = 'reveal'; c.at = 0; c.frame = 0; c.tint = C.white; sfx('mimic_reveal'); return; } // som do mimico se revelando
  G.mimic_opened = (G.mimic_opened || 0) + 1;
  c.opened = true; c.anim = 'opening'; c.at = 0; c.frame = 0;
}
function chest_anim(c) {
  if (c.glow > 0) c.glow--;
  if (c.hop > 0) c.hop--;
  if (c.anim === 'opening') {
    const t = ++c.at;
    if (t < 14) { const k = t / 14; c.frame = 0; c.shake = (t % 4 < 2 ? 1 : -1) * Math.ceil(k * 2); c.xs = 1 + 0.14 * k; c.ys = 1 - 0.14 * k; c.sv = 0; }
    else {
      c.shake = 0;
      if (t === 14) { c.frame = 1; c.xs = 0.84; c.ys = 1.24; for (let i = 0; i < 5; i++) fx(c.x + random_range(-5, 5), c.y - 2, C.yellow, random_range(0.5, 1.5), 14, 0.6); }
      if (t === 17) c.frame = 2;
      if (t === 20) { c.frame = 3; c.glow = 50; chest_release(c); W.shake = Math.max(W.shake, 2); }
      if (t === 24) c.frame = 4;
      // mola: volta para o tamanho normal balancando
      c.sv += (1 - c.ys) * 0.35; c.sv *= 0.72; c.ys += c.sv; c.xs = 2 - c.ys;
      if (t > 50) { c.anim = 'open'; c.xs = c.ys = 1; c.frame = 4; }
    }
    return;
  }
  if (c.anim === 'open') { c.frame = 4; return; }
  // fechado: de vez em quando da um pulinho; com o jogador perto, a tampa espia (frame 1)
  if (c.mimic_awake) return;
  const p = W.player, near = p && !p.dead && point_distance(c.x, c.y, p.x, p.y) < 64;
  if (c.tease > 0) { c.tease--; c.frame = c.tease > 3 ? 1 : 0; } else c.frame = 0;
  c.sv += (1 - c.ys) * 0.3; c.sv *= 0.75; c.ys += c.sv; c.xs = 2 - c.ys;
  if (--c.idle_t <= 0) { c.idle_t = near ? irandom_range(50, 90) : irandom_range(150, 280); c.hop = 10; c.ys = 0.85; if (near) c.tease = 10; }
}
function chest_release(c) {
  const art = (c.is_mimic || random(1) < 0.12) ? artifact_roll(W.player) : ''; // mimico sempre larga artefato
  if (art) equip_create_pickup(c.x, c.y + 4, art);
  equip_create_pickup(c.x - (c.potion ? 10 : 0), c.y + 16, c.Loot);
  if (c.potion) equip_create_pickup(c.x + 12, c.y + 16, c.potion);
  for (let i = 0, n = irandom_range(2, 5); i < n; i++) pickup(c.x + random_range(-12, 12), c.y + 12 + random_range(-4, 8), 'coin');
  for (let i = 0; i < 14; i++) fx(c.x, c.y - 4, choose(C.yellow, C.white, C.orange), random_range(2, 4.5), 18, 1);
}
// qualquer ataque derrota o mimico: ele some e larga o premio que guardava
function chest_hit(c, dmg) {
  if (!c.mimic_awake || c.gone || c.anim === 'reveal' && c.at < 12) return;
  c.gone = true; W.shake = Math.max(W.shake, 4);
  for (let i = 0; i < 18; i++) fx(c.x, c.y, choose(C.red, rgb(170, 90, 60), C.white), random_range(1.5, 4), 20, 1);
  chest_release(c); game_toast('Mimic defeated!', C.lime);
}
function chest_step(c) {
  if (c.hit_flash_timer > 0) c.hit_flash_timer--; chest_anim(c); if (c.opened) return;
  const p = W.player.dead ? null : W.player;
  if (c.gone) return;
  if (c.mimic_awake) {
    // revelando: tampa levanta (0 -> 1 -> 2), morde forte (10) e comeca a mastigar
    if (c.anim === 'reveal') {
      const t = ++c.at; c.shake = t < 6 ? (t % 2 ? 1 : -1) : 0;
      if (t === 1) c.frame = 0; if (t === 6) { c.frame = 1; c.xs = 0.85; c.ys = 1.25; }
      if (t === 12) { c.frame = 2; c.xs = 1.25; c.ys = 0.8; game_toast('It is a MIMIC! Attack it!', C.red); W.shake = Math.max(W.shake, 5);
        if (p && point_distance(c.x, c.y, p.x, p.y) < 48) { p.invincible_timer = 0; player_take_damage(p, MIMIC_BITE, c.x, c.y, 1.2, null); } c.bite_cd = 50; }
      c.sv += (1 - c.ys) * 0.3; c.sv *= 0.75; c.ys += c.sv; c.xs = 2 - c.ys;
      if (t > 24) c.anim = 'mimic';
      return;
    }
    // acordado: mastiga (2-3), persegue com pulinhos e da +1 de dano a cada mordida ate ser derrotado
    c.chomp++; c.frame = 2 + Math.floor(c.chomp / 6) % 2;
    c.sv += (1 - c.ys) * 0.3; c.sv *= 0.75; c.ys += c.sv; c.xs = 2 - c.ys;
    if (c.bite_cd > 0) c.bite_cd--;
    if (!p) return;
    const d = point_direction(c.x, c.y, p.x, p.y), dist = point_distance(c.x, c.y, p.x, p.y + 7);
    if (--c.mimic_jump <= 0) { c.mimic_jump = 22; sfx('mimic_jump'); c.hop = 14; c.ys = 0.78; if (dist > 14) entity_move(c, lengthdir_x(Math.min(16, dist - 10), d), lengthdir_y(Math.min(16, dist - 10), d)); }
    if (dist < 22 && c.bite_cd <= 0) { c.bite_cd = 40; p.invincible_timer = 0; player_take_damage(p, MIMIC_CHEW, c.x, c.y, 0.3, null); for (let i = 0; i < 3; i++) fx(p.x, p.y + 6, C.red, random_range(1, 2), 10, 0.6); }
    return;
  }
  c.show_prompt = false;
  if (p && point_distance(c.x, c.y, p.x, p.y) < 28) { c.show_prompt = true; if (kp('e') || kp('t_use')) open_chest(c); }
}

// ---------------------------------------------------------------- pickups / fx / projeteis / flechas / portal
function pickup(x, y, type) { W.pickups.push({ x, y, type, bob: random(360), spawn_timer: 20, dead: false }); }
// MORTE: nuvem do artista (spr_part_death, 32x32, tamanho natural) que se espalha e some
function death_puff(x, y, n, spd) { for (let i = 0; i < n; i++) W.fx.push({ x: x + random_range(-4, 4), y: y + random_range(-4, 4), puff: true, spd: random_range(spd * 0.3, spd), dir: random(360), rot: irandom(3) * 90, life: 34, max: 34, alpha: 1, col: C.white }); }
function fx(x, y, col, spd, life, sc, dark = false) { W.fx.push({ x, y, col, spd, dir: random(360), life, alpha: 0.9, sc, dark }); } // dark = particula escura do artista
function pickups_step() {
  const p = W.player;
  for (const k of W.pickups) {
    k.bob += 6; if (k.spawn_timer > 0) k.spawn_timer--; if (p.dead) continue;
    // so puxa o item se der para pegar (antes o coracao ficava te seguindo com vida cheia)
    const can = k.type !== 'heart' || p.hp < p.max_health;
    const d = point_distance(k.x, k.y, p.x, p.y + 7);
    if (!can || k.spawn_timer > 0) continue;
    if (d < 48) { const a = point_direction(k.x, k.y, p.x, p.y + 7); k.x += lengthdir_x(2.5, a); k.y += lengthdir_y(2.5, a); }
    if (d < 10) {
      let col = rgb(102, 255, 160); // brilho verde da esmeralda
      sfx('item_pickup'); // som de pegar item
      if (k.type === 'coin') p.coins++; else { player_heal(p, 20); col = C.red; game_toast('+20 HP', C.red); }
      for (let i = 0; i < 5; i++) fx(k.x, k.y, col, random_range(1, 3), 15, 0.6); k.dead = true;
    }
  }
  for (const e of W.equips) {
    e.bob += 3; if (e.no_pickup_timer > 0) e.no_pickup_timer--; e.show_prompt = false; if (p.dead || e.dead) continue;
    const d = point_distance(e.x, e.y, p.x, p.y + 7);
    if (e.wait_leave) { if (d > 30) e.wait_leave = false; else continue; } // item jogado fora: so pega de novo depois de sair de perto
    const fits = e.equip_data.slot === -2 || e.equip_data.slot === 2 || (e.equip_data.slot >= 0 && !p.equipment[e.equip_data.slot]) || bag_has_space(p);
    if (!fits) { if (d < 24) e.show_prompt = true; continue; }
    if (e.no_pickup_timer <= 0 && d < 40) { const a = point_direction(e.x, e.y, p.x, p.y + 7); e.x += lengthdir_x(2, a); e.y += lengthdir_y(2, a); }
    if (e.no_pickup_timer <= 0 && d < 12) { if (give_item(p, e.equip_id)) { for (let i = 0; i < 6; i++) fx(e.x, e.y, equip_rarity_color(e.equip_data.rarity), random_range(1, 3), 15, 0.6); e.dead = true; } }
  }
  const s = W.ground_sword;
  if (s && !p.dead && point_distance(s.x, s.y, p.x, p.y + 7) < 16) { give_item(p, 'eq_sword_start'); W.ground_sword = null; }
}
const proj_hits_monster = (x, y, skip) => W.monsters.find(m => !m.dead && m !== skip && point_distance(m.x, m.y + 14 * m.ys, x, y) < (m.is_boss ? 46 : 18));
// ENERGIA: caixa do tamanho do sprite (meio lado 7,5; item grande 15) contra a caixa do jogador. Testa tambem o meio do caminho
const PROJ_HALF = 7.5;
function proj_touch_player(b, p, ox, oy) {
  const h = b.big ? PROJ_HALF * 2 : PROJ_HALF, [l, t, r, bt] = MASK.player;
  const hit = (x, y) => x + h > p.x + l && x - h < p.x + r && y + h > p.y + t && y - h < p.y + bt;
  return hit(b.x, b.y) || hit((b.x + ox) / 2, (b.y + oy) / 2);
}
function proj_reflect(b, p) {
  sfx('eater_ricochet'); // som de ricochete ao rebater qualquer tiro de inimigo
  b.parried = true; b.dir = (b.owner && !b.owner.dead) ? point_direction(b.x, b.y, b.owner.x, b.owner.y + 14 * b.owner.ys) : b.dir + 180;
  b.spd = Math.max(b.spd, 3) * 1.6; b.damage = b.damage * 2 + p.parry_damage_bonus; b.blend = PARRY_DIM; b.lifetime = Math.min(b.lifetime, 140); if (b.kind !== 'item') b.kind = 'shot';
  parry_burst(b.x, b.y, b.glow || C.lime); p.stamina = Math.min(p.stamina_max, p.stamina + 10); p.parry_timer = 0;
  if (p.perfect_parry_enabled && b.owner && !b.owner.dead && !b.owner.is_boss) b.damage = 9999;
  if (b.kind === 'item' && b.owner && b.owner.enemy_class === 'eater') { b.homing = true; b.lifetime = 300; b.spd = Math.max(b.spd, 4.5); }
}
function projs_step() {
  const p = W.player;
  for (const b of W.projs) {
    if (b.dead) continue;
    // item rebatido persegue o eater que cuspiu (atravessa paredes para sempre voltar)
    if (b.homing) { if (b.owner && !b.owner.dead && b.owner.hp > 0) b.dir = point_direction(b.x, b.y, b.owner.x, b.owner.y + 12); else b.homing = false; }
    const ox = b.x, oy = b.y; b.x += lengthdir_x(b.spd, b.dir); b.y += lengthdir_y(b.spd, b.dir); b.frame += 0.3;
    if (b.hit_cd > 0) b.hit_cd--;
    if (--b.lifetime <= 0) { b.dead = true; continue; }
    if (b.kind !== 'item' && ++b.trail >= 3) { b.trail = 0; W.fx.push({ x: b.x, y: b.y, trail: true, dir: b.dir, life: 8, alpha: 0.4, sc: 0.6, col: b.blend, spd: 0 }); }
    if (b.kind === 'bounce') { // quica nas paredes e bordas da sala
      const [x1, y1, x2, y2] = room_bounds(b.room, 18); const hx = place_meeting(b, b.x, oy) || b.x < x1 || b.x > x2, hy = place_meeting(b, ox, b.y) || b.y < y1 || b.y > y2 + 16;
      if (hx || hy) { b.x = ox; b.y = oy; let dx = lengthdir_x(1, b.dir), dy = lengthdir_y(1, b.dir); if (hx) dx = -dx; if (hy) dy = -dy; if (!hx && !hy) { dx = -dx; dy = -dy; } b.dir = point_direction(0, 0, dx, dy) + random_range(-6, 6); }
    } else if (!b.homing && place_meeting(b, b.x, b.y)) { b.dead = true; continue; }
    if (!b.parried && !p.dead && aegis_on(p) && point_distance(b.x, b.y, p.x, p.y + 4) < 22) { proj_reflect(b, p); continue; } // aegis rebate tudo
    if (!b.parried && !p.dead && b.hit_cd <= 0 && proj_touch_player(b, p, ox, oy)) {
      if (parry_tutorial_try(null, b)) break;
      if ((p.parry_timer > 0 && b.parryable) || (p.blocking && random(1) < p.reflect_chance)) { proj_reflect(b, p); continue; }
      player_take_damage(p, b.damage, b.x, b.y, 0.6, null);
      if (b.kind === 'bounce') { b.hit_cd = 40; continue; } // continua quicando e te acertando
      b.dead = true; continue;
    }
    if (!b.parried && !G.parry_learned && b.kind !== 'bounce' && point_distance(b.x, b.y, p.x, p.y + 7) < 26 && Math.abs(angle_difference(b.dir, point_direction(b.x, b.y, p.x, p.y + 7))) < 40) { if (parry_tutorial_try(null, b)) break; }
    if (b.parried) {
      const m = b.homing ? (point_distance(b.x, b.y, b.owner.x, b.owner.y + 12) < 14 ? b.owner : null) : proj_hits_monster(b.x, b.y);
      if (m) { monster_take_damage(m, m === b.owner && m.enemy_class === 'eater' ? m.hp : b.damage, b.x, b.y, 1, -1, true); if (m.enemy_class === 'eater') W.shake = 5; b.dead = true; }
    }
  }
  for (const a of W.arrows) {
    if (a.dead) continue;
    if (a.stuck) { a.stuck_timer--; a.alpha = clamp(a.stuck_timer / 30, 0, 1); if (a.stuck_timer <= 0) a.dead = true; continue; }
    if (--a.lifetime <= 0) { a.dead = true; continue; }
    if (a.burn && a.lifetime % 3 === 0) W.fx.push({ x: a.x - lengthdir_x(8, a.dir), y: a.y - lengthdir_y(8, a.dir), fire: true, col: C.white, spd: random_range(0.3, 0.8), dir: 90 + random_range(-30, 30), life: 16, alpha: 0.9, sc: 1 }); // rastro de fogo
    const st = Math.ceil(a.spd / 2), sx = lengthdir_x(a.spd, a.dir) / st, sy = lengthdir_y(a.spd, a.dir) / st;
    for (let i = 0; i < st; i++) {
      a.x += sx; a.y += sy;
      if (!G.in_shop) { const t = W.toras.find(t => a.x > t.x - 8 && a.x < t.x + 40 && a.y > t.y - 8 && a.y < t.y + 40); if (t) { tora_break(t); a.dead = true; break; } } // flecha quebra tora (alcance = voo da flecha)
      if (place_meeting(a, a.x, a.y)) { a.x -= sx; a.y -= sy; a.stuck = true; a.stuck_timer = 40; break; }
      const m = W.monsters.find(m => !m.dead && !a.hits.includes(m) && point_distance(m.x, m.y + 14 * m.ys, a.x, a.y) < (m.is_boss ? 42 : 13));
      if (m) {
        if (m.enemy_class === 'eater') { eater_immune_fx(m, a.x, a.y); a.dead = true; break; }
        if (monster_take_damage(m, a.damage, a.x - sx * 4, a.y - sy * 4, 0.6, -1)) sfx('arrow'); a.hits.push(m);
        if (a.burn && p.burn_damage > 0) { m.burn_damage = p.burn_damage * 3; m.burn_timer = p.burn_time; }
        if (p.lifesteal > 0) player_heal(p, a.damage * p.lifesteal * 0.5);
        if (!a.pierce) { a.dead = true; break; }
      }
      const c = W.chests.find(c => c.mimic_awake && !c.gone && Math.abs(c.x - a.x) < 9 && Math.abs(c.y - a.y) < 9);
      if (c) { chest_hit(c, a.damage); a.dead = true; break; }
      // flecha tambem rebate tiro inimigo
      const b = W.projs.find(b => !b.dead && !b.parried && point_distance(b.x, b.y, a.x, a.y) < 8);
      if (b) { b.dead = true; parry_burst(b.x, b.y); a.dead = true; break; }
    }
  }
  for (const f of W.fx) {
    if (f.ring) { f.r += 3; f.alpha *= 0.85; f.life--; }
    else if (f.puff) { f.x += lengthdir_x(f.spd, f.dir); f.y += lengthdir_y(f.spd, f.dir); f.spd *= 0.92; f.life--; f.alpha = Math.min(1, f.life / 14); }
    else if (f.trail) { f.life--; f.alpha *= 0.8; f.sc *= 0.92; } else { f.x += lengthdir_x(f.spd, f.dir); f.y += lengthdir_y(f.spd, f.dir); f.spd *= f.fire ? 0.97 : 0.88; f.alpha *= f.fire ? 0.95 : 0.9; f.life--; } // fogo some mais devagar
  }
  if (W.portal) {
    const o = W.portal; o.t++; if (o.active_delay > 0) o.active_delay--;
    else if (!p.dead && point_distance(o.x, o.y, p.x, p.y + 6) < 14) game_next_phase();
  }
}

// ---------------------------------------------------------------- controlador (obj_game_controller)
function controller_step() {
  G.run_frames++; if (G.banner_timer > 0) G.banner_timer--;
  const go = mouse.lp || kp('enter') || kp(' ') || kp('tap');
  if (G.state === 'dead') { G.state_timer++; if ((G.state_timer > 60 && go) || G.state_timer > 240) game_respawn_checkpoint(); return; }
  if (G.state === 'victory') { G.state_timer++; if (G.state_timer === 1) save_delete(); if (G.state_timer > 60 && go) { save_delete(); game_new_run(); scene = 'menu'; } return; }
  if (G.transicao || G.fase_limpa || G.in_shop) return;
  if (!W.monsters.length) {
    player_stats_save(W.player); G.fase_limpa = true;
    if (G.fase >= FASE_TOTAL) { G.state = 'victory'; G.state_timer = 0; }
    else {
      G.state = 'cleared';
      if (!W.portal_spawned) { const c = maze_cell_of(W.player.x, W.player.y); const o = { x: c[0] * ROOM_W + ROOM_W / 2, y: c[1] * ROOM_H + ROOM_H / 2, mask: MASK.chest, t: 0, active_delay: 45 }; entity_unstick(o); W.portal = o; W.portal_spawned = true; }
      game_banner('LEVEL CLEAR!', 'Enter the portal to continue', 180);
    }
  }
}

// ---------------------------------------------------------------- update
let scene = 'loading', now = 0;
function start_run() { game_new_run(); scene = 'game'; cards_open(); }

// ================================================================ MENU (logo, heroi, clipe borrado do chefe) + LIVRO (historia)
const menuVideo = Object.assign(document.createElement('video'), { src: 'assets/menu_bg.mp4?v=5', muted: true, loop: true, playsInline: true, autoplay: true });
menuVideo.setAttribute('playsinline', ''); menuVideo.muted = true;
const MENU_BTN = { x: GW / 2 - 90, y: 400, w: 180, h: 46 };
// 6 paginas: capa aberta (direita), 2 abertas (esq+dir), 2 abertas (esq+dir), ultima (esquerda)
const STORY = [
  'Long ago, the Outbreakers crossed the door between worlds.',
  'They burned our village and carried away everything we had.',
  'Homes, harvests, memories... only ash and silence remained. Now they march toward another village, hungry for more.',
  'But one survivor still holds his sword.',
  'Blow for blow, attack for attack, he will strike back.',
  'He will take back all that was stolen and seal the souls of the monsters. Only then will peace return to his village.',
];
// passo do livro -> quadro do sprite e texto de cada pagina (indice no STORY, -1 = sem pagina)
const BOOK_STEPS = [ { f: 0, l: -1, r: -1 }, { f: 1, l: -1, r: 0 }, { f: 2, l: 1, r: 2 }, { f: 3, l: 3, r: 4 }, { f: 4, l: 5, r: -1 }, { f: 0, l: -1, r: -1 } ];
const BOOK = { step: 0, t: 0, wig: 0, phase: 'read' }; // read (passos 0-5) -> spin (gira e cai) -> cartas
const bookCv = document.createElement('canvas'); bookCv.width = bookCv.height = 768; const bctx = bookCv.getContext('2d');
let TX = null; // contexto onde o texto PB desenha (livro = canvas proprio)
function pbtext(s, x, y, col, size = 20, align = 'left') { const c = TX || ctx; c.save(); c.font = `${size}px PB`; c.textAlign = align; c.textBaseline = 'top'; c.fillStyle = css(col); c.fillText(s, x, y); c.restore(); }
function pbwrap(s, x, y, w, col, size, lh) {
  ctx.font = `${size}px PB`; let line = '', yy = y;
  for (const word of s.split(' ')) { const t = line ? line + ' ' + word : word; if (ctx.measureText(t).width > w && line) { pbtext(line, x, yy, col, size); line = word; yy += lh; } else line = t; }
  if (line) pbtext(line, x, yy, col, size);
}
function pb_lines(s, w, size) { ctx.font = `${size}px PB`; const out = []; let line = ''; for (const word of s.split(' ')) { const t = line ? line + ' ' + word : word; if (ctx.measureText(t).width > w && line) { out.push(line); line = word; } else line = t; } if (line) out.push(line); return out; }
function book_page_text(s, x1, x2, y1, y2, col) {
  const pad = 16, w = x2 - x1 - pad * 2, hmax = y2 - y1 - pad * 2; let size = 22, L;
  for (; size >= 10; size--) { L = pb_lines(s, w, size); ctx.font = `${size}px PB`; if (L.length * size * 1.35 <= hmax && L.every(l => ctx.measureText(l).width <= w)) break; }
  const lh = Math.round(size * 1.35), y0 = y1 + pad + (hmax - L.length * lh) / 2;
  L.forEach((l, i) => pbtext(l, (x1 + x2) / 2, y0 + i * lh, col, size, 'center'));
}
const in_btn = () => mouse.gx >= MENU_BTN.x && mouse.gx <= MENU_BTN.x + MENU_BTN.w && mouse.gy >= MENU_BTN.y && mouse.gy <= MENU_BTN.y + MENU_BTN.h;
// MENU: sem save = clique em qualquer lugar. Com save = CONTINUE / NEW GAME
let menuLevels = false, menuHasSave = null;
const MENU_CONT = [GW / 2 - 110, 376, 220, 40], MENU_NEW = [GW / 2 - 110, 424, 220, 40], MENU_LV = [GW - 104, GH - 34, 92, 24];
const menu_lv_rect = i => [GW / 2 - 5 * 58 / 2 + (i % 5) * 58 + 4, 150 + Math.floor(i / 5) * 58, 50, 50];
function menu_new_game() { save_delete(); menuHasSave = null; sfx('start'); scene = 'book'; Object.assign(BOOK, { step: 0, t: 0, wig: 0, phase: 'read' }); }
function menu_update() {
  if (menuVideo.paused) menuVideo.play().catch(() => { });
  if (menuHasSave === null) menuHasSave = !!save_read();
  const click = uiClick();
  if (menuLevels) {
    if (kp('escape')) { menuLevels = false; return; }
    if (!click) return;
    for (let i = 0; i < FASE_TOTAL; i++) if (inside(menu_lv_rect(i), mouse.gx, mouse.gy)) { menuLevels = false; menuVideo.pause(); sfx('start'); menuHasSave = null; start_at_level(i + 1); return; }
    menuLevels = false; return;
  }
  if (menuHasSave) {
    if ((click && inside(MENU_CONT, mouse.gx, mouse.gy)) || kp('enter') || kp(' ')) { sfx('start'); menuVideo.pause(); menuHasSave = null; save_continue(); return; }
    if (click && inside(MENU_NEW, mouse.gx, mouse.gy)) menu_new_game();
    return;
  }
  if (click || kp('enter') || kp(' ')) menu_new_game();
}
function menu_option(r, label) { // caixa com a fonte padrao
  const hov = inside(r, mouse.gx, mouse.gy);
  ctx.fillStyle = hov ? '#4a4070' : '#2e2848'; ctx.fillRect(r[0], r[1], r[2], r[3]);
  ctx.strokeStyle = '#8a80b0'; ctx.lineWidth = 2; ctx.strokeRect(r[0] + 1, r[1] + 1, r[2] - 2, r[3] - 2);
  text(label, r[0] + r[2] / 2, r[1] + r[3] / 2 - 15, hov ? rgb(255, 228, 120) : C.white, 2, 'center');
}
function book_update() {
  const B = BOOK; B.t++; if (B.wig > 0) B.wig--;
  const click = uiClick() || kp('enter') || kp(' ');
  if (B.phase === 'read') {
    if (B.step < 5 && click && B.t > 6) { B.step++; B.t = 0; B.wig = 14; sfx('pageflip'); }
    else if (B.step === 5 && B.t > 30) { B.phase = 'spin'; B.t = 0; } // fechado: espera um pouco e gira
  } else if (B.phase === 'spin' && B.t > 56) { menuVideo.pause(); start_run(); }
}
function menu_draw() {
  ctx.imageSmoothingEnabled = true;
  if (menuVideo.readyState >= 2) { const vw = menuVideo.videoWidth, vh = menuVideo.videoHeight, k = Math.max(GW / vw, GH / vh); ctx.drawImage(menuVideo, (GW - vw * k) / 2, (GH - vh * k) / 2, vw * k, vh * k); }
  ctx.fillStyle = 'rgba(8,4,16,.15)'; ctx.fillRect(0, 0, GW, GH);
  dark_menu_bg(0.3); // ruido distorcido atras do personagem
  // heroi 2x (escala inteira, sem mixel), com os pes no chao do menu; titulo menor por cima
  const H = SPR.spr_menu_hero; ctx.imageSmoothingEnabled = false; ctx.drawImage(IMG.spr_menu_hero[0], GW / 2 - H.w, GH - H.h * 2, H.w * 2, H.h * 2);
  ctx.imageSmoothingEnabled = true; const ls = 0.42, L = SPR.spr_logo; ctx.drawImage(IMG.spr_logo[0], GW / 2 - L.w * ls / 2, 12 + Math.sin(now / 700) * 2, L.w * ls, L.h * ls);
  ctx.imageSmoothingEnabled = false;
  const al = 0.6 + 0.4 * Math.sin(now / 300);
  if (menuHasSave) { menu_option(MENU_CONT, 'CONTINUE'); menu_option(MENU_NEW, 'NEW GAME'); }
  else {
  // sem botao: clique em qualquer lugar (TerrabloX, piscando de leve)
  { ctx.save(); ctx.globalAlpha = al; ctx.font = '32px T'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.fillStyle = '#000'; ctx.fillText(usingTouch ? 'TAP ANYWHERE TO PLAY' : 'CLICK ANYWHERE TO PLAY', GW / 2 + 3, 423 + 3); ctx.fillStyle = '#fff'; ctx.fillText(usingTouch ? 'TAP ANYWHERE TO PLAY' : 'CLICK ANYWHERE TO PLAY', GW / 2, 423); ctx.restore(); }
  }

}
// livro + texto montados juntos num canvas proprio: o texto fica preso na pagina e mexe junto
function book_render(st) {
  // desenha direto na tela (com a mesma rotacao/escala do livro): texto na resolucao real, sem pixelar
  const K6 = 6, c = 384; ctx.imageSmoothingEnabled = false;
  ctx.drawImage(IMG.spr_book[st.f], 0, 0, 768, 768);
  const ink = rgb(70, 30, 45);
  // paginas do sprite: esquerda x 32-62, direita x 65-93, y 33-92 (em pixels do livro)
  if (st.l >= 0) { book_page_text(STORY[st.l], c + (32 - 64) * K6, c + (63 - 64) * K6, c + (32 - 64) * K6, c + (88 - 64) * K6, ink); pbtext(String(st.l + 1), c + (34 - 64) * K6, c + (87 - 64) * K6, ink, 14, 'left'); }
  if (st.r >= 0) { book_page_text(STORY[st.r], c + (65 - 64) * K6, c + (94 - 64) * K6, c + (32 - 64) * K6, c + (88 - 64) * K6, ink); pbtext(String(st.r + 1), c + (91 - 64) * K6, c + (87 - 64) * K6, ink, 14, 'right'); }
  TX = null;
}
function book_draw() {
  const B = BOOK; ctx.fillStyle = '#000'; ctx.fillRect(0, 0, GW, GH);
  let rot = 0, sc = 1, dy = 0;
  if (B.wig > 0) { const k = B.wig / 14; rot = Math.sin(B.wig * 0.9) * 0.05 * k; sc = 1 + 0.03 * k; } // mexe um pouco ao virar
  if (B.phase === 'spin') { const k = B.t / 56; rot = k * k * Math.PI * 3; dy = k * k * (GH + 260); sc = 1 - 0.35 * k; } // gira e cai
  ctx.save(); ctx.translate(GW / 2, GH / 2 - 6 + dy); ctx.rotate(rot); ctx.scale(sc, sc); ctx.translate(-384, -384); book_render(BOOK_STEPS[B.step]); ctx.restore();
  if (B.phase === 'read' && B.step < 5) { ctx.save(); ctx.font = '16px T'; ctx.textAlign = 'center'; ctx.textBaseline = 'top'; ctx.fillStyle = css(rgb(150, 140, 160)); ctx.fillText(usingTouch ? 'tap to continue' : 'click to continue', GW / 2, GH - 28); ctx.restore(); }
}
// =====================================================
// MUSICA: floresta (grama), lost woods (neve), remix (fase 20, Aztrio), batalha (sala com monstros)
// Cada faixa pausa no lugar e volta de onde parou (a batalha continua contando de onde estava)
// =====================================================
const MUS = {}; let mus_muted = false, mus_battle = false, mus_calm = 0, mus_end_wait = false, mus_last_pos = 0;
for (const k of ['forest', 'snow', 'epic', 'battle', 'snowbattle', 'menu']) { const a = new Audio('assets/mus_' + (k === 'epic' ? 'remix' : k) + '.mp3'); a.loop = true; a.preload = 'auto'; a.volume = 0; MUS[k] = { a, g: 0 }; }
function music_target() {
  if (scene === 'menu' || scene === 'book') return 'menu'; // musica do menu ate as cartas
  if (scene !== 'game') return null;
  if (G.state === 'victory') return null;
  if (!G.in_shop && fase_is_boss(G.fase)) return 'epic';
  if (!W) return 'forest'; // tela de cartas antes da primeira fase: ainda nao tem mundo
  const p = W.player;
  if (p && !p.dead && !G.in_shop) {
    const c = maze_cell_of(p.x, p.y);
    const fight = W.monsters.some(m => !m.dead && m.home_cell && m.home_cell[0] === c[0] && m.home_cell[1] === c[1]);
    // COMBATE: a musica de batalha toca ate o fim. So volta para a floresta depois de
    // ~1 loop inteiro da batalha sem luta, e mesmo assim espera o loop terminar.
    const snow = W.theme === 'tilesnow', bk = snow ? 'snowbattle' : 'battle'; // neve: versao com bateria
    const a = MUS[bk].a, loop = (a.duration || 101) * 60;
    if (fight) { mus_battle = true; mus_calm = 0; mus_end_wait = false; }
    else if (mus_battle) {
      mus_calm++;
      if (mus_calm >= loop) mus_end_wait = true;
      if (mus_end_wait && a.currentTime < mus_last_pos - 1) { mus_battle = false; mus_end_wait = false; } // o loop acabou (voltou ao comeco)
    }
    mus_last_pos = a.currentTime;
    if (mus_battle) return bk;
  } else if (G.in_shop) { mus_battle = false; mus_end_wait = false; }
  return W && W.theme === 'tilesnow' ? 'snow' : 'forest';
}
function music_update() {
  const t = mus_muted ? null : music_target();
  for (const k in MUS) {
    const m = MUS[k], want = k === t ? 1 : 0;
    m.g += clamp(want - m.g, -1 / 40, 1 / 40); // fade de ~0.7s
    if (want && m.a.paused) {
      // neve com e sem bateria tem o mesmo tamanho: troca no mesmo segundo (fica no ritmo)
      const pair = { snow: 'snowbattle', snowbattle: 'snow' }[k];
      if (pair && !MUS[pair].a.paused) try { m.a.currentTime = MUS[pair].a.currentTime; } catch (e) { }
      m.a.play().catch(() => {});
    }
    if (!want && m.g <= 0 && !m.a.paused) m.a.pause(); // pausa guarda o segundo onde parou
    m.a.volume = clamp(m.g, 0, 1) * 0.6;
  }
}
// EFEITOS SONOROS (wav 16 bits), tom aleatorio entre 0.9 e 1.1
let sfx_ctx = null; const SFX = {}, sfx_last = {};
try { sfx_ctx = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { }
for (const k of ['chest_open', 'arrow', 'sword1', 'start', 'enemy_damage', 'pageflip', 'mimic_jump', 'mimic_reveal', 'eater_ricochet', 'item_pickup', 'card_pick', 'enemy_shot'])
  fetch('assets/snd_' + k + '.wav').then(r => r.arrayBuffer()).then(b => sfx_ctx.decodeAudioData(b)).then(d => SFX[k] = d).catch(() => { });
function sfx(k, vol = 1) {
  if (!sfx_ctx || !SFX[k]) return;
  if (sfx_last[k] && now - sfx_last[k] < 50) return; // nao empilha o mesmo som no mesmo instante
  sfx_last[k] = now;
  if (sfx_ctx.state === 'suspended') sfx_ctx.resume();
  const s = sfx_ctx.createBufferSource(); s.buffer = SFX[k]; s.playbackRate.value = random_range(0.9, 1.1);
  const g = sfx_ctx.createGain(); g.gain.value = vol; s.connect(g); g.connect(sfx_ctx.destination); s.start();
}
const sfx_chest = () => sfx('chest_open');
function update() {
  now += 1000 / 60;
  music_update();
  if (kp('m')) { mus_muted = !mus_muted; game_toast(mus_muted ? 'Music off' : 'Music on', C.ltgray); }
  if (scene === 'menu') { menu_update(); return; }
  if (scene === 'book') { book_update(); return; }
  if (scene !== 'game') return;
  if (G.state === 'cards') { cards_step(); return; }
  if (G.tut) { parry_tutorial_step(); return; }
  if (G.inv_open) { inv_step(); return; }
  if ((kp('tab') || kp('i') || kp('t_inv')) && G.state !== 'dead' && G.state !== 'victory') { G.inv_open = true; invSel = null; return; }
  const frozen = G.state === 'dead' || G.state === 'victory';
  player_step(W.player);
  if (!frozen) { for (const m of W.monsters) { monster_step(m); if (G.tut) break; } for (const c of W.chests) chest_step(c); pickups_step(); shop_step(); projs_step(); }
  W.monsters = W.monsters.filter(m => !m.dead); W.pickups = W.pickups.filter(k => !k.dead); W.equips = W.equips.filter(e => !e.dead);
  W.projs = W.projs.filter(b => !b.dead); W.arrows = W.arrows.filter(a => !a.dead); W.fx = W.fx.filter(f => f.life > 0);
  for (const s of W.shadows) s.alpha += (s.myalpha - s.alpha) / 16;
  if (!frozen) dark_update();
  const cam = W.cam, p = W.player;
  // camera segue o jogador, mas sem mostrar alem da sala atual (a sala nao cabe inteira na tela)
  const cc = maze_cell_of(p.x, p.y), f = { x: clamp(p.x, cc[0] * ROOM_W + CAM_W / 2, (cc[0] + 1) * ROOM_W - CAM_W / 2), y: clamp(p.y, cc[1] * ROOM_H + CAM_H / 2, (cc[1] + 1) * ROOM_H - CAM_H / 2) };
  const dd = clamp(point_distance(f.x, f.y, mouse.x, mouse.y) / 4, 0, 16), dr = point_direction(f.x, f.y, mouse.x, mouse.y);
  cam.dist += ((usingTouch ? 0 : dd) - cam.dist) / 12;
  cam.x += (f.x + lengthdir_x(cam.dist, dr) - cam.x) / 12; cam.y += (f.y + lengthdir_y(cam.dist, dr) - cam.y) / 12;
  if (W.shake > 0) W.shake *= 0.8; if (W.shake < 0.3) W.shake = 0; if (W.flash > 0) W.flash--;
  const kc_ = maze_cell_of(p.x, p.y); W.known[kc_[1]][kc_[0]] = 1;
  if (G.state === 'cards') return;
  controller_step();
}

// ---------------------------------------------------------------- draw
function draw_player_and_weapon(p) {
  // Copia exata do obj_hands (Step_2) + obj_weapon (Step_2) + escudo (obj_player Draw End)
  if (!p.visible) return;
  const w = equip_get(p.equipment[0]), sh = equip_get(p.equipment[1]);
  // --- obj_hands: balanco ao andar
  const walking = keys['w'] || keys['a'] || keys['s'] || keys['d'] || (usingTouch && (Math.abs(p.xspd) + Math.abs(p.yspd) > 0.2));
  if (!game_paused()) {
    // acompanha o ciclo do corpo: sobe nos quadros intermediarios, volta nos normais (troca a cada 0,5s)
    if (walking) p.hand_bob = p.walk_up ? -1 : 0;
    else { p.hand_bob_timer = 0; p.hand_bob = 0; }
  }
  const bob = p.hand_bob || 0, PD = 0, items = [];
  const side_walk = p.look_right || p.look_left;
  const hands = [{ side: -1, ox: -6 }, { side: 1, ox: 5 }];
  for (const h of hands) {
    if (p.attacking) {
      const pr = clamp(p.attack_progress / p.attack_duration, 0, 1), ang = p.attack_start_angle - 180 * pr;
      const ax = p.x + lengthdir_x(p.attack_radius, ang), ay = p.y + lengthdir_y(p.attack_radius, ang);
      items.push({ d: PD - 2, o: 1, f: () => draw_sprite_ext('spr_hands', 0, Math.round(ax + lengthdir_x(2 * h.side, ang + 90)), Math.round(ay + lengthdir_y(2 * h.side, ang + 90)), 1, 1, ang - 90, C.white, 1) });
    } else {
      if (side_walk && h.side !== 1) continue;
      const hx = side_walk ? p.x : p.x + h.ox, hy = p.y + 7 + (p.attacking ? 0 : bob);
      items.push({ d: PD - 2, o: 1, f: () => draw_sprite_ext('spr_hands', 0, Math.round(hx), Math.round(hy), 1, 1, 0, C.white, 1) });
    }
  }
  // --- obj_weapon
  if (w) {
    let wx = p.x + 5, wy = p.y + 7 + bob, wa = 0, wd = PD;
    if (p.facing_side !== 0) wx = p.x;
    if (p.attacking) {
      const pr = clamp(p.attack_progress / p.attack_duration, 0, 1), ang = p.attack_start_angle - 180 * pr;
      wx = p.x + lengthdir_x(p.attack_radius, ang); wy = p.y + lengthdir_y(p.attack_radius, ang); wa = ang; wd = PD - 2;
    } else {
      wa = p.facing_dir;
      if (p.look_left) { wx -= 2; wy += 1; wd = PD - 3; }
      else if (p.look_right) { wx += 2; wy -= 2; wd = PD + 1; }
      else if (p.look_down) { wx += 2; wy += 1; wd = PD - 3; }
      else if (p.look_up) { wx -= 12; wy -= 1; wd = PD + 1; }
    }
    if (w.wtype === 'bow' && p.bow_kick > 0) { wx -= lengthdir_x(p.bow_kick * 0.5, p.facing_dir); wy -= lengthdir_y(p.bow_kick * 0.5, p.facing_dir); }
    if (p.blocking && !p.attacking) { const sp = hand_shield_side_pos(p); wx = sp[0]; wy = sp[1]; wa = 270; wd = PD - 3; }
    items.push({ d: wd, o: 0, f: () => draw_sprite_ext(w.held, held_frame_now(w), Math.round(wx), Math.round(wy), 1, 1, wa, C.white, 1) });
  }
  pshadow(p.x, p.y + 12, 6, 1.5, 0.3 * p.alpha); // sombra do jogador
  items.push({ d: PD, o: 0, f: () => draw_sprite_ext(p.sprite, p.frame, p.x, p.y, p.xs, 1, 0, p.blend, p.alpha) });
  items.sort((a, b) => (b.d - a.d) || (a.o - b.o));
  for (const it of items) it.f();
  // --- escudo: Draw End (por cima de tudo). Defendendo: troca de lugar com a espada
  if (sh && sh.special === 'aegis') p._shield_draw = () => { // AEGIS: gira em volta do jogador enquanto ativo
    if (!aegis_on(p)) return;
    const left = AEGIS_ON - p.aegis_t; if (left < 60 && Math.floor(now / 80) % 2) return; // pisca no ultimo segundo
    const a = now / 5; draw_sprite_ext('spr_shield_magic', held_frame_now(sh), Math.round(p.x + lengthdir_x(18, a)), Math.round(p.y + 4 + lengthdir_y(14, a)), 1, 1, 0, C.white, p.alpha);
  };
  else if (sh) p._shield_draw = () => { const pos = p.blocking ? hand_weapon_pos(p) : hand_shield_side_pos(p); draw_sprite_ext(sh.held, sh.held_frame, Math.round(pos[0]), Math.round(pos[1]), (p.look_left && !p.blocking) ? -1 : 1, 1, 0, C.white, p.alpha); };
  else p._shield_draw = null;
}
function hand_weapon_pos(p) {
  let x = p.x + 5, y = p.y + 7 + (p.hand_bob || 0);
  if (p.facing_side !== 0) x = p.x;
  if (p.look_left) { x -= 2; y += 1; } else if (p.look_right) { x += 2; y -= 2; } else if (p.look_down) { x += 2; y += 1; } else if (p.look_up) { x -= 12; y -= 1; }
  return [x, y];
}
function hand_shield_side_pos(p) {
  const bob = p.hand_bob || 0; let x = p.x - 7, y = p.y + 9 + bob;
  if (p.look_left) x = p.x + 5; else if (p.look_right) x = p.x - 5; else if (p.look_up) { x = p.x + 7; y = p.y + 8 + bob; }
  return [x, y];
}
let VX = 0, VY = 0;
function draw_world() {
  const cam = W.cam; let vx = Math.round(cam.x - CAM_W / 2), vy = Math.round(cam.y - CAM_H / 2);
  if (W.shake) { vx += Math.round(random_range(-W.shake, W.shake)); vy += Math.round(random_range(-W.shake, W.shake)); }
  VX = vx; VY = vy;
  mouse.x = vx + mouse.gx / S; mouse.y = vy + mouse.gy / S;
  ctx.save(); ctx.scale(S, S); ctx.translate(-vx, -vy);
  ctx.drawImage(worldCanvas, vx, vy, CAM_W, CAM_H, vx, vy, CAM_W, CAM_H);
  if (W.portal) {
    // PORTAL: 9 quadros, 0,1s cada, em loop. Surge crescendo de baixo para cima
    const o = W.portal, g = Math.min(1, o.t / 30);
    if (g > 0) pshadow(o.x, o.y + 18, 12 * g, 2, 0.3);
    if (g > 0) draw_sprite_ext('spr_portal', Math.floor(now / 100) % 9, Math.round(o.x), Math.round(o.y + 19 * (1 - g)), 1, g, 0, C.white, 1);
    if (o.active_delay <= 0) wtext(o.label || 'NEXT LEVEL', o.x, o.y - 34, C.white);
  }
  if (W.vendor) {
    const v = W.vendor;
    wtext(W.shop.every(s => s.sold) ? 'Come back soon!' : 'Welcome! Pick something.', v.x, v.y - 36, C.purple);
  }
  for (const s of W.shop) if (!s.sold) {
    const yy = Math.round(s.y - 6 + Math.sin(now / 300 + s.x) * 1.5); const d = equip_get(s.id);
    ctx.fillStyle = css(equip_rarity_color(d.rarity), 0.25); circle(s.x, yy, 9);
    pshadow(s.x, s.y + 4, 5, 1, 0.3); icon_draw(s.id, s.x, yy, 1);
    // preco com a esmeralda (moeda) do lado
    { const pw = String(s.price).length * 4; draw_sprite_ext('spr_icons', 27, Math.round(s.x - pw - 3), Math.round(s.y + 34), 0.5, 0.5); wtext(s.price + '', s.x + 4, s.y + 30, W.player.coins >= s.price ? C.lime : C.red); }
    if (s.prompt) { wtext(d.name, s.x, yy - 40, equip_rarity_color(d.rarity)); wtext(d.description, s.x, yy - 26, C.white); wtext((usingTouch ? '[E]' : '[E]') + ' buy', s.x, yy - 12 - 0, C.yellow); }
  }
  draw_entities(cam);
  if (W.dark_k > 0.01) dark_draw(vx, vy);
  if (W.player._shield_draw && !W.player.dead && !(W.dark_k > 0.01)) W.player._shield_draw();
  ctx.restore();
  for (const [s, x, y, col] of worldTexts) stext(s, (x - vx) * S, (y - vy) * S, col, 1, 'center');
  worldTexts = [];
  if (W.flash) { ctx.fillStyle = `rgba(200,255,200,${W.flash / 20})`; ctx.fillRect(0, 0, GW, GH); }
}
// entidades do mundo (tambem usado pela passada da escuridao, que so quer os personagens)
function draw_entities(cam) {
  for (const c of W.chests) {
    if (c.gone) continue;
    // brilho saindo do bau aberto
    if (c.glow > 0 && !DARKPASS) { const a = c.glow / 50; ctx.save(); ctx.globalCompositeOperation = 'lighter'; ctx.fillStyle = css(rgb(255, 210, 120), 0.35 * a); ctx.beginPath(); ctx.moveTo(c.x - 5, c.y - 2); ctx.lineTo(c.x + 5, c.y - 2); ctx.lineTo(c.x + 12, c.y - 30 * a - 8); ctx.lineTo(c.x - 12, c.y - 30 * a - 8); ctx.fill(); ctx.fillStyle = css(rgb(255, 230, 160), 0.3 * a); circle(c.x, c.y - 3, 9 * a + 3); ctx.restore(); }
    const hy = c.hop > 0 ? -Math.sin(c.hop / (c.mimic_awake ? 14 : 10) * Math.PI) * (c.mimic_awake ? 10 : 2) : 0;
    pshadow(c.x, c.y + 8, 8 + hy * 0.2, 2, 0.3);
    // achata/estica preso ao chao (base do sprite fica parada)
    draw_sprite_ext(c.mimic_awake ? 'spr_mimic' : 'spr_chest', c.frame, Math.round(c.x + c.shake), Math.round(c.y + 8 - 8 * c.ys + hy), c.xs, c.ys, 0, c.hit_flash_timer > 0 ? C.white : (c.blend || c.tint), 1);
    if (c.show_prompt && !c.opened && !c.mimic_awake) wtext('[E] open', c.x, c.y - 24, C.white);
  }
  for (const k of W.pickups) {
    const yy = Math.round(k.y + dsin(k.bob) * 1.5);
    pshadow(k.x, k.y + 5, 3, 1, 0.3);
    if (k.type === 'coin') draw_sprite_ext('spr_icons', 27, Math.round(k.x), yy, 0.5, 0.5); // diamante no tamanho do desenho (8x8)
    else draw_sprite_ext('spr_icons', 26, Math.round(k.x), yy, 0.5, 0.5); // coracao no tamanho do desenho (8x8)
  }
  for (const e of W.equips) {
    const yy = Math.round(e.y + dsin(e.bob) * 2), col = equip_rarity_color(e.equip_data.rarity);
    pshadow(e.x, e.y + 9, 5, 1, 0.3);
    if (!DARKPASS) { ctx.fillStyle = css(col, 0.22 + 0.08 * dsin(e.bob * 2)); circle(e.x, yy, 10); }
    icon_draw(e.equip_id, e.x, yy, 1);
    if (e.show_prompt) wtext('Bag full (TAB)', e.x, yy - 24, C.red);
  }
  if (W.ground_sword) pshadow(W.ground_sword.x, W.ground_sword.y + 7, 6, 1, 0.3);
  if (W.ground_sword) draw_sprite_ext('spr_swords', 5, Math.round(W.ground_sword.x), Math.round(W.ground_sword.y), 1, 1);
  for (const m of W.monsters) monster_draw(m);
  for (const b of W.projs) pshadow(b.x, b.y + 9, b.big ? 6 : 3, 1, 0.22); // sombra dos tiros no chao
  for (const b of W.projs) {
    if (b.kind === 'item') { // item cuspido: icone reto (sem girar) com brilho
      const sc = b.big ? 2 : 1; if (!DARKPASS) { ctx.fillStyle = css(b.parried ? merge_color(b.glow, C.black, 0.35) : b.glow, 0.35); circle(b.x, b.y, 7 * sc); }
      draw_sprite_ext('spr_icons', b.icon, Math.round(b.x), Math.round(b.y + Math.sin(b.frame) * 1), icon_sc(b.icon, 1), icon_sc(b.icon, 1), (Math.floor(now / 200) % 4) * 90, b.parried ? PARRY_DIM : C.white, 1);
    }
    else draw_sprite_ext(b.gray !== undefined ? 'spr_orb_gray' : 'spr_icons', b.gray !== undefined ? b.gray : b.icon, Math.round(b.x), Math.round(b.y + Math.sin(b.frame) * 1), 1, 1, (Math.floor(now / 200) % 4) * 90, b.parried ? PARRY_DIM : C.white, 1); // chefe: preto e branco; rebatido: levemente escuro. energia colorida: gira 90 graus a cada 0,2s (todos juntos)
  }
  const tree_draw = () => { const t = W.tree; draw_sprite_ext('spr_xmas_tree', 0, Math.round(t.x), Math.round(t.y), 1, 1); };
  if (W.tree && W.tree.y <= W.player.y + 12) tree_draw(); // jogador na frente da arvore
  draw_player_and_weapon(W.player);
  if (W.tree && W.tree.y > W.player.y + 12) tree_draw(); // jogador atras da arvore
  for (const a of W.arrows) {
    draw_sprite_ext('spr_arrow', 0, Math.round(a.x), Math.round(a.y), 1, 1, a.dir, C.white, a.alpha); // arte do artista, ponta na origem
  }
  for (const f of W.fx) {
    if (f.ring) { if (DARKPASS) continue; ctx.strokeStyle = css(f.col, f.alpha); ctx.lineWidth = 2; circle(f.x, f.y, f.r, true); }
    else if (f.puff) draw_sprite_ext('spr_part_death', 0, Math.round(f.x), Math.round(f.y), 1, 1, f.rot, C.white, f.alpha);
    else if (f.trail) draw_sprite_ext('spr_slash', 0, f.x, f.y, f.sc, f.sc, f.dir, f.col, f.alpha); else if (f.fire) draw_sprite_ext('spr_part_fire', 0, Math.round(f.x), Math.round(f.y), 1, 1, 0, C.white, f.alpha); else if (f.dark) draw_sprite_ext('spr_part_dust', 0, Math.round(f.x), Math.round(f.y), 1, 1, 0, C.white, f.alpha); else draw_sprite_ext('spr_part_spark', 0, Math.round(f.x), Math.round(f.y), 1, 1, 0, f.col, f.alpha); // particulas do artista, tamanho natural
  }
  if (DARKPASS) { if (W.player._shield_draw && !W.player.dead) W.player._shield_draw(); return; }
  for (const s of W.shadows) {
    // so pula sombras fora da tela (usa o tamanho da sala dobrada; antes cortava a sala vizinha cedo demais)
    if (Math.abs(s.x - cam.x) > CAM_W / 2 + ROOM_W / 2 + 8 || Math.abs(s.y - cam.y) > CAM_H / 2 + ROOM_H / 2 + 8) continue;
    // a sombra passa 2px da borda da sala para nao sobrar fio claro na emenda com a sala vizinha
    const ox_ = ROOM_SCALE * (1 + 4 / 352), oy_ = ROOM_SCALE * (1 + 4 / 256), sm = ctx.imageSmoothingEnabled; ctx.imageSmoothingEnabled = false;
    draw_sprite_ext('spr_roomshadow', 1, s.x, s.y, ox_, oy_, 0, C.black, 1);
    draw_sprite_ext('spr_roomshadow', 0, s.x, s.y, ox_, oy_, 0, C.white, s.alpha);
    ctx.imageSmoothingEnabled = sm;
  }
}

// ---------------------------------------------------------------- ESCURIDAO DO CHEFE
// Igual ao shader do artista: tudo escuro, o tile de ruido distorcido toma a sala e
// so aparece o contorno dos personagens. Tolerancia da borda maior: pixels escuros
// (contorno do desenho) e a beira da silhueta viram contorno.
let DARKPASS = false;
const DARK = { cv: null, x: null, tile: null, mx: null };
const DARK_DUR = 360, DARK_FADE = 15, DARK_TOL = 70, DARK_TILE = 0.9; // ruido = quadro 2 do tileset (16x16), repetido colado
function dark_tile() {
  if (DARK.tile) return DARK.tile;
  const im = IMG.spr_dark_noise[0], c = document.createElement('canvas'); c.width = im.width; c.height = im.height;
  const x = c.getContext('2d'); x.drawImage(im, 0, 0); return (DARK.tile = { w: c.width, h: c.height, d: x.getImageData(0, 0, c.width, c.height).data });
}
// distorcao animada (mesma formula do shader; separavel: parte por linha + parte por coluna)
function dark_warp(w, h, t) {
  const ax = new Float32Array(h), bx = new Float32Array(w), cy = new Float32Array(w), dy = new Float32Array(h);
  for (let y = 0; y < h; y++) { const v = y / h; ax[y] = (Math.sin(v * 18 + t * 0.8) * 0.025 + Math.sin(v * 37 - t * 0.55) * 0.012) * w; dy[y] = Math.sin(v * 14 + t * 0.35) * 0.018 * h; }
  for (let x = 0; x < w; x++) { const u = x / w; bx[x] = Math.cos(u * 13 + t * 0.4) * 0.018 * w; cy[x] = (Math.cos(u * 17 + t * 0.7) * 0.025 + Math.sin(u * 31 - t * 0.5) * 0.012) * h; }
  return { ax, bx, cy, dy };
}
function dark_update() {
  const boss = W.monsters.find(m => m.is_boss && !m.dead && m.hp > 0 && (m.fade === undefined || m.fade > 0.5));
  if (boss && !G.in_shop) {
    if (W.dark_cd === undefined) W.dark_cd = 420;
    if (W.dark_t > 0) W.dark_t--; else if (--W.dark_cd <= 0) { W.dark_t = DARK_DUR; W.dark_cd = irandom_range(900, 1400); W.shake = Math.max(W.shake, 4); }
  } else W.dark_t = 0;
  W.dark_k = (W.dark_k || 0) + ((W.dark_t > 0 ? 1 : 0) - (W.dark_k || 0)) / DARK_FADE;
  if (W.dark_k < 0.005) W.dark_k = 0;
}
function dark_draw(vx, vy) {
  const w = CAM_W, h = CAM_H;
  if (!DARK.cv) { DARK.cv = document.createElement('canvas'); DARK.cv.width = w; DARK.cv.height = h; DARK.x = DARK.cv.getContext('2d', { willReadFrequently: true }); }
  const main = ctx, X = DARK.x; X.setTransform(1, 0, 0, 1, 0, 0); X.clearRect(0, 0, w, h); X.imageSmoothingEnabled = false; X.setTransform(1, 0, 0, 1, -vx, -vy);
  ctx = X; DARKPASS = true;
  try { draw_entities(W.cam); if (W.player._shield_draw && !W.player.dead) W.player._shield_draw(); } finally { ctx = main; DARKPASS = false; }
  X.setTransform(1, 0, 0, 1, 0, 0);
  const img = X.getImageData(0, 0, w, h), d = img.data, n = w * h;
  // mascara expandida 5 px (perto dos personagens o ruido fica mais forte)
  const m0 = new Uint8Array(n), m1 = new Uint8Array(n), m2 = new Uint8Array(n);
  for (let i = 0; i < n; i++) m0[i] = d[i * 4 + 3] > 0 ? 1 : 0;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { let v = 0; for (let k = Math.max(0, x - 5); k <= Math.min(w - 1, x + 5) && !v; k++) v = m0[y * w + k]; m1[y * w + x] = v; }
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { let v = 0; for (let k = Math.max(0, y - 5); k <= Math.min(h - 1, y + 5) && !v; k++) v = m1[k * w + x]; m2[y * w + x] = v; }
  const T = dark_tile(), Wp = dark_warp(w, h, now / 1000);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = y * w + x, o = i * 4, a = d[o + 3] / 255;
    // contorno: pixel escuro do desenho OU beira da silhueta (tolerancia maior)
    let out = 0;
    if (a > 0) {
      const dark = Math.max(d[o], d[o + 1], d[o + 2]) <= DARK_TOL;
      const edge = x === 0 || y === 0 || x === w - 1 || y === h - 1 || !m0[i - 1] || !m0[i + 1] || !m0[i - w] || !m0[i + w];
      out = (dark || edge) ? a : 0;
    }
    let tx = Math.round(vx + x + Wp.ax[y] + Wp.bx[x]) % T.w, ty = Math.round(vy + y + Wp.cy[x] + Wp.dy[y]) % T.h; if (tx < 0) tx += T.w; if (ty < 0) ty += T.h;
    const q = (ty * T.w + tx) * 4, sa = (T.d[q + 3] / 255) * DARK_TILE * (m2[i] ? 1 : 0.8);
    d[o] = T.d[q] * sa * (1 - out) + 128 * out; d[o + 1] = T.d[q + 1] * sa * (1 - out) + 102 * out; d[o + 2] = T.d[q + 2] * sa * (1 - out) + 204 * out; d[o + 3] = 255; // contorno por cima do ruido
  }
  X.putImageData(img, 0, 0);
  ctx.save(); ctx.globalAlpha = W.dark_k; ctx.drawImage(DARK.cv, vx, vy); ctx.restore();
}
// fundo do menu: o mesmo ruido distorcido, em tela cheia (pixel do tamanho natural)
function dark_menu_bg(alpha) {
  const w = GW, h = GH;
  if (!DARK.mcv) { DARK.mcv = document.createElement('canvas'); DARK.mcv.width = w; DARK.mcv.height = h; DARK.mx = DARK.mcv.getContext('2d'); DARK.mimg = DARK.mx.createImageData(w, h); }
  const T = dark_tile(), Wp = dark_warp(w, h, now / 1000), d = DARK.mimg.data;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    let tx = Math.round(x + Wp.ax[y] + Wp.bx[x]) % T.w, ty = Math.round(y + Wp.cy[x] + Wp.dy[y]) % T.h; if (tx < 0) tx += T.w; if (ty < 0) ty += T.h;
    const q = (ty * T.w + tx) * 4, o = (y * w + x) * 4; d[o] = T.d[q]; d[o + 1] = T.d[q + 1]; d[o + 2] = T.d[q + 2]; d[o + 3] = T.d[q + 3];
  }
  DARK.mx.putImageData(DARK.mimg, 0, 0);
  ctx.save(); ctx.globalAlpha = alpha; ctx.imageSmoothingEnabled = false; ctx.drawImage(DARK.mcv, 0, 0); ctx.restore();
}
function bar(x, y, w, h, pct, c1, c2) {
  ctx.fillStyle = '#000'; ctx.fillRect(x - 2, y - 2, w + 4, h + 4); ctx.fillStyle = '#2a2830'; ctx.fillRect(x, y, w, h);
  if (pct > 0) { ctx.fillStyle = css(merge_color(c2, c1, pct)); ctx.fillRect(x, y, Math.round(w * clamp(pct, 0, 1)), h); ctx.fillStyle = 'rgba(255,255,255,.25)'; ctx.fillRect(x, y, Math.round(w * clamp(pct, 0, 1)), 2); }
}
function panel(x, y, w, h, a = 0.6) { ctx.fillStyle = `rgba(8,6,14,${a})`; ctx.fillRect(x, y, w, h); ctx.strokeStyle = 'rgba(140,130,180,.45)'; ctx.lineWidth = 2; ctx.strokeRect(x + 1, y + 1, w - 2, h - 2); }
function draw_hud() {
  UIF = 'T';
  const p = W.player, bx = 14, by = 12;
  // painel de status (canto superior esquerdo)
  panel(bx - 6, by - 6, 322, 118);
  const ft = G.in_shop ? 'SHOP' : 'LEVEL ' + G.fase + '/' + FASE_TOTAL; stext(ft, bx, by, C.white);
  if (!G.in_shop) { if (fase_is_boss(G.fase)) stext('BOSS', bx + tw(ft) + 14, by, C.red); else stext('Monsters ' + W.monsters.length, bx + tw(ft) + 14, by, C.ltgray); }
  const bw = 150, bh = 10; let ry = by + 24;
  draw_sprite_ext('spr_icons', 26, bx + 8, ry + 8, 1, 1); bar(bx + 24, ry + 3, bw, bh, p.hp / Math.max(1, p.max_health), C.lime, C.red); stext(Math.ceil(p.hp) + '/' + p.max_health, bx + 34 + bw, ry, C.white);
  // icone da armadura equipada (no canto da tela, nao no personagem)
  // ARMADURA: barra = durabilidade, texto = protecao. O boneco da armadura fica no canto do painel
  ry += 20; const ad = equip_get(p.equipment[2]);
  draw_sprite_ext('spr_icons', 37, bx + 8, ry + 8, 1, 1); // icone da armadura: sempre aparece
  if (ad) { const du = armor_dur(p.equipment[2]); bar(bx + 24, ry + 3, bw, bh, du / ad.dur, C.aqua, C.red); stext(du + '/' + ad.dur + '  -' + Math.round(p.absorb * 100) + '%', bx + 34 + bw, ry, du <= 3 ? C.red : C.white); }
  else { bar(bx + 24, ry + 3, bw, bh, 0, C.aqua, C.red); stext(p.absorb > 0 ? 'no armor -' + Math.round(p.absorb * 100) + '%' : 'no armor', bx + 34 + bw, ry, C.gray); }
  // quadro da armadura: embaixo do minimapa, boneco e durabilidade centralizados
  { const ax = 6, ay = by + 190, aw = 86, cx = ax + aw / 2; panel(ax, ay, aw, 100);
    if (ad) {
      draw_sprite_ext('spr_armors', ad.art, cx, ay + 38, 2, 2, 0, C.white, 1);
      const du = armor_dur(p.equipment[2]), pc = du / ad.dur, bw2 = 60;
      ctx.fillStyle = '#000'; ctx.fillRect(cx - bw2 / 2 - 2, ay + 70, bw2 + 4, 8); ctx.fillStyle = '#2a2830'; ctx.fillRect(cx - bw2 / 2, ay + 72, bw2, 4);
      ctx.fillStyle = css(merge_color(C.red, C.aqua, pc)); ctx.fillRect(cx - bw2 / 2, ay + 72, Math.round(bw2 * pc), 4);
      stext(du + '/' + ad.dur, cx, ay + 80, du <= 3 ? C.red : C.white, 1, 'center');
    } else text('empty', cx, ay + 80, C.gray, 1, 'center');
  }
  ry += 20; draw_sprite_ext('spr_icons', 38, bx + 8, ry + 8, 1, 1); bar(bx + 24, ry + 3, bw, bh, p.stamina / Math.max(1, p.stamina_max), C.yellow, C.orange);
  if (!G.dash_learned) stext(usingTouch ? 'DASH' : '[SHIFT] dash', bx + 34 + bw, ry, (p.stamina >= p.dash_cost && p.dash_cooldown_timer <= 0) ? C.lime : C.gray);
  ry += 22; draw_sprite_ext('spr_icons', 27, bx + 8, ry + 8, 1, 1); stext(String(p.coins), bx + 22, ry, C.lime);
  let bxx = bx + 90; for (const [v, ic, col] of [[p.buff_str, 25, C.red], [p.buff_spd, 33, C.lime], [p.buff_regen, 34, rgb(255, 107, 151)]]) if (v > 0) { draw_sprite_ext('spr_icons', ic, bxx, ry + 8, 1, 1); stext(Math.ceil(v / 60) + 's', bxx + 10, ry, col); bxx += 52; }
  if (p.buff_sta > 0) { draw_sprite_ext('spr_icons', 24, bxx, ry + 8, 1, 1); stext(Math.ceil(p.buff_sta / 60) + 's', bxx + 10, ry, C.yellow); }
  // minimapa
  if (!G.in_shop && !W.arena) {
    const mx = 14, my = by + 124, cw = 14, ch = 10;
    panel(mx - 8, my - 8, MAZE_W * cw + 16, MAZE_H * ch + 16);
    const ppx = clamp(Math.floor(p.x / ROOM_W), 0, 4), ppy = clamp(Math.floor(p.y / ROOM_H), 0, 4);
    for (let yy = 0; yy < MAZE_H; yy++) for (let xx = 0; xx < MAZE_W; xx++) {
      const cx = mx + xx * cw, cy = my + yy * ch;
      draw_sprite_ext('spr_roommarker', Math.max(0, W.maze[yy][xx] - 1), cx, cy, 2, 2);
      if (!W.known[yy][xx]) draw_sprite_ext('spr_roommarker', 15, cx, cy, 2, 2);
      if (fase_is_boss(G.fase) && xx === W.boss_room[0] && yy === W.boss_room[1] && W.monsters.length) { ctx.fillStyle = css(C.red, 0.5 + 0.3 * Math.sin(now / 200)); ctx.fillRect(cx + 1, cy + 1, cw - 3, ch - 3); }
    }
    if (W.portal) { const c = maze_cell_of(W.portal.x, W.portal.y); ctx.fillStyle = css(C.purple); circle(mx + c[0] * cw + cw / 2, my + c[1] * ch + ch / 2, 3); }
    draw_sprite_ext('spr_roommarker', 16, mx + ppx * cw, my + ppy * ch, 2, 2);
  }
  UIF = 'B'; // TerrabloX so no painel de status e no quadro da armadura; o resto usa a fonte padrao (branca com sombra)
  // itens equipados enfileirados (embaixo, esquerda)
  const ey = GH - 52;
  const HUD_SLOTS = [0, 1, 4]; // arma, escudo, anel (armadura fica no painel de cima)
  panel(8, ey - 8, HUD_SLOTS.length * 46 + 12 + 58, 60);
  for (let hi = 0; hi < HUD_SLOTS.length; hi++) {
    const s = HUD_SLOTS[hi], sx = 14 + hi * 46, id = p.equipment[s], d = equip_get(id);
    ctx.fillStyle = 'rgba(0,0,0,.55)'; ctx.fillRect(sx, ey, 40, 40);
    ctx.strokeStyle = d ? css(equip_rarity_color(d.rarity)) : '#3a3a44'; ctx.lineWidth = 2; ctx.strokeRect(sx + 1, ey + 1, 38, 38);
    if (d) icon_draw(id, sx + 20, ey + 20, 2);
  }
  // pocoes [Q]
  const px_ = 14 + 3 * 46 + 6, pc = potion_count(p);
  ctx.fillStyle = 'rgba(0,0,0,.55)'; ctx.fillRect(px_, ey, 40, 40); ctx.strokeStyle = pc ? '#e03040' : '#3a3a44'; ctx.lineWidth = 2; ctx.strokeRect(px_ + 1, ey + 1, 38, 38);
  if (pc) draw_sprite_ext('spr_icons', 22, px_ + 20, ey + 20, 1, 1, 0, C.white, 1); // pocao 8x8: metade da escala da espada
  if (pc) stext('x' + pc, px_ + 38, ey + 24, C.white, 1, 'right');
  if (!usingTouch) stext('Q', px_ + 4, ey + 2, C.white);
  if (!usingTouch) stext('[TAB] inventory', 14, ey - 30, C.white);
  if (!G.guide_done && W.start) { const c = maze_cell_of(W.player.x, W.player.y); if (c[0] !== W.start[0] || c[1] !== W.start[1]) G.guide_done = true; }
  if (G.fase === 1 && !G.guide_done && !usingTouch && !G.in_shop) {
    const lines = ['WASD move', 'Left click attack', 'Right click shield', 'SHIFT dash', 'E open / buy', 'Q potion', 'M music'];
    panel(GW - 226, GH - 22 - lines.length * 20, 218, lines.length * 20 + 14, 0.5);
    lines.forEach((l, i) => stext(l, GW - 214, GH - 16 - (lines.length - i) * 20, C.white));
  }
  for (const m of W.monsters) if (m.is_boss && m.awake) {
    const w = 320, x = GW / 2 - w / 2, y = 16; stext('AZTRIO', GW / 2, y, m.tint, 1, 'center');
    ctx.fillStyle = '#000'; ctx.fillRect(x - 2, y + 22, w + 4, 16); ctx.fillStyle = css(rgb(70, 0, 0)); ctx.fillRect(x, y + 24, w, 12); ctx.fillStyle = css(C.red); ctx.fillRect(x, y + 24, Math.round(w * clamp(m.hp / m.max_health, 0, 1)), 12);
  }
  UIF = 'B'; // avisos grandes, morte e vitoria continuam com a fonte antiga
  if (G.banner_timer > 0 && !G.tut && !G.inv_open && G.state !== 'dead' && G.state !== 'victory') {
    const a = clamp(G.banner_timer / 30, 0, 1);
    if (G.banner_text) stext(G.banner_text, GW / 2, GH * 0.28, C.white, 3, 'center', a);
    stext(G.banner_sub, GW / 2, GH * 0.28 + 56, fase_is_boss(G.fase) && !G.in_shop ? C.red : C.yellow, 1, 'center', a);
  }
  if (G.toast_timer > 0) { if (!game_paused()) G.toast_timer--; if (G.toast_text.includes('PARRY')) UIF = 'T'; { const ta = clamp(G.toast_timer / 20, 0, 1), w = tw(G.toast_text, 1); ctx.save(); ctx.globalAlpha = ta * 0.65; ctx.fillStyle = '#000'; ctx.fillRect(Math.round(GW / 2 - w / 2 - 8), GH - 100, Math.round(w + 16), 24); ctx.restore(); } stext(G.toast_text, GW / 2, GH - 96, G.toast_col, 1, 'center', clamp(G.toast_timer / 20, 0, 1)); UIF = 'B'; } // texto de parry com TerrabloX
  if (G.state === 'dead') {
    ctx.fillStyle = `rgba(0,0,0,${Math.min(0.75, G.state_timer / 40)})`; ctx.fillRect(0, 0, GW, GH);
    stext('YOU FELL', GW / 2, GH * 0.3, C.red, 3, 'center'); stext('Back to checkpoint: level ' + G.checkpoint_fase, GW / 2, GH * 0.3 + 70, C.white, 1, 'center');
    if (G.state_timer > 60) text(usingTouch ? 'Tap to continue' : 'Click or Enter to continue', GW / 2, GH * 0.3 + 100, C.ltgray, 1, 'center');
  }
  if (G.state === 'victory') {
    ctx.fillStyle = `rgba(0,0,0,${Math.min(0.8, G.state_timer / 40)})`; ctx.fillRect(0, 0, GW, GH);
    const t = G.state_timer; stext('VICTORY!', GW / 2, GH * 0.2, merge_color(C.yellow, C.orange, 0.5 + 0.5 * Math.sin(t / 10)), 3, 'center');
    stext('You beat all ' + FASE_TOTAL + ' levels!', GW / 2, GH * 0.2 + 70, C.white, 1, 'center');
    const secs = Math.floor(G.run_frames / 60); { const l = 'Time ' + Math.floor(secs / 60) + 'm ' + (secs % 60) + 's    ', mo = 'Emeralds ' + p.coins, r = '    Deaths ' + G.mortes; const x0 = GW / 2 - (tw(l) + tw(mo) + tw(r)) / 2; text(l, x0, GH * 0.2 + 104, C.ltgray); text(mo, x0 + tw(l), GH * 0.2 + 104, C.lime); text(r, x0 + tw(l) + tw(mo), GH * 0.2 + 104, C.ltgray); }
    if (t > 60) text(usingTouch ? 'Tap to return to menu' : 'Click or Enter to return to menu', GW / 2, GH * 0.2 + 150, C.white, 1, 'center');
  }
}
// sala do chefe: a tela toda ondula de leve e fica mais escura
let waveCanvas = null;
function arena_wave() {
  const cv = ctx.canvas; if (!waveCanvas) waveCanvas = document.createElement('canvas');
  if (waveCanvas.width !== cv.width || waveCanvas.height !== cv.height) { waveCanvas.width = cv.width; waveCanvas.height = cv.height; }
  const wc = waveCanvas.getContext('2d'); wc.drawImage(cv, 0, 0);
  ctx.save(); ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.imageSmoothingEnabled = false;
  const st = Math.max(2, Math.round(2 * S * K));
  for (let y = 0; y < cv.height; y += st) { const off = Math.round(Math.sin(now / 400 + y / (40 * K)) * S * K); ctx.drawImage(waveCanvas, 0, y, cv.width, st, off, y, cv.width, st); }
  ctx.fillStyle = 'rgba(20,16,30,.28)'; ctx.fillRect(0, 0, cv.width, cv.height);
  ctx.restore();
}
let worldBuf = null, worldBufX = null; // buffer do mundo em escala inteira
function draw() {
  ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.imageSmoothingEnabled = false; ctx.fillStyle = '#000'; ctx.fillRect(0, 0, canvas.width, canvas.height);
  ctx.setTransform(K, 0, 0, K, 0, 0);
  if (scene === 'loading') { text('carregando...', GW / 2, 230, C.white, 1, 'center'); return; }
  if (scene === 'menu') menu_draw();
  else if (scene === 'book') book_draw();
  else {
    if (W) {
      // MUNDO EM ESCALA INTEIRA: cada pixel do jogo vira P x P pixels num buffer e so depois o buffer
      // encaixa na tela. Assim os pixels nao mudam de largura quando a camera anda (sem tremer)
      const P = Math.max(S, Math.ceil(S * K - 0.01));
      if (!worldBuf) { worldBuf = document.createElement('canvas'); worldBufX = worldBuf.getContext('2d'); }
      if (worldBuf.width !== CAM_W * P || worldBuf.height !== CAM_H * P) { worldBuf.width = CAM_W * P; worldBuf.height = CAM_H * P; }
      const main = ctx; ctx = worldBufX;
      try { ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.imageSmoothingEnabled = false; ctx.fillStyle = '#000'; ctx.fillRect(0, 0, worldBuf.width, worldBuf.height); ctx.setTransform(P / S, 0, 0, P / S, 0, 0); draw_world(); }
      finally { ctx = main; }
      ctx.setTransform(1, 0, 0, 1, 0, 0); const exact = Math.abs(P - S * K) < 0.01; ctx.imageSmoothingEnabled = !exact; ctx.imageSmoothingQuality = 'high';
      ctx.drawImage(worldBuf, 0, 0, canvas.width, canvas.height); ctx.imageSmoothingEnabled = false; ctx.setTransform(K, 0, 0, K, 0, 0);
      if (W.arena) arena_wave(); draw_hud();
    }
    if (G.inv_open) inv_draw();
    if (G.tut) tutorial_draw();
    if (G.state === 'cards') cards_draw();
  }
  if (!usingTouch) draw_sprite_ext('spr_mouse', 0, Math.round(mouse.gx), Math.round(mouse.gy), S, S);
}

// ---------------------------------------------------------------- loop
let acc = 0, last = performance.now();
function frame(t) {
  acc += Math.min(100, t - last); last = t;
  while (acc >= 1000 / 60) { update(); for (const k in pressed) delete pressed[k]; mouse.lp = mouse.rp = false; acc -= 1000 / 60; }
  draw(); requestAnimationFrame(frame);
}
(async function boot() {
  requestAnimationFrame(frame);
  await Promise.all([loadSprites(), document.fonts.load('16px B').catch(() => { }), document.fonts.load('20px PB').catch(() => { }), document.fonts.load('16px T'), document.fonts.load('22px PB').catch(() => { })]);
  ROOMPIX = readPixels('spr_r_1'); EXTRAPIX = readPixels('spr_r_extras');
  game_new_run();
  scene = 'menu';
})();

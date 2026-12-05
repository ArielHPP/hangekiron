// ESCURIDAO DO CHEFE (baseado no shader do artista)
// gm_BaseTexture = mascara com os personagens desenhados (fundo transparente)
// tudo escuro, o ruido distorcido toma a sala e so o contorno dos personagens aparece.
// Tolerancia da borda maior: pixels escuros do desenho E a beira da silhueta viram contorno.
varying vec2 v_vTexcoord;
varying vec4 v_vColour;

uniform sampler2D noise_texture;
uniform vec2 mask_texel_size;   // 1 / tamanho da mascara
uniform vec2 noise_repeat;      // tamanho da mascara / tamanho do ruido (16x16)
uniform vec2 noise_offset;      // posicao da camera / tamanho do ruido (ruido preso ao mundo)
uniform float time;
uniform float tolerance;        // brilho maximo que ainda conta como contorno (0..1)
uniform float menu_mode;        // 1 = so o ruido (fundo do menu)

void main()
{
    vec2 uv = v_vTexcoord;
    float t = time;
    vec2 warp;
    warp.x = sin(uv.y * 18.0 + t * 0.8) * 0.025 + sin(uv.y * 37.0 - t * 0.55) * 0.012 + cos(uv.x * 13.0 + t * 0.4) * 0.018;
    warp.y = cos(uv.x * 17.0 + t * 0.7) * 0.025 + sin(uv.x * 31.0 - t * 0.5) * 0.012 + sin(uv.y * 14.0 + t * 0.35) * 0.018;
    vec4 noise = texture2D(noise_texture, (uv + warp) * noise_repeat + noise_offset);

    if (menu_mode > 0.5) { gl_FragColor = noise * v_vColour; return; }

    vec4 tex = texture2D(gm_BaseTexture, uv);
    vec2 p = mask_texel_size;

    // expansao de 5 pixels (perto dos personagens o ruido fica mais forte)
    float near = tex.a;
    for (int x = -5; x <= 5; x++) {
        for (int y = -5; y <= 5; y++) {
            if (x * x + y * y <= 25) near = max(near, texture2D(gm_BaseTexture, uv + vec2(float(x) * p.x, float(y) * p.y)).a);
        }
    }

    // contorno: pixel escuro (tolerancia) ou beira da silhueta
    float outline = 0.0;
    if (tex.a > 0.0) {
        float edge = 0.0;
        if (texture2D(gm_BaseTexture, uv + vec2(p.x, 0.0)).a == 0.0) edge = 1.0;
        if (texture2D(gm_BaseTexture, uv - vec2(p.x, 0.0)).a == 0.0) edge = 1.0;
        if (texture2D(gm_BaseTexture, uv + vec2(0.0, p.y)).a == 0.0) edge = 1.0;
        if (texture2D(gm_BaseTexture, uv - vec2(0.0, p.y)).a == 0.0) edge = 1.0;
        float is_dark = (max(tex.r, max(tex.g, tex.b)) <= tolerance) ? 1.0 : 0.0;
        outline = max(edge, is_dark) * tex.a;
    }

    float sa = noise.a * 0.9 * (near > 0.0 ? 1.0 : 0.8);
    // contorno fica por cima do ruido
    vec3 col = mix(noise.rgb * sa, vec3(0.5, 0.4, 0.8), outline);
    gl_FragColor = vec4(col, 1.0) * v_vColour;
}

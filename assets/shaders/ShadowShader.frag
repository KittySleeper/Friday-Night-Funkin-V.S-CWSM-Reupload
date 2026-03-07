#pragma header

uniform float shadowAlpha;
uniform float shadowBlur;
uniform vec2 shadowOffset;

void main() {
    vec2 uv = openfl_TextureCoordv;
    vec4 base = flixel_texture2D(bitmap, uv);

    // Soft shadow sampling around the offset (9 taps)
    vec2 px = vec2(1.0) / openfl_TextureSize;
    vec2 ofs = shadowOffset;
    vec2 blurPx = px * max(0.0, shadowBlur);

    float s = 0.0;
    s += flixel_texture2D(bitmap, uv - ofs + blurPx * vec2(-1.0, -1.0)).a;
    s += flixel_texture2D(bitmap, uv - ofs + blurPx * vec2( 0.0, -1.0)).a;
    s += flixel_texture2D(bitmap, uv - ofs + blurPx * vec2( 1.0, -1.0)).a;
    s += flixel_texture2D(bitmap, uv - ofs + blurPx * vec2(-1.0,  0.0)).a;
    s += flixel_texture2D(bitmap, uv - ofs + blurPx * vec2( 0.0,  0.0)).a;
    s += flixel_texture2D(bitmap, uv - ofs + blurPx * vec2( 1.0,  0.0)).a;
    s += flixel_texture2D(bitmap, uv - ofs + blurPx * vec2(-1.0,  1.0)).a;
    s += flixel_texture2D(bitmap, uv - ofs + blurPx * vec2( 0.0,  1.0)).a;
    s += flixel_texture2D(bitmap, uv - ofs + blurPx * vec2( 1.0,  1.0)).a;
    s = (s / 9.0) * shadowAlpha;

    // Keep shadow only where sprite isn't already opaque
    float shadowOnly = s * (1.0 - base.a);

    // Composite black shadow behind original sprite
    vec4 outCol = vec4(0.0, 0.0, 0.0, shadowOnly);
    outCol.rgb = mix(outCol.rgb, base.rgb, base.a);
    outCol.a = clamp(base.a + shadowOnly, 0.0, 1.0);

    gl_FragColor = outCol;
}

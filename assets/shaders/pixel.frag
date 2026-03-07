#pragma header

uniform float size;

void main()
{
    vec2 uv = openfl_TextureCoordv;

    if (size <= 0.0)
    {
        gl_FragColor = flixel_texture2D(bitmap, uv);
        return;
    }

    float pixelBlock = max(1.0, size * 0.65);
    vec2 blockStep = vec2(pixelBlock) / openfl_TextureSize;
    vec2 snappedUV = floor(uv / blockStep) * blockStep + (blockStep * 0.5);
    vec2 texel = 1.0 / openfl_TextureSize;
    vec2 sharpUV = (floor(snappedUV / texel) + 0.5) * texel;

    gl_FragColor = flixel_texture2D(bitmap, sharpUV);
}

// https://www.shadertoy.com/view/dssXRl
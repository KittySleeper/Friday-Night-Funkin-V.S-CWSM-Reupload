package;

import flixel.system.FlxAssets.FlxShader;
import Reflect;

class GlitchEffect
{
    public var shader(default, null):GlitchShader = new GlitchShader();
    public var intensity(default, set):Float = 1.0; // 0..1 typical
    public var timeScale(default, set):Float = 1.0;
    public var tintStrength(default, set):Float = 0.0; // 0..1, how much to apply tint
    public var tintColor:Array<Float> = [1.0, 1.0, 1.0, 1.0]; // RGBA
    public var useSegments(default, set):Bool = false; // segment-based glitches
    public var staticChance(default, set):Float = 0.0; // 0..1 chance per band frame

    public function new():Void
    {
        safeSet('uTime', [0.0]);
        safeSet('uIntensity', [intensity]);
        safeSet('uTintStrength', [tintStrength]);
        safeSet('uUseSegments', [0.0]);
        safeSet('uStaticChance', [staticChance]);
        // Defer uTintColor until first use to avoid null param on some targets
    }

    public function update(elapsed:Float):Void
    {
        var p:Dynamic = Reflect.field(shader.data, 'uTime');
        if (p != null) {
            var t = p.value;
            if (t == null || t.length == 0) t = [0.0];
            t[0] += elapsed * timeScale;
            p.value = t;
        }
    }

    function set_intensity(v:Float):Float {
        intensity = v;
        safeSet('uIntensity', [v]);
        return v;
    }

    function set_timeScale(v:Float):Float {
        timeScale = v;
        return v;
    }

    function set_tintStrength(v:Float):Float {
        tintStrength = v;
        safeSet('uTintStrength', [v]);
        return v;
    }

    public function setTintColor(r:Float, g:Float, b:Float, a:Float = 1.0):Void
    {
        tintColor[0] = r; tintColor[1] = g; tintColor[2] = b; tintColor[3] = a;
        safeSet('uTintColor', [r, g, b, a]);
    }

    function set_useSegments(v:Bool):Bool
    {
        useSegments = v;
        safeSet('uUseSegments', [v ? 1.0 : 0.0]);
        return v;
    }

    function set_staticChance(v:Float):Float
    {
        staticChance = v;
        safeSet('uStaticChance', [v]);
        return v;
    }

    inline function safeSet(name:String, arr:Array<Float>):Void
    {
        var param:Dynamic = Reflect.field(shader.data, name);
        if (param != null) param.value = arr;
    }
}

class GlitchShader extends FlxShader
{
    @:glFragmentSource('
        #pragma header

        uniform float uTime;
        uniform float uIntensity;
        uniform float uTintStrength;
        uniform vec4  uTintColor;
        uniform float uUseSegments; // 0 or 1
        uniform float uStaticChance; // 0..1

        float rand(vec2 co)
        {
            return fract(sin(dot(co.xy, vec2(12.9898,78.233))) * 43758.5453);
        }

        void main()
        {
            vec2 uv = openfl_TextureCoordv;

            // Quantize Y into bands for blocky scanline glitches
            float bands = 60.0; // number of horizontal bands
            float bandIndex = floor(uv.y * bands);

            // Determine optional segment bounds
            float segStart = 0.0;
            float segEnd = 1.0;
            bool inSeg = true;
            if (uUseSegments > 0.5) {
                segStart = rand(vec2(bandIndex, floor(uTime * 17.0)));
                float segLen = rand(vec2(bandIndex + 2.0, floor(uTime * 13.0)));
                segLen = clamp(segLen, 0.15, 0.75);
                segEnd = clamp(segStart + segLen, 0.0, 1.0);
                inSeg = (uv.x >= segStart) && (uv.x <= segEnd);
            }

            // Random horizontal offset per band, changing over time (applied only in segment if enabled)
            float n = rand(vec2(bandIndex, floor(uTime * 60.0)));
            float xOffset = (n - 0.5) * 0.02 * uIntensity; // up to ~2% width shift
            if (inSeg) {
                uv.x = clamp(uv.x + xOffset, 0.0, 1.0);
            }

            // Base sample
            vec4 base = flixel_texture2D(bitmap, uv);

            // Occasionally replace with static noise (per band)
            float staticRoll = rand(vec2(bandIndex + 10.0, floor(uTime * 50.0)));
            if (staticRoll < uStaticChance && inSeg) {
                float grain = rand(uv * vec2(800.0, 600.0) + uTime * 99.0);
                base.rgb = vec3(grain);
            } else {
                // Subtle RGB channel split for chromatic aberration
                float n2 = rand(vec2(bandIndex + 1.0, floor(uTime * 45.0)));
                float cshift = (n2 - 0.5) * 0.01 * uIntensity; // up to ~1% shift
                vec2 uvR = clamp(vec2(openfl_TextureCoordv.x + cshift, uv.y), 0.0, 1.0);
                vec2 uvB = clamp(vec2(openfl_TextureCoordv.x - cshift, uv.y), 0.0, 1.0);
                vec4 colR = flixel_texture2D(bitmap, uvR);
                vec4 colB = flixel_texture2D(bitmap, uvB);
                base.r = colR.r;
                base.b = colB.b;
            }

            // Apply per-activation global tint
            base.rgb *= mix(vec3(1.0), uTintColor.rgb, clamp(uTintStrength, 0.0, 1.0));

            gl_FragColor = base;
        }')
    public function new()
    {
        super();
    }
}

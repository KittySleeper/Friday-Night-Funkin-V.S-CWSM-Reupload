package;

import flixel.system.FlxAssets.FlxShader;

class BloomEffect
{
	public var shader(default, null):BloomShader = new BloomShader();
	// Defaults tuned for game rendering (camera filter). The original Shadertoy values are extremely bright.
	// "Only bright things glow" defaults:
	public var intensity(default, set):Float = 0.75;
	public var threshold(default, set):Float = 0.92;
	public var colorRange(default, set):Float = 1.0;

	public function new():Void
	{
		shader.uIntensity.value = [intensity];
		shader.uThreshold.value = [threshold];
		shader.uColorRange.value = [colorRange];
	}

	function set_intensity(v:Float):Float
	{
		intensity = v;
		shader.uIntensity.value = [v];
		return v;
	}

	function set_threshold(v:Float):Float
	{
		threshold = v;
		shader.uThreshold.value = [v];
		return v;
	}

	function set_colorRange(v:Float):Float
	{
		colorRange = v;
		shader.uColorRange.value = [v];
		return v;
	}
}

class BloomShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header

		uniform float uIntensity;
		uniform float uThreshold;
		uniform float uColorRange;

		vec3 sampleScene(vec2 uv)
		{
			return flixel_texture2D(bitmap, uv).rgb;
		}

		vec3 sampleSceneLinear(vec2 uv)
		{
			// Convert from sRGB-ish to linear-ish.
			return pow(max(sampleScene(uv), vec3(0.0)), vec3(2.2));
		}

		// Forward declarations (needed on some GLSL ES compilers)
		float luminance(vec3 c);
		vec3 softBrightPass(vec3 c);

		// Multi-scale blur approximation (single-pass). This replaces the Shadertoy iChannel1 tiled mip chain.
		vec3 blur9(vec2 uv, vec2 px)
		{
			vec3 sum = vec3(0.0);
			// IMPORTANT: bright-pass first, then blur, so highlights stay strong enough to glow.
			sum += softBrightPass(sampleSceneLinear(uv + px * vec2(-1.0, -1.0)));
			sum += softBrightPass(sampleSceneLinear(uv + px * vec2( 0.0, -1.0)));
			sum += softBrightPass(sampleSceneLinear(uv + px * vec2( 1.0, -1.0)));
			sum += softBrightPass(sampleSceneLinear(uv + px * vec2(-1.0,  0.0)));
			sum += softBrightPass(sampleSceneLinear(uv));
			sum += softBrightPass(sampleSceneLinear(uv + px * vec2( 1.0,  0.0)));
			sum += softBrightPass(sampleSceneLinear(uv + px * vec2(-1.0,  1.0)));
			sum += softBrightPass(sampleSceneLinear(uv + px * vec2( 0.0,  1.0)));
			sum += softBrightPass(sampleSceneLinear(uv + px * vec2( 1.0,  1.0)));
			return sum / 9.0;
		}

		float luminance(vec3 c)
		{
			return dot(c, vec3(0.2126, 0.7152, 0.0722));
		}

		vec3 softBrightPass(vec3 c)
		{
			// Soft-knee bright pass so ONLY highlights contribute.
			float l = luminance(c);
			float knee = 0.08;
			float w = smoothstep(uThreshold, uThreshold + knee, l);
			return c * w;
		}

		vec3 getBloom(vec2 uv)
		{
			vec2 res = openfl_TextureSize;
			// guard
			if (res.x <= 0.0 || res.y <= 0.0) return vec3(0.0);
			vec2 texel = 1.0 / res;

			vec3 blur = vec3(0.0);
			// Keep radii tight; large steps look smeary on pixel UI.
			vec3 b2 = blur9(uv, texel * 1.5);
			vec3 b3 = blur9(uv, texel * 3.0);
			vec3 b4 = blur9(uv, texel * 6.0);
			vec3 b5 = blur9(uv, texel * 10.0);
			vec3 b6 = blur9(uv, texel * 14.0);

			// b2..b6 are already bright-passed + linear, concentrate bloom a bit more.
			blur += b2 * 0.95;
			blur += b3 * 0.65;
			blur += b4 * 0.40;
			blur += b5 * 0.22;
			blur += b6 * 0.10;

			vec3 bloom = blur * uColorRange * uIntensity;
			// Clamp to avoid extreme overglow/washed UI.
			bloom = min(bloom, vec3(2.0));
			return bloom;
		}

		void main()
		{
			vec2 uv = openfl_TextureCoordv;
			// Linear workflow: base + highlight bloom only, then gamma back.
			vec3 base = sampleSceneLinear(uv) * max(uColorRange, 0.0);
			vec3 color = base + getBloom(uv);
			color = pow(max(color, vec3(0.0)), vec3(1.0 / 2.2));
			gl_FragColor = vec4(color, 1.0);
		}')
	public function new()
	{
		super();
	}
}


package;

import flixel.system.FlxAssets.FlxShader;

class GlowPulseEffect
{
	public var shader(default, null):GlowPulseShader = new GlowPulseShader();
	public var pulseSpeed(default, set):Float = 1.0;
	public var minBrightness(default, set):Float = 1.0;
	public var maxBrightness(default, set):Float = 1.3;

	private var time:Float = 0;

	public function new():Void
	{
		shader.uTime.value = [0];
		shader.uMinBrightness.value = [minBrightness];
		shader.uMaxBrightness.value = [maxBrightness];
	}

	public function update(elapsed:Float):Void
	{
		time += elapsed * pulseSpeed;
		shader.uTime.value[0] = time;
	}

	function set_pulseSpeed(v:Float):Float
	{
		pulseSpeed = v;
		return v;
	}

	function set_minBrightness(v:Float):Float
	{
		minBrightness = v;
		shader.uMinBrightness.value = [v];
		return v;
	}

	function set_maxBrightness(v:Float):Float
	{
		maxBrightness = v;
		shader.uMaxBrightness.value = [v];
		return v;
	}
}

class GlowPulseShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		
		uniform float uTime;
		uniform float uMinBrightness;
		uniform float uMaxBrightness;

		void main()
		{
			vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);
			
			// Sine wave pulse between min and max brightness
			float pulse = (sin(uTime * 3.14159) * 0.5 + 0.5);
			float brightness = mix(uMinBrightness, uMaxBrightness, pulse);
			
			// Apply brightness multiplier to RGB, preserve alpha
			color.rgb *= brightness;
			
			gl_FragColor = color;
		}')
	public function new()
	{
		super();
	}
}


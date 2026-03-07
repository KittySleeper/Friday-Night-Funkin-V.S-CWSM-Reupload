package;

import flixel.system.FlxAssets.FlxShader;

class PixelTransitionEffect
{
    public var shader:PixelTransitionShader;
    
    public function new()
    {
        shader = new PixelTransitionShader();
    }
    
    public function update(elapsed:Float):Void
    {
        // Shader is controlled via progress property
    }
    
    public var progress(default, set):Float;
    
    function set_progress(value:Float):Float
    {
        if (shader != null && shader.data.uProgress != null)
        {
            shader.data.uProgress.value = [value];
        }
        return progress = value;
    }
    
    public var blockSize(default, set):Int;
    
    function set_blockSize(value:Int):Int
    {
        if (shader != null && shader.data.uBlockSize != null)
        {
            shader.data.uBlockSize.value = [value];
        }
        return blockSize = value;
    }
    
    public var randomSeed(default, set):Float;
    
    function set_randomSeed(value:Float):Float
    {
        if (shader != null && shader.data.uSeed != null)
        {
            shader.data.uSeed.value = [value];
        }
        return randomSeed = value;
    }
}

class PixelTransitionShader extends FlxShader
{
    @:glFragmentSource('
        #pragma header
        
        uniform float uProgress;
        uniform float uBlockSize;
        uniform float uSeed;
        
        // Simple pseudo-random function
        float random(vec2 co) {
            return fract(sin(dot(co.xy + uSeed, vec2(12.9898, 78.233))) * 43758.5453);
        }
        
        void main()
        {
            vec2 uv = openfl_TextureCoordv;
            vec2 blockCoord = floor(uv * openfl_TextureSize.xy / uBlockSize);
            
            // Generate a random threshold for each block
            float threshold = random(blockCoord);
            
            // Sample the texture
            vec4 color = flixel_texture2D(bitmap, uv);
            
            // Fade based on progress and random threshold
            // Creates staggered block appearance/disappearance
            float blockProgress = smoothstep(threshold - 0.1, threshold + 0.1, uProgress);
            
            color.a *= (1.0 - blockProgress);
            
            gl_FragColor = color;
        }
    ')
    
    public function new()
    {
        super();
        data.uProgress.value = [0.0];
        data.uBlockSize.value = [16.0];
        data.uSeed.value = [0.0];
    }
}

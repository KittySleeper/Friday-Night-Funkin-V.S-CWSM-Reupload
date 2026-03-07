package events;

import flixel.FlxG;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;

using StringTools;

class CustomSongEvents {
    static inline function hasText(v:Dynamic):Bool {
        if (v == null) return false;
        var s:String = Std.string(v);
        if (s == null) return false;
        return s.trim().length > 0;
    }

    static inline function snapToStep(v:Float, step:Float):Float {
        if (step <= 0) return v;
        if (Math.isNaN(v)) return v;
        return Math.round(v / step) * step;
    }

    static inline function parseFloatLoose(v:Dynamic, def:Float):Float {
        if (v == null) return def;
        var s:String = Std.string(v);
        if (s == null) return def;
        s = s.trim();
        if (s.length <= 0) return def;
        // Allow "0,02" as decimal comma and also tolerate "0.02, 0.12" by taking the first segment.
        if (s.indexOf(',') != -1) {
            var parts = s.split(',');
            if (parts.length == 2 && parts[0].indexOf('.') == -1 && parts[1].indexOf('.') == -1
                && parts[0].indexOf(' ') == -1 && parts[1].indexOf(' ') == -1) {
                // Likely decimal comma ("0,02")
                s = parts[0] + '.' + parts[1];
            } else {
                // Treat as list ("0.02, 0.12")
                s = parts[0].trim();
            }
        }
        var f:Float = Std.parseFloat(s);
        if (Math.isNaN(f)) return def;
        return f;
    }

    static inline function parseFloatOrDefault(v:Dynamic, def:Float):Float {
        if (v == null) return def;
        var s:String = Std.string(v);
        if (s == null) return def;
        s = s.trim();
        if (s.length <= 0) return def;
        var f:Float = Std.parseFloat(s);
        if (Math.isNaN(f)) return def;
        return f;
    }

    static inline function isReset(v:Dynamic):Bool {
        if (v == null) return false;
        var s:String = Std.string(v);
        if (s == null) return false;
        s = s.trim().toLowerCase();
        return (s == 'reset' || s == 'default');
    }

    static inline function isOff(v:Dynamic):Bool {
        if (v == null) return false;
        var s:String = Std.string(v);
        if (s == null) return false;
        s = s.trim().toLowerCase();
        return (s == 'off' || s == 'disable' || s == 'disabled' || s == 'none');
    }

	static inline function isOn(v:Dynamic):Bool {
		if (v == null) return false;
		var s:String = Std.string(v);
		if (s == null) return false;
		s = s.trim().toLowerCase();
		return (s == 'on' || s == 'enable' || s == 'enabled' || s == 'true' || s == '1' || s == 'yes');
	}

    static inline function parseFadeTargetAlpha(v:Dynamic, def:Float):Float {
        if (!hasText(v)) return def;
        var s:String = Std.string(v);
        if (s == null) return def;
        s = s.trim().toLowerCase();
        // Primary toggles
        if (s == 'on') return 1;
        if (s == 'off') return 0;
        // Common aliases
        if (s == 'in' || s == 'show') return 1;
        if (s == 'out' || s == 'hide') return 0;
        var a:Float = parseFloatLoose(v, Math.NaN);
        if (!Math.isNaN(a)) return FlxMath.bound(a, 0, 1);
        return def;
    }

    static inline function applyCameraFade(cam:Dynamic, targetAlpha:Float, dur:Float):Void {
        if (cam == null) return;
        try {
            FlxTween.cancelTweensOf(cam);
        } catch (e:Dynamic) {}
        if (dur <= 0) {
            try {
                cam.alpha = targetAlpha;
            } catch (e:Dynamic) {}
            return;
        }
        try {
            FlxTween.tween(cam, {alpha: targetAlpha}, dur, {ease: FlxEase.quadOut});
        } catch (e:Dynamic) {}
    }

    static inline function getClientPrefBool(fieldName:String, def:Bool):Bool {
        var cls:Class<Dynamic> = Type.resolveClass('ClientPrefs');
        if (cls == null) return def;
        var v:Dynamic = Reflect.field(cls, fieldName);
        if (v == null) return def;
        return (v == true);
    }

    static function parseColorLoose(v:Dynamic, def:FlxColor):FlxColor {
        if (v == null) return def;
        var s:String = Std.string(v);
        if (s == null) return def;
        s = s.trim();
        if (s.length <= 0) return def;
        var lower = s.toLowerCase();
        switch (lower) {
            case 'red': return FlxColor.RED;
            case 'black': return FlxColor.BLACK;
            case 'white': return FlxColor.WHITE;
        }
        // Hex formats: #RRGGBB, #AARRGGBB, 0xRRGGBB, 0xAARRGGBB
        var hex:String = lower;
        if (hex.startsWith('#')) hex = '0x' + hex.substr(1);
        if (hex.startsWith('0x')) {
            try {
                var c:Null<Int> = Std.parseInt(hex);
                if (c != null) {
                    // If user provided 0xRRGGBB (no alpha), force alpha to FF.
                    if (hex.length <= 8) c = (0xFF << 24) | (c & 0xFFFFFF);
                    return FlxColor.fromInt(c);
                }
            } catch (e:Dynamic) {}
        }
        return def;
    }

    // Called from PlayState for any event name that isn't built-in.
    // params[0] = value1, params[1] = value2
    public static function trigger(eventName:String, params:Array<Dynamic>, playState:Dynamic) {
        switch(eventName) {
            // Change scroll behavior mid-song.
            // Value 1 / Value 2 can include any of these keywords (case-insensitive):
            // - Direction: 'up', 'upscroll', 'down', 'downscroll'
            // - Placement: 'l'/'left', 'm'/'middle', 'r'/'right'
            // - Middle: 'middle', 'middlescroll', 'normal', 'off'
            // Examples:
            // - value1='upscroll'
            // - value1='downscroll'
            // - value1='L', value2='downscroll'
            // - value1='M' (middlescroll; keeps current up/down unless value2 also specifies it)
            // - value1='right', value2='upscroll'
            case 'Change Scroll Type' | 'Set Scroll Type' | 'Scroll Type' | 'Scroll Mode':
                if (playState == null) return;
                var p0:Dynamic = (params != null && params.length > 0) ? params[0] : null;
                var p1:Dynamic = (params != null && params.length > 1) ? params[1] : null;
                var s0:String = hasText(p0) ? Std.string(p0).trim().toLowerCase() : '';
                var s1:String = hasText(p1) ? Std.string(p1).trim().toLowerCase() : '';

                var desiredDown:Null<Bool> = null;
                var desiredMiddle:Null<Bool> = null;
                var desiredSide:Null<String> = null; // 'L' | 'M' | 'R'

                inline function parseDirection(s:String):Null<Bool> {
                    if (s == null || s.length <= 0) return null;
                    if (s.indexOf('down') != -1) return true;
                    if (s.indexOf('up') != -1) return false;
                    return null;
                }
                inline function parseSide(s:String):Null<String> {
                    if (s == null) return null;
                    var t = s.trim().toLowerCase();
                    if (t.length <= 0) return null;
                    // Allow single-letter tokens.
                    if (t == 'l') return 'L';
                    if (t == 'm') return 'M';
                    if (t == 'r') return 'R';
                    if (t == 'd') return 'D';
                    // Allow words.
                    if (t == 'default' || t == 'reset') return 'D';
                    if (t.indexOf('left') != -1) return 'L';
                    if (t.indexOf('right') != -1) return 'R';
                    if (t.indexOf('middle') != -1 || t.indexOf('center') != -1 || t.indexOf('centre') != -1) return 'M';
                    return null;
                }
                inline function parseMiddle(s:String):Null<Bool> {
                    if (s == null || s.length <= 0) return null;
                    if (s.indexOf('middle') != -1) return true;
                    if (s == 'normal' || s == 'off' || s == 'false' || s == '0' || s == 'disable' || s == 'disabled') return false;
                    return null;
                }

                desiredSide = parseSide(s0);
                if (desiredSide == null) desiredSide = parseSide(s1);

                desiredDown = parseDirection(s0);
                desiredMiddle = parseMiddle(s0);
                if (desiredDown == null) desiredDown = parseDirection(s1);
                if (desiredMiddle == null) desiredMiddle = parseMiddle(s1);

                try {
                    // If a side mode is given, it controls middlescroll placement itself.
                    if (desiredSide != null) {
                        playState.setStrumSideMode(desiredSide);
                        // Horizontal-only: do NOT change upscroll/downscroll when L/M/R is provided.
                    } else {
                        // If the user only asked for middle scroll, keep the current up/down direction.
                        if (desiredDown == null && desiredMiddle != null) {
                            desiredDown = getClientPrefBool('downScroll', false);
                        }
                        playState.applyScrollMode(desiredDown, desiredMiddle);
                    }
                } catch (e:Dynamic) {}

            // Screen flash with configurable color.
            // Value 1 = color (red/black/white, or hex like #FF0000 / 0xFFFF0000)
            // Value 2 = duration seconds (default 0.3)
            case 'Color Flash' | 'Flash Color' | 'Flash Camera Color' | 'Screen Flash':
                var cf0 = (params != null && params.length > 0) ? params[0] : null;
                var cf1 = (params != null && params.length > 1) ? params[1] : null;
                var col:FlxColor = parseColorLoose(cf0, FlxColor.RED);
                var dur:Float = parseFloatLoose(cf1, 0.3);
                if (Math.isNaN(dur) || dur <= 0) dur = 0.3;
                if (dur > 10) dur = 10;
                try {
                    FlxG.camera.flash(col, dur);
                    if (playState != null && playState.camHUD != null) playState.camHUD.flash(col, dur);
                } catch (e:Dynamic) {}

            // Red vignette flash overlay (shared/images/RedVG)
            // Value 1 = alpha (0..1, default 0.85)
            // Value 2 = fade seconds (default 0.18)
            case 'RedVG Flash' | 'Vignette Flash' | 'Damage Vignette Flash':
                if (playState == null) return;
                var rv1 = (params != null && params.length > 0) ? params[0] : null;
                var rv2 = (params != null && params.length > 1) ? params[1] : null;
                var alpha:Float = parseFloatLoose(rv1, -1);
                var fade:Float = parseFloatLoose(rv2, -1);
                try {
                    playState.flashRedVignette(alpha, fade);
                } catch (e:Dynamic) {}

            // Low-health vignette overlay (shared/images/RedVG2)
            // Value 1:
            //  - number 0..1 => force intensity
            //  - 'auto'/'reset'/'default' => go back to health-based behavior
            //  - 'off'/'disable' => force intensity 0
            // Value 2 (optional): 'maxAlpha,pulseAmp,pulseSpeed' (any missing values keep current)
            case 'RedVG2' | 'RedVG2 Override' | 'Low Health Vignette' | 'Vignette Low':
                if (playState == null) return;
                var lv0 = (params != null && params.length > 0) ? params[0] : null;
                var lv1 = (params != null && params.length > 1) ? params[1] : null;
                try {
                    if (lv0 != null) {
                        var s0:String = Std.string(lv0);
                        if (s0 != null) {
                            var t0 = s0.trim().toLowerCase();
                            if (t0 == 'auto' || isReset(t0)) {
                                playState.setRedVG2Auto();
                            } else if (isOff(t0)) {
                                playState.setRedVG2OverrideIntensity(0);
                            } else {
                                var forced:Float = parseFloatLoose(lv0, -1);
                                if (!Math.isNaN(forced) && forced >= 0) playState.setRedVG2OverrideIntensity(FlxMath.bound(forced, 0, 1));
                            }
                        }
                    }
                    if (hasText(lv1)) {
                        var str:String = Std.string(lv1);
                        var parts = (str != null) ? str.split(',') : [];
                        var maxA:Null<Float> = null;
                        var amp:Null<Float> = null;
                        var speed:Null<Float> = null;
                        if (parts.length > 0) {
                            var f = parseFloatLoose(parts[0], Math.NaN);
                            if (!Math.isNaN(f)) maxA = f;
                        }
                        if (parts.length > 1) {
                            var f2 = parseFloatLoose(parts[1], Math.NaN);
                            if (!Math.isNaN(f2)) amp = f2;
                        }
                        if (parts.length > 2) {
                            var f3 = parseFloatLoose(parts[2], Math.NaN);
                            if (!Math.isNaN(f3)) speed = f3;
                        }
                        playState.setRedVG2Params(maxA, amp, speed);
                    }
                } catch (e:Dynamic) {}

            // Controls the camera follow smoothing speed (vanilla Psych `cameraSpeed`).
            // Value 1 = speed (default 1). Higher = snappier camera.
            // Use "reset" / "default" for 1.
            case 'Set Camera Speed':
                if (playState == null) return;
                var v1 = (params != null && params.length > 0) ? params[0] : null;
                var speed:Float = 1;
                if (isReset(v1)) {
                    speed = 1;
                } else {
                    speed = parseFloatLoose(v1, playState.cameraSpeed);
                }
				if (hasText(v1)) speed = snapToStep(speed, 0.1);
                if (Math.isNaN(speed)) speed = 1;
                if (speed < 0) speed = 0;
                if (speed > 30) speed = 30;
                try {
                    playState.cameraSpeed = speed;
                } catch (e:Dynamic) {}

            // Toggle bump (Cam Boom Speed)
            // Triggers once to toggle ON/OFF; while ON it bumps every beat.
            // Value 1 = camera zoom add (default 0.04)
            // Value 2 = hud zoom add (default 0.06)
            case 'Cam Boom Speed' | 'CamBoomSpeed':
                if (playState == null) return;
                var p0 = (params != null && params.length > 0) ? params[0] : null;
                var p1 = (params != null && params.length > 1) ? params[1] : null;
                var camAdd:Float = parseFloatLoose(p0, 0.04);
                var hudAdd:Float = parseFloatLoose(p1, 0.06);
                // Keep precision so small values (e.g. 0.025) don't get rounded to 0.
                if (hasText(p0)) camAdd = snapToStep(camAdd, 0.01);
                if (hasText(p1)) hudAdd = snapToStep(hudAdd, 0.01);
                if (Math.isNaN(camAdd)) camAdd = 0.04;
                if (Math.isNaN(hudAdd)) hudAdd = 0.06;
                if (camAdd < 0) camAdd = 0;
                if (hudAdd < 0) hudAdd = 0;
                if (camAdd > 0.5) camAdd = 0.5;
                if (hudAdd > 0.5) hudAdd = 0.5;
                try {
                    playState.camBopCam = camAdd;
                    playState.camBopHud = hudAdd;
                    playState.camBopOn = !playState.camBopOn;
                } catch (e:Dynamic) {}

            // One-shot bump (single camera bump) using the same logic/limits as Cam Boom Speed.
            // Value 1 = camera zoom add (default 0.1)
            // Value 2 = hud zoom add (default 0.1)
            case 'bop' | 'Bop Camera Bump' | 'bop camera bump' | 'Cam Boom' | 'Cam Boom Once' | 'Cam Boom One Shot' | 'Cam Boom One-Shot' | 'Camera Bump' | 'Camera Bump Once':
                if (playState == null) return;
                var b0 = (params != null && params.length > 0) ? params[0] : null;
                var b1 = (params != null && params.length > 1) ? params[1] : null;
                var camBump:Float = parseFloatLoose(b0, 0.1);
                var hudBump:Float = parseFloatLoose(b1, 0.1);
                if (hasText(b0)) camBump = snapToStep(camBump, 0.01);
                if (hasText(b1)) hudBump = snapToStep(hudBump, 0.01);
                if (Math.isNaN(camBump)) camBump = 0.1;
                if (Math.isNaN(hudBump)) hudBump = 0.1;
                if (camBump < 0) camBump = 0;
                if (hudBump < 0) hudBump = 0;
                if (camBump > 0.5) camBump = 0.5;
                if (hudBump > 0.5) hudBump = 0.5;
                try {
				// Respect the user's "Camera Zooms" preference, but do it via reflection
				// so this package doesn't have a compile-time dependency on default-package classes.
				if (!getClientPrefBool('camZooms', true)) return;

				var camAddOnce:Float = camBump * playState.camZoomingMult;
				var hudAddOnce:Float = hudBump * playState.camZoomingMult;
				FlxG.camera.zoom += camAddOnce;
				playState.camHUD.zoom += hudAddOnce;
                } catch (e:Dynamic) {}

            // Rotate the game camera every beat.
            // Value 1 = strength in degrees (default 5)
            // Value 2 = on/off (default on)
            case 'cam rotate' | 'Cam Rotate' | 'Camera Rotate' | 'camera rotate':
                if (playState == null) return;
                var r0 = (params != null && params.length > 0) ? params[0] : null;
                var r1 = (params != null && params.length > 1) ? params[1] : null;
                var strength:Float = parseFloatLoose(r0, 5);
                if (Math.isNaN(strength)) strength = 5;
                // value2 controls enable/disable; blank defaults to ON
                var enable:Bool = true;
                if (hasText(r1)) {
                    if (isOff(r1)) enable = false;
                    else if (isOn(r1)) enable = true;
                    else {
                        var asNum:Float = parseFloatLoose(r1, Math.NaN);
                        if (!Math.isNaN(asNum)) enable = (asNum != 0);
                    }
                }
                try {
                    playState.camRotateStrength = strength;
                    playState.camRotateOn = enable;
                    if (!enable) {
                        if (playState.camRotateTweenOut != null) { playState.camRotateTweenOut.cancel(); playState.camRotateTweenOut = null; }
                        if (playState.camRotateTweenBack != null) { playState.camRotateTweenBack.cancel(); playState.camRotateTweenBack = null; }
                        if (playState.camRotateHudTweenBack != null) { playState.camRotateHudTweenBack.cancel(); playState.camRotateHudTweenBack = null; }
                        FlxG.camera.angle = 0;
                        playState.camHUD.angle = 0;
                    }
                } catch (e:Dynamic) {}

            // Switch the camera follow target to a character.
            // Value 1 = target (bf/gf/opponent) (also accepts dad/boyfriend/girlfriend or 0/1/2)
            // Value 2 = tween duration seconds (0 = instant)
            case 'Cam Target Switch' | 'Camera Target Switch' | 'Cam Follow Target' | 'Camera Follow Target':
                if (playState == null) return;
                var c0 = (params != null && params.length > 0) ? params[0] : null;
                var c1 = (params != null && params.length > 1) ? params[1] : null;
                var target:String = (c0 == null) ? '' : Std.string(c0);
                var dur:Float = parseFloatLoose(c1, 0);
                try {
                    playState.switchCameraTarget(target, dur);
                } catch (e:Dynamic) {}

            // Mechi-style camera override events (ported from the Lua script reference).
            // These only affect the current chart.
            //
            // Mechi: toggles enableSystem (directional camera movement).
            // Value 1: optional on/off/1/0 (blank = toggle)
            case 'Mechi' | 'mechi':
                if (playState == null) return;
                var m0 = (params != null && params.length > 0) ? params[0] : null;
                var desired:Null<Bool> = null;
                if (hasText(m0)) {
                    if (isOn(m0)) desired = true;
                    else if (isOff(m0)) desired = false;
                    else {
                        var asNum:Float = parseFloatLoose(m0, Math.NaN);
                        if (!Math.isNaN(asNum)) desired = (asNum != 0);
                    }
                }
                try {
                    // If the song toggle wasn't enabled, events still enable the system (matches Lua usage).
                    playState.mechiCamOverride = true;
                    var newState:Bool = (desired == null) ? !playState.mechiCamEnableSystem : desired;
                    playState.mechiCamEnableSystem = newState;
                    if (!newState) {
                        // Restore regular section follow immediately when Mechi movement is disabled.
                        playState.switchCameraTarget('reset', 0);
                    }
                } catch (e:Dynamic) {}

            // rotation: toggles rotateCam.
            // Value 1: optional on/off/1/0 (blank = toggle)
            case 'rotation' | 'Rotation':
                if (playState == null) return;
                var rt0 = (params != null && params.length > 0) ? params[0] : null;
                var rtDesired:Null<Bool> = null;
                if (hasText(rt0)) {
                    if (isOn(rt0)) rtDesired = true;
                    else if (isOff(rt0)) rtDesired = false;
                    else {
                        var asNum:Float = parseFloatLoose(rt0, Math.NaN);
                        if (!Math.isNaN(asNum)) rtDesired = (asNum != 0);
                    }
                }
                try {
                    playState.mechiCamOverride = true;
                    if (rtDesired == null) playState.mechiCamRotate = !playState.mechiCamRotate;
                    else playState.mechiCamRotate = rtDesired;
                } catch (e:Dynamic) {}

            // camOfs: sets Dad/BF movement offsets.
            // Value 1: dad offset (default 60)
            // Value 2: bf offset (default = value1)
            case 'camOfs' | 'CamOfs' | 'camofs' | 'Cam Ofs':
                if (playState == null) return;
                var o0 = (params != null && params.length > 0) ? params[0] : null;
                var o1 = (params != null && params.length > 1) ? params[1] : null;
                var dadOfs:Float = 60;
                var bfOfs:Float = 60;
                if (hasText(o0) && !isReset(o0)) dadOfs = parseFloatLoose(o0, 60);
                if (hasText(o1) && !isReset(o1)) bfOfs = parseFloatLoose(o1, dadOfs);
                else bfOfs = dadOfs;
                if (Math.isNaN(dadOfs)) dadOfs = 60;
                if (Math.isNaN(bfOfs)) bfOfs = dadOfs;
                try {
                    playState.mechiCamOverride = true;
                    playState.mechiCamDadOfs = dadOfs;
                    playState.mechiCamBfOfs = bfOfs;
                } catch (e:Dynamic) {}

            // ofisetiDad / ofisetiBF: sets base camera positions.
            // Value 1: X
            // Value 2: Y
            case 'ofisetiDad' | 'OfisetiDad':
                if (playState == null) return;
                var dx0 = (params != null && params.length > 0) ? params[0] : null;
                var dy0 = (params != null && params.length > 1) ? params[1] : null;
                try {
                    playState.mechiCamOverride = true;
                    playState.mechiCamDadX = parseFloatLoose(dx0, playState.mechiCamDadX);
                    playState.mechiCamDadY = parseFloatLoose(dy0, playState.mechiCamDadY);
                } catch (e:Dynamic) {}
            case 'ofisetiBF' | 'OfisetiBF':
                if (playState == null) return;
                var bx0 = (params != null && params.length > 0) ? params[0] : null;
                var by0 = (params != null && params.length > 1) ? params[1] : null;
                try {
                    playState.mechiCamOverride = true;
                    playState.mechiCamBfX = parseFloatLoose(bx0, playState.mechiCamBfX);
                    playState.mechiCamBfY = parseFloatLoose(by0, playState.mechiCamBfY);
                } catch (e:Dynamic) {}

            // "-fest" variants: set base positions AND snap camera instantly.
            case 'ofisetiDad-fest' | 'OfisetiDad-fest':
                if (playState == null) return;
                var dfx0 = (params != null && params.length > 0) ? params[0] : null;
                var dfy0 = (params != null && params.length > 1) ? params[1] : null;
                try {
                    playState.mechiCamOverride = true;
                    playState.mechiCamDadX = parseFloatLoose(dfx0, playState.mechiCamDadX);
                    playState.mechiCamDadY = parseFloatLoose(dfy0, playState.mechiCamDadY);
                    if (playState.camFollow != null) playState.camFollow.set(playState.mechiCamDadX, playState.mechiCamDadY);
                    if (playState.camFollowPos != null) playState.camFollowPos.setPosition(playState.mechiCamDadX, playState.mechiCamDadY);
                } catch (e:Dynamic) {}
            case 'ofisetiBF-fest' | 'OfisetiBF-fest':
                if (playState == null) return;
                var bfx0 = (params != null && params.length > 0) ? params[0] : null;
                var bfy0 = (params != null && params.length > 1) ? params[1] : null;
                try {
                    playState.mechiCamOverride = true;
                    playState.mechiCamBfX = parseFloatLoose(bfx0, playState.mechiCamBfX);
                    playState.mechiCamBfY = parseFloatLoose(bfy0, playState.mechiCamBfY);
                    if (playState.camFollow != null) playState.camFollow.set(playState.mechiCamBfX, playState.mechiCamBfY);
                    if (playState.camFollowPos != null) playState.camFollowPos.setPosition(playState.mechiCamBfX, playState.mechiCamBfY);
                } catch (e:Dynamic) {}

            // Fades the game camera (camGame) alpha.
            // Value 1: out/hide => 0, in/show => 1, or a number 0..1
            // Value 2: duration seconds (default 0.5)
            case 'Cam Switch' | 'Camera Switch' | 'Cam Fade' | 'Camera Fade' | 'CamGame Fade' | 'Game Cam Fade':
                if (playState == null) return;
                var f0 = (params != null && params.length > 0) ? params[0] : null;
                var f1 = (params != null && params.length > 1) ? params[1] : null;
                var affectHudToo:Bool = false;
                if (hasText(f0)) {
                    var tok:String = Std.string(f0);
                    tok = (tok != null) ? tok.trim().toLowerCase() : '';
                    if (tok == 'on2' || tok == 'off2') {
                        affectHudToo = true;
                        // Strip the trailing "2" so we reuse the same parser logic.
                        tok = tok.substr(0, tok.length - 1);
                        f0 = tok;
                    }
                }
                var targetAlpha:Float = parseFadeTargetAlpha(f0, 0);
                var dur:Float = parseFloatLoose(f1, 0.5);
                if (Math.isNaN(dur) || dur < 0) dur = 0;
                if (dur > 20) dur = 20;
                applyCameraFade(FlxG.camera, targetAlpha, dur);
                if (affectHudToo) applyCameraFade(playState.camHUD, targetAlpha, dur);

            // Fades the HUD camera (camHUD) alpha.
            // Value 1: out/hide => 0, in/show => 1, or a number 0..1
            // Value 2: duration seconds (default 0.5)
            case 'HUD Switch' | 'HUD Fade' | 'CamHUD Fade':
                if (playState == null) return;
                var hf0 = (params != null && params.length > 0) ? params[0] : null;
                var hf1 = (params != null && params.length > 1) ? params[1] : null;
                var hudTarget:Float = parseFadeTargetAlpha(hf0, 0);
                var hudDur:Float = parseFloatLoose(hf1, 0.5);
                if (Math.isNaN(hudDur) || hudDur < 0) hudDur = 0;
                if (hudDur > 20) hudDur = 20;
                applyCameraFade(playState.camHUD, hudTarget, hudDur);

            // Fades both camGame and camHUD.
            // Value 1:
            //  - single target => applies to both
            //  - "camTarget,hudTarget" => separate targets
            //    targets: out/hide => 0, in/show => 1, or number 0..1
            // Value 2: duration seconds (default 0.5)
            case 'Cam/HUD Fade' | 'Cam HUD Fade' | 'Camera HUD Fade' | 'Hide HUD and Camera' | 'Show HUD and Camera' | 'Cam/HUD Switch' | 'Cam HUD Switch' | 'Camera HUD Switch':
                if (playState == null) return;
                var cf0 = (params != null && params.length > 0) ? params[0] : null;
                var cf1 = (params != null && params.length > 1) ? params[1] : null;

                var camTarget:Float = 0;
                var hudTarget2:Float = 0;
                if (hasText(cf0)) {
                    var raw:String = Std.string(cf0);
                    raw = (raw != null) ? raw.trim() : '';
                    if (raw.indexOf(',') != -1) {
                        var parts = raw.split(',');
                        camTarget = parseFadeTargetAlpha(parts[0], 0);
                        hudTarget2 = (parts.length > 1) ? parseFadeTargetAlpha(parts[1], camTarget) : camTarget;
                    } else {
                        camTarget = parseFadeTargetAlpha(cf0, 0);
                        hudTarget2 = camTarget;
                    }
                } else {
                    camTarget = 0;
                    hudTarget2 = 0;
                }

                var bothDur:Float = parseFloatLoose(cf1, 0.5);
                if (Math.isNaN(bothDur) || bothDur < 0) bothDur = 0;
                if (bothDur > 20) bothDur = 20;
                applyCameraFade(FlxG.camera, camTarget, bothDur);
                applyCameraFade(playState.camHUD, hudTarget2, bothDur);

            default:
                // Keep quiet by default to avoid log spam.
        }
    }
}

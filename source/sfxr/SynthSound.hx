package sfxr;

import haxe.io.Bytes;
import haxe.io.BytesOutput;
import lime.app.Future;
import lime.media.AudioBuffer;
import openfl.media.Sound;

/** Turns sfxr's 16-bit mono PCM into a `Sound` that `FlxG.sound.play()` accepts. */
class SynthSound
{
	public static inline var SAMPLE_RATE = 44100;

	/**
		Native (Android, iOS, desktop): ready at once, the samples go straight to OpenAL.
		HTML5: ready after the browser decodes it, a few milliseconds later.
	**/
	public static function make(pcm:Bytes):Future<Sound>
	{
		#if html5
		// Lime 8.2/8.3's AudioBuffer.fromBytes forces Howler's HTML5 audio-element mode (laggy, and iOS ignores its
		// volume), and loadPCMFromByteArray is silent on HTML5. So make the Howl here and let Howler decode the WAV
		// through Web Audio. Lime 8.4 fixes fromBytes; this can become AudioBuffer.fromBytes(wav(pcm)) after that.
		var promise = new lime.app.Promise<Sound>();
		var howl = new lime.media.howlerjs.Howl({
			src: ["data:audio/wav;base64," + haxe.crypto.Base64.encode(wav(pcm))],
			format: ["wav"],
			preload: true
		});
		var buffer = new AudioBuffer();
		buffer.src = howl;
		howl.on("load", function() promise.complete(Sound.fromAudioBuffer(buffer)));
		howl.on("loaderror", function(_, msg) promise.error(msg));
		return promise.future;
		#else
		var buffer = new AudioBuffer();
		buffer.bitsPerSample = 16;
		buffer.channels = 1;
		buffer.sampleRate = SAMPLE_RATE;
		buffer.data = lime.utils.UInt8Array.fromBytes(pcm);
		return Future.withValue(Sound.fromAudioBuffer(buffer));
		#end
	}

	/** A WAV file holding `pcm`. */
	public static function wav(pcm:Bytes):Bytes
	{
		var o = new BytesOutput();
		o.bigEndian = false;
		o.writeString("RIFF");
		o.writeInt32(36 + pcm.length);
		o.writeString("WAVEfmt ");
		o.writeInt32(16);
		o.writeUInt16(1); // PCM
		o.writeUInt16(1); // mono
		o.writeInt32(SAMPLE_RATE);
		o.writeInt32(SAMPLE_RATE * 2);
		o.writeUInt16(2);
		o.writeUInt16(16);
		o.writeString("data");
		o.writeInt32(pcm.length);
		o.write(pcm);
		return o.getBytes();
	}
}

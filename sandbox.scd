// startup stuff
(
s.boot;
)

// teardown stuff
(
Server.killAll;
)

// cleanup stuff
(
s.freeAll;
s.stop;
)

// show tree
s.plotTree

/*
 * INSTRUMENT DEFINITIONS
 */

(
SynthDef.new(\bassdrum, {
	arg synthDur = 0.2, reverbMix = 0.3, reverbRoom = 0.5, f1, f2, f3, fend, attack, release, mul, curve;
	var aenv = EnvGen.kr(Env([0, 1, 1, 0], [attack, max(synthDur - attack - release), release], curve: curve), doneAction: Done.freeSelf);
	var sig = 0;
	var fenv;
	var free_env;

	[f1, f2, f3].do({ |f|
		('Frequency ' ++ f).postln;
		fenv = EnvGen.kr(Env([f, fend], [synthDur]));
		sig = sig + SinOsc.ar(freq: fenv, mul: mul * aenv);
	});
	// reverb
	sig = FreeVerb.ar(sig, reverbMix, reverbRoom, damp: 0);
	// longer envelope to free synth after reverb tail
	free_env = EnvGen.kr(Env([1, 1, 0], [synthDur, synthDur * 2]), doneAction: Done.freeSelf);
	sig = sig * free_env;
	Out.ar([0, 1], sig);
}).add
)

(
SynthDef.new(\snaredrum, {
	arg synthDur = 0.2, reverbMix = 0.3, reverbRoom = 0.5, attack, release, mul, curve;
	var sig, aenv_noise, aenv_pitch, pitch_hold, pitch_dur, free_env;

	sig = 0;

	// noise component
	aenv_noise = EnvGen.kr(Env([0, 1, 1, 0], [attack, max(synthDur - attack - release), release],
		curve: curve));/*doneAction: Done.freeSelf); */
	sig = sig + WhiteNoise.ar(mul * aenv_noise * 0.25);
	sig = sig + BrownNoise.ar(mul * aenv_noise * 0.25);
	sig = sig + PinkNoise.ar(mul * aenv_noise * 0.25);
	sig = BBandPass.ar(sig, freq: 10000, bw: 4);
	// pitch component
	pitch_hold = 0.2;
	pitch_dur = synthDur * 1;
	aenv_pitch = EnvGen.kr(Env([0, 1, 1, 0], [0, max(pitch_dur - pitch_hold), pitch_hold], curve: \exponential));
	sig = sig + SinOsc.ar(freq: 500, mul: mul * aenv_pitch * 0.125);
	sig = sig + SinOsc.ar(freq: 2000, mul: mul * aenv_pitch * 0.125);
	// reverb
	sig = FreeVerb.ar(sig, reverbMix, reverbRoom, damp: 0);
	// longer envelope to free synth after reverb tail
	free_env = EnvGen.kr(Env([1, 1, 0], [synthDur, synthDur * 2]), doneAction: Done.freeSelf);
	sig = sig * free_env;

	//output
	Out.ar([0, 1], sig);
}).add
)

(
SynthDef.new(\chord, {
	arg synthDur = 0.25, attack = 0.1, release = 0.1, gate = 1, chord;
	var sig = 0, aenv, note1, note2, note3;
	aenv = EnvGen.kr(Env([0, 1, 1, 0], [attack, max(synthDur - attack - release), release], curve: \lin),
		             gate: 1, doneAction: Done.freeSelf);

	// construct chord
	chord.do({ |note|
		sig = sig + SinOsc.ar(freq: note.midicps, mul: 0.1 * aenv);
	});

	//output
	Out.ar([0, 1], sig);
}).add
)

/*
 * SEQUENCES
 */
(

var note_c = 60;
var note_cs = 61;
var note_d = 62;
var note_ds = 63;
var note_e = 64;
var note_f = 65;
var note_fs = 66;
var note_g = 67;
var note_gs = 68;
var note_a = 69;
var note_as = 70;
var note_b = 71;

var notes = [
	note_c,
	note_cs,
	note_d,
	note_ds,
	note_e,
	note_f,
	note_fs,
	note_g,
	note_gs,
	note_a,
	note_as,
	note_b,
];

// triads
var maj = { |note| [note, note + 4, note + 7] };
var min = { |note| [note, note + 3, note + 7] };
var dim = { |note| [note, note + 3, note + 6] };

// sus chords
var sus4 = { |note| [note, note + 5, note + 7] };

//7th chords
var maj7 = { |note| maj.(note) ++ [note + 11] };
var dom7 = { |note| maj.(note) ++ [note + 10] };
var min7 = { |note| min.(note) ++ [note + 10] };
var dim7 = { |note| dim.(note) ++ [note + 9] };

// 9th chords
var maj9 = { |note| maj7.(note) ++ [note + 14] };
var min9 = { |note| min7.(note) ++ [note + 14] };

// flat 5 chords
var majb5 = { |note| [note, note + 4, note + 6] };
var min7b5 = { |note| dim.(note) ++ [note + 10] };
var min9b5 = { |note| min7b5.(note) ++ [note + 14] };

~invertChord = { |chord, prevChord|
	var inversions = [
		chord,
		(chord[1..] ++ [chord[0] + 12]).sort,
		((chord[2..] ++ [chord[0] + 12, chord[1] + 12]).sort)
	];

	var distances = inversions.collect({ |inv|
		var dist = 0;
		inv.do({ |note, i|
			if (i < prevChord.size, {
				dist = dist + (note - prevChord[i]).abs
			});
		});
		dist
	});

	inversions[distances.minIndex];
};

~chords_pad = [
	maj9.(note_c),
	min7.(note_a),
	min9.(note_d),
	min7.(note_e),
	min7b5.(note_f),
];
~durations_pad = [
	8, 2, 2, 2, 2
];
~sdur_pad = [
	2.0, 1, 1, 1, 1
];

~durations_kick = [2/4, 5/4, 1/4, 1/4, 13/4, 2/4, 1/4, 1/4, 1/4, 2/4, 1/4, 1/2];
~durations_snare = [5/2, 3/4, 3/4, 1, 1, 1, 1];
~muls_snare = [0, 1, 1, 0, 1, 0, 1];

// this sounds like shit lol

Pdef(\pattern, Ppar([
    Pbind(*[
        instrument: \bassdrum,
		synthDur: 0.175,
		f1: 70,
		f2: 100,
		f3: 200,
		fend: 20,
        attack: 0.000,
        release: 1/8,
        mul:0.4,
        dur: Pseq(~durations_kick, inf),
    ]),
	Pbind(*[
		instrument: \snaredrum,
		reverbMix: 0.5,
		reverbRoom: 0.5,
        attack: 0,
        release: 0.02,
		mul: Pseq(~muls_snare * 0.75, inf),
		dur: Pseq(~durations_snare, inf),
		synthDur: 0.2,
		curve: \lin
    ]),
	Pbind(*[
        instrument: \chord,
		mul: Pseq(~muls_snare * 0.75, inf),
		dur: Pseq(~durations_pad, inf),
		chord: Pseq(~chords_pad, inf),
		synthDur: Pseq(~sdur_pad, inf),
		gate: 0,
    ])
]).play(TempoClock(140 / 60));
)

)

/*
 * SANDBOX
 * Use these to play single hits of each instrument on its own.
 */

// create bassdrum instance
(
var fend = 20;
var dur = 0.25;
var attack = 0.002;
var release = 0.1;
var mul = 0.4;
var curve = \lin;

var bassdrum = Synth.new(\bassdrum, [\f1, 85, \f2,
	100, \f3, 200, \fend, fend, \dur, dur,
	                       \attack, attack, \release, release, \mul, mul, \curve, curve]);
)

// create snaredrum instance
(
var dur = 0.15;
var attack = 0.0;
var release = 0.1;
var mul = 0.4;
var curve = \lin;

var snaredrum = Synth.new(\snaredrum, [\synthDur, dur, \attack, attack, \release, release,
	                   \mul, mul, \curve, curve]);
)

// create chord instance
(
Synth.new(\chord, [\mul, 0.4, \synthDur, 5, \chord, [60, 64, 67]]);
)

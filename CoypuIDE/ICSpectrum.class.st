"
I am a spectrum analyser in the manner of the Web Audio AnalyserNode: process: takes the latest size samples, applies a Blackman window, runs a radix-2 FFT and keeps, for each of the size / 2 bins, a magnitude smoothed over time and its value in dBFS.

```language=Pharo
	| analyser |
	analyser := ICSpectrum new: 2048.
	analyser process: (Float32Array new: 2048 withAll: 0.5).
	analyser decibels first.
```

Magnitudes are normalized by my size, so a full-scale sine centered on a bin reads about -13.6 dB (the coherent gain of the Blackman window, 0.42, halved).
smoothing: is the weight of the previous frame (0 to 1, 0.8 by default like the AnalyserNode); 0 shows every frame as it is.
Bin k (decibelAt: k, 0 is DC) holds the frequency k * sampleRate / size. A bin that has never seen any signal reads Float negativeInfinity.
"
Class {
	#name : 'ICSpectrum',
	#superclass : 'Object',
	#instVars : [
		'size',
		'window',
		'reversed',
		'cosines',
		'sines',
		'real',
		'imaginary',
		'magnitudes',
		'decibels',
		'smoothing'
	],
	#category : 'CoypuIDE-oscilloscope',
	#package : 'CoypuIDE',
	#tag : 'oscilloscope'
}

{ #category : 'instance creation' }
ICSpectrum class >> new [

	^ self new: 2048
]

{ #category : 'instance creation' }
ICSpectrum class >> new: aPowerOfTwo [

	^ self basicNew
		  initializeSize: aPowerOfTwo;
		  yourself
]

{ #category : 'accessing' }
ICSpectrum >> binCount [

	^ size // 2
]

{ #category : 'accessing' }
ICSpectrum >> decibelAt: aBin [
	"aBin from 0 (DC) to binCount - 1"

	^ decibels at: aBin + 1
]

{ #category : 'accessing' }
ICSpectrum >> decibels [

	^ decibels
]

{ #category : 'processing' }
ICSpectrum >> fft [
	"in place, iterative radix-2 decimation in time; real and imaginary are already in bit-reversed order"

	| half |
	half := 1.
	[ half < size ] whileTrue: [
		| stride |
		stride := size // (2 * half).
		1 to: size by: 2 * half do: [ :start |
			0 to: half - 1 do: [ :k |
				| a b wr wi br bi tr ti |
				wr := cosines at: k * stride + 1.
				wi := sines at: k * stride + 1.
				a := start + k.
				b := a + half.
				br := real at: b.
				bi := imaginary at: b.
				tr := wr * br + (wi * bi).
				ti := wr * bi - (wi * br).
				real at: b put: (real at: a) - tr.
				imaginary at: b put: (imaginary at: a) - ti.
				real at: a put: (real at: a) + tr.
				imaginary at: a put: (imaginary at: a) + ti ] ].
		half := half * 2 ]
]

{ #category : 'initialization' }
ICSpectrum >> initializeSize: aPowerOfTwo [

	| bits twoPi |
	(aPowerOfTwo isInteger and: [ aPowerOfTwo >= 2 and: [ aPowerOfTwo isPowerOfTwo ] ])
		ifFalse: [ ^ self error: 'the size of a spectrum is a power of two' ].
	size := aPowerOfTwo.
	smoothing := 0.8.
	bits := size highBit - 1.
	twoPi := 2 * Float pi.
	"Blackman, as in the AnalyserNode"
	window := Float64Array new: size.
	0 to: size - 1 do: [ :i |
		window
			at: i + 1
			put: 0.42 - (0.5 * (twoPi * i / size) cos) + (0.08 * (2 * twoPi * i / size) cos) ].
	reversed := (0 to: size - 1) collect: [ :i |
		            | r |
		            r := 0.
		            0 to: bits - 1 do: [ :bit |
		            r := r bitOr: ((i bitAt: bit + 1) bitShift: bits - 1 - bit) ].
		            r + 1 ].
	"twiddles e^(-2 pi i k / size) = cos - i sin; the minus sign lives in fft"
	cosines := Float64Array new: size // 2.
	sines := Float64Array new: size // 2.
	0 to: size // 2 - 1 do: [ :k |
		cosines at: k + 1 put: (twoPi * k / size) cos.
		sines at: k + 1 put: (twoPi * k / size) sin ].
	real := Float64Array new: size.
	imaginary := Float64Array new: size.
	magnitudes := Float64Array new: size // 2.
	decibels := Float64Array new: size // 2 withAll: Float negativeInfinity
]

{ #category : 'processing' }
ICSpectrum >> process: aSampleArray [
	"analyse the latest size samples of aSampleArray (at least size long); update my smoothed magnitudes and decibels"

	| offset |
	offset := aSampleArray size - size.
	offset < 0 ifTrue: [ ^ self error: 'not enough samples for my size' ].
	1 to: size do: [ :i |
		| j |
		j := reversed at: i.
		real at: j put: (aSampleArray at: offset + i) asFloat * (window at: i).
		imaginary at: j put: 0.0 ].
	self fft.
	1 to: size // 2 do: [ :k |
		| re im m |
		re := real at: k.
		im := imaginary at: k.
		m := smoothing * (magnitudes at: k) + (1.0 - smoothing * ((re * re + (im * im)) sqrt / size)).
		magnitudes at: k put: m.
		decibels at: k put: (m > 0.0
				 ifTrue: [ 20.0 * m log ]
				 ifFalse: [ Float negativeInfinity ]) ]
]

{ #category : 'initialization' }
ICSpectrum >> reset [
	"forget the past frames"

	magnitudes atAllPut: 0.0.
	decibels atAllPut: Float negativeInfinity
]

{ #category : 'accessing' }
ICSpectrum >> size [

	^ size
]

{ #category : 'accessing' }
ICSpectrum >> smoothing [

	^ smoothing
]

{ #category : 'accessing' }
ICSpectrum >> smoothing: aNumber [
	"the weight of the previous frame, from 0 (none) to 1 (frozen)"

	smoothing := (aNumber asFloat max: 0.0) min: 1.0
]

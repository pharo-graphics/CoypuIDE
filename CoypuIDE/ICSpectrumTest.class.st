"
I test ICSpectrum on synthetic signals: silence, a full-scale sine centered on bin 64 of 2048 (period 32 samples), and smoothing between frames.
"
Class {
	#name : 'ICSpectrumTest',
	#superclass : 'TestCase',
	#instVars : [
		'analyser'
	],
	#category : 'CoypuIDE-tests',
	#package : 'CoypuIDE',
	#tag : 'tests'
}

{ #category : 'running' }
ICSpectrumTest >> setUp [

	super setUp.
	analyser := ICSpectrum new: 2048
]

{ #category : 'signals' }
ICSpectrumTest >> sineOfPeriod: aPeriod size: aSize [

	^ (Float32Array new: aSize) collectWithIndex: [ :zero :i | (i - 1 * 2 * Float pi / aPeriod) sin ]
]

{ #category : 'tests' }
ICSpectrumTest >> testBinCount [

	self assert: analyser binCount equals: 1024.
	self assert: analyser decibels size equals: 1024
]

{ #category : 'tests' }
ICSpectrumTest >> testFarBinsOfASineAreLow [
	"the Blackman window keeps the leakage below -58 dB"

	analyser smoothing: 0.
	analyser process: (self sineOfPeriod: 32 size: 2048).
	self assert: (analyser decibelAt: 200) < -70.
	self assert: (analyser decibelAt: 10) < -70
]

{ #category : 'tests' }
ICSpectrumTest >> testOnlyTheLatestSamplesCount [

	| signal |
	analyser smoothing: 0.
	signal := Float32Array new: 4096.
	(self sineOfPeriod: 32 size: 2048) withIndexDo: [ :s :i | signal at: 2048 + i put: s ].
	analyser process: signal.
	self assert: (analyser decibelAt: 64) closeTo: 20 * 0.21 log precision: 0.05
]

{ #category : 'tests' }
ICSpectrumTest >> testSilenceIsMinusInfinity [

	analyser process: (Float32Array new: 2048).
	self assert: (analyser decibels allSatisfy: [ :db | db = Float negativeInfinity ])
]

{ #category : 'tests' }
ICSpectrumTest >> testSineIsAPeakOnItsBin [
	"a full-scale sine: amplitude 1/2 per side times the 0.42 gain of the window"

	| peak |
	analyser smoothing: 0.
	analyser process: (self sineOfPeriod: 32 size: 2048).
	self assert: (analyser decibelAt: 64) closeTo: 20 * 0.21 log precision: 0.05.
	peak := (0 to: analyser binCount - 1) detectMax: [ :k | analyser decibelAt: k ].
	self assert: peak equals: 64
]

{ #category : 'tests' }
ICSpectrumTest >> testSizeIsAPowerOfTwo [

	self should: [ ICSpectrum new: 1000 ] raise: Error.
	self should: [ ICSpectrum new: 1 ] raise: Error.
	self assert: (ICSpectrum new: 512) binCount equals: 256
]

{ #category : 'tests' }
ICSpectrumTest >> testSmoothingWeighsThePreviousFrame [
	"from silence, one frame at smoothing 0.8 brings a fifth of the magnitude; reset forgets it"

	analyser process: (self sineOfPeriod: 32 size: 2048).
	self assert: (analyser decibelAt: 64) closeTo: 20 * (0.2 * 0.21) log precision: 0.05.
	analyser reset.
	self assert: (analyser decibelAt: 64) equals: Float negativeInfinity
]

{ #category : 'tests' }
ICSpectrumTest >> testTooFewSamples [

	self should: [ analyser process: (Float32Array new: 100) ] raise: Error
]

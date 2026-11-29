"
I am a Bloc oscilloscope for the output of a PhuckVM (ChucK running in libphuck).

Every refreshDelay (15 times a second) I ask my source for its latest output samples with scopeInto: (PhuckVM answers a mono mix of all output channels, copied by the audio callback into a lock-free ring buffer). I find the latest rising zero crossing, so a periodic wave stands still, and draw span samples as a single polyline.

Behind the wave, in the same window, I draw the spectrum of the same samples as a filled curve, like the WebChucK IDE visualizer: my analyser (an ICSpectrum, a smoothed FFT of all my samples) gives one dBFS value per bin. Frequency runs on a logarithmic axis from the first bin (about 23 Hz at 48 kHz with 2048 samples) on the left to Nyquist on the right; 0 dB is at the top and minDecibels at the bottom.

Like the other CoypuIDE displays I poll from the UI thread: the audio thread never waits for me, I redraw only when new audio arrived, and my task ends with my window.

The FFT does not run in the UI thread: openInWindow starts my analyser process at Processor systemBackgroundPriority (20, just above the idle process), so every other Smalltalk process (UI, Bloc, Morphic, sockets) goes first. On each new audio frame refresh copies the samples for it and wakes it; the spectrum I draw is the latest one it finished (one refresh behind the wave), and when it is starved the spectrum simply updates less often. It ends by itself once I leave my window (or with stopAnalysing). Without it, as in my tests, refresh analyses synchronously.

```language=Pharo
	PhuckVM uniqueInstance openScope.
	(ICPhuckScope on: PhuckVM uniqueInstance) span: 256; openInWindow.
```

openInWindow opens a 200 x 100 Morphic-hosted window in the bottom right corner of the Pharo world, above the taskbar.
My colors come from the Pharo theme in use (Smalltalk ui theme): its background, its border color for the center line, its success color for the trace and its warning color for the spectrum.

span: is the zoom: how many samples go across my width (2 to half my buffer).
My source can be any object answering scopeInto: aFloatArray (fill it, answer a frame counter or nil).
"
Class {
	#name : 'ICPhuckScope',
	#superclass : 'BlElement',
	#instVars : [
		'source',
		'samples',
		'span',
		'trace',
		'centerLine',
		'lastPosition',
		'analyser',
		'spectrum',
		'columnBins',
		'pending',
		'analysisReady',
		'analysisProcess'
	],
	#category : 'CoypuIDE-oscilloscope',
	#package : 'CoypuIDE',
	#tag : 'oscilloscope'
}

{ #category : 'instance creation' }
ICPhuckScope class >> on: aSource [

	^ self new
		  source: aSource;
		  yourself
]

{ #category : 'analysing' }
ICPhuckScope >> analyse [
	"hand my samples to my analyser process, or analyse them here when it does not run"

	self isAnalysing ifFalse: [ ^ analyser process: samples ].
	pending replaceFrom: 1 to: samples size with: samples startingAt: 1.
	"one wake-up at most: a starved analyser skips frames instead of queueing them"
	analysisReady isSignaled ifFalse: [ analysisReady signal ]
]

{ #category : 'accessing' }
ICPhuckScope >> analyser [

	^ analyser
]

{ #category : 'analysing' }
ICPhuckScope >> analysisPriority [

	^ Processor systemBackgroundPriority
]

{ #category : 'analysing' }
ICPhuckScope >> analysisProcess [

	^ analysisProcess
]

{ #category : 'accessing' }
ICPhuckScope >> backColor [

	^ self theme backgroundColor
]

{ #category : 'drawing' }
ICPhuckScope >> binsForColumns: columns [
	"the fractional bin at the left edge of each column, plus one past the last: bin maxBin ** (x / (columns - 1)); cached until my width changes"

	| logMax |
	(columnBins notNil and: [ columnBins size = (columns + 1) ]) ifTrue: [ ^ columnBins ].
	logMax := (analyser binCount - 1) ln.
	^ columnBins := (0 to: columns) collect: [ :x | (logMax * x / (columns - 1)) exp ]
]

{ #category : 'accessing' }
ICPhuckScope >> defaultExtent [
	"the size of my screen, without the window frame: a quarter of the world's width and a fifth of its height"

	| world |
	world := self currentWorld extent.
	^ (world x / 4) rounded @ (world y / 5) rounded
]

{ #category : 'drawing' }
ICPhuckScope >> drawTrace [
	"rebuild the geometry of my two layers for my current size"

	| w h |
	w := self width.
	h := self height.
	(w < 2 or: [ h < 2 ]) ifTrue: [ ^ self ].
	centerLine geometry: (BlPolylineGeometry vertices: {
				 (0 @ (h / 2)).
				 (w @ (h / 2)) }).
	spectrum geometry: (BlPolygonGeometry vertices: (self spectrumVerticesFor: w @ h)).
	trace geometry: (BlPolylineGeometry vertices: (self verticesFor: w @ h))
]

{ #category : 'initialization' }
ICPhuckScope >> initialize [

	super initialize.
	samples := Float32Array new: 2048.
	span := 1024.
	analyser := ICSpectrum new: samples size.
	"I refresh 15 times a second: 0.64 at 15 Hz smooths like the AnalyserNode's 0.8 at 30 Hz"
	analyser smoothing: 0.64.
	pending := Float32Array new: samples size.
	analysisReady := Semaphore new.
	self
		extent: self defaultExtent;
		background: self backColor;
		layout: BlFrameLayout new.
	spectrum := self newSpectrumLayer.
	centerLine := self newLayerColored: self markerColor width: 1.
	trace := self newLayerColored: self traceColor width: 1.5.
	"the spectrum first, so that it lies behind the wave"
	self addChildren: {
			spectrum.
			centerLine.
			trace }.
	self addEventHandlerOn: BlElementExtentChangedEvent do: [ :evt | self drawTrace ]
]

{ #category : 'analysing' }
ICPhuckScope >> isAnalysing [

	^ analysisProcess notNil and: [ analysisProcess isTerminated not ]
]

{ #category : 'accessing' }
ICPhuckScope >> markerColor [

	^ self theme borderColor
]

{ #category : 'accessing' }
ICPhuckScope >> minDecibels [
	"the level at my bottom edge, as in the WebChucK IDE"

	^ -120
]

{ #category : 'opening' }
ICPhuckScope >> moveToBottomRightOf: aSpace [
	"place the Morphic window hosting aSpace in the bottom right corner of the world, inside its clear area (above the taskbar, below the menu bar)"

	aSpace hostSpaceDo: [ :host |
			| window |
			window := host morphicWindow.
			window position: self currentWorld clearArea bottomRight - window extent ]
]

{ #category : 'initialization' }
ICPhuckScope >> newLayerColored: aColor width: aNumber [
	"a transparent child filling me, whose polyline geometry is stroked by its border"

	^ BlElement new
		  geometry: (BlPolylineGeometry vertices: {
						   (0 @ 0).
						   (1 @ 0) });
		  background: Color transparent;
		  outskirts: BlOutskirts centered;
		  border: (BlBorder paint: aColor width: aNumber);
		  constraintsDo: [ :c |
				  c horizontal matchParent.
				  c vertical matchParent ];
		  yourself
]

{ #category : 'initialization' }
ICPhuckScope >> newSpectrumLayer [
	"a child filling me, whose polygon geometry is filled with a light shade of the spectrum color and outlined with it"

	^ BlElement new
		  geometry: (BlPolygonGeometry vertices: {
					   (0 @ 0).
					   (1 @ 0).
					   (1 @ 1) });
		  background: (self spectrumColor alpha: 0.25);
		  outskirts: BlOutskirts centered;
		  border: (BlBorder paint: self spectrumColor width: 1);
		  constraintsDo: [ :c |
			  c horizontal matchParent.
			  c vertical matchParent ];
		  yourself
]

{ #category : 'opening' }
ICPhuckScope >> openInWindow [
	"open me in a resizable Morphic-hosted window in the bottom right corner, polling my source until it closes"

	| space |
	space := BlSpace new.
	space useMorphicHost.
	space title: 'Phuck scope'.
	space extent: self defaultExtent.
	self constraintsDo: [ :c |
			c horizontal matchParent.
			c vertical matchParent ].
	space root
		background: self backColor;
		addChild: self.
	self startAnalysing.
	self watchEvery: self refreshDelay.
	space show.
	"the Morphic window exists only once the space is shown in the UI thread: move it from there"
	space enqueueTask: (BlTaskAction new
			 action: [ self moveToBottomRightOf: space ];
			 yourself).
	^ space
]

{ #category : 'live refresh' }
ICPhuckScope >> refresh [
	"poll my source; redraw only when new audio arrived"

	| position |
	source ifNil: [ ^ self ].
	position := source scopeInto: samples.
	(position isNil or: [ position = lastPosition ]) ifTrue: [ ^ self ].
	lastPosition := position.
	self analyse.
	self drawTrace
]

{ #category : 'live refresh' }
ICPhuckScope >> refreshDelay [

	"15 times a second: enough for the eye, and half the drawing of 30"

	^ 66 milliSeconds
]

{ #category : 'accessing' }
ICPhuckScope >> samples [

	^ samples
]

{ #category : 'accessing' }
ICPhuckScope >> source [

	^ source
]

{ #category : 'accessing' }
ICPhuckScope >> source: anObject [

	source := anObject
]

{ #category : 'accessing' }
ICPhuckScope >> span [

	^ span
]

{ #category : 'accessing' }
ICPhuckScope >> span: anInteger [
	"how many samples go across my width; at most half my buffer, so a trigger point always leaves span samples after it"

	span := (anInteger max: 2) min: samples size // 2.
	self drawTrace
]

{ #category : 'accessing' }
ICPhuckScope >> spectrumColor [

	^ self theme warningTextColor
]

{ #category : 'drawing' }
ICPhuckScope >> spectrumVerticesFor: anExtent [
	"a closed outline: up from the bottom left corner, one vertex per pixel column, down to the bottom right corner.
	Column x shows bin maxBin ** (x / (columns - 1)), from bin 1 to the last one (logarithmic frequency); where a column covers several bins it shows the loudest, where a bin spans several columns it is interpolated"

	| columns maxBin w h levelAt bins |
	w := anExtent x.
	h := anExtent y.
	columns := w rounded max: 2.
	maxBin := analyser binCount - 1.
	levelAt := [ :k | ((analyser decibelAt: k) max: self minDecibels) min: 0 ].
	bins := self binsForColumns: columns.
	^ Array streamContents: [ :out |
		  out nextPut: 0 @ h.
		  0 to: columns - 1 do: [ :x |
			  | from to db |
			  from := (bins at: x + 1) min: maxBin.
			  to := ((bins at: x + 2) min: maxBin + 1) floor - 1.
			  db := to >= from ceiling
				        ifTrue: [ (from ceiling to: to) inject: self minDecibels into: [ :loudest :k | loudest max: (levelAt value: k) ] ]
				        ifFalse: [
					        | k t |
					        k := from floor min: maxBin - 1.
					        t := from - k.
					        (levelAt value: k) * (1 - t) + ((levelAt value: k + 1) * t) ].
			  out nextPut: x * w / (columns - 1) @ (db / self minDecibels * h) ].
		  out nextPut: w @ h ]
]

{ #category : 'analysing' }
ICPhuckScope >> startAnalysing [
	"run my FFT in a low-priority process while I am in a window; it checks every half second whether I still am"

	self isAnalysing ifTrue: [ ^ self ].
	analysisProcess := [
	                   [ self isAttachedToSceneGraph ] whileTrue: [
		                   (analysisReady waitTimeoutMilliseconds: 500) ifFalse: [ analyser process: pending ] ] ]
		                   forkAt: self analysisPriority
		                   named: 'Phuck scope FFT'
]

{ #category : 'analysing' }
ICPhuckScope >> stopAnalysing [

	analysisProcess ifNotNil: [ :p | p terminate ].
	analysisProcess := nil
]

{ #category : 'accessing' }
ICPhuckScope >> theme [

	^ Smalltalk ui theme
]

{ #category : 'accessing' }
ICPhuckScope >> traceColor [

	^ self theme successTextColor
]

{ #category : 'drawing' }
ICPhuckScope >> triggerIndex [
	"the latest rising zero crossing that still leaves span samples after it; 1 when there is none (silence, DC)"

	samples size - span + 1 to: 2 by: -1 do: [ :i | ((samples at: i - 1) < 0.0 and: [ (samples at: i) >= 0.0 ]) ifTrue: [ ^ i ] ].
	^ 1
]

{ #category : 'drawing' }
ICPhuckScope >> verticesFor: anExtent [
	"one vertex per pixel column, from the trigger point; samples clamped to [-1, 1], +1 at the top"

	| start columns midY halfH |
	start := self triggerIndex.
	columns := anExtent x rounded max: 2.
	midY := anExtent y / 2.
	halfH := midY * 0.9.
	^ (0 to: columns - 1) collect: [ :x |
			  | s |
			  s := samples at: start + (x * (span - 1) // (columns - 1)).
			  x @ (midY - (((s max: -1.0) min: 1.0) * halfH)) ]
]

{ #category : 'live refresh' }
ICPhuckScope >> watchEvery: aDuration [
	"poll my source from the UI thread; the task ends with my window"

	self enqueueTask: (BlRepeatedTaskAction new
			 delay: aDuration;
			 action: [ self refresh ];
			 yourself)
]

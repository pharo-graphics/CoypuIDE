"
I display the value of an array in range [-1.0 1.0], as an Oscilloscope.
My main use is to diplay audio waveforms.

I look like the backlit LCD of the PhTX81Z panel (PhTX81ZLcd / PhTX81ZTheme): a yellow-green screen brightest in the middle, set in a dark bezel, with a faint dotted graticule, a dark ink trace casting a soft shadow, and a vignette at the edges.
"
Class {
	#name : 'ICAudioDisplay',
	#superclass : 'BlElement',
	#instVars : [
		'screen',
		'sections',
		'inputArr',
		'callBack',
		'widgetSize',
		'dataPoints',
		'zoom',
		'viewStart',
		'visiblePoints'
	],
	#category : 'CoypuIDE-oscilloscope',
	#package : 'CoypuIDE',
	#tag : 'oscilloscope'
}

{ #category : 'example' }
ICAudioDisplay class >> Example [
<script>
| e |
e:= ICAudioDisplay new.
e openInSpace.
"with zoom and scroll buttons: ICAudioViewer example"
]

{ #category : 'creation' }
ICAudioDisplay class >> fromAiffFileName: anAiffFileName [
	"keep every sample: the display downsamples (min-max, peaks preserved) only what is in view, so zooming in shows the real detail"

	| f channel bitDepthNormalization normalizedData |
	f := AiffFileReader new readFromFile: anAiffFileName.
	channel := f channelData at: 1.
	bitDepthNormalization := (2 raisedTo: f bitsPerSample - 1) asFloat.
	normalizedData := channel collect: [ :s | s / bitDepthNormalization ].
	^ self fromArray: normalizedData asArray
]

{ #category : 'creation' }
ICAudioDisplay class >> fromArray: anArr [
	 |ele|
	ele:= self new.
	ele inputValue: anArr.
	ele removeScreen.
	ele initializeSections.
	ele initializeGraph.
	^ele.
]

{ #category : 'as yet unclassified' }
ICAudioDisplay class >> openAsOscilloscope [

self shouldBeImplemented 
]

{ #category : 'example' }
ICAudioDisplay class >> readArrayExamples [
"fromArray is a class method used to initialize graph from an array of given input values."
<script>
|e|
e:= ICAudioDisplay fromArray: #(0.1 -0.5 0.3).

e datapoints.
e openInSpace.

"readArray is an instance method to change the graph from an array of new input values."
e readArray: #(0 -0.9 -0.2 0.6 -0.8 0.1 0.7 0.5 0.8 0.9 0.7 0.8).
"e readArray: #(0 0.9 0.2 0.6 0.8 -0.1 -0.7 0.5 -0.8 0.9 -0.7 -0.8)."
"e readArray: #(0 -0.9 0.2 -0.6 0.8 -0.1 -0.7 0.5 0.8 -0.9 0.7 -0.8)."






]

{ #category : 'drawing' }
ICAudioDisplay >> addGraticuleOn: anElement [
	"faint dotted lines, like the unlit dots of the LCD; the two axes a bit stronger"

	| w h |
	w := self screenWidth.
	h := self screenHeight.
	1 to: self gridColumns - 1 do: [ :i |
		| gx |
		gx := w * i / self gridColumns.
		anElement addChild: (self
				 graticuleFrom: gx @ 0
				 to: gx @ h
				 alpha: (i * 2 = self gridColumns ifTrue: [ 0.3 ] ifFalse: [ 0.15 ])) ].
	1 to: self gridRows - 1 do: [ :i |
		| gy |
		gy := h * i / self gridRows.
		anElement addChild: (self
				 graticuleFrom: 0 @ gy
				 to: w @ gy
				 alpha: (i * 2 = self gridRows ifTrue: [ 0.3 ] ifFalse: [ 0.15 ])) ]
]

{ #category : 'drawing' }
ICAudioDisplay >> addVignetteOn: anElement [
	"the inset shadow at the border of the glass (PhTX81ZLcd >> paintVignette:on:)"

	| w h d shade clear |
	w := self screenWidth.
	h := self screenHeight.
	d := 8.
	shade := Color black alpha: 0.35.
	clear := Color black alpha: 0.
	anElement addChildren: {
			(self vignetteAt: 0 @ 0 extent: w @ d gradient: (BlLinearGradientPaint vertical stops: { 0 -> shade. 1 -> clear })).
			(self vignetteAt: 0 @ (h - d) extent: w @ d gradient: (BlLinearGradientPaint vertical stops: { 0 -> clear. 1 -> shade })).
			(self vignetteAt: 0 @ 0 extent: d @ h gradient: (BlLinearGradientPaint horizontal stops: { 0 -> shade. 1 -> clear })).
			(self vignetteAt: w - d @ 0 extent: d @ h gradient: (BlLinearGradientPaint horizontal stops: { 0 -> clear. 1 -> shade })) }
]

{ #category : 'colours' }
ICAudioDisplay >> backColor [
	"the bezel around the screen"

	^ Color fromHexString: '1f1c1a'
]

{ #category : 'geometry' }
ICAudioDisplay >> bezel [

	^ 10
]

{ #category : 'zooming' }
ICAudioDisplay >> canZoomIn [

	^ zoom < self maxZoom
]

{ #category : 'zooming' }
ICAudioDisplay >> canZoomOut [

	^ zoom > 1
]

{ #category : 'scrolling' }
ICAudioDisplay >> clampViewStart [

	viewStart := ((viewStart max: 1) min: self maxViewStart) rounded
]

{ #category : 'initialization' }
ICAudioDisplay >> datapoints [
	^ dataPoints.

]

{ #category : 'zooming' }
ICAudioDisplay >> downsample: aCollection into: aNumberOfBuckets [
	"min-max downsampling: keeps the peaks, two values per pixel"

	| n result |
	n := aCollection size.
	result := OrderedCollection new: aNumberOfBuckets * 2.
	0 to: aNumberOfBuckets - 1 do: [ :b |
		| from to lo hi |
		from := (b * n / aNumberOfBuckets) floor + 1.
		to := ((b + 1) * n / aNumberOfBuckets) floor max: from.
		lo := hi := aCollection at: from.
		from + 1 to: to do: [ :i |
			| v |
			v := aCollection at: i.
			v < lo ifTrue: [ lo := v ].
			v > hi ifTrue: [ hi := v ] ].
		result add: lo; add: hi ].
	^ result asArray
]

{ #category : 'drawing' }
ICAudioDisplay >> graticuleFrom: aPoint to: anotherPoint alpha: aNumber [

	^ BlElement new
		  extent: self screenExtent;
		  geometry: (BlLineGeometry from: aPoint to: anotherPoint);
		  outskirts: BlOutskirts centered;
		  border: (BlBorder builder
				   paint: (self markerColor alpha: aNumber);
				   width: 1;
				   dashArray: #( 1 3 );
				   build)
]

{ #category : 'geometry' }
ICAudioDisplay >> gridColumns [

	^ 12
]

{ #category : 'geometry' }
ICAudioDisplay >> gridRows [

	^ 4
]

{ #category : 'initialization' }
ICAudioDisplay >> initialize [
	super initialize.
	zoom := 1.
	viewStart := 1.
	self initializeWidgetSize.
	self initializeGeometry.
	self initializePoints.
	self initializeSections.
	self initializeGraph.

]

{ #category : 'initialization' }
ICAudioDisplay >> initializeGeometry [

	self extent: widgetSize.
	self geometry: (BlRoundedRectangleGeometry cornerRadius: 6).
	self background: self backColor.
	self border: (BlBorder paint: (Color fromHexString: '4a433d') width: 1).
	self padding: (BlInsets all: self bezel).
	self layout: BlFrameLayout new
]

{ #category : 'initialization' }
ICAudioDisplay >> initializeGraph [

	| lcd mid amp points |
	lcd := self newLcd.
	self initializeMarkersOn: lcd.
	mid := self screenHeight / 2.
	amp := mid - self traceMargin.
	self screen: (BlElement new
			 extent: self screenExtent;
			 background: BlBackground transparent).
	points := self visiblePoints withIndexCollect: [ :v :i |
		          i - 1 * self sections @ (mid - (((v max: -1) min: 1) * amp)) ].
	points size > 1 ifTrue: [
		screen addChild: (self traceThrough: points color: self shadowColor offset: 1 @ 1).
		screen addChild: (self traceThrough: points color: self traceColor offset: 0 @ 0) ].
	lcd addChild: screen.
	self addVignetteOn: lcd.
	self addChild: lcd
]

{ #category : 'initialization' }
ICAudioDisplay >> initializeMarkers [
	"kept for compatibility: the graticule now lives on the LCD, see #initializeMarkersOn:"
]

{ #category : 'initialization' }
ICAudioDisplay >> initializeMarkersOn: anElement [

	self addGraticuleOn: anElement
]

{ #category : 'initialization' }
ICAudioDisplay >> initializePoints [
	self inputValue: #(0 0.3 -0.4 0.6 -1 0.7 0.5 0.9 -0.5 0.3 -1 0 0.4).


]

{ #category : 'initialization' }
ICAudioDisplay >> initializeSections [
	self updateVisiblePoints.
	self visiblePoints size > 1
		ifTrue: [ self sections: self screenWidth / (self visiblePoints size - 1) ]
		ifFalse: [ self sections: self screenWidth ].

]

{ #category : 'initialization' }
ICAudioDisplay >> initializeWidgetSize [
	widgetSize:= self x@self y.

]

{ #category : 'initialization' }
ICAudioDisplay >> inputValue: anArray [
	dataPoints:= anArray.

]

{ #category : 'colours' }
ICAudioDisplay >> lcdDark [
	"PhTX81ZTheme lcdDark"

	^ Color fromHexString: '97b02a'
]

{ #category : 'colours' }
ICAudioDisplay >> lcdLight [
	"PhTX81ZTheme lcdLight"

	^ Color fromHexString: 'c4d84a'
]

{ #category : 'initialization' }
ICAudioDisplay >> length [
	^self datapoints size.

]

{ #category : 'colours' }
ICAudioDisplay >> markerColor [
	"the unlit dots of the LCD"

	^ Color r: 70 g: 95 b: 10 range: 255
]

{ #category : 'scrolling' }
ICAudioDisplay >> maxViewStart [

	^ self length - self visibleCount + 1 max: 1
]

{ #category : 'zooming' }
ICAudioDisplay >> maxZoom [
	"zoom in until two samples fill the screen"

	^ self length / 2 max: 1
]

{ #category : 'drawing' }
ICAudioDisplay >> newLcd [
	"the backlit glass, brightest in the middle"

	^ BlElement new
		  extent: self screenExtent;
		  geometry: (BlRoundedRectangleGeometry cornerRadius: 3);
		  background: (BlRadialGradientPaint new
				   stops: {
						   (0 -> self lcdLight).
						   (1 -> self lcdDark) };
				   center: self screenExtent / 2;
				   innerRadius: 10;
				   outerRadius: self screenWidth * 0.6;
				   yourself);
		  clipChildren: true;
		  yourself
]

{ #category : 'opening' }
ICAudioDisplay >> openInSpace [
	"a window exactly my size"

	| space |
	space := self inSpace.
	space title: self class name.
	space extent: widgetSize.
	space show.
	^ space
]

{ #category : 'as yet unclassified' }
ICAudioDisplay >> readArray: anArr [

	self inputValue: anArr.
	self removeScreen.
	self initializeSections.
	self initializeGraph.
	^self.
]

{ #category : 'updating' }
ICAudioDisplay >> refresh [

	self clampViewStart.
	self removeScreen.
	self initializeSections.
	self initializeGraph
]

{ #category : 'initialization' }
ICAudioDisplay >> removeScreen [
	self removeChildren.
]

{ #category : 'initialization' }
ICAudioDisplay >> screen [
	^screen.
]

{ #category : 'initialization' }
ICAudioDisplay >> screen: anElement [
	screen:= anElement.
]

{ #category : 'geometry' }
ICAudioDisplay >> screenExtent [

	^ self screenWidth @ self screenHeight
]

{ #category : 'geometry' }
ICAudioDisplay >> screenHeight [

	^ self y - (2 * self bezel)
]

{ #category : 'geometry' }
ICAudioDisplay >> screenWidth [

	^ self x - (2 * self bezel)
]

{ #category : 'scrolling' }
ICAudioDisplay >> scrollBy: aFraction [
	"move the view by aFraction of its width; negative is to the left"

	self scrollToSample: viewStart + (aFraction * self visibleCount)
]

{ #category : 'scrolling' }
ICAudioDisplay >> scrollFraction [
	"where the view is, 0 at the start, 1 at the end"

	self maxViewStart <= 1 ifTrue: [ ^ 0 ].
	^ viewStart - 1 / (self maxViewStart - 1)
]

{ #category : 'scrolling' }
ICAudioDisplay >> scrollToFraction: aNumber [

	self scrollToSample: ((aNumber max: 0) min: 1) * (self maxViewStart - 1) + 1
]

{ #category : 'scrolling' }
ICAudioDisplay >> scrollToSample: anIndex [

	| old |
	old := viewStart.
	viewStart := anIndex.
	self clampViewStart.
	viewStart = old ifFalse: [ self refresh ]
]

{ #category : 'initialization' }
ICAudioDisplay >> sections [
	^ sections

]

{ #category : 'initialization' }
ICAudioDisplay >> sections: anInteger [
	sections:= anInteger

]

{ #category : 'colours' }
ICAudioDisplay >> shadowColor [
	"the faint shadow lit dots cast down and to the right"

	^ (Color r: 40 g: 60 b: 0 range: 255) alpha: 0.25
]

{ #category : 'colours' }
ICAudioDisplay >> traceColor [
	"PhTX81ZTheme lcdInk"

	^ Color fromHexString: '1c2a0c'
]

{ #category : 'geometry' }
ICAudioDisplay >> traceMargin [
	"keep full-scale peaks off the edge of the glass"

	^ 8
]

{ #category : 'drawing' }
ICAudioDisplay >> traceThrough: aCollectionOfPoints color: aColor offset: anOffset [
	"one polyline for the whole waveform"

	^ BlElement new
		  extent: self screenExtent;
		  geometry: (BlPolylineGeometry vertices: (aCollectionOfPoints collect: [ :each | each + anOffset ]));
		  outskirts: BlOutskirts centered;
		  border: (BlBorder builder
				   paint: aColor;
				   width: self traceWidth;
				   capRound;
				   joinRound;
				   build)
]

{ #category : 'geometry' }
ICAudioDisplay >> traceWidth [

	^ 1
]

{ #category : 'zooming' }
ICAudioDisplay >> updateVisiblePoints [

	| slice buckets |
	self clampViewStart.
	self length = 0 ifTrue: [ ^ visiblePoints := #() ].
	slice := self datapoints copyFrom: viewStart to: viewStart + self visibleCount - 1.
	buckets := self screenWidth asInteger.
	visiblePoints := slice size > (buckets * 2)
		                 ifTrue: [ self downsample: slice into: buckets ]
		                 ifFalse: [ slice ]
]

{ #category : 'drawing' }
ICAudioDisplay >> vignetteAt: aPoint extent: anExtent gradient: aGradient [

	^ BlElement new
		  position: aPoint;
		  extent: anExtent;
		  background: aGradient;
		  preventMouseEvents;
		  yourself
]

{ #category : 'zooming' }
ICAudioDisplay >> visibleCount [
	"how many samples fit in the view at the current zoom"

	^ (self length / zoom) ceiling max: (2 min: self length)
]

{ #category : 'zooming' }
ICAudioDisplay >> visibleFraction [
	"how much of the whole is in view, for the scrollbar thumb"

	self length = 0 ifTrue: [ ^ 1 ].
	^ self visibleCount / self length
]

{ #category : 'accessing' }
ICAudioDisplay >> visiblePoints [

	visiblePoints ifNil: [ self updateVisiblePoints ].
	^ visiblePoints
]

{ #category : 'initialization' }
ICAudioDisplay >> x [

	^ 1200
]

{ #category : 'initialization' }
ICAudioDisplay >> y [
	^200

]

{ #category : 'zooming' }
ICAudioDisplay >> zoom [

	^ zoom
]

{ #category : 'zooming' }
ICAudioDisplay >> zoom: aNumber [
	"keep the centre of the view where it is"

	| centre |
	centre := viewStart + (self visibleCount / 2).
	zoom := (aNumber max: 1) min: self maxZoom.
	viewStart := centre - (self visibleCount / 2).
	self refresh
]

{ #category : 'zooming' }
ICAudioDisplay >> zoomIn [

	self zoom: zoom * 2
]

{ #category : 'zooming' }
ICAudioDisplay >> zoomOut [

	self zoom: zoom / 2
]

{ #category : 'zooming' }
ICAudioDisplay >> zoomToFit [

	zoom := 1.
	viewStart := 1.
	self refresh
]

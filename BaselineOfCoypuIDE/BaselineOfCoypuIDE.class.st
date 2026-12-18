Class {
	#name : 'BaselineOfCoypuIDE',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfCoypuIDE',
	#package : 'BaselineOfCoypuIDE'
}

{ #category : 'baselines' }
BaselineOfCoypuIDE >> baseline: spec [

	<baseline>
	spec for: #common do: [ "Declaring application packages"
			spec package: 'CoypuIDE'.
			spec package: 'ICIcons'.
			spec package: 'CoypuIDE-Tests'.

			"External Dependencies"
			spec
				baseline: 'Toplo'
				with: [ spec repository: 'github://pharo-graphics/Toplo:master/src' ].
			spec
				baseline: 'Phausto'
				with: [ spec repository: 'github://lucretiomsp/phausto:main/' ].
			spec
				baseline: 'Coypu'
				with: [ spec repository: 'github://lucretiomsp/coypu:master/' ].
			spec
				baseline: 'Mooflod'
				with: [
					spec repository: 'github://lucretiomsp/MoofLODforPharo:master/' ].
			spec
				baseline: 'Phuck'
				with: [ spec repository: 'github://lucretiomsp/phuck:main/' ].

			spec
				baseline: 'PharoSound'
				with: [
					spec
						repository: 'github://lucretiomsp/pharo-sound:main/';
						loads: #( 'Core' 'MIDI' ) ].

			"Linkink external dependencies"
			spec
				package: 'CoypuIDE'
				with: [ spec requires: #( 'Toplo'  'Mooflod'  'Phausto'  'Phuck'  'PharoSound' ) ];
				package: 'ICIcons' with: [ spec requires: #( 'Toplo' ) ];
				package: 'CoypuIDE-Tests' with: [ spec requires: #( 'CoypuIDE' ) ].

			"Baseline groups"
			spec
				group: 'core' with: #( 'CoypuIDE' 'ICIcons' );
				group: 'tests' with: #( 'CoypuIDE-Tests' );
				group: 'default' with: #( 'core' 'tests' ) ]
]

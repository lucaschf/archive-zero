class_name RadioLine
extends Resource
## One line of radio dialogue: who speaks, their portrait expression and the text.

enum Speaker { KAIA, ECHO }
## Kaia's portrait expression: cells of kaia_portraits_sheet.png, in order.
enum Mood { NEUTRAL, TENSE, ANGRY, SHOCKED }

@export var speaker: Speaker = Speaker.ECHO
@export var mood: Mood = Mood.NEUTRAL
## Translation key of the line (DLG_<SPEAKER>_<SCENE>_<NN>).
@export var text_key: String = ""
## Translation key of the name shown above the line, e.g. DLG_NAME_ECHO.
@export var name_key: String = ""

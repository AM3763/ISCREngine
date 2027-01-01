class_name AgeRules
extends RefCounted

const MIN_AGE := 18
const MAX_AGE := 80
const MIN_HEIGHT_CM := 150.0
const MAX_HEIGHT_CM := 205.0
const MIN_HEAD_BODY_RATIO := 6.4
const RATING := "18+"

const FORBIDDEN_TOKENS := [
	"child", "children", "kid", "kids", "teen", "teenager", "minor",
	"loli", "shota", "toddler", "infant", "baby", "underage", "preteen",
	"schoolgirl", "schoolboy", "youngling"
]


static func is_adult_age(age: int) -> bool:
	return age >= MIN_AGE and age <= MAX_AGE


static func clamp_age(age: int) -> int:
	return clampi(age, MIN_AGE, MAX_AGE)


static func is_adult_height(height_cm: float) -> bool:
	return height_cm >= MIN_HEIGHT_CM and height_cm <= MAX_HEIGHT_CM


static func clamp_height(height_cm: float) -> float:
	return clampf(height_cm, MIN_HEIGHT_CM, MAX_HEIGHT_CM)


static func contains_forbidden_text(value: String) -> bool:
	var lowered := value.to_lower()
	for token in FORBIDDEN_TOKENS:
		if lowered.find(token) != -1:
			return true
	return false


static func adult_body_ok(height_cm: float, head_scale: float, body_scale: float) -> bool:
	if not is_adult_height(height_cm):
		return false
	if head_scale <= 0.0 or body_scale <= 0.0:
		return false
	return (body_scale / head_scale) >= MIN_HEAD_BODY_RATIO

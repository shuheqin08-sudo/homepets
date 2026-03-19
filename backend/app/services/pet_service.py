"""Pet level configuration and feeding logic."""

# Level thresholds: experience needed to reach this level
LEVEL_THRESHOLDS = {
    1: 0,
    2: 100,
    3: 250,
    4: 500,
    5: 1000,
}

MAX_LEVEL = 5

# Pet type -> level -> image placeholder path
PET_IMAGES = {
    "cat": {
        1: "assets/pets/cat_1.png",
        2: "assets/pets/cat_2.png",
        3: "assets/pets/cat_3.png",
        4: "assets/pets/cat_4.png",
        5: "assets/pets/cat_5.png",
    },
    "dog": {
        1: "assets/pets/dog_1.png",
        2: "assets/pets/dog_2.png",
        3: "assets/pets/dog_3.png",
        4: "assets/pets/dog_4.png",
        5: "assets/pets/dog_5.png",
    },
    "rabbit": {
        1: "assets/pets/rabbit_1.png",
        2: "assets/pets/rabbit_2.png",
        3: "assets/pets/rabbit_3.png",
        4: "assets/pets/rabbit_4.png",
        5: "assets/pets/rabbit_5.png",
    },
}

VALID_PET_TYPES = set(PET_IMAGES.keys())


def get_image(pet_type: str, level: int) -> str | None:
    type_images = PET_IMAGES.get(pet_type)
    if not type_images:
        return None
    return type_images.get(level)


def get_level_threshold(level: int) -> int:
    """Get the experience threshold to reach the given level."""
    return LEVEL_THRESHOLDS.get(level, 999999)


def calculate_level(experience: int) -> int:
    """Calculate the level based on total experience."""
    level = 1
    for lvl in range(MAX_LEVEL, 1, -1):
        if experience >= LEVEL_THRESHOLDS[lvl]:
            level = lvl
            break
    return level


def get_next_level_threshold(current_level: int) -> int | None:
    """Get experience needed for next level. None if max level."""
    if current_level >= MAX_LEVEL:
        return None
    return LEVEL_THRESHOLDS.get(current_level + 1)

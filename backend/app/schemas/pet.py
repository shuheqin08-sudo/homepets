from datetime import datetime

from pydantic import BaseModel, Field


class PetCreate(BaseModel):
    name: str = Field(min_length=1, max_length=50)
    pet_type: str = Field(min_length=1, max_length=50)
    owner_id: int


class PetFeed(BaseModel):
    points: int = Field(ge=1, le=10000)


class PetResponse(BaseModel):
    id: int
    name: str
    pet_type: str
    level: int
    experience: int
    image_url: str | None
    owner_id: int
    family_id: int
    created_at: datetime
    level_threshold: int
    next_level_image: str | None

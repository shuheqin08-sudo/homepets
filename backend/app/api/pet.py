from fastapi import APIRouter, Depends, HTTPException, status
from sqlmodel import Session, select

from app.core.dependencies import get_current_admin, get_current_user, get_db
from app.models.pet import Pet
from app.models.user import User
from app.schemas.pet import PetCreate, PetFeed, PetResponse
from app.services.pet_service import (
    VALID_PET_TYPES,
    calculate_level,
    get_image,
    get_level_threshold,
    get_next_level_threshold,
)

router = APIRouter(prefix="/api", tags=["pets"])


def _build_pet_response(pet: Pet) -> PetResponse:
    next_lvl = get_next_level_threshold(pet.level)
    return PetResponse(
        id=pet.id,
        name=pet.name,
        pet_type=pet.pet_type,
        level=pet.level,
        experience=pet.experience,
        image_url=pet.image_url,
        owner_id=pet.owner_id,
        family_id=pet.family_id,
        created_at=pet.created_at,
        level_threshold=next_lvl if next_lvl else get_level_threshold(pet.level),
        next_level_image=get_image(pet.pet_type, pet.level + 1) if next_lvl else None,
    )


@router.post("/pets", response_model=PetResponse, status_code=status.HTTP_201_CREATED)
def create_pet(
    body: PetCreate,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin),
) -> PetResponse:
    if body.pet_type not in VALID_PET_TYPES:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=f"不支持的宠物类型，可选: {', '.join(sorted(VALID_PET_TYPES))}",
        )
    owner = db.get(User, body.owner_id)
    if not owner or owner.family_id is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="目标成员不存在")
    if admin.family_id != owner.family_id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="无权操作此成员的宠物")
    pet = Pet(
        name=body.name,
        pet_type=body.pet_type,
        level=1,
        experience=0,
        image_url=get_image(body.pet_type, 1),
        owner_id=body.owner_id,
        family_id=owner.family_id,
    )
    db.add(pet)
    db.commit()
    db.refresh(pet)
    return _build_pet_response(pet)


@router.get("/families/{family_id}/pets", response_model=list[PetResponse])
def list_pets(
    family_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> list[PetResponse]:
    pets = db.exec(select(Pet).where(Pet.family_id == family_id)).all()
    return [_build_pet_response(pet) for pet in pets]


@router.post("/pets/{pet_id}/feed", response_model=PetResponse)
def feed_pet(
    pet_id: int,
    body: PetFeed,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> PetResponse:
    pet = db.get(Pet, pet_id)
    if not pet:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="宠物不存在")
    if current_user.family_id != pet.family_id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="无权操作此宠物")
    pet.experience += body.points
    new_level = calculate_level(pet.experience)
    if new_level != pet.level:
        pet.level = new_level
        pet.image_url = get_image(pet.pet_type, new_level)
    db.add(pet)
    db.commit()
    db.refresh(pet)
    return _build_pet_response(pet)

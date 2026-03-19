from fastapi.testclient import TestClient
from sqlmodel import Session

from app.core.security import hash_password
from app.models.user import User


def _setup_family(client: TestClient, db: Session) -> tuple[str, int, int]:
    """Create admin, login, create family, add child. Return (token, family_id, child_id)."""
    admin = User(
        phone="13800000001",
        password_hash=hash_password("testpass123"),
        nickname="管理员",
        role="admin",
    )
    db.add(admin)
    db.commit()
    db.refresh(admin)

    token = client.post(
        "/api/auth/login", json={"phone": "13800000001", "password": "testpass123"}
    ).json()["access_token"]
    headers = {"Authorization": f"Bearer {token}"}

    family_resp = client.post("/api/families", json={"name": "快乐家庭"}, headers=headers)
    family_id = family_resp.json()["id"]

    member_resp = client.post(
        f"/api/families/{family_id}/members",
        json={"nickname": "小明"},
        headers=headers,
    )
    child_id = member_resp.json()["id"]
    return token, family_id, child_id


# ── Create Pet ──────────────────────────────────────────────────


def test_create_pet_success(client: TestClient, db: Session) -> None:
    token, family_id, child_id = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    response = client.post(
        "/api/pets",
        json={"name": "咪咪", "pet_type": "cat", "owner_id": child_id},
        headers=headers,
    )
    assert response.status_code == 201
    data = response.json()
    assert data["name"] == "咪咪"
    assert data["pet_type"] == "cat"
    assert data["level"] == 1
    assert data["experience"] == 0
    assert data["owner_id"] == child_id
    assert data["family_id"] == family_id
    assert data["image_url"] is not None
    assert data["level_threshold"] == 100


def test_create_pet_invalid_type(client: TestClient, db: Session) -> None:
    token, _, child_id = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    response = client.post(
        "/api/pets",
        json={"name": "未知", "pet_type": "dragon", "owner_id": child_id},
        headers=headers,
    )
    assert response.status_code == 422


def test_create_pet_unauthenticated(client: TestClient, db: Session) -> None:
    _, _, child_id = _setup_family(client, db)
    response = client.post(
        "/api/pets",
        json={"name": "咪咪", "pet_type": "cat", "owner_id": child_id},
    )
    assert response.status_code == 401


# ── List Pets ───────────────────────────────────────────────────


def test_list_pets_success(client: TestClient, db: Session) -> None:
    token, family_id, child_id = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    client.post(
        "/api/pets",
        json={"name": "咪咪", "pet_type": "cat", "owner_id": child_id},
        headers=headers,
    )
    client.post(
        "/api/pets",
        json={"name": "旺财", "pet_type": "dog", "owner_id": child_id},
        headers=headers,
    )
    response = client.get(f"/api/families/{family_id}/pets", headers=headers)
    assert response.status_code == 200
    pets = response.json()
    assert len(pets) == 2


# ── Feed Pet ────────────────────────────────────────────────────


def test_feed_pet_success(client: TestClient, db: Session) -> None:
    token, _, child_id = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    create_resp = client.post(
        "/api/pets",
        json={"name": "咪咪", "pet_type": "cat", "owner_id": child_id},
        headers=headers,
    )
    pet_id = create_resp.json()["id"]
    response = client.post(f"/api/pets/{pet_id}/feed", json={"points": 50}, headers=headers)
    assert response.status_code == 200
    data = response.json()
    assert data["experience"] == 50
    assert data["level"] == 1


def test_feed_pet_level_up(client: TestClient, db: Session) -> None:
    token, _, child_id = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    create_resp = client.post(
        "/api/pets",
        json={"name": "咪咪", "pet_type": "cat", "owner_id": child_id},
        headers=headers,
    )
    pet_id = create_resp.json()["id"]
    response = client.post(f"/api/pets/{pet_id}/feed", json={"points": 150}, headers=headers)
    assert response.status_code == 200
    data = response.json()
    assert data["experience"] == 150
    assert data["level"] == 2
    assert data["image_url"] == "assets/pets/cat_2.png"
    assert data["level_threshold"] == 250


def test_feed_pet_max_level(client: TestClient, db: Session) -> None:
    token, _, child_id = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    create_resp = client.post(
        "/api/pets",
        json={"name": "咪咪", "pet_type": "cat", "owner_id": child_id},
        headers=headers,
    )
    pet_id = create_resp.json()["id"]
    response = client.post(f"/api/pets/{pet_id}/feed", json={"points": 5000}, headers=headers)
    assert response.status_code == 200
    data = response.json()
    assert data["level"] == 5
    assert data["next_level_image"] is None

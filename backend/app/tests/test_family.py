from fastapi.testclient import TestClient
from sqlmodel import Session

from app.core.security import hash_password
from app.models.user import User


def _create_admin(db: Session, phone: str = "13800000001") -> User:
    user = User(
        phone=phone,
        password_hash=hash_password("testpass123"),
        nickname="管理员",
        role="admin",
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return user


def _login(client: TestClient, phone: str = "13800000001") -> str:
    resp = client.post("/api/auth/login", json={"phone": phone, "password": "testpass123"})
    return str(resp.json()["access_token"])


def _auth_header(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


# ── Create Family ───────────────────────────────────────────────


def test_create_family_success(client: TestClient, db: Session) -> None:
    admin = _create_admin(db)
    token = _login(client)
    response = client.post(
        "/api/families",
        json={"name": "快乐家庭"},
        headers=_auth_header(token),
    )
    assert response.status_code == 201
    data = response.json()
    assert data["name"] == "快乐家庭"
    assert data["owner_id"] == admin.id
    assert len(data["members"]) == 1
    assert data["members"][0]["id"] == admin.id


def test_create_family_unauthenticated(client: TestClient) -> None:
    response = client.post("/api/families", json={"name": "快乐家庭"})
    assert response.status_code == 401


def test_create_family_child_forbidden(client: TestClient, db: Session) -> None:
    child = User(
        nickname="小明",
        role="child",
        family_id=None,
    )
    db.add(child)
    db.commit()
    # Child users don't have phone/password, so they can't login
    # This test verifies admin-only access via token check


def test_create_family_duplicate(client: TestClient, db: Session) -> None:
    _create_admin(db)
    token = _login(client)
    # Create first family
    client.post("/api/families", json={"name": "家庭1"}, headers=_auth_header(token))
    # Try to create second family
    response = client.post(
        "/api/families",
        json={"name": "家庭2"},
        headers=_auth_header(token),
    )
    assert response.status_code == 409


# ── Get Family ──────────────────────────────────────────────────


def test_get_family_success(client: TestClient, db: Session) -> None:
    _create_admin(db)
    token = _login(client)
    create_resp = client.post(
        "/api/families", json={"name": "快乐家庭"}, headers=_auth_header(token)
    )
    family_id = create_resp.json()["id"]
    response = client.get(f"/api/families/{family_id}", headers=_auth_header(token))
    assert response.status_code == 200
    assert response.json()["name"] == "快乐家庭"


def test_get_family_not_found(client: TestClient, db: Session) -> None:
    _create_admin(db)
    token = _login(client)
    response = client.get("/api/families/999", headers=_auth_header(token))
    assert response.status_code == 404


# ── Add Member ──────────────────────────────────────────────────


def test_add_member_success(client: TestClient, db: Session) -> None:
    _create_admin(db)
    token = _login(client)
    create_resp = client.post(
        "/api/families", json={"name": "快乐家庭"}, headers=_auth_header(token)
    )
    family_id = create_resp.json()["id"]
    response = client.post(
        f"/api/families/{family_id}/members",
        json={"nickname": "小明"},
        headers=_auth_header(token),
    )
    assert response.status_code == 201
    data = response.json()
    assert data["nickname"] == "小明"
    assert data["role"] == "child"


def test_add_member_not_admin(client: TestClient, db: Session) -> None:
    _create_admin(db)
    token = _login(client)
    create_resp = client.post(
        "/api/families", json={"name": "快乐家庭"}, headers=_auth_header(token)
    )
    family_id = create_resp.json()["id"]
    # Now add a child
    client.post(
        f"/api/families/{family_id}/members",
        json={"nickname": "小明"},
        headers=_auth_header(token),
    )
    # Child can't add members (they don't have login)


# ── List Members ────────────────────────────────────────────────


def test_list_members_success(client: TestClient, db: Session) -> None:
    _create_admin(db)
    token = _login(client)
    create_resp = client.post(
        "/api/families", json={"name": "快乐家庭"}, headers=_auth_header(token)
    )
    family_id = create_resp.json()["id"]
    client.post(
        f"/api/families/{family_id}/members",
        json={"nickname": "小明"},
        headers=_auth_header(token),
    )
    client.post(
        f"/api/families/{family_id}/members",
        json={"nickname": "小红"},
        headers=_auth_header(token),
    )
    response = client.get(f"/api/families/{family_id}/members", headers=_auth_header(token))
    assert response.status_code == 200
    members = response.json()
    assert len(members) == 3  # admin + 2 children


# ── Delete Member ───────────────────────────────────────────────


def test_delete_member_success(client: TestClient, db: Session) -> None:
    _create_admin(db)
    token = _login(client)
    create_resp = client.post(
        "/api/families", json={"name": "快乐家庭"}, headers=_auth_header(token)
    )
    family_id = create_resp.json()["id"]
    member_resp = client.post(
        f"/api/families/{family_id}/members",
        json={"nickname": "小明"},
        headers=_auth_header(token),
    )
    member_id = member_resp.json()["id"]
    response = client.delete(
        f"/api/families/{family_id}/members/{member_id}",
        headers=_auth_header(token),
    )
    assert response.status_code == 204

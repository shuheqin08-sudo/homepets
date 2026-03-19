from typing import Any

from fastapi.testclient import TestClient
from sqlmodel import Session

from app.core.security import hash_password
from app.models.user import User


def _setup_family(client: TestClient, db: Session) -> tuple[str, int, int]:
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


def _create_task(client: TestClient, token: str, family_id: int) -> Any:
    headers = {"Authorization": f"Bearer {token}"}
    resp = client.post(
        "/api/tasks",
        json={"title": "打扫房间", "description": "整理自己的房间", "points": 20},
        headers=headers,
    )
    return resp.json()


# ── Create Task ─────────────────────────────────────────────────


def test_create_task_success(client: TestClient, db: Session) -> None:
    token, family_id, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    response = client.post(
        "/api/tasks",
        json={"title": "打扫房间", "description": "整理自己的房间", "points": 20},
        headers=headers,
    )
    assert response.status_code == 201
    data = response.json()
    assert data["title"] == "打扫房间"
    assert data["points"] == 20
    assert data["family_id"] == family_id
    assert data["is_active"] is True


def test_create_task_unauthenticated(client: TestClient, db: Session) -> None:
    response = client.post("/api/tasks", json={"title": "打扫房间", "points": 20})
    assert response.status_code == 401


# ── List Tasks ──────────────────────────────────────────────────


def test_list_tasks_success(client: TestClient, db: Session) -> None:
    token, family_id, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    client.post("/api/tasks", json={"title": "任务1", "points": 10}, headers=headers)
    client.post("/api/tasks", json={"title": "任务2", "points": 20}, headers=headers)
    response = client.get(f"/api/families/{family_id}/tasks", headers=headers)
    assert response.status_code == 200
    assert len(response.json()) == 2


# ── Update Task ─────────────────────────────────────────────────


def test_update_task_success(client: TestClient, db: Session) -> None:
    token, _, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    task = _create_task(client, token, 0)
    task_id = task["id"]
    response = client.put(
        f"/api/tasks/{task_id}",
        json={"title": "打扫客厅", "points": 30},
        headers=headers,
    )
    assert response.status_code == 200
    assert response.json()["title"] == "打扫客厅"
    assert response.json()["points"] == 30


def test_delete_task_success(client: TestClient, db: Session) -> None:
    token, _, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    task = _create_task(client, token, 0)
    task_id = task["id"]
    response = client.delete(f"/api/tasks/{task_id}", headers=headers)
    assert response.status_code == 204


# ── Submit Completion ───────────────────────────────────────────


def test_submit_completion_success(client: TestClient, db: Session) -> None:
    token, _, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    task = _create_task(client, token, 0)
    task_id = task["id"]
    response = client.post(f"/api/tasks/{task_id}/completions", headers=headers)
    assert response.status_code == 201
    data = response.json()
    assert data["task_id"] == task_id
    assert data["status"] == "pending"


# ── Review Completion ───────────────────────────────────────────


def test_review_approve_feeds_pet(client: TestClient, db: Session) -> None:
    token, family_id, child_id = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}

    # Get admin's id from login
    me_resp = client.get("/api/auth/me", headers=headers)
    admin_id = me_resp.json()["id"]

    # Create a pet for the admin (admin submits completions for self)
    pet_resp = client.post(
        "/api/pets",
        json={"name": "咪咪", "pet_type": "cat", "owner_id": admin_id},
        headers=headers,
    )
    pet_id = pet_resp.json()["id"]
    assert pet_resp.json()["experience"] == 0

    # Create and complete a task worth 20 points
    task = _create_task(client, token, family_id)
    task_id = task["id"]
    assert task["points"] == 20

    comp_resp = client.post(f"/api/tasks/{task_id}/completions", headers=headers)
    comp_id = comp_resp.json()["id"]

    # Admin reviews and approves
    review_resp = client.put(
        f"/api/completions/{comp_id}/review",
        json={"status": "approved"},
        headers=headers,
    )
    assert review_resp.status_code == 200
    assert review_resp.json()["status"] == "approved"

    # Check pet gained experience
    pet_check = client.get(f"/api/families/{family_id}/pets", headers=headers)
    pets = pet_check.json()
    my_pet = next(p for p in pets if p["id"] == pet_id)
    assert my_pet["experience"] == 20


def test_review_reject_no_feed(client: TestClient, db: Session) -> None:
    token, family_id, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}

    me_resp = client.get("/api/auth/me", headers=headers)
    admin_id = me_resp.json()["id"]

    pet_resp = client.post(
        "/api/pets",
        json={"name": "咪咪", "pet_type": "cat", "owner_id": admin_id},
        headers=headers,
    )
    pet_id = pet_resp.json()["id"]

    task = _create_task(client, token, family_id)
    comp_resp = client.post(f"/api/tasks/{task['id']}/completions", headers=headers)
    comp_id = comp_resp.json()["id"]

    review_resp = client.put(
        f"/api/completions/{comp_id}/review",
        json={"status": "rejected"},
        headers=headers,
    )
    assert review_resp.status_code == 200

    pet_check = client.get(f"/api/families/{family_id}/pets", headers=headers)
    my_pet = next(p for p in pet_check.json() if p["id"] == pet_id)
    assert my_pet["experience"] == 0


def test_list_completions_pending(client: TestClient, db: Session) -> None:
    token, family_id, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}

    task1 = _create_task(client, token, family_id)
    task2_resp = client.post(
        "/api/tasks",
        json={"title": "洗碗", "points": 15},
        headers=headers,
    )
    task2 = task2_resp.json()

    client.post(f"/api/tasks/{task1['id']}/completions", headers=headers)
    client.post(f"/api/tasks/{task2['id']}/completions", headers=headers)

    response = client.get(
        f"/api/families/{family_id}/completions?status=pending",
        headers=headers,
    )
    assert response.status_code == 200
    assert len(response.json()) == 2

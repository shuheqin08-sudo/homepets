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

    # Family is auto-created on login, get it from /me
    me = client.get("/api/auth/me", headers=headers).json()
    family_id = me["family_id"]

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


def _get_admin_egg(client: TestClient, token: str, family_id: int) -> dict:
    """Get the admin's auto-created egg."""
    headers = {"Authorization": f"Bearer {token}"}
    me = client.get("/api/auth/me", headers=headers).json()
    pets = client.get(f"/api/families/{family_id}/pets", headers=headers).json()
    eggs = [p for p in pets if p["owner_id"] == me["id"] and p["pet_form"] == "egg"]
    return eggs[0]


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


def test_create_task_unauthenticated(client: TestClient, db: Session) -> None:
    response = client.post("/api/tasks", json={"title": "打扫房间", "points": 20})
    assert response.status_code == 401


def test_list_tasks_success(client: TestClient, db: Session) -> None:
    token, family_id, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    client.post("/api/tasks", json={"title": "任务1", "points": 10}, headers=headers)
    client.post("/api/tasks", json={"title": "任务2", "points": 20}, headers=headers)
    response = client.get(f"/api/families/{family_id}/tasks", headers=headers)
    assert response.status_code == 200
    assert len(response.json()) == 2


def test_update_task_success(client: TestClient, db: Session) -> None:
    token, family_id, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    task = _create_task(client, token, family_id)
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
    token, family_id, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    task = _create_task(client, token, family_id)
    task_id = task["id"]
    response = client.delete(f"/api/tasks/{task_id}", headers=headers)
    assert response.status_code == 204


# ── Submit Completion ───────────────────────────────────────────


def test_submit_completion_success(client: TestClient, db: Session) -> None:
    token, family_id, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}
    task = _create_task(client, token, family_id)
    task_id = task["id"]
    response = client.post(f"/api/tasks/{task_id}/completions", headers=headers)
    assert response.status_code == 201
    data = response.json()
    assert data["task_id"] == task_id
    assert data["status"] == "pending"


# ── Review Completion ───────────────────────────────────────────


def test_review_approve_feeds_pet(client: TestClient, db: Session) -> None:
    token, family_id, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}

    # Admin has auto-created egg
    egg = _get_admin_egg(client, token, family_id)
    assert egg["experience"] == 0

    # Create and complete a task worth 20 points
    task = _create_task(client, token, family_id)
    assert task["points"] == 20

    comp_resp = client.post(f"/api/tasks/{task['id']}/completions", headers=headers)
    comp_id = comp_resp.json()["id"]

    review_resp = client.put(
        f"/api/completions/{comp_id}/review",
        json={"status": "approved"},
        headers=headers,
    )
    assert review_resp.status_code == 200
    assert review_resp.json()["status"] == "approved"

    # Check egg gained experience
    pet_check = client.get(f"/api/families/{family_id}/pets", headers=headers)
    my_egg = next(p for p in pet_check.json() if p["id"] == egg["id"])
    assert my_egg["experience"] == 20


def test_review_reject_no_feed(client: TestClient, db: Session) -> None:
    token, family_id, _ = _setup_family(client, db)
    headers = {"Authorization": f"Bearer {token}"}

    egg = _get_admin_egg(client, token, family_id)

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
    my_egg = next(p for p in pet_check.json() if p["id"] == egg["id"])
    assert my_egg["experience"] == 0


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

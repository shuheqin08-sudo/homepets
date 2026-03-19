"""Integration test: full flow from registration to pet feeding."""

from fastapi.testclient import TestClient
from sqlmodel import Session


def test_full_flow(client: TestClient, db: Session) -> None:
    # 1. Register admin
    reg_resp = client.post(
        "/api/auth/register",
        json={"phone": "13800000001", "password": "password123", "nickname": "爸爸"},
    )
    assert reg_resp.status_code == 201
    admin_id = reg_resp.json()["id"]

    # 2. Login
    login_resp = client.post(
        "/api/auth/login",
        json={"phone": "13800000001", "password": "password123"},
    )
    assert login_resp.status_code == 200
    token = login_resp.json()["access_token"]
    headers = {"Authorization": f"Bearer {token}"}

    # 3. Create family
    family_resp = client.post("/api/families", json={"name": "快乐家庭"}, headers=headers)
    assert family_resp.status_code == 201
    family_id = family_resp.json()["id"]

    # 4. Add child member
    child_resp = client.post(
        f"/api/families/{family_id}/members",
        json={"nickname": "小明"},
        headers=headers,
    )
    assert child_resp.status_code == 201

    # 5. Create pet for admin
    pet_resp = client.post(
        "/api/pets",
        json={"name": "咪咪", "pet_type": "cat", "owner_id": admin_id},
        headers=headers,
    )
    assert pet_resp.status_code == 201
    pet_id = pet_resp.json()["id"]
    assert pet_resp.json()["level"] == 1

    # 6. Create task
    task_resp = client.post(
        "/api/tasks",
        json={"title": "打扫房间", "description": "整理自己的房间", "points": 120},
        headers=headers,
    )
    assert task_resp.status_code == 201
    task_id = task_resp.json()["id"]

    # 7. Submit task completion
    comp_resp = client.post(f"/api/tasks/{task_id}/completions", headers=headers)
    assert comp_resp.status_code == 201
    comp_id = comp_resp.json()["id"]
    assert comp_resp.json()["status"] == "pending"

    # 8. Admin reviews and approves → pet should be fed
    review_resp = client.put(
        f"/api/completions/{comp_id}/review",
        json={"status": "approved"},
        headers=headers,
    )
    assert review_resp.status_code == 200
    assert review_resp.json()["status"] == "approved"

    # 9. Verify pet leveled up (120 points > 100 threshold → level 2)
    pet_check = client.get(f"/api/families/{family_id}/pets", headers=headers)
    my_pet = next(p for p in pet_check.json() if p["id"] == pet_id)
    assert my_pet["experience"] == 120
    assert my_pet["level"] == 2

    # 10. Update profile
    profile_resp = client.put(
        f"/api/users/{admin_id}",
        json={"nickname": "超级爸爸"},
        headers=headers,
    )
    assert profile_resp.status_code == 200
    assert profile_resp.json()["nickname"] == "超级爸爸"

    # 11. Get family with members
    family_check = client.get(f"/api/families/{family_id}", headers=headers)
    assert family_check.status_code == 200
    assert len(family_check.json()["members"]) == 2  # admin + child

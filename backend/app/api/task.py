from datetime import UTC, datetime

from fastapi import APIRouter, Depends, HTTPException, status
from sqlmodel import Session, select

from app.core.dependencies import get_current_admin, get_current_user, get_db
from app.models.pet import Pet
from app.models.task import Task, TaskCompletion
from app.models.user import User
from app.schemas.task import (
    CompletionResponse,
    CompletionSubmit,
    TaskCreate,
    TaskResponse,
    TaskUpdate,
)
from app.services.pet_service import calculate_level, get_image

router = APIRouter(prefix="/api", tags=["tasks"])


@router.post("/tasks", response_model=TaskResponse, status_code=status.HTTP_201_CREATED)
def create_task(
    body: TaskCreate,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin),
) -> Task:
    if admin.family_id is None:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="您还没有家庭组")
    task = Task(
        title=body.title,
        description=body.description,
        points=body.points,
        task_type=body.task_type,
        time_limit_minutes=body.time_limit_minutes if body.task_type == "limited" else None,
        family_id=admin.family_id,
    )
    db.add(task)
    db.commit()
    db.refresh(task)
    return task


@router.get("/families/{family_id}/tasks", response_model=list[TaskResponse])
def list_tasks(
    family_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> list[Task]:
    tasks = db.exec(select(Task).where(Task.family_id == family_id, Task.is_active.is_(True))).all()  # type: ignore[attr-defined]
    return list(tasks)


@router.put("/tasks/{task_id}", response_model=TaskResponse)
def update_task(
    task_id: int,
    body: TaskUpdate,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin),
) -> Task:
    task = db.get(Task, task_id)
    if not task:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="任务不存在")
    if task.family_id != admin.family_id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="无权操作此任务")
    if body.title is not None:
        task.title = body.title
    if body.description is not None:
        task.description = body.description
    if body.points is not None:
        task.points = body.points
    if body.is_active is not None:
        task.is_active = body.is_active
    db.add(task)
    db.commit()
    db.refresh(task)
    return task


@router.delete("/tasks/{task_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_task(
    task_id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin),
) -> None:
    task = db.get(Task, task_id)
    if not task:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="任务不存在")
    if task.family_id != admin.family_id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="无权操作此任务")
    db.delete(task)
    db.commit()


@router.post(
    "/tasks/{task_id}/completions",
    response_model=CompletionResponse,
    status_code=status.HTTP_201_CREATED,
)
def submit_completion(
    task_id: int,
    body: CompletionSubmit | None = None,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> TaskCompletion:
    task = db.get(Task, task_id)
    if not task or not task.is_active:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="任务不存在")
    if current_user.family_id != task.family_id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="无权提交此任务")
    # Determine who completed the task
    member_id = current_user.id
    if body and body.member_id:
        target = db.get(User, body.member_id)
        if target and target.family_id == current_user.family_id:
            member_id = body.member_id
    # Auto-approve: directly feed the member's pet
    completion = TaskCompletion(
        task_id=task_id,
        member_id=member_id,
        status="approved",
        reviewed_at=datetime.now(UTC),
    )
    db.add(completion)
    db.commit()
    db.refresh(completion)
    # Feed the member's pet (supports negative points)
    pets = db.exec(select(Pet).where(Pet.owner_id == member_id)).all()
    for pet in pets:
        pet.experience = max(0, pet.experience + task.points)
        if pet.pet_form == "pet":
            new_level = calculate_level(pet.experience)
            if new_level != pet.level:
                pet.level = new_level
                pet.image_url = get_image(pet.pet_type, new_level)
        db.add(pet)
    # Also add points to the member
    member = db.get(User, member_id)
    if member:
        member.points = max(0, member.points + task.points)
        db.add(member)
    db.commit()
    return completion


@router.get(
    "/families/{family_id}/completions",
    response_model=list[CompletionResponse],
)
def list_completions(
    family_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> list[dict]:
    if current_user.family_id != family_id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="无权查看")
    from sqlalchemy import desc

    task_ids = select(Task.id).where(Task.family_id == family_id)
    completions = db.exec(
        select(TaskCompletion)
        .where(TaskCompletion.task_id.in_(task_ids))  # type: ignore[arg-type]
        .order_by(desc(TaskCompletion.created_at))  # type: ignore[arg-type]
        .limit(20)
    ).all()
    # Enrich with task info
    result = []
    for comp in completions:
        task = db.get(Task, comp.task_id)
        result.append(
            {
                "id": comp.id,
                "task_id": comp.task_id,
                "member_id": comp.member_id,
                "status": comp.status,
                "created_at": comp.created_at,
                "reviewed_at": comp.reviewed_at,
                "task_title": task.title if task else None,
                "task_points": task.points if task else 0,
            }
        )
    return result

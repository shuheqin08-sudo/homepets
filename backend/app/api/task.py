from datetime import UTC, datetime

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlmodel import Session, select

from app.core.dependencies import get_current_admin, get_current_user, get_db
from app.models.pet import Pet
from app.models.task import Task, TaskCompletion
from app.models.user import User
from app.schemas.task import (
    CompletionResponse,
    CompletionReview,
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
    if body and body.member_id and current_user.role == "admin":
        target = db.get(User, body.member_id)
        if target and target.family_id == current_user.family_id:
            member_id = body.member_id
    completion = TaskCompletion(
        task_id=task_id,
        member_id=member_id,
        status="pending",
    )
    db.add(completion)
    db.commit()
    db.refresh(completion)
    return completion


@router.get(
    "/families/{family_id}/completions",
    response_model=list[CompletionResponse],
)
def list_completions(
    family_id: int,
    status_filter: str = Query(default="pending", alias="status"),
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin),
) -> list[TaskCompletion]:
    if admin.family_id != family_id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="无权查看")
    completions = db.exec(
        select(TaskCompletion).where(
            TaskCompletion.status == status_filter,
        )
    ).all()
    return list(completions)


@router.put("/completions/{completion_id}/review", response_model=CompletionResponse)
def review_completion(
    completion_id: int,
    body: CompletionReview,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin),
) -> TaskCompletion:
    completion = db.get(TaskCompletion, completion_id)
    if not completion:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="提交记录不存在")
    if completion.status != "pending":
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="该记录已审核")
    task = db.get(Task, completion.task_id)
    if not task or task.family_id != admin.family_id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="无权审核")
    completion.status = body.status
    completion.reviewed_at = datetime.now(UTC)
    db.add(completion)
    db.commit()
    db.refresh(completion)
    # If approved, feed the member's pet
    if body.status == "approved":
        pets = db.exec(select(Pet).where(Pet.owner_id == completion.member_id)).all()
        for pet in pets:
            pet.experience += task.points
            new_level = calculate_level(pet.experience)
            if new_level != pet.level:
                pet.level = new_level
                pet.image_url = get_image(pet.pet_type, new_level)
            db.add(pet)
        db.commit()
    return completion

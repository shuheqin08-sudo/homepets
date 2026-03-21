from datetime import datetime

from pydantic import BaseModel, Field


class TaskCreate(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    description: str | None = Field(default=None, max_length=1000)
    points: int = Field(default=10, ge=-1000, le=1000)
    task_type: str = Field(default="daily", pattern="^(daily|limited|challenge)$")
    time_limit_minutes: int | None = Field(default=None, ge=1, le=1440)


class TaskUpdate(BaseModel):
    title: str | None = Field(default=None, min_length=1, max_length=200)
    description: str | None = Field(default=None, max_length=1000)
    points: int | None = Field(default=None, ge=-1000, le=1000)
    is_active: bool | None = None


class TaskResponse(BaseModel):
    id: int
    title: str
    description: str | None
    points: int
    task_type: str
    time_limit_minutes: int | None
    family_id: int
    is_active: bool
    created_at: datetime


class CompletionReview(BaseModel):
    status: str = Field(pattern="^(approved|rejected)$")


class CompletionSubmit(BaseModel):
    member_id: int | None = None  # If None, uses current user


class CompletionResponse(BaseModel):
    id: int
    task_id: int
    member_id: int
    status: str
    created_at: datetime
    reviewed_at: datetime | None
    task_title: str | None = None
    member_nickname: str | None = None

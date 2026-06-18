from __future__ import annotations

from fastapi import APIRouter, HTTPException, UploadFile, File
from pydantic import BaseModel

from core.file_handler import FileHandler

router = APIRouter(prefix="/api/files", tags=["files"])

file_handler: FileHandler = None  # type: ignore


def init(fh: FileHandler):
    global file_handler
    file_handler = fh


@router.post("/upload")
async def upload_file(file: UploadFile = File(...)):
    content = await file.read()
    file_id = file_handler.save_upload(file.filename, content)
    columns = file_handler.get_columns(file_id)
    preview = file_handler.preview_rows(file_id, n=5)
    return {
        "file_id": file_id,
        "file_name": file.filename,
        "columns": columns,
        "preview": preview,
    }


@router.get("/history")
async def list_uploaded_files():
    """列出所有已上传的历史文件"""
    files = file_handler.list_uploads()
    return files


class DeleteFilesRequest(BaseModel):
    file_ids: list[str]


@router.post("/clear")
async def clear_files(body: DeleteFilesRequest):
    """清除指定的历史上传文件"""
    deleted = file_handler.delete_uploads(body.file_ids)
    return {"ok": True, "deleted": deleted}


@router.get("/outputs")
async def list_output_files():
    """列出所有标注结果输出文件"""
    files = file_handler.list_outputs()
    return files


@router.post("/outputs/clear")
async def clear_output_files(body: DeleteFilesRequest):
    """清除指定的输出文件"""
    deleted = file_handler.delete_outputs(body.file_ids)
    return {"ok": True, "deleted": deleted}


@router.get("/{file_id}/preview")
async def preview_file(file_id: str, n: int = 5):
    try:
        preview = file_handler.preview_rows(file_id, n=n)
    except FileNotFoundError:
        raise HTTPException(status_code=404, detail="File not found")
    return preview


@router.get("/{file_id}/columns")
async def get_columns(file_id: str):
    try:
        columns = file_handler.get_columns(file_id)
    except FileNotFoundError:
        raise HTTPException(status_code=404, detail="File not found")
    return columns

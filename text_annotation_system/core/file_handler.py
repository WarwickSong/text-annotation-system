from __future__ import annotations

import os
import shutil
import uuid
from pathlib import Path
from typing import Optional

import pandas as pd


class FileHandler:
    def __init__(self, uploads_dir: str, outputs_dir: str):
        self._uploads = Path(uploads_dir)
        self._outputs = Path(outputs_dir)
        self._uploads.mkdir(parents=True, exist_ok=True)
        self._outputs.mkdir(parents=True, exist_ok=True)
        self._dataframes: dict[str, pd.DataFrame] = {}

    def save_upload(self, file_name: str, file_bytes: bytes) -> str:
        ext = Path(file_name).suffix.lower()
        file_id = f"upload_{uuid.uuid4().hex[:8]}{ext}"
        dest = self._uploads / file_id
        dest.write_bytes(file_bytes)
        return file_id

    def get_upload_path(self, file_id: str) -> Optional[Path]:
        path = self._uploads / file_id
        return path if path.exists() else None

    def read_file(self, file_id: str) -> pd.DataFrame:
        if file_id in self._dataframes:
            return self._dataframes[file_id].copy()
        path = self.get_upload_path(file_id)
        if path is None:
            raise FileNotFoundError(f"File {file_id} not found")
        ext = path.suffix.lower()
        if ext == ".csv":
            df = pd.read_csv(path)
        elif ext in (".xlsx", ".xls"):
            df = pd.read_excel(path, engine="openpyxl")
        else:
            raise ValueError(f"Unsupported file format: {ext}")
        self._dataframes[file_id] = df
        return df.copy()

    def get_columns(self, file_id: str) -> list[str]:
        df = self.read_file(file_id)
        return df.columns.tolist()

    def get_column_values(self, file_id: str, column: str) -> list[str]:
        df = self.read_file(file_id)
        return df[column].astype(str).tolist()

    def preview_rows(self, file_id: str, n: int = 5) -> list[dict]:
        df = self.read_file(file_id)
        return df.head(n).to_dict(orient="records")

    def write_annotation_results(
        self,
        file_id: str,
        column: str,
        class_names: list[str],
        answers: list[dict[str, str]],
        scheme_name: str,
        original_file_name: str,
    ) -> str:
        df = self.read_file(file_id)
        for cls_name in class_names:
            col_name = f"{column}_标注_{cls_name}"
            values = []
            for ans in answers:
                values.append(ans.get(cls_name, ""))
            padded = values + [""] * (len(df) - len(values))
            df[col_name] = padded[: len(df)]
        out_id = f"output_{uuid.uuid4().hex[:8]}"
        ext = Path(original_file_name).suffix.lower()
        out_name = f"{out_id}{ext}"
        out_path = self._outputs / out_name
        if ext == ".csv":
            df.to_csv(out_path, index=False, encoding="utf-8-sig")
        else:
            df.to_excel(out_path, index=False, engine="openpyxl")
        self._dataframes[out_id] = df
        return out_id

    def get_output_path(self, output_id: str) -> Optional[Path]:
        for ext in (".csv", ".xlsx", ".xls"):
            path = self._outputs / f"{output_id}{ext}"
            if path.exists():
                return path
        return None

    def list_uploads(self) -> list[dict]:
        """列出所有已上传的历史文件"""
        result = []
        for fp in sorted(self._uploads.iterdir(), key=lambda p: p.stat().st_mtime, reverse=True):
            if fp.is_file():
                result.append({
                    "file_id": fp.name,
                    "file_name": fp.name,
                    "size": fp.stat().st_size,
                    "upload_time": fp.stat().st_mtime,
                })
        return result

    def delete_uploads(self, file_ids: list[str]) -> int:
        """删除指定的上传文件，返回成功删除的数量"""
        count = 0
        for file_id in file_ids:
            # 清除内存缓存
            self._dataframes.pop(file_id, None)
            # 删除磁盘文件
            path = self._uploads / file_id
            if path.exists():
                path.unlink()
                count += 1
        return count

    def list_outputs(self) -> list[dict]:
        """列出所有标注结果输出文件"""
        result = []
        for fp in sorted(self._outputs.iterdir(), key=lambda p: p.stat().st_mtime, reverse=True):
            if fp.is_file():
                result.append({
                    "file_id": fp.stem,
                    "file_name": fp.name,
                    "size": fp.stat().st_size,
                    "output_time": fp.stat().st_mtime,
                })
        return result

    def delete_outputs(self, file_ids: list[str]) -> int:
        """删除指定的输出文件，返回成功删除的数量"""
        count = 0
        for file_id in file_ids:
            self._dataframes.pop(file_id, None)
            for ext in (".csv", ".xlsx", ".xls"):
                path = self._outputs / f"{file_id}{ext}"
                if path.exists():
                    path.unlink()
                    count += 1
        return count

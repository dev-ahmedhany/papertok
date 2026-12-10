"""Run the API: backend/.venv/bin/python -m backend.api  (dev server on 127.0.0.1:8787)."""
import uvicorn

uvicorn.run("backend.api.app:app", host="127.0.0.1", port=8787)

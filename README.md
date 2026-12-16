# website

FastAPI backend of [mathieuduchesneau.ca](https://mathieuduchesneau.ca).

## Dependencies

Managed with [uv](https://docs.astral.sh/uv/): direct dependencies in
`pyproject.toml`, every version (and its hashes) locked in `uv.lock`. The
image installs exactly the lock (`uv sync --frozen`).

```sh
uv sync                    # create .venv with the locked dependencies
uv add <package>           # add a dependency and update the lock
uv lock --upgrade          # upgrade everything within pyproject.toml's ranges
uv run uvicorn app.main:app --reload
```

import pytest


@pytest.fixture(autouse=True)
def no_short_caches(monkeypatch):
    """Tests change files and rows between requests: switch the 10-30 s response caches off."""
    monkeypatch.setenv("PAPERTOK_API_CACHE", "0")

import asyncio

import pytest
from fastapi.testclient import TestClient

from app import main
from app.main import CHUNK_OVERLAP, CHUNK_SIZE, chunk_text, cosine_similarity


def test_chunk_overlap_and_coverage():
    text = "abcdefghijklmnopqrstuvwxyz"
    chunks = chunk_text(text, size=10, overlap=2)
    assert chunks
    assert chunks[0] == "abcdefghij"
    assert chunks[1].startswith("ijklmnop")


def test_cosine_similarity_identity():
    assert abs(cosine_similarity([1, 0], [1, 0]) - 1.0) < 1e-6


def test_cosine_similarity_orthogonal():
    assert abs(cosine_similarity([1, 0], [0, 1])) < 1e-6


def test_cosine_similarity_mismatch():
    assert cosine_similarity([1, 0], [1]) == -1.0


@pytest.fixture
def client(tmp_path, monkeypatch):
    """The real service with a temporary database and a fake Ollama."""

    async def fake_embed(texts):
        # One number per topic, so similar texts get similar vectors.
        return [[t.lower().count("paris") + 0.01, t.lower().count("banana") + 0.01] for t in texts]

    async def fake_generate(model, prompt):
        return prompt

    monkeypatch.setattr(main, "DB_PATH", tmp_path / "test.db")
    monkeypatch.setattr(main, "embed_batch", fake_embed)
    monkeypatch.setattr(main, "ollama_generate", fake_generate)

    with TestClient(main.app) as test_client:
        yield test_client


def upload(client, name, content):
    return client.post("/documents/upload", files={"file": (name, content)})


def test_question_finds_the_right_document(client):
    upload(client, "paris.md", b"Paris is the capital of France.")
    upload(client, "fruit.txt", b"A banana is yellow.")

    body = client.post("/rag/query", json={"question": "Where is Paris?", "model": "m"}).json()

    assert body["sources"][0]["document_name"] == "paris.md"
    assert "capital of France" in body["answer"]


def test_deleted_document_is_gone(client):
    document_id = upload(client, "a.txt", b"Paris").json()["id"]

    assert client.delete(f"/documents/{document_id}").status_code == 200
    assert client.get("/documents").json() == []


def test_unsupported_and_empty_files_are_rejected(client):
    assert upload(client, "a.pdf", b"x").status_code == 415
    assert upload(client, "a.txt", b"  ").status_code == 400


def test_large_documents_are_embedded_in_batches(monkeypatch):
    sizes = []

    async def fake_batch(texts):
        sizes.append(len(texts))
        return [[1.0] for _ in texts]

    monkeypatch.setattr(main, "embed_batch", fake_batch)
    vectors = asyncio.run(main.ollama_embed(["x"] * 150))

    assert len(vectors) == 150
    assert sizes == [64, 64, 22]


def test_clear_message_when_ollama_is_not_running(client, monkeypatch):
    monkeypatch.undo()
    monkeypatch.setattr(main, "OLLAMA_BASE_URL", "http://127.0.0.1:1")

    response = client.post("/rag/query", json={"question": "hi", "model": "m"})

    assert response.status_code == 503
    assert "Ollama is not running" in response.json()["detail"]

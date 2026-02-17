# ioBroker RAG

Semantic search over ioBroker documentation, adapter templates, and API references using ChromaDB and sentence-transformers.

## Usage

The RAG server runs on `http://localhost:8321`. Use it to find relevant ioBroker documentation for answering questions.

### Query Endpoint

**POST** `http://localhost:8321/query`

```json
{
  "question": "How do I create a custom adapter?",
  "top_k": 5,
  "language": "en",
  "include_prompt": true
}
```

**Response** includes:
- `context` — Relevant documentation chunks
- `sources` — File references with relevance scores
- `prompt` — Pre-built prompt for LLM consumption (if `include_prompt: true`)

**Optional filters:**
- `language`: `"en"` or `"de"`
- `doc_type`: `"doc"`, `"code"`, `"api"`, or `"config"`
- `top_k`: 1–20 (default 5)

### Health Check

**GET** `http://localhost:8321/health` — Returns status and document count.

### Stats

**GET** `http://localhost:8321/stats` — Returns collection statistics.

## When to Use

When answering ioBroker-related questions (adapter development, JavaScript scripting, configuration, APIs), query this RAG first to ground your answer in actual documentation.

## Install

```bash
bash skills/iobroker-rag/install.sh
```

## Update Index

```bash
bash skills/iobroker-rag/update-check.sh
```

## Service Management

```bash
systemctl --user start iobroker-rag
systemctl --user stop iobroker-rag
systemctl --user status iobroker-rag
```

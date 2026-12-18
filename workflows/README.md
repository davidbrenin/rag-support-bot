# NovaTech RAG Support Bot

A retrieval-augmented generation (RAG) customer support assistant that answers strictly from a company policy manual and refuses to invent rules, prices, or timeframes.

## The Problem
Generic chatbots hallucinate warranty, refund, and shipping rules. For a service business, a confident wrong answer costs money and damages trust.

## The Solution
Two n8n workflows backed by Supabase pgvector:

1. **Ingestion Pipeline** (`workflows/rag-ingestion.json`)
   - Reads `novatech-policy.txt`
   - Splits into 1,000-char chunks with 200-char overlap
   - Embeds chunks with Google Gemini (`gemini-embedding-001`, 3072 dims)
   - Stores vectors + text in the Supabase `documents` table

2. **Query Pipeline** (`workflows/rag-query-bot.json`)
   - Receives `POST { "Message": "..." }`
   - Retrieves top 4 matching chunks via `match_documents`
   - Sends only retrieved context + question to Groq `openai/gpt-oss-120b`
   - Returns grounded JSON response

## Architecture

### Ingestion
`Read policy file → Default Data Loader (chunking) → Gemini Embeddings (3072) → Supabase Vector Store (Insert)`

### Query
`Webhook → Supabase Vector Store (Get Many, match_documents) → Code (combine chunks) → Groq HTTP Request (context-only system prompt) → Respond to Webhook`

## Tech Stack
- **n8n** — workflow orchestration & API webhook hosting
- **Supabase + pgvector** — vector database & SQL `match_documents` similarity search
- **Google Gemini embeddings** (`gemini-embedding-001`, 3072 dimensions) — document & query vectorization
- **Groq `openai/gpt-oss-120b`** — grounded answer generation
- **DeepSeek** — Chief Technology Officer / AI pair-programming architect (system design, prompt engineering, debugging, and QA review)

## Example API Call

```powershell
$body = '{"Message":"What is the warranty on accessories?"}'
Invoke-RestMethod -Uri "http://localhost:5678/webhook/rag-query" -Method Post -ContentType "application/json" -Body $body
```

Example response:

```json
{
  "answer": "NovaTech provides a limited 90-day warranty on all accessories...",
  "question": "What is the warranty on accessories?",
  "sources_used": 4
}
```

## Setup Runbook

1. Create a Supabase project.
2. Run `supabase-schema.sql` in the SQL Editor.
3. Get a free Google AI Studio API key (Gemini embeddings) and a free Groq API key.
4. Start n8n with Docker so `/home/node/.n8n-files/novatech-policy.txt` exists inside the container.
5. Import and run `workflows/rag-ingestion.json` once to populate the `documents` table.
6. Import `workflows/rag-query-bot.json`, attach Supabase/Gemini/Groq credentials, and publish the workflow.
7. Call the production webhook URL.

## Grounding Tests
See `TESTING.md`. The bot passed all four validation cases, including multi-rule reasoning and out-of-scope refusal.

## Known Limitations
- Fixed-size chunking works for this manual; larger PDFs should use heading-aware or semantic splitting.
- No similarity threshold or reranker yet; it always sends the top 4 chunks.
- n8n runs locally for this demo; production requires a VPS or n8n Cloud for 24/7 uptime.
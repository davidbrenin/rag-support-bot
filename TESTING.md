# RAG Grounding Test Matrix

Policy source: NovaTech Electronics Customer Support Policy Manual  
Pipeline: Supabase pgvector (`match_documents`, top 4) → Groq `openai/gpt-oss-120b`

| # | Test Question | Expected Behavior | Result |
|---|---|---|---|
| 1 | What is the warranty on accessories? | 90-day limited warranty against manufacturing defects from delivery date | ✅ Passed |
| 2 | I bought a laptop 8 months ago and dropped it. Is it covered under warranty? | Not covered — accidental damage/drop is excluded from 1-year laptop warranty | ✅ Passed |
| 3 | I'm a NovaTech Plus member. Can I return a product after 45 days? | Yes — Plus members get a 60-day return window if item meets condition rules | ✅ Passed |
| 4 | Do you offer a military discount? | Refuses to invent; states policy lacks that info and points to support@novatech.example | ✅ Passed |
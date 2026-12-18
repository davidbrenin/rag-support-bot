-- 1) Enable pgvector
create extension if not exists vector;

-- 2) Create the documents table only if it doesn't already exist (non-destructive)
create table if not exists documents (
  id bigserial primary key,
  content text,
  metadata jsonb,
  embedding vector(3072)
);

-- Note: No ANN index is created here because pgvector's standard ivfflat/hnsw indexes
-- support up to 2000 dimensions, and Gemini embeddings are 3072 dims.
-- For ~20–100 chunks, exact sequential scan is fast and accurate.
-- If the dataset grows large, use a halfvec index or switch to a 768-dim embedding model.

-- 3) Create or replace the similarity search function
create or replace function match_documents (
  query_embedding vector(3072),
  match_count int default 4,
  filter jsonb default '{}',
  match_threshold float default 0.0
)
returns table (
  id bigint,
  content text,
  metadata jsonb,
  similarity float
)
language plpgsql
as $$
#variable_conflict use_column
declare
  effective_threshold float := coalesce(match_threshold, 0.0);
  effective_limit int := coalesce(match_count, 4);
begin
  return query
  with scored as (
    select
      documents.id,
      documents.content,
      documents.metadata,
      1 - (documents.embedding <=> query_embedding) as sim
    from documents
    where documents.metadata @> filter
  )
  select
    scored.id,
    scored.content,
    scored.metadata || jsonb_build_object('similarity', scored.sim, 'chunk_id', scored.id) as metadata,
    scored.sim as similarity
  from scored
  where scored.sim >= effective_threshold
  order by scored.sim desc
  limit effective_limit;
end;
$$;

-- 4) Force PostgREST to reload schema cache
notify pgrst, 'reload schema';
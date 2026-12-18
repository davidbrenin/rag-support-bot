-- Enable pgvector
create extension if not exists vector;

-- Create table ONLY if it does not already exist (no data wipe)
create table if not exists documents (
  id bigserial primary key,
  content text,
  metadata jsonb,
  embedding vector(3072)
);

-- Safely update the search function (does not delete table data)
create or replace function match_documents (
  query_embedding vector(3072),
  match_count int default 4,
  filter jsonb default '{}'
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
begin
  return query
  select
    documents.id,
    documents.content,
    documents.metadata,
    1 - (documents.embedding <=> query_embedding) as similarity
  from documents
  where documents.metadata @> filter
  order by documents.embedding <=> query_embedding
  limit coalesce(match_count, 4);
end;
$$;
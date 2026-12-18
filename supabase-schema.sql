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

notify pgrst, 'reload schema';

delete from documents;
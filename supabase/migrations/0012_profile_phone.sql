-- Add optional phone number to public.profiles so students/teachers can
-- maintain their profile phone number and linked teachers can view it.
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS phone text NULL
    CHECK (phone IS NULL OR char_length(btrim(phone)) <= 30);

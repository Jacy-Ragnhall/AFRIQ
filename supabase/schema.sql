-- AFRIQ database schema — full, reproducible, end-state.
--
-- Run this once in your own Supabase project's SQL editor
-- (Dashboard → SQL Editor → New query → paste → Run). It creates every table,
-- role, policy, trigger and the seeded past papers in one pass.
--
-- Safe to run on a fresh project. It does NOT contain any secret — the only
-- credentials the app needs are the Project URL and the publishable/anon key,
-- which are not in here.

-- ==========================================================================
-- Enums. Values are exactly the Dart enums' wireName strings, so a role or
-- exam never needs translating between the app and the database.
-- ==========================================================================
create type public.user_role as enum ('super_admin', 'admin', 'student', 'parent');

create type public.exam_track as enum (
  'gce_o', 'gce_a', 'ens', 'enam', 'ensp',
  'fmsb', 'enset', 'iric', 'security', 'other'
);

create type public.question_type as enum ('mcq', 'true_false', 'short');

-- ==========================================================================
-- A private schema for the row-level-security helpers.
--
-- Anything in `public` is exposed by PostgREST as a callable /rest/v1/rpc/
-- endpoint. These are SECURITY DEFINER role checks, so leaving them in public
-- would hand the internet a role-lookup oracle. `private` is not exposed.
-- ==========================================================================
create schema if not exists private;
revoke all on schema private from anon, authenticated;
-- authenticated needs USAGE so RLS policies can call the helpers below. This
-- does not expose them: PostgREST only serves the public schema, so nothing in
-- private is reachable as an RPC endpoint.
grant usage on schema private to authenticated;

-- ==========================================================================
-- Accounts and roles.
-- ==========================================================================
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role public.user_role not null default 'student',
  display_name text,
  language_code text not null default 'en',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.parent_links (
  parent_id uuid not null references public.profiles (id) on delete cascade,
  student_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (parent_id, student_id),
  constraint parent_links_not_self check (parent_id <> student_id)
);

-- Role lookups used by the policies below. SECURITY DEFINER so a policy that
-- reads profiles to guard profiles does not recurse.
create function private.current_user_role()
returns public.user_role language sql stable security definer
set search_path = public, pg_temp as $$
  select role from public.profiles where id = auth.uid();
$$;

create function private.is_content_admin()
returns boolean language sql stable security definer
set search_path = public, pg_temp as $$
  select coalesce(
    (select role in ('admin', 'super_admin') from public.profiles where id = auth.uid()),
    false
  );
$$;

alter table public.profiles enable row level security;
alter table public.parent_links enable row level security;

create policy profiles_select_own on public.profiles
  for select to authenticated using (id = auth.uid());

create policy profiles_select_as_admin on public.profiles
  for select to authenticated using (private.is_content_admin());

create policy profiles_select_as_parent on public.profiles
  for select to authenticated using (
    exists (
      select 1 from public.parent_links pl
      where pl.parent_id = auth.uid() and pl.student_id = profiles.id
    )
  );

-- You may edit your own profile, but never your own role — otherwise any
-- student could promote themselves to admin.
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid() and role = private.current_user_role());

create policy parent_links_select on public.parent_links
  for select to authenticated
  using (parent_id = auth.uid() or student_id = auth.uid());

-- ==========================================================================
-- The admin-curated past-paper bank.
-- ==========================================================================
create table public.past_papers (
  id uuid primary key default gen_random_uuid(),
  exam_track public.exam_track not null default 'other',
  subject text not null,
  year integer not null,
  paper_number integer not null default 1,
  language_code text not null default 'en',
  published boolean not null default false,
  published_at timestamptz,
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint past_papers_year_sane check (year between 1960 and 2100),
  constraint past_papers_paper_number_sane check (paper_number between 1 and 6),
  constraint past_papers_subject_present check (length(trim(subject)) > 0),
  constraint past_papers_unique unique (exam_track, subject, year, paper_number)
);

create table public.past_paper_questions (
  id uuid primary key default gen_random_uuid(),
  paper_id uuid not null references public.past_papers (id) on delete cascade,
  number integer not null,
  position integer not null default 0,
  prompt text not null,
  question_type public.question_type not null default 'mcq',
  options jsonb not null default '[]'::jsonb,
  correct_index integer not null default -1,
  correct_text text,
  explanation text,
  marks integer not null default 1,
  created_at timestamptz not null default now(),
  constraint past_paper_questions_prompt_present check (length(trim(prompt)) > 0),
  constraint past_paper_questions_options_is_array check (jsonb_typeof(options) = 'array'),
  constraint past_paper_questions_answerable check (
    (question_type = 'short' and length(trim(coalesce(correct_text, ''))) > 0)
    or (
      question_type <> 'short'
      and jsonb_array_length(options) >= 2
      and correct_index >= 0
      and correct_index < jsonb_array_length(options)
    )
  ),
  constraint past_paper_questions_unique_number unique (paper_id, number)
);

create index past_papers_browse_idx
  on public.past_papers (published, exam_track, year desc);
create index past_paper_questions_paper_idx
  on public.past_paper_questions (paper_id, position);

alter table public.past_papers enable row level security;
alter table public.past_paper_questions enable row level security;

-- Published papers are readable by anyone, including signed-out users, so the
-- bank works before authentication. Drafts stay invisible until published.
create policy past_papers_select_published on public.past_papers
  for select to anon, authenticated using (published);

create policy past_paper_questions_select_published on public.past_paper_questions
  for select to anon, authenticated using (
    exists (select 1 from public.past_papers p
            where p.id = past_paper_questions.paper_id and p.published)
  );

create policy past_papers_select_as_admin on public.past_papers
  for select to authenticated using (private.is_content_admin());
create policy past_papers_write_as_admin on public.past_papers
  for all to authenticated
  using (private.is_content_admin()) with check (private.is_content_admin());

create policy past_paper_questions_select_as_admin on public.past_paper_questions
  for select to authenticated using (private.is_content_admin());
create policy past_paper_questions_write_as_admin on public.past_paper_questions
  for all to authenticated
  using (private.is_content_admin()) with check (private.is_content_admin());

-- ==========================================================================
-- Auto-create a profile for every new account, always as a student.
-- ==========================================================================
create function public.handle_new_user()
returns trigger language plpgsql security definer
set search_path = public, pg_temp as $$
begin
  insert into public.profiles (id, role, display_name, language_code)
  values (
    new.id,
    'student',
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), null),
    coalesce(nullif(new.raw_user_meta_data ->> 'language_code', ''), 'en')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

-- A trigger function is never called directly, so no role needs EXECUTE.
revoke all on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Role changer, kept in private with no caller yet. The first super admin is
-- bootstrapped by the direct UPDATE at the very bottom of this file.
create function private.grant_role(target_user uuid, new_role public.user_role)
returns void language plpgsql security definer
set search_path = public, pg_temp as $$
begin
  if not private.is_content_admin() then
    raise exception 'only administrators may change roles';
  end if;
  if new_role in ('admin', 'super_admin')
     and private.current_user_role() <> 'super_admin' then
    raise exception 'only a super admin may grant admin roles';
  end if;
  update public.profiles set role = new_role, updated_at = now()
  where id = target_user;
end;
$$;
revoke all on function private.grant_role(uuid, public.user_role)
  from public, anon, authenticated;

-- ==========================================================================
-- Seed: the starter past papers. Plausible and correct, not transcribed from
-- any actual paper. Each explanation names the confusion the question tests.
-- ==========================================================================
with p as (
  insert into public.past_papers
    (exam_track, subject, year, paper_number, published, published_at)
  values
    ('gce_o', 'Biology', 2023, 1, true, now()),
    ('gce_o', 'Chemistry', 2022, 1, true, now()),
    ('gce_a', 'Mathematics', 2023, 1, true, now()),
    ('gce_a', 'Physics', 2023, 1, true, now()),
    ('ens', 'General Knowledge', 2023, 1, true, now()),
    ('enam', 'Cameroon Institutions', 2022, 1, true, now()),
    ('fmsb', 'Human Biology', 2023, 1, true, now())
  returning id, subject
)
insert into public.past_paper_questions
  (paper_id, number, position, prompt, options, correct_index, explanation)
select p.id, q.number, q.number - 1, q.prompt, q.options, q.correct_index, q.explanation
from p
join (values
  ('Biology', 1, 'Which structure in a plant cell is the site of photosynthesis?',
   '["Mitochondrion","Chloroplast","Ribosome","Nucleus"]'::jsonb, 1,
   'Chloroplasts contain chlorophyll, which absorbs light energy. Mitochondria release energy through respiration - the opposite process, and the most common confusion in this topic.'),
  ('Biology', 2, 'Which blood vessel carries deoxygenated blood from the heart to the lungs?',
   '["Pulmonary vein","Aorta","Pulmonary artery","Vena cava"]'::jsonb, 2,
   'The pulmonary artery is the one artery carrying deoxygenated blood. Arteries carry blood away from the heart - that is what defines them, not the oxygen they carry.'),
  ('Biology', 3, 'What is the function of the xylem in a flowering plant?',
   '["Transport of water and mineral salts","Transport of manufactured food","Support of the leaf blade only","Storage of starch"]'::jsonb, 0,
   'Xylem carries water and dissolved minerals upward from the roots. Phloem carries manufactured food, and the two are frequently swapped in answers.'),
  ('Biology', 4, 'A person with blood group O can donate blood safely to which groups?',
   '["O only","A and B only","AB only","All groups"]'::jsonb, 3,
   'Group O red cells carry neither A nor B antigens, so they are not attacked by the recipient antibodies. This makes O the universal donor - but the universal recipient is AB.'),
  ('Biology', 5, 'Which process describes the movement of water molecules from a dilute to a concentrated solution through a partially permeable membrane?',
   '["Diffusion","Osmosis","Active transport","Transpiration"]'::jsonb, 1,
   'Osmosis is specifically the movement of water across a partially permeable membrane. Diffusion is the general term for any particle, so it is too broad to be the best answer here.'),
  ('Chemistry', 1, 'What is the pH of a neutral solution at 25 degrees Celsius?',
   '["0","7","10","14"]'::jsonb, 1,
   'At 25 degrees Celsius a neutral solution has equal concentrations of hydrogen and hydroxide ions, giving pH 7. Below 7 is acidic, above 7 is alkaline.'),
  ('Chemistry', 2, 'How many electrons are in the outermost shell of a chlorine atom?',
   '["5","6","7","8"]'::jsonb, 2,
   'Chlorine has atomic number 17, giving the arrangement 2, 8, 7. Seven outer electrons explain why it gains one electron to form a chloride ion with a single negative charge.'),
  ('Chemistry', 3, 'Which gas is produced when a dilute acid reacts with a carbonate?',
   '["Hydrogen","Oxygen","Carbon dioxide","Chlorine"]'::jsonb, 2,
   'Acid plus carbonate gives a salt, water and carbon dioxide. The gas turns limewater milky, which is the standard test. Hydrogen is produced with a metal, not a carbonate.'),
  ('Chemistry', 4, 'What type of bonding holds sodium chloride together?',
   '["Ionic","Covalent","Metallic","Hydrogen"]'::jsonb, 0,
   'Sodium transfers an electron to chlorine, producing oppositely charged ions held by electrostatic attraction. That transfer is what makes it ionic rather than covalent sharing.'),
  ('Mathematics', 1, 'What is the derivative of f of x equals x cubed with respect to x?',
   '["3x squared","x squared","3x","x to the power 4 over 4"]'::jsonb, 0,
   'Applying the power rule, the exponent multiplies down and reduces by one, giving 3x squared. The last option is the integral, not the derivative.'),
  ('Mathematics', 2, 'If the roots of a quadratic equation are equal, what is true of the discriminant?',
   '["It is greater than zero","It is equal to zero","It is less than zero","It cannot be determined"]'::jsonb, 1,
   'Equal roots mean the curve touches the x-axis exactly once, which happens when b squared minus 4ac is zero. A positive discriminant gives two distinct roots, a negative one gives none that are real.'),
  ('Mathematics', 3, 'What is the sum of the first n terms of an arithmetic progression with first term a and common difference d?',
   '["n over 2 times, 2a plus n minus 1 times d","a times r to the power n minus 1","n times a plus d","a plus n minus 1 times d"]'::jsonb, 0,
   'The last option is the nth term, not the sum - the most common slip in this question. The second option belongs to a geometric progression.'),
  ('Mathematics', 4, 'What is the value of log to base 10 of 1000?',
   '["1","2","3","10"]'::jsonb, 2,
   'The logarithm asks what power of 10 gives 1000. Since 10 cubed is 1000, the answer is 3.'),
  ('Physics', 1, 'What is the SI unit of electrical resistance?',
   '["Volt","Ampere","Ohm","Watt"]'::jsonb, 2,
   'Resistance is measured in ohms. Volts measure potential difference, amperes measure current, and watts measure power.'),
  ('Physics', 2, 'A body moves with constant velocity. What is the net force acting on it?',
   '["Zero","Equal to its weight","Increasing steadily","Equal to mass times velocity"]'::jsonb, 0,
   'Constant velocity means zero acceleration, so by Newton second law the net force is zero. Motion does not require a force - only a change in motion does.'),
  ('Physics', 3, 'Which quantity is a vector?',
   '["Speed","Distance","Displacement","Mass"]'::jsonb, 2,
   'Displacement has both magnitude and direction. Distance and speed are its scalar counterparts, which is exactly the distinction being tested.'),
  ('Physics', 4, 'What happens to the resistance of a pure metallic conductor as its temperature rises?',
   '["It decreases","It increases","It stays constant","It falls to zero"]'::jsonb, 1,
   'Hotter metal ions vibrate more, obstructing electron flow, so resistance rises. Semiconductors behave the opposite way, which is why the question specifies a metal.'),
  ('General Knowledge', 1, 'How many regions does Cameroon have?',
   '["8","10","12","14"]'::jsonb, 1,
   'Cameroon has ten regions. They were reorganised from the former provinces in 2008.'),
  ('General Knowledge', 2, 'Which mountain is the highest peak in West Africa?',
   '["Mount Cameroon","Mount Kilimanjaro","Mount Kenya","Mount Elgon"]'::jsonb, 0,
   'Mount Cameroon, an active volcano in the South West Region, is the highest peak in West Africa. The other three are in East Africa.'),
  ('General Knowledge', 3, 'What are the two official languages of Cameroon?',
   '["English and German","French and Spanish","English and French","French and Portuguese"]'::jsonb, 2,
   'English and French are both official, a legacy of the British and French administration of the territory after German rule.'),
  ('General Knowledge', 4, 'In which year did British Southern Cameroons join the Republic of Cameroon following the plebiscite?',
   '["1960","1961","1972","1984"]'::jsonb, 1,
   'The plebiscite was held in February 1961 and reunification followed in October. 1960 is the independence of French Cameroun, and 1972 is the move to a united republic.'),
  ('General Knowledge', 5, 'Which river is the longest in Cameroon?',
   '["Wouri","Sanaga","Benue","Nyong"]'::jsonb, 1,
   'The Sanaga is the longest river in Cameroon and its most important for hydroelectric power, notably at Edea.'),
  ('Cameroon Institutions', 1, 'Which organ of state is responsible for enacting laws in Cameroon?',
   '["The Judiciary","The Parliament","The Constitutional Council","The Economic and Social Council"]'::jsonb, 1,
   'Parliament - the National Assembly together with the Senate - enacts legislation. The Constitutional Council rules on constitutionality but does not make law.'),
  ('Cameroon Institutions', 2, 'How many houses make up the Cameroonian Parliament?',
   '["One","Two","Three","Four"]'::jsonb, 1,
   'Parliament is bicameral: the National Assembly and the Senate. The Senate was established by the 1996 constitution and seated in 2013.'),
  ('Cameroon Institutions', 3, 'What is the term of office of the President of the Republic of Cameroon?',
   '["4 years","5 years","7 years","10 years"]'::jsonb, 2,
   'The presidential term is seven years, as set by the constitution following the 2008 revision.'),
  ('Cameroon Institutions', 4, 'Which body advises on the constitutionality of laws in Cameroon?',
   '["The Supreme Court","The Constitutional Council","The National Assembly","The Court of Appeal"]'::jsonb, 1,
   'The Constitutional Council rules on the constitutionality of laws and on electoral disputes. The Supreme Court sits at the top of the ordinary court system, which is a different function.'),
  ('Human Biology', 1, 'Which organ produces insulin?',
   '["Liver","Pancreas","Kidney","Spleen"]'::jsonb, 1,
   'Insulin is secreted by beta cells in the islets of Langerhans in the pancreas. The liver responds to insulin by storing glucose, but does not produce it.'),
  ('Human Biology', 2, 'What is the normal number of chromosomes in a human somatic cell?',
   '["23","44","46","48"]'::jsonb, 2,
   'Somatic cells are diploid with 46 chromosomes, or 23 pairs. Gametes are haploid with 23 - the distinction the question is testing.'),
  ('Human Biology', 3, 'Which part of the nephron is the main site of selective reabsorption?',
   '["Bowman capsule","Proximal convoluted tubule","Collecting duct","Loop of Henle"]'::jsonb, 1,
   'Most selective reabsorption of glucose, amino acids and salts happens in the proximal convoluted tubule. The loop of Henle concentrates the filtrate, a related but distinct role.'),
  ('Human Biology', 4, 'Which type of immunity is conferred by vaccination?',
   '["Natural passive","Natural active","Artificial passive","Artificial active"]'::jsonb, 3,
   'A vaccine is artificial because it is deliberately administered, and active because the body makes its own antibodies. Passive immunity means receiving ready-made antibodies, as from an antiserum.')
) as q(subject, number, prompt, options, correct_index, explanation)
  on q.subject = p.subject;

-- ==========================================================================
-- After you have signed up in the app once, make your own account the first
-- super admin. Replace the email, then run just these two lines.
-- ==========================================================================
-- update public.profiles set role = 'super_admin'
-- where id = (select id from auth.users where email = 'you@example.com');

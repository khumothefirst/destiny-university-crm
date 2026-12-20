create table if not exists public.profiles (
    id uuid primary key references auth.users (id) on delete cascade,
    role text not null check (role in ('admin', 'facilitator', 'student')),
    name text not null,
    title text not null,
    student_id text
);

create table if not exists public.students (
    id text primary key,
    "firstName" text not null,
    "lastName" text not null,
    email text not null,
    phone text not null default '',
    program text not null,
    status text not null check (status in ('Active', 'Applicant', 'Leave', 'Graduated')),
    year text not null,
    gpa text not null default '',
    credits text not null default '0',
    enrolled text not null default '',
    notes text not null default ''
);

create table if not exists public.programs (
    name text primary key,
    department text not null,
    degree text not null,
    students integer not null default 0,
    color text not null default 'green',
    icon text not null default ''
);

create table if not exists public.staff (
    email text primary key,
    name text not null,
    title text not null,
    department text not null,
    initials text not null default '',
    color text not null default 'green'
);

create table if not exists public.registration_courses (
    course_code text primary key,
    saqa_id text unique,
    name text not null,
    nqf_level text,
    credits integer not null check (credits > 0),
    duration text not null,
    study_modes text[] not null
);

insert into public.registration_courses (course_code, saqa_id, name, nqf_level, credits, duration, study_modes) values
    ('50490', '50490', 'Entrepreneurial Business Manager', '04', 120, '12 - 18 months', array['Full-time', 'Part-time', 'Online', 'On Campus']),
    ('50460', '50460', 'Business Development Officer Skills Program', '05', 150, '6 - 12 months', array['Full-time', 'Part-time', 'Online', 'On Campus']),
    ('50459', '50459', 'Conflict Management', '05', 150, '6 - 12 months', array['Full-time', 'Part-time', 'Online', 'On Campus']),
    ('50458', '50458', 'Workplace Essential Skills', '04', 120, '12 - 18 months', array['Full-time', 'Part-time', 'Online', 'On Campus']),
    ('50348', '50348', 'Early Childhood Development Practitioner', '04', 120, '12 - 18 months', array['Full-time', 'Part-time', 'Online', 'On Campus']),
    ('50343', '50343', 'New Venture Creation', '02', 20, '6 - 12 months', array['Full-time', 'Part-time', 'Online', 'On Campus']),
    ('50359', '50359', 'Skills Development Facilitation Practitioners', '05', 120, '12 - 18 months', array['Full-time', 'Part-time', 'Online']),
    ('50310', '50310', 'Management Accounting Officer', '05', 120, '12 - 18 months', array['Full-time', 'Part-time', 'Online', 'On Campus']),
    ('50331', '50331', 'Religious Associate Professional', null, 120, '12 - 18 months', array['Full-time', 'Online', 'On Campus']),
    ('50312', '50312', 'Small Retail Business Owner', '04', 60, '12 - 18 months', array['Full-time', 'Part-time', 'Online', 'On Campus']),
    ('50300', '50300', 'Tax Professionals', '08', 120, '12 - 18 months', array['Full-time', 'Part-time', 'Online', 'On Campus']),
    ('50322', '50322', 'Advanced End User Computing', '05', 120, '12 - 18 months', array['Full-time', 'Part-time', 'Online', 'On Campus']),
    ('50321', '50321', 'Intermediate End User Computing', '04', 60, '12 - 18 months', array['Full-time', 'Part-time', 'Online', 'On Campus']),
    ('BASIC-END-USER-COMPUTING', null, 'Basic End User Computing', '03', 44, '6 - 12 months', array['Full-time', 'Part-time', 'Online', 'On Campus'])
on conflict (course_code) do update set
    saqa_id = excluded.saqa_id,
    name = excluded.name,
    nqf_level = excluded.nqf_level,
    credits = excluded.credits,
    duration = excluded.duration,
    study_modes = excluded.study_modes;

create table if not exists public.student_registration_requests (
    id uuid primary key default gen_random_uuid(),
    auth_user_id uuid not null unique references auth.users (id) on delete cascade,
    email text not null,
    name text not null,
    student_id text not null,
    phone text not null default '',
    course_code text references public.registration_courses (course_code),
    saqa_id text,
    course_name text not null default '',
    nqf_level text,
    credits integer,
    duration text not null default '',
    study_mode text not null default '',
    documents jsonb not null default '{}'::jsonb,
    start_date date,
    confirmation_email_sent_at timestamptz,
    status text not null default 'draft' check (status in ('draft', 'pending', 'approved', 'rejected')),
    created_at timestamptz not null default now(),
    reviewed_at timestamptz,
    reviewed_by uuid references auth.users (id)
);

alter table public.student_registration_requests
    add column if not exists phone text not null default '',
    add column if not exists course_code text references public.registration_courses (course_code),
    add column if not exists saqa_id text,
    add column if not exists course_name text not null default '',
    add column if not exists nqf_level text,
    add column if not exists credits integer,
    add column if not exists duration text not null default '',
    add column if not exists study_mode text not null default '',
    add column if not exists documents jsonb not null default '{}'::jsonb,
    add column if not exists start_date date,
    add column if not exists confirmation_email_sent_at timestamptz;

alter table public.student_registration_requests
    alter column status set default 'draft';
alter table public.student_registration_requests
    drop constraint if exists student_registration_requests_status_check;
alter table public.student_registration_requests
    add constraint student_registration_requests_status_check
    check (status in ('draft', 'pending', 'approved', 'rejected'));

alter table public.profiles enable row level security;
alter table public.students enable row level security;
alter table public.programs enable row level security;
alter table public.staff enable row level security;
alter table public.registration_courses enable row level security;
alter table public.student_registration_requests enable row level security;

drop policy if exists registration_courses_read_all on public.registration_courses;
create policy registration_courses_read_all on public.registration_courses
    for select to anon, authenticated
    using (true);

grant select on public.registration_courses to anon, authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
    'student-registration-documents',
    'student-registration-documents',
    false,
    10485760,
    array['application/pdf', 'image/jpeg', 'image/png']
)
on conflict (id) do update set
    public = false,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

create or replace function public.current_app_role()
returns text
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select p.role
    from public.profiles p
    where p.id = (select auth.uid())
$$;

create or replace function public.current_profile_student_id()
returns text
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select p.student_id
    from public.profiles p
    where p.id = (select auth.uid())
$$;

revoke all on function public.current_app_role() from public, anon;
revoke all on function public.current_profile_student_id() from public, anon;
grant execute on function public.current_app_role() to authenticated;
grant execute on function public.current_profile_student_id() to authenticated;

drop policy if exists registration_documents_read on storage.objects;
create policy registration_documents_read on storage.objects
    for select to authenticated
    using (
        bucket_id = 'student-registration-documents'
        and (
            (storage.foldername(name))[1] = (select auth.uid())::text
            or public.current_app_role() = 'admin'
        )
    );

drop policy if exists registration_documents_insert_own on storage.objects;
create policy registration_documents_insert_own on storage.objects
    for insert to authenticated
    with check (
        bucket_id = 'student-registration-documents'
        and (storage.foldername(name))[1] = (select auth.uid())::text
        and (storage.filename(name)) in ('certified-id-copy', 'grade-12-certified-copy', 'proof-of-address')
    );

drop policy if exists registration_documents_update_own on storage.objects;
create policy registration_documents_update_own on storage.objects
    for update to authenticated
    using (
        bucket_id = 'student-registration-documents'
        and (storage.foldername(name))[1] = (select auth.uid())::text
        and (storage.filename(name)) in ('certified-id-copy', 'grade-12-certified-copy', 'proof-of-address')
    )
    with check (
        bucket_id = 'student-registration-documents'
        and (storage.foldername(name))[1] = (select auth.uid())::text
        and (storage.filename(name)) in ('certified-id-copy', 'grade-12-certified-copy', 'proof-of-address')
    );

grant select, insert, update on storage.objects to authenticated;

drop policy if exists student_registration_requests_read_admin on public.student_registration_requests;
create policy student_registration_requests_read_admin on public.student_registration_requests
    for select to authenticated
    using (public.current_app_role() = 'admin');

drop policy if exists student_registration_requests_read_own on public.student_registration_requests;
create policy student_registration_requests_read_own on public.student_registration_requests
    for select to authenticated
    using (auth_user_id = (select auth.uid()));

grant select on public.student_registration_requests to authenticated;

drop policy if exists profiles_read_self on public.profiles;
create policy profiles_read_self on public.profiles
    for select to authenticated
    using (id = (select auth.uid()));

drop policy if exists students_read_by_role on public.students;
create policy students_read_by_role on public.students
    for select to authenticated
    using (
        public.current_app_role() = 'admin'
        or (
            public.current_app_role() = 'facilitator'
            and status in ('Active', 'Leave')
        )
        or (
            public.current_app_role() = 'student'
            and id = public.current_profile_student_id()
        )
    );

drop policy if exists programs_read_authenticated on public.programs;
create policy programs_read_authenticated on public.programs
    for select to authenticated
    using (true);

drop policy if exists staff_read_admin on public.staff;
create policy staff_read_admin on public.staff
    for select to authenticated
    using (public.current_app_role() = 'admin');

create or replace view public.student_records
with (security_barrier = true)
as
select
    s.id,
    s."firstName",
    s."lastName",
    s.email,
    s.phone,
    s.program,
    s.status,
    s.year,
    s.gpa,
    s.credits,
    s.enrolled,
    case
        when public.current_app_role() in ('admin', 'facilitator') then s.notes
        else null
    end as notes
from public.students s
where
    public.current_app_role() = 'admin'
    or (
        public.current_app_role() = 'facilitator'
        and s.status in ('Active', 'Leave')
    )
    or (
        public.current_app_role() = 'student'
        and s.id = public.current_profile_student_id()
    );

revoke all on public.profiles, public.students, public.programs, public.staff from anon, authenticated;
grant select on public.profiles, public.programs, public.staff, public.student_records to authenticated;

create or replace function public.replace_crm_data(
    p_students jsonb,
    p_programs jsonb,
    p_staff jsonb
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
    if (select auth.uid()) is null or public.current_app_role() <> 'admin' then
        raise exception 'Administrator access is required.';
    end if;

    if jsonb_typeof(p_students) is distinct from 'array'
        or jsonb_typeof(p_programs) is distinct from 'array'
        or jsonb_typeof(p_staff) is distinct from 'array' then
        raise exception 'Student, program, and staff data must be arrays.';
    end if;

    delete from public.students;
    delete from public.programs;
    delete from public.staff;

    insert into public.students
    select * from jsonb_populate_recordset(null::public.students, p_students);

    insert into public.programs
    select * from jsonb_populate_recordset(null::public.programs, p_programs);

    insert into public.staff
    select * from jsonb_populate_recordset(null::public.staff, p_staff);
end;
$$;

create or replace function public.append_student_note(
    p_student_id text,
    p_note text
)
returns text
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_name text;
    v_entry text;
begin
    if (select auth.uid()) is null or public.current_app_role() <> 'facilitator' then
        raise exception 'Facilitator access is required.';
    end if;

    if p_note is null or length(btrim(p_note)) = 0 or length(btrim(p_note)) > 1000 then
        raise exception 'A check-in note of up to 1,000 characters is required.';
    end if;

    select p.name into v_name
    from public.profiles p
    where p.id = (select auth.uid());

    v_entry := to_char(current_date, 'YYYY-MM-DD') || ' - ' || v_name || ': ' || btrim(p_note);

    update public.students
    set notes = case
        when nullif(notes, '') is null then v_entry
        else notes || E'\n' || v_entry
    end
    where id = p_student_id
      and status in ('Active', 'Leave');

    if not found then
        raise exception 'Student record not found.';
    end if;

    return v_entry;
end;
$$;

revoke all on function public.replace_crm_data(jsonb, jsonb, jsonb) from public, anon;
revoke all on function public.append_student_note(text, text) from public, anon;
grant execute on function public.replace_crm_data(jsonb, jsonb, jsonb) to authenticated;
grant execute on function public.append_student_note(text, text) to authenticated;

create or replace function public.capture_student_registration()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_name text;
    v_student_id text;
    v_phone text;
    v_course_code text;
    v_study_mode text;
    v_course public.registration_courses%rowtype;
begin
    if new.raw_user_meta_data ->> 'registration_type' is distinct from 'student' then
        return new;
    end if;

    v_name := nullif(btrim(new.raw_user_meta_data ->> 'full_name'), '');
    v_student_id := nullif(btrim(new.raw_user_meta_data ->> 'student_id'), '');
    v_phone := nullif(btrim(new.raw_user_meta_data ->> 'phone'), '');
    v_course_code := nullif(btrim(new.raw_user_meta_data ->> 'course_code'), '');
    v_study_mode := nullif(btrim(new.raw_user_meta_data ->> 'study_mode'), '');

    if new.email is null or new.email !~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'
        or v_name is null or length(v_name) > 120
        or v_student_id is null or length(v_student_id) > 32
        or v_phone is null or length(v_phone) > 32
        or v_course_code is null or v_study_mode is null then
        raise exception 'A valid email, full name, student ID, phone number, course, and study mode are required.';
    end if;

    select * into v_course
    from public.registration_courses
    where course_code = v_course_code
      and v_study_mode = any(study_modes);

    if not found then
        raise exception 'Select a valid course and available study mode.';
    end if;

    insert into public.student_registration_requests (
        auth_user_id, email, name, student_id, phone, course_code, saqa_id,
        course_name, nqf_level, credits, duration, study_mode
    )
    values (
        new.id, lower(new.email), v_name, v_student_id, v_phone, v_course.course_code, v_course.saqa_id,
        v_course.name, v_course.nqf_level, v_course.credits, v_course.duration, v_study_mode
    );

    return new;
end;
$$;

revoke all on function public.capture_student_registration() from public, anon, authenticated;

drop trigger if exists capture_student_registration on auth.users;
create trigger capture_student_registration
    after insert on auth.users
    for each row execute function public.capture_student_registration();

create or replace function public.submit_student_registration()
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_request public.student_registration_requests%rowtype;
    v_user_id text := (select auth.uid())::text;
begin
    if v_user_id is null then
        raise exception 'Sign in to complete your student registration.';
    end if;

    select * into v_request
    from public.student_registration_requests
    where auth_user_id = (select auth.uid())
    for update;

    if not found or v_request.status <> 'draft' then
        raise exception 'A draft student registration was not found.';
    end if;

    if not exists (
        select 1 from storage.objects
        where bucket_id = 'student-registration-documents'
          and name = v_user_id || '/certified-id-copy'
    ) or not exists (
        select 1 from storage.objects
        where bucket_id = 'student-registration-documents'
          and name = v_user_id || '/grade-12-certified-copy'
    ) or not exists (
        select 1 from storage.objects
        where bucket_id = 'student-registration-documents'
          and name = v_user_id || '/proof-of-address'
    ) then
        raise exception 'Upload the certified ID copy, Grade 12 certified copy, and proof of address.';
    end if;

    update public.student_registration_requests
    set status = 'pending',
        documents = jsonb_build_object(
            'certified_id_copy', v_user_id || '/certified-id-copy',
            'grade_12_certified_copy', v_user_id || '/grade-12-certified-copy',
            'proof_of_address', v_user_id || '/proof-of-address'
        )
    where id = v_request.id;
end;
$$;

revoke all on function public.submit_student_registration() from public, anon;
grant execute on function public.submit_student_registration() to authenticated;

do $$
begin
    if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
        and not exists (
            select 1
            from pg_publication_tables
            where pubname = 'supabase_realtime'
              and schemaname = 'public'
              and tablename = 'student_registration_requests'
        ) then
        alter publication supabase_realtime add table public.student_registration_requests;
    end if;
end;
$$;

drop function if exists public.approve_student_registration(uuid);

create or replace function public.approve_student_registration(p_request_id uuid, p_start_date date)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_request public.student_registration_requests%rowtype;
begin
    if (select auth.uid()) is null or public.current_app_role() <> 'admin' then
        raise exception 'Administrator access is required.';
    end if;

    if p_start_date is null or p_start_date < current_date then
        raise exception 'Choose a start date today or later.';
    end if;

    select * into v_request
    from public.student_registration_requests
    where id = p_request_id and status = 'pending'
    for update;

    if not found then
        raise exception 'Pending registration request not found.';
    end if;

    if v_request.documents = '{}'::jsonb then
        raise exception 'The applicant must upload all required documents before approval.';
    end if;

    if not exists (select 1 from public.students where id = v_request.student_id) then
        raise exception 'No student record exists for student ID %.', v_request.student_id;
    end if;

    if exists (
        select 1 from public.profiles
        where role = 'student' and student_id = v_request.student_id
    ) then
        raise exception 'This student record is already linked to an account.';
    end if;

    insert into public.profiles (id, role, name, title, student_id)
    values (v_request.auth_user_id, 'student', v_request.name, 'Student', v_request.student_id);

    update public.student_registration_requests
    set status = 'approved',
        start_date = p_start_date,
        reviewed_at = now(),
        reviewed_by = (select auth.uid())
    where id = p_request_id;
end;
$$;

create or replace function public.reject_student_registration(p_request_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
    if (select auth.uid()) is null or public.current_app_role() <> 'admin' then
        raise exception 'Administrator access is required.';
    end if;

    update public.student_registration_requests
    set status = 'rejected', reviewed_at = now(), reviewed_by = (select auth.uid())
    where id = p_request_id and status = 'pending';

    if not found then
        raise exception 'Pending registration request not found.';
    end if;
end;
$$;

revoke all on function public.approve_student_registration(uuid, date) from public, anon;
revoke all on function public.reject_student_registration(uuid) from public, anon;
grant execute on function public.approve_student_registration(uuid, date) to authenticated;
grant execute on function public.reject_student_registration(uuid) to authenticated;

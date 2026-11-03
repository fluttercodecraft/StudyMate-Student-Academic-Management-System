-- =============================================================================
-- StudyMate Initial Seed Data (005_seed_data.sql)
-- Initial departments and academic configuration
-- =============================================================================

INSERT INTO public.departments (name, code, description)
VALUES 
    ('Computer Science', 'CS', 'Department of Computer Science and Engineering'),
    ('Software Engineering', 'SE', 'Department of Software Engineering'),
    ('Information Technology', 'IT', 'Department of Information Technology'),
    ('Data Science', 'DS', 'Department of Data Science and AI'),
    ('Electrical Engineering', 'EE', 'Department of Electrical Engineering'),
    ('Business Administration', 'BBA', 'Department of Business Administration')
ON CONFLICT (name) DO NOTHING;


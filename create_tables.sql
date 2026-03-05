--3NF

-- Включение поддержки внешних ключей
PRAGMA foreign_keys = ON;

-- Удаление таблиц (если существуют)
DROP TABLE IF EXISTS lessons;
DROP TABLE IF EXISTS disciplines;
DROP TABLE IF EXISTS teachers;
DROP TABLE IF EXISTS groups;

-- Создание таблиц
CREATE TABLE disciplines (
    discipline_id INTEGER PRIMARY KEY AUTOINCREMENT,
    code TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL
);

CREATE TABLE teachers (
    teacher_id INTEGER PRIMARY KEY AUTOINCREMENT,
    code TEXT NOT NULL UNIQUE,
    full_name TEXT NOT NULL,
    department TEXT
);

CREATE TABLE groups (
    group_id INTEGER PRIMARY KEY AUTOINCREMENT,
    code TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    course INTEGER,
    faculty TEXT
);

CREATE TABLE lessons (
    lesson_id INTEGER PRIMARY KEY AUTOINCREMENT,
    discipline_id INTEGER NOT NULL,
    teacher_id INTEGER NOT NULL,
    group_id INTEGER NOT NULL,
    lesson_date TEXT NOT NULL,                -- формат 'YYYY-MM-DD'
    time_start TEXT NOT NULL,                  -- формат 'HH:MM'
    time_end TEXT NOT NULL,
    auditorium TEXT,
    lesson_type TEXT,
    FOREIGN KEY (discipline_id) REFERENCES disciplines(discipline_id),
    FOREIGN KEY (teacher_id) REFERENCES teachers(teacher_id),
    FOREIGN KEY (group_id) REFERENCES groups(group_id)
);

-- Вставка демонстрационных данных
INSERT INTO disciplines (code, name) VALUES 
    ('MATH101', 'Математический анализ'),
    ('PHYS101', 'Общая физика');

INSERT INTO teachers (code, full_name, department) VALUES 
    ('T001', 'Иванов И.И.', 'Кафедра математики'),
    ('T002', 'Петрова А.В.', 'Кафедра физики');

INSERT INTO groups (code, name, course, faculty) VALUES 
    ('БИН22-1', 'Группа БИН22-1', 2, 'Факультет информатики'),
    ('ФИЗ22-1', 'Группа ФИЗ22-1', 2, 'Физический факультет');

INSERT INTO lessons (discipline_id, teacher_id, group_id, lesson_date, time_start, time_end, auditorium, lesson_type) VALUES 
    ((SELECT discipline_id FROM disciplines WHERE code='MATH101'),
     (SELECT teacher_id FROM teachers WHERE code='T001'),
     (SELECT group_id FROM groups WHERE code='БИН22-1'),
     '2025-09-01', '09:00', '10:30', 'Ауд. 101', 'лекция'),
    ((SELECT discipline_id FROM disciplines WHERE code='PHYS101'),
     (SELECT teacher_id FROM teachers WHERE code='T002'),
     (SELECT group_id FROM groups WHERE code='ФИЗ22-1'),
     '2025-09-01', '11:00', '12:30', 'Ауд. 205', 'лекция');

-- Проверочный запрос: расписание для группы 'БИН22-1' на 2025-09-01
SELECT 
    g.name AS group_name,
    d.name AS discipline,
    t.full_name AS teacher,
    l.lesson_date,
    l.time_start,
    l.time_end,
    l.auditorium,
    l.lesson_type
FROM lessons l
JOIN groups g ON l.group_id = g.group_id
JOIN disciplines d ON l.discipline_id = d.discipline_id
JOIN teachers t ON l.teacher_id = t.teacher_id
WHERE g.code = 'БИН22-1' AND l.lesson_date = '2025-09-01';

--Datavault

-- Включение поддержки внешних ключей
PRAGMA foreign_keys = ON;

-- Удаление таблиц (если существуют)
DROP TABLE IF EXISTS sat_lesson;
DROP TABLE IF EXISTS sat_group;
DROP TABLE IF EXISTS sat_discipline;
DROP TABLE IF EXISTS link_discipline_group;
DROP TABLE IF EXISTS hub_group;
DROP TABLE IF EXISTS hub_discipline;

-- Хабы (бизнес-ключи)
CREATE TABLE hub_discipline (
    hub_discipline_id INTEGER PRIMARY KEY AUTOINCREMENT,
    bk_discipline_code TEXT NOT NULL UNIQUE,
    load_dts TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE hub_group (
    hub_group_id INTEGER PRIMARY KEY AUTOINCREMENT,
    bk_group_code TEXT NOT NULL UNIQUE,
    load_dts TEXT NOT NULL DEFAULT (datetime('now'))
);

-- Линк (связь многие-ко-многим)
CREATE TABLE link_discipline_group (
    link_id INTEGER PRIMARY KEY AUTOINCREMENT,
    hub_discipline_id INTEGER NOT NULL,
    hub_group_id INTEGER NOT NULL,
    load_dts TEXT NOT NULL DEFAULT (datetime('now')),
    UNIQUE (hub_discipline_id, hub_group_id),
    FOREIGN KEY (hub_discipline_id) REFERENCES hub_discipline(hub_discipline_id),
    FOREIGN KEY (hub_group_id) REFERENCES hub_group(hub_group_id)
);

-- Сателлиты (атрибуты с историей)
CREATE TABLE sat_discipline (
    hub_discipline_id INTEGER NOT NULL,
    name TEXT NOT NULL,
    eff_dts TEXT NOT NULL DEFAULT (datetime('now')),
    end_dts TEXT,
    PRIMARY KEY (hub_discipline_id, eff_dts),
    FOREIGN KEY (hub_discipline_id) REFERENCES hub_discipline(hub_discipline_id)
);

CREATE TABLE sat_group (
    hub_group_id INTEGER NOT NULL,
    name TEXT NOT NULL,
    course INTEGER,
    faculty TEXT,
    eff_dts TEXT NOT NULL DEFAULT (datetime('now')),
    end_dts TEXT,
    PRIMARY KEY (hub_group_id, eff_dts),
    FOREIGN KEY (hub_group_id) REFERENCES hub_group(hub_group_id)
);

CREATE TABLE sat_lesson (
    sat_lesson_id INTEGER PRIMARY KEY AUTOINCREMENT,
    link_id INTEGER NOT NULL,
    lesson_date TEXT NOT NULL,
    time_start TEXT NOT NULL,
    time_end TEXT NOT NULL,
    auditorium TEXT,
    teacher_name TEXT NOT NULL,
    lesson_type TEXT,
    load_dts TEXT NOT NULL DEFAULT (datetime('now')),
    UNIQUE (link_id, lesson_date, time_start),
    FOREIGN KEY (link_id) REFERENCES link_discipline_group(link_id)
);

-- Загрузка данных в хабы (игнорируем, если ключ уже есть)
INSERT OR IGNORE INTO hub_discipline (bk_discipline_code) VALUES ('MATH101');
INSERT OR IGNORE INTO hub_discipline (bk_discipline_code) VALUES ('PHYS101');
INSERT OR IGNORE INTO hub_group (bk_group_code) VALUES ('БИН22-1');
INSERT OR IGNORE INTO hub_group (bk_group_code) VALUES ('ФИЗ22-1');

-- Загрузка данных в линки
INSERT OR IGNORE INTO link_discipline_group (hub_discipline_id, hub_group_id)
SELECT d.hub_discipline_id, g.hub_group_id
FROM hub_discipline d, hub_group g
WHERE d.bk_discipline_code = 'MATH101' AND g.bk_group_code = 'БИН22-1';

INSERT OR IGNORE INTO link_discipline_group (hub_discipline_id, hub_group_id)
SELECT d.hub_discipline_id, g.hub_group_id
FROM hub_discipline d, hub_group g
WHERE d.bk_discipline_code = 'PHYS101' AND g.bk_group_code = 'ФИЗ22-1';

-- Загрузка данных в сателлиты дисциплин
INSERT INTO sat_discipline (hub_discipline_id, name)
SELECT hub_discipline_id, 'Математический анализ'
FROM hub_discipline WHERE bk_discipline_code = 'MATH101';

INSERT INTO sat_discipline (hub_discipline_id, name)
SELECT hub_discipline_id, 'Общая физика'
FROM hub_discipline WHERE bk_discipline_code = 'PHYS101';

-- Загрузка данных в сателлиты групп
INSERT INTO sat_group (hub_group_id, name, course, faculty)
SELECT hub_group_id, 'Группа БИН22-1', 2, 'Факультет информатики'
FROM hub_group WHERE bk_group_code = 'БИН22-1';

INSERT INTO sat_group (hub_group_id, name, course, faculty)
SELECT hub_group_id, 'Группа ФИЗ22-1', 2, 'Физический факультет'
FROM hub_group WHERE bk_group_code = 'ФИЗ22-1';

-- Загрузка данных в сателлиты занятий
INSERT INTO sat_lesson (link_id, lesson_date, time_start, time_end, auditorium, teacher_name, lesson_type)
SELECT l.link_id, '2025-09-01', '09:00', '10:30', 'Ауд. 101', 'Иванов И.И.', 'лекция'
FROM link_discipline_group l
JOIN hub_discipline d ON l.hub_discipline_id = d.hub_discipline_id
JOIN hub_group g ON l.hub_group_id = g.hub_group_id
WHERE d.bk_discipline_code = 'MATH101' AND g.bk_group_code = 'БИН22-1';

INSERT INTO sat_lesson (link_id, lesson_date, time_start, time_end, auditorium, teacher_name, lesson_type)
SELECT l.link_id, '2025-09-01', '11:00', '12:30', 'Ауд. 205', 'Петрова А.В.', 'лекция'
FROM link_discipline_group l
JOIN hub_discipline d ON l.hub_discipline_id = d.hub_discipline_id
JOIN hub_group g ON l.hub_group_id = g.hub_group_id
WHERE d.bk_discipline_code = 'PHYS101' AND g.bk_group_code = 'ФИЗ22-1';

-- Проверочный запрос: расписание для группы 'БИН22-1' на 2025-09-01
SELECT 
    sg.name AS group_name,
    sd.name AS discipline,
    sl.teacher_name AS teacher,
    sl.lesson_date,
    sl.time_start,
    sl.time_end,
    sl.auditorium,
    sl.lesson_type
FROM sat_lesson sl
JOIN link_discipline_group l ON sl.link_id = l.link_id
JOIN hub_discipline hd ON l.hub_discipline_id = hd.hub_discipline_id
JOIN hub_group hg ON l.hub_group_id = hg.hub_group_id
JOIN sat_discipline sd ON hd.hub_discipline_id = sd.hub_discipline_id
JOIN sat_group sg ON hg.hub_group_id = sg.hub_group_id
WHERE hg.bk_group_code = 'БИН22-1'
  AND sl.lesson_date = '2025-09-01'
  AND sd.end_dts IS NULL      -- актуальная версия названия дисциплины
  AND sg.end_dts IS NULL;     -- актуальная версия названия группы
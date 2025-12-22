-- Скрипт для восстановления таблицы constructors после случайного удаления
-- ВНИМАНИЕ: Выполняйте в правильной базе данных (mindmap_db)

-- 1. Создаем таблицу constructors
CREATE TABLE IF NOT EXISTS "constructors" (
    "id" uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
    "title" varchar NOT NULL,
    "type" varchar NOT NULL,
    "userId" uuid NOT NULL,
    "courseId" integer NULL,
    "description" text NULL,
    "createdAt" timestamp DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" timestamp DEFAULT CURRENT_TIMESTAMP,
    "courseLessonId" uuid NULL
);

-- 2. Добавляем ограничение CHECK для типа конструктора
DO $$ 
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint 
        WHERE conname = 'CHK_constructor_type'
    ) THEN
        ALTER TABLE "constructors" 
        ADD CONSTRAINT "CHK_constructor_type" 
        CHECK (type IN ('mindmap', 'drill_grid', 'pattern_card', 'flowchart'));
    END IF;
END $$;

-- 3. Создаем индексы
CREATE INDEX IF NOT EXISTS "IDX_constructors_userId" ON "constructors" ("userId");
CREATE INDEX IF NOT EXISTS "IDX_constructors_type" ON "constructors" ("type");
CREATE INDEX IF NOT EXISTS "IDX_constructors_courseId" ON "constructors" ("courseId");
CREATE INDEX IF NOT EXISTS "IDX_constructors_courseLessonId" ON "constructors" ("courseLessonId");

-- 4. Проверка: Убедитесь, что таблица создана правильно
SELECT 
    table_name,
    column_name,
    data_type,
    is_nullable
FROM information_schema.columns
WHERE table_name = 'constructors'
ORDER BY ordinal_position;

-- 5. ВАЖНО: Если у вас были данные в drill_grids, они могли быть удалены из-за CASCADE
-- Проверьте, остались ли данные в drill_grids:
SELECT COUNT(*) as "Записей в drill_grids" FROM "drill_grids";

-- 6. Если данные в drill_grids были удалены, но у вас есть бэкап:
-- Восстановите данные из бэкапа БД

-- 7. Если данных нет и нужно восстановить из drill_grids (если они остались):
-- Это создаст конструкторы для существующих drill-grids
INSERT INTO "constructors" ("id", "title", "type", "userId", "courseId", "description", "createdAt", "updatedAt")
SELECT 
    dg.id,
    'Восстановленный drill-grid' as title,
    'drill_grid' as type,
    '00000000-0000-0000-0000-000000000000'::uuid as userId, -- ЗАМЕНИТЕ на правильный userId!
    NULL as courseId,
    NULL as description,
    CURRENT_TIMESTAMP as createdAt,
    CURRENT_TIMESTAMP as updatedAt
FROM "drill_grids" dg
WHERE NOT EXISTS (
    SELECT 1 FROM "constructors" c WHERE c.id = dg.id
)
ON CONFLICT (id) DO NOTHING;


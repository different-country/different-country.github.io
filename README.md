# Different Country — стартовый проект

Премиальный веб-интерфейс альтернативного атласа, загружающий 186 государств из `public-seed.json`.

## Что уже реализовано
- Тёмный адаптивный интерфейс с анимациями и reduced-motion режимом.
- Каталог стран, поиск, фильтр и карточка страны с флагом и данными из JSON.
- Главная интерактивная карта мира на MapLibre.
- Формы добавления стран и создания пользовательских карт.
- Supabase Auth (magic link) и SQL-политики доступа.
- Пользовательские карты доступны всем для просмотра, менять/удалять их может только владелец.
- Статьи энциклопедии могут менять/удалять только администраторы, назначенные вручную в `public.admins`.

## Подключение Supabase

В этом архиве уже указаны Project URL и публичный `sb_publishable_` ключ в `.env.production`. Это клиентский ключ, он попадёт в браузерную сборку; он не является секретом. Не добавляй сюда `service_role` или `sb_secret`. Доступ к данным должен ограничиваться RLS-политиками из `supabase/schema.sql`.

## Запуск локально
Требуется Node.js 20+.

```bash
npm install
npm run dev
```

## Подключение общей онлайн-базы
Сейчас без Supabase новые записи сохраняются только в localStorage текущего браузера. Чтобы публикации синхронизировались между всеми посетителями:

1. Создай проект Supabase.
2. Выполни `supabase/schema.sql` в SQL Editor.
3. Создай `.env` на основе `.env.example` и укажи URL проекта и публичный anon key.
4. Включи Email OTP в Authentication.
5. SQL создаёт Storage bucket `country-flags` с публичным чтением и загрузкой в личную папку пользователя.
6. Добавь свой user_id в `public.admins` из SQL Editor — это назначит администратора. Не помещай секретный административный ключ в браузерный код.

> Важно: текущая форма страны использует локальный Base64 preview и локальное сохранение в fallback-режиме. Для настоящей общей публикации изображений необходимо включить Supabase Storage. SQL-схема задаёт серверные правила доступа; не полагайся на скрытие кнопок в интерфейсе как на защиту.

## Важное про карту
В исходном JSON присутствуют 186 записей стран и `_map._claims` с 3 946 назначениями географических ID, но в файле нет геометрии полигонов. Интерфейс показывает интерактивную базовую карту из открытого GeoJSON-источника. Для окраски альтернативных границ по `_map._claims` понадобится точный исходный набор полигонов, где `feature.id` совпадает с ключами из `_claims`, либо экспорт этих геометрий.

## Импорт 186 исходных стран\n\nПосле выполнения SQL, создай временные переменные окружения `SUPABASE_URL` и `SUPABASE_SERVICE_ROLE_KEY` (service role key использовать только на доверенной машине, никогда не в браузере), затем выполни:\n\n```bash\nnpm run import:seed\n```\n\nСкрипт загрузит Base64-флаги в Storage и перенесёт страны в общую таблицу.\n\n## Деплой
Проект можно разместить на Vercel, Netlify или другом хостинге статических приложений после настройки Supabase env-переменных.

## Interactive political map editor (new)

The atlas now includes two map-editing levels:
- **Countries**: assign an entire Natural Earth country polygon to a country entry in the encyclopedia.
- **Regions and provinces**: assign an individual first-level administrative polygon.

Create a map first, then open it from **Community Maps → Open map editor**. On the Atlas page choose the level, click a territory, select its new owner, and assign it. Territory assignments are stored locally per map in the browser. For cloud persistence on Supabase, run the updated `supabase/schema.sql`; the `map_territories` table is protected so only the map owner can change assignments.

The geometry is sourced from Natural Earth GeoJSON: Admin 0 countries (1:50m) and Admin 1 states/provinces (1:50m). The Admin 1 layer uses the generalized 1:50m dataset for faster loading; it contains fewer subdivisions than the full 1:10m dataset and is not cadastral-level precision.

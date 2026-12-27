# Выпуск: несколько супругов (T7)

Миграция `20261007120000_remove_people_columns_from_couples` удаляет из `couples` старые поля людей (`man_*`/`woman_*`, `woman_maiden_name`), ссылки на родительские пары (`man_parent_id`/`woman_parent_id`), фото пар и пустые пары-заглушки («Parents not added»). Откатить её нельзя: вернуть данные можно только из резервной копии.

## Порядок

1. **На текущем выпуске (до T7)** перенести людей и сверить отчёт:

   ```sh
   cd back-end
   RAILS_ENV=production bin/rails people:move_from_couples
   ```

   Повторный запуск безопасен. Отчёт перечисляет людей, у которых не удалось задать родителей, и тёзок (они остаются разными людьми). Пункты отчёта проверить в админке People до продолжения.

2. **Резервная копия** базы и файлов фото, сразу перед выпуском:

   ```sh
   pg_dump -Fc -U family_tree_api family_tree_api_production > open-tree-before-t7.dump
   tar czf open-tree-storage-before-t7.tgz -C back-end storage
   ```

   Проверить, что копия читается: `pg_restore -l open-tree-before-t7.dump | head`.

3. **Выпустить T7** и выполнить миграцию:

   ```sh
   cd back-end && RAILS_ENV=production bin/rails db:migrate
   ```

   Если в паре остался человек, которого нет в Person, миграция останавливается и ничего не удаляет. Тогда вернуться на прошлый выпуск и выполнить шаг 1.

4. **Проверить в браузере**: открыть свои деревья, фото на месте, у человека с несколькими супругами видны все пары, редактирование и удаление/восстановление работают, GEDCOM-экспорт скачивается.

## Восстановление

Вернуть прошлый выпуск кода, затем восстановить базу и фото из копии шага 2:

```sh
pg_restore --clean --if-exists -U family_tree_api -d family_tree_api_production open-tree-before-t7.dump
tar xzf open-tree-storage-before-t7.tgz -C back-end
```

Фото после миграции не удаляются (те же файлы остаются у Person), поэтому восстановление `storage` нужно только если файлы пострадали иначе.

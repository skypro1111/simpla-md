# Simpla MD

[English](README.md)

Невеликий переглядач Markdown для macOS 14+ із розширенням Quick Look: натисніть пробіл на файлі `.md` у Finder
і побачите його відрендереним.

- Таблиці, чекбокси, виноски, посилання на заголовки, локальні картинки, світла й темна теми
- **Копіювати**: увесь документ із форматуванням (HTML, RTF і звичайний текст)
- **Копіювати як MD**: вихідний Markdown
- Обидві кнопки є і у вікні застосунку, і в Quick Look
- Вікно оновлюється, коли файл змінюється на диску
- Quick Look також показує простим текстом `.toml`, `.yaml`, `.jsonl`, `.conf`, `.env`, `Dockerfile` тощо

## Встановлення

1. Завантажте `SimplaMD.zip` з [останнього релізу](../../releases/latest) і розпакуйте.
2. Перемістіть **Simpla MD.app** у папку **Applications** (Програми).
3. Відкрийте його один раз, щоб macOS зареєструвала розширення Quick Look. Вікно вибору файлу можна закрити.

Застосунок підписано Developer ID і нотаризовано Apple. Працює на Apple Silicon та Intel.

## Як увімкнути Quick Look

Виділіть файл `.md` у Finder і натисніть пробіл. Якщо він не відрендерився:

1. Відкрийте **System Settings → General → Login Items & Extensions**, знайдіть **Quick Look** серед розширень
   і ввімкніть **Simpla MD**. На macOS 14 це **Privacy & Security → Extensions → Quick Look**.
2. Вимкніть там інші переглядачі Markdown (MarkEdit, QLMarkdown тощо). Задати пріоритет між ними macOS не дає,
   тож може спрацювати чужий.
3. Перезапустіть Quick Look і Finder:

   ```sh
   qlmanage -r && killall Finder
   ```

Перевірити, чи зареєстроване розширення:

```sh
pluginkit -m -v -i app.simpla.md.quicklook
```

## Відкривати .md у Simpla MD за замовчуванням

У меню застосунку: **Simpla MD → Відкривати .md у Simpla MD за замовчуванням**. Або у Finder: виділіть файл `.md`,
натисніть ⌘I, у розділі **Open with** виберіть Simpla MD і натисніть **Change All…**.

## Видалення

Перемістіть **Simpla MD.app** у смітник. Розширення зникне разом із ним.

Про збірку й приватність: [README.md](README.md).

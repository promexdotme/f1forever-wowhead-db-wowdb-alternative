# Help translate F1 Forever

F1 Forever and its standalone F1 Comments edition share this translation project. A correction to a quest tip reaches the Comments section of the full addon and the standalone card in the next build.

| What you want to fix | English reference | Where to edit German |
| --- | --- | --- |
| Button, tab, setting, status or tooltip label | `interface/enUS.json` | [interface/deDE.json](interface/deDE.json) |
| Text of a reviewed quest tip | [comments/enUS.json](comments/enUS.json) | [comments/deDE.json](comments/deDE.json) |

Replace `deDE` with your locale. Supported codes are `enUS` (English), `deDE` (German), `esES` (Spanish, Spain), `esMX` (Spanish, Latin America), `frFR` (French), `koKR` (Korean), `ptBR` (Portuguese, Brazil), `ruRU` (Russian), `zhCN` (Simplified Chinese) and `zhTW` (Traditional Chinese). Regional Spanish starts from a shared draft. Traditional Chinese starts from a converted draft. Both have their own editable files.

## Propose a correction

1. Open your language file on GitHub. Find the English interface label or the quest ID shown on the F1 card. For example, search for `"96377"` to find **State Secrets**.
2. Use the pencil to edit the value on the right. Keep the key on the left. Use `\n\n` to separate paragraphs inside JSON strings.
3. Keep every `{{pin:1}}` marker exactly once, with its number intact. Move it with the relevant phrase when your language changes the word order. The addon displays the real coordinates at that position. Preserve slash commands and format placeholders such as `%d` in interface labels. Avoid adding WoW color codes or hyperlinks.
4. Choose **Propose changes** and open a pull request. Include the addon version, locale and quest ID or English label. A screenshot is useful for clipped text.

A maintainer reviews and merges the correction. To report a translation issue without editing JSON, use the report button in the addon or [open an issue](https://github.com/promexdotme/f1forever-wowhead-db-wowdb-alternative/issues/new).

The non-English catalogs are AI drafts. Compare names, locations, counts, requirements and negations with the English reference when reviewing instructions. Use the names players see in the localized game client where you can verify them.

## Validate or build locally

From the project root, run `python translations/build.py` to validate every locale. Add `--write` to compile the game files for both editions. This requires Python 3 and the checked-in project files. Volunteers can edit a single entry without installing WoW, a translation model or a GPU.

`interface/scope.json` assigns labels to the addons that display them. `comments/pins.json` stores the verified map destinations for the English reference. The compiler calculates UTF-8 link positions for each translation. Changes to the destination itself go through the quest evidence review. The generated Lua files under each addon's `Locales` and `CommentLocales` directories are build outputs.


# MP5Tooltip

An addon for **WoW: Forever 1.60.1** that adds MP5 information to the tooltip you get when you hover over **Mana** on the character sheet.

## What it shows

| Line | Meaning |
| --- | --- |
| MP5 from gear | Total of every "Restores X mana per 5 sec" effect on your equipped items, enchants and active set bonuses |
| Total MP5 | MP5 from gear plus mana regen from spirit, while not casting |
| Total MP5 while casting | MP5 from gear plus the mana regen from spirit you keep while casting |

## Installation

1. Close the game.
2. Download the latest release and unzip the `MP5Tooltip` folder into your Forever AddOns folder, for example:

   ```
   World of Warcraft\_classic_beta_\Interface\AddOns\MP5Tooltip
   ```

   The folder must contain `MP5Tooltip.toc` and `MP5Tooltip.lua`.
3. Start the game and make sure MP5Tooltip is enabled in the AddOns list.

If you are updating from an older version, replace the old folder.

## Notes

- The total lines are hidden in combat if the game hides the spirit regen value.
- Greyed out (inactive) set bonuses are not counted.
- The addon only reads the character sheet and adds lines to the tooltip. It does not change Blizzard's stat tables, so it does not cause secret value or taint errors on the character window.
- There are no settings or slash commands.

## Author

Olzon

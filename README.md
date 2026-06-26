# auto-switch-input-pure-lua.nvim

Auto switch IME on windows 10/11 with pure lua script. Do not need im-select.exe any more.

This neovim plugin fulfill the function of auto-switch-input with pure lua , which has better performance than im-select.exe based plugin.

Leaving insert mode , input will change to english mode . Input will restore to the previous input state which leaving insert mode .

| Test Item| Name |
|--------------- | --------------- |
| os   | windows 10/11|
| input   | MSpinyin/sogou pinyin   |

## Lazyvim ----------

```lua
{
  "owenstake/auto-switch-input-pure-lua.nvim"
  opt = {}
}
```

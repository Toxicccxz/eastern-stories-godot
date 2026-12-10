class_name AutosaveNotice
extends RefCounted

## The 自动存档提示 setting (现代基线 A; DECISIONS「自动存档」): a setting, not the save, as
## ObjectiveHints is. Off, the 已自动存档 line does not show; the autosave goes on, and a
## failed one is told either way. The application settings set it once loaded and on 应用.

static var shown: bool = true

## The line a finished autosave is told with (the host's toast; 新手提示 C reads for it).
const SAVED_LINE: String = "已自动存档"

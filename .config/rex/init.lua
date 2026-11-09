-- tmux-style prefix bindings (Ctrl+B, then a key)
rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+b>n", "client.tab.next")
rex.bind("ctrl+b>p", "client.tab.previous")
-- % and " on a US layout
rex.bind("ctrl+b>shift+5", "pane.split", { direction = "right" })
rex.bind("ctrl+b>shift+'", "pane.split", { direction = "down" })
rex.bind("ctrl+b>z", "pane.zoom")
rex.bind("ctrl+b>x", "pane.close")

-- Press Ctrl+B twice to send one to the terminal
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- Move between panes with prefix + arrows
rex.bind("ctrl+b>left", "pane.focus.left")
rex.bind("ctrl+b>right", "pane.focus.right")
rex.bind("ctrl+b>up", "pane.focus.up")
rex.bind("ctrl+b>down", "pane.focus.down")

-- Sessions (tmux-style)
rex.bind("ctrl+b>s", "session.switch")             -- session picker list
rex.bind("ctrl+b>shift+9", "session.previous")     -- (
rex.bind("ctrl+b>shift+0", "session.next")         -- )
rex.bind("ctrl+b>shift+4", "session.rename")       -- $
rex.bind("ctrl+b>shift+3", "client.tab.rename")    -- # (rename tab)
rex.bind("ctrl+b>shift+s", "client.sidebar.toggle") -- always-visible list

-- rexurrect: restore saved sessions when the Rex server starts
do local r = rex.exec({ [[/opt/homebrew/bin/rexurrect]], "auto-restore" }, { env = { REXURRECT_STATE_DIR = [[/Users/ignaciodelmont/.local/state/rexurrect]], REXURRECT_CONFIG = [[/Users/ignaciodelmont/.config/rexurrect/config.toml]] } }) if r then io.stderr:write(r.stderr) end end

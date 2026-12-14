-- Rex configuration file

-- Jump back to the pane you came from, like tmux's last-pane; with two panes in
-- a window that toggles between them. A binding can name a client action
-- directly, but focus_history.reverse is a server method, not an action, so it
-- needs a Lua handler that makes the call. Returning true keeps the key from
-- reaching the program in the pane.
rex.bind("ctrl+;", function()
  rex.call("focus_history.reverse")
  return true
end)

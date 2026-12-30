local M = { name = "rex" }

-- runs inside `rex do`; a terminal's agent status is its root OSC 7501 record, child records are tool calls
local script = [[
local function terminals(session_id, nested)
  local view = rex.call("session.view", { session_id = session_id }) or {}
  local out = {}
  for _, w in ipairs(view.windows or {}) do
    for _, layer in ipairs(w.layers or {}) do
      for _, b in ipairs(layer.blocks or {}) do
        if b.creator_name == "com.superlogical.terminal" then
          local st = rex.call("block.method", { session_id = session_id, block_id = b.block_id, method = "program_status" }) or {}
          local root
          for _, r in ipairs(st.records or {}) do
            if (r.id or "") == "" then root = r end
          end
          local app, where = root and (root.effective_app or root.app), view.label .. " / " .. w.label
          if nested then
            table.insert(out, { address = b.block_id, status = root and { app = app, state = root.state }, labels = { where = where } })
          else
            table.insert(out, { address = b.block_id, agent = app, status = root and root.state, where = where })
          end
        end
      end
    end
  end
  return out
end

if rex.args.mode == "watch" then
  local pending
  local function emit()
    print(rex.json.encode({ terminals = terminals(rex.session_id, true) }))
  end
  local function later()
    if pending then pending:cancel() end
    pending = rex.after(0.1, emit)
  end
  for _, name in ipairs({ "terminal.program_status_changed", "terminal.program_status_removed",
    "block_created", "block_closed", "session_view_changed" }) do
    rex.on(name, later)
  end
  emit()
  return
end

local all = {}
for _, s in ipairs((rex.call("session.list") or {}).sessions or {}) do
  rex.call("session.attach", { session_id = s.session_id })
  for _, t in ipairs(terminals(s.session_id, false)) do table.insert(all, t) end
end
return { terminals = all }
]]

local function rex(args, input)
  return vim.fn.system(vim.list_extend({ "rex" }, args), input)
end

local function call(address, method, args)
  local out = rex({ "block", "call", "-s", address, "-b", address, method, args and vim.json.encode(args) or nil })
  local ok, res = pcall(vim.json.decode, out)
  return ok and type(res) == "table" and res or nil
end

function M.available()
  return vim.fn.executable("rex") == 1
end

function M.self_id()
  return vim.env.REX_BLOCK
end

function M.list()
  local terminals = vim.json.decode(rex({ "do", "-e", script, "mode=list" })).terminals
  M.cached = terminals
  return terminals
end

function M.self_where()
  for _, t in ipairs(M.cached or M.list()) do
    if t.address == vim.env.REX_BLOCK then return t.where end
  end
end

function M.get(address, on_done)
  local cmd = { "rex", "block", "call", "-s", address, "-b", address, "process" }
  -- `process` never returns argv, so the model label stays "-"
  local function decode(out)
    local ok, p = pcall(vim.json.decode, out or "")
    if not ok or type(p) ~= "table" or type(p.foreground) ~= "table" then return nil end
    return { foreground = p.foreground, cwd = p.foreground.cwd }
  end
  if not on_done then return decode(vim.fn.system(cmd)) end
  vim.system(cmd, { text = true }, function(r) on_done(decode(r.stdout)) end)
end

function M.read(address)
  local res = call(address, "format", { area = { from = { tag = "active", x = 0, y = 0 } }, trim = true })
  return res and res.content or ""
end

-- an Enter in the same write as the text sometimes lands before Claude Code has taken the text, leaving it in its input
local enter_delay_ms = 150

function M.send(address, text)
  -- Claude Code collapses a multi-line paste into a placeholder, which stops a leading slash command from running
  local out = rex({ "block", "call", "-s", address, "-b", address, "write", vim.json.encode({ data = text }) })
  if vim.v.shell_error ~= 0 then return false, out end
  vim.defer_fn(function()
    vim.system({ "rex", "send-key", "-s", address, "-b", address, "enter" }, { text = true }, function(r)
      if r.code ~= 0 then vim.schedule(function() vim.notify("rex send-key failed: " .. r.stdout .. r.stderr, vim.log.levels.ERROR) end) end
    end)
  end, enter_delay_ms)
  return true, out
end

-- Rex has no attach command, so a new agent opens in a split beside Neovim instead of a float
function M.spawn(cmd)
  local out = rex(vim.list_extend({ "run", "--split", "right", "-b", vim.env.REX_BLOCK, "--interactive",
    "-c", vim.fn.getcwd(), "--json", "--" }, vim.deepcopy(cmd)))
  if vim.v.shell_error ~= 0 then return nil, out end
end

function M.watch(on_stdout, on_exit)
  return vim.system({ "rex", "do", "-e", script, "mode=watch" }, { stdout = on_stdout }, on_exit)
end

function M.focus(address)
  local out = rex({ "focus", "-s", address, address })
  if vim.v.shell_error ~= 0 then vim.notify("rex focus failed: " .. out, vim.log.levels.ERROR) end
end

return M

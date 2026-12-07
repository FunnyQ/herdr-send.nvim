local M = { name = "hc" }

local function run(args)
  return vim.fn.system(vim.list_extend({ "hc" }, args))
end

function M.available()
  return vim.fn.executable("hc") == 1
end

function M.self_id()
  return vim.env.HC_TERMINAL_ID
end

function M.self_where()
  return vim.env.HC_TERMINAL_ID and (vim.json.decode(run({ "get", vim.env.HC_TERMINAL_ID, "--json" })).labels or {}).where
end

function M.list()
  return vim.json.decode(run({ "ls", "--json" })).terminals
end

function M.get(address, on_done)
  local function decode(out)
    local ok, term = pcall(vim.json.decode, out or "")
    return ok and type(term) == "table" and term or nil
  end
  local cmd = { "hc", "get", address, "--json" }
  if not on_done then return decode(vim.fn.system(cmd)) end
  vim.system(cmd, { text = true }, function(r) on_done(decode(r.stdout)) end)
end

function M.read(address)
  return run({ "read", address })
end

function M.send(address, text)
  local out = run({ "send", address, "--", text })
  return vim.v.shell_error == 0, out
end

function M.spawn(cmd)
  -- hc run inherits the herdr-core server's env, not Neovim's; a login shell restores the user's PATH as herdr-app panes do
  local shell = vim.env.SHELL or "/bin/sh"
  local out = run(vim.list_extend({ "run", "--bg", "--json", "--no-notify", "--", shell, "-lic", '"$@"', shell }, vim.deepcopy(cmd)))
  if vim.v.shell_error ~= 0 then return nil, out end
  return vim.json.decode(out).address
end

function M.watch(on_stdout, on_exit)
  return vim.system({ "hc", "events", "--json" }, { stdout = on_stdout }, on_exit)
end

function M.attach_cmd(address)
  return { "hc", "attach", address }
end

return M
